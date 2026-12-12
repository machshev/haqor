import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../bible_data.dart';
import '../bindings/bindings.dart';

/// How long the search waits after a keystroke before asking Rust, so a word
/// typed quickly is looked up once rather than letter by letter.
const wordSearchDebounce = Duration(milliseconds: 250);

/// The queries the empty search offers, one in each way of searching.
const _examples = [
  ('שמע', 'a Hebrew root'),
  ('וַיֹּאמֶר', 'a form in the text'),
  ('αγαπη', 'Greek, accents optional'),
  ('ܚܘܒܐ', 'the Peshitta, in Syriac letters'),
  ('shepherd', 'an English gloss or summary'),
];

/// The texts a match can be of, in the order their sections are shown when
/// a query matches in several.
enum WordSearchLanguage {
  hebrew('Hebrew & Aramaic · Old Testament'),
  greek('Greek · New Testament'),
  aramaic('Aramaic · Peshitta');

  const WordSearchLanguage(this.heading);

  final String heading;

  static WordSearchLanguage of(WordSearchEntry entry) =>
      values.firstWhere((l) => l.name == entry.language, orElse: () => hebrew);
}

/// Searches dictionary words or remembered English verse fragments.
/// Choosing a word returns it to the reader for its occurrences. Choosing
/// a verse calls [onVerse] so the reader can jump to that passage.
class WordSearchPage extends StatefulWidget {
  const WordSearchPage({
    super.key,
    this.initialQuery = '',
    this.sendRequest,
    this.sendVerseRequest,
    this.initialVerses = true,
    this.onVerse,
  });
  final bool initialVerses;
  final ValueChanged<SearchVerses>? sendVerseRequest;
  final ValueChanged<VerseSearchHit>? onVerse;
  static bool _lastVerses = true;
  static int _lastScope = 1;

  final String initialQuery;

  /// Stands in for the signal to Rust, for tests.
  final void Function(SearchWords request)? sendRequest;

  /// The query the page last searched, to start from when it is opened
  /// again.
  static String lastQuery = '';

  /// Opens the page over [context]'s navigator; completes with the word
  /// chosen, or null when the page is left without choosing one.
  static Future<WordSearchEntry?> open(
    BuildContext context, {
    required ValueChanged<VerseSearchHit> onVerse,
  }) => Navigator.of(context).push(
    MaterialPageRoute<WordSearchEntry>(
      builder: (_) => WordSearchPage(
        initialQuery: lastQuery,
        initialVerses: _lastVerses,
        onVerse: onVerse,
      ),
    ),
  );

  @override
  State<WordSearchPage> createState() => _WordSearchPageState();
}

class _WordSearchPageState extends State<WordSearchPage> {
  static int _nextRequestId = 1;

  late final TextEditingController _search = TextEditingController(
    text: widget.initialQuery,
  );
  final FocusNode _focus = FocusNode();
  StreamSubscription<RustSignalPack<WordSearchResults>>? _sub;
  late int _maxVerses = WordSearchPage._lastScope;
  late bool _verses = widget.initialVerses;
  StreamSubscription<RustSignalPack<VerseSearchResults>>? _verseSub;
  List<VerseSearchHit> _hits = const [];
  bool _failed = false;
  Timer? _debounce;
  int? _requestId;

  /// The query [_matches] answer, and whether a newer one is awaited.
  String _answered = '';
  List<WordSearchEntry> _matches = const [];
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    _verseSub = VerseSearchResults.rustSignalStream.listen((pack) {
      final results = pack.message;
      if (!mounted || results.requestId != _requestId) return;
      setState(() {
        _hits = results.matches;
        _failed = results.failed;
        _pending = false;
      });
    });
    _sub = WordSearchResults.rustSignalStream.listen((pack) {
      final results = pack.message;
      if (!mounted || results.requestId != _requestId) return;
      setState(() {
        _matches = results.matches;
        _answered = _search.text.trim();
        _pending = false;
      });
    });
    _search.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _search.text.length,
    );
    if (_search.text.trim().isNotEmpty) _send(_search.text);
  }

  @override
  void dispose() {
    _verseSub?.cancel();
    _sub?.cancel();
    _debounce?.cancel();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String text) {
    WordSearchPage.lastQuery = text;
    _requestId = null;
    _failed = false;
    _hits = const [];
    _debounce?.cancel();
    if (text.trim().isEmpty) {
      setState(() {
        _requestId = null;
        _matches = const [];
        _answered = '';
        _pending = false;
      });
      return;
    }
    setState(() => _pending = true);
    _debounce = Timer(wordSearchDebounce, () => _send(text));
  }

  void _send(String text) {
    if (_verses) {
      _pending = true;
      final request = SearchVerses(
        maxVerses: _maxVerses,
        requestId: _requestId = _nextRequestId++,
        query: text.trim(),
      );
      final send = widget.sendVerseRequest;
      if (send != null) {
        send(request);
      } else {
        request.sendSignalToRust();
      }
      return;
    }
    final request = SearchWords(
      requestId: _requestId = _nextRequestId++,
      query: text.trim(),
    );
    _pending = true;
    final send = widget.sendRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
  }

  void _fill(String query) {
    _search.text = query;
    _search.selection = TextSelection.collapsed(offset: query.length);
    _changed(query);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          key: const ValueKey('word-search-field'),
          controller: _search,
          focusNode: _focus,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: _verses
                ? 'Words you remember…'
                : 'Search Hebrew, Aramaic, Greek or English',
            border: InputBorder.none,
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: 'Clear',
                    onPressed: () => _fill(''),
                  ),
          ),
          onChanged: _changed,
          onSubmitted: (_) {
            if (_verses) {
              if (!_pending && _hits.isNotEmpty) _choose(_hits.first);
              return;
            }
            final first = _matches.firstOrNull;
            if (first != null && !_pending) Navigator.of(context).pop(first);
          },
        ),
        // Adding or removing AppBar.bottom reparents the toolbar and
        // disconnects the focused text field from the keyboard.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: _pending
              ? const LinearProgressIndicator(minHeight: 2)
              : const SizedBox(height: 2),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 6),
                    ),
                  ),
                  segments: const [
                    ButtonSegment(value: false, label: Text('Words')),
                    ButtonSegment(value: true, label: Text('Verses')),
                  ],
                  selected: {_verses},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _verses = WordSearchPage._lastVerses = selection.single;
                      _matches = const [];
                      _answered = '';
                    });
                    _changed(_search.text);
                    _focus.requestFocus();
                  },
                ),
                if (_verses)
                  PopupMenuButton<int>(
                    tooltip: 'Search within consecutive verses',
                    initialValue: _maxVerses,
                    itemBuilder: (_) => [
                      for (final n in [1, 2, 3, 5])
                        PopupMenuItem(
                          value: n,
                          child: Text(n == 1 ? 'One verse' : 'Up to $n verses'),
                        ),
                    ],
                    onSelected: (n) {
                      if (n == _maxVerses) return;
                      _maxVerses = WordSearchPage._lastScope = n;
                      _changed(_search.text);
                      _focus.requestFocus();
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: kMinInteractiveDimension,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _maxVerses == 1
                                ? '1 verse'
                                : '1–$_maxVerses verses',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _verses
                ? _verseResults(query)
                : query.isEmpty
                ? _buildExamples(context)
                : _matches.isEmpty && !_pending && _answered == query
                ? _buildNothingFound(context, query)
                : _buildMatches(context),
          ),
        ],
      ),
    );
  }

  void _choose(VerseSearchHit hit) {
    Navigator.of(context).pop();
    widget.onVerse?.call(hit);
  }

  Widget _verseResults(String query) {
    if (_pending) return const SizedBox.shrink();
    if (_hits.isEmpty) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          Text(
            _failed
                ? 'Verse search failed. Try again.'
                : query.isEmpty
                ? 'Enter part of a verse in English. Try a few distinctive words, such as lamp feet path. Gaps and spelling mistakes are fine.'
                : 'No matching verses. Try fewer words or a different spelling.',
          ),
          if (_failed)
            TextButton(
              onPressed: () => _changed(query),
              child: const Text('Retry'),
            ),
        ],
      );
    }
    return ListView.builder(
      key: ValueKey(query),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: _hits.length,
      itemBuilder: (context, i) {
        final hit = _hits[i];
        final range = hit.endVerse == hit.verse ? '' : '–${hit.endVerse}';
        final source = hit.book < 40
            ? ''
            : hit.greek
            ? ' · Greek'
            : ' · Peshitta';
        final theme = Theme.of(context);
        final reference =
            '${kEnglishBookNames[hit.book - 1]} ${hit.chapter}:${hit.verse}$range$source';
        return InkWell(
          onTap: () => _choose(hit),
          child: Container(
            alignment: AlignmentDirectional.centerStart,
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$reference  ',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(text: hit.text),
                ],
              ),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        );
      },
    );
  }

  Widget _buildExamples(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(
            'Find a word, then read every place the text uses it. Try',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        for (final (example, what) in _examples)
          ListTile(
            leading: const Icon(Icons.search),
            title: Text(example, style: _wordStyle(context, example)),
            subtitle: Text(what),
            onTap: () => _fill(example),
          ),
      ],
    );
  }

  Widget _buildNothingFound(BuildContext context, String query) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        'No word of the text matches “$query”.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildMatches(BuildContext context) {
    final sections = <WordSearchLanguage, List<WordSearchEntry>>{};
    for (final match in _matches) {
      (sections[WordSearchLanguage.of(match)] ??= []).add(match);
    }
    final rows = <Widget>[];
    for (final language in WordSearchLanguage.values) {
      final matches = sections[language];
      if (matches == null) continue;
      rows.add(_SectionHeading(language.heading));
      for (final (index, match) in matches.indexed) {
        rows.add(
          _MatchTile(
            key: ValueKey('word-search-${language.name}-$index'),
            match: match,
            onTap: () => Navigator.of(context).pop(match),
          ),
        );
      }
    }
    return ListView(children: rows);
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

/// One dictionary word: its headword, its gloss, and below them its root,
/// its part of speech, how it was matched and how often the text uses it.
class _MatchTile extends StatelessWidget {
  const _MatchTile({super.key, required this.match, required this.onTap});

  final WordSearchEntry match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final details = [
      if (match.root.isNotEmpty && match.root != match.headword)
        'root ${match.root}',
      if (match.partOfSpeech.isNotEmpty) match.partOfSpeech,
      switch (match.matched) {
        'form' => 'by a form of it',
        'root' => 'by its root',
        'wordGloss' => 'word gloss',
        'rootGloss' => 'root gloss',
        'wordSummary' => 'word summary',
        'rootSummary' => 'root summary',
        _ => null,
      },
    ].nonNulls;
    final count = match.occurrences == 1 ? 'once' : '${match.occurrences}×';
    return ListTile(
      minVerticalPadding: 4,
      visualDensity: VisualDensity.compact,
      onTap: onTap,
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(match.headword, style: _wordStyle(context, match.headword)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              match.gloss,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
      subtitle: details.isEmpty ? null : Text(details.join(' · ')),
      trailing: Text(
        count,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A word set in its own script's face: Hebrew letters right to left.
TextStyle _wordStyle(BuildContext context, String word) {
  final hebrew = word.runes.any((r) => r >= 0x0590 && r <= 0x05FF);
  return TextStyle(
    fontFamily: hebrew ? 'Noto Serif Hebrew' : 'Cardo',
    fontFamilyFallback: const ['Cardo', 'Noto Serif Hebrew'],
    fontSize: 22,
    color: Theme.of(context).colorScheme.onSurface,
  );
}
