import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../bible_data.dart';
import '../bindings/bindings.dart';
import '../element_ref.dart';
import 'element_actions.dart';
import 'verse_text_cache.dart';
import 'word_info_sheet.dart' show OccurrenceVerseRow;

/// The Old Testament's idioms: the literal expressions the translation keeps
/// and explains in parentheses, like "cut a covenant" or "one's nose burns",
/// gathered by the translation review. Searched in English or Hebrew,
/// narrowed to a book, and listed alphabetically or commonest first.
/// Choosing one shows each place it is used — what it means there, and the
/// verse in Hebrew and English with its words marked — beside the list on a
/// wide screen, on a page of its own on a narrow one; a verse opens in the
/// reader, closing the page.
class IdiomsPage extends StatefulWidget {
  const IdiomsPage({
    super.key,
    this.useEnglishBookNames = false,
    this.onNavigateToPassage,
    this.sendRequest,
    this.sendVerseTextsRequest,
    this.initialElementId,
  });

  /// The idiom to show once they arrive, by its element id ([idiomElement]).
  final String? initialElementId;

  final bool useEnglishBookNames;

  /// Opens a passage in the reader: 0-based book index, chapter, verse.
  final void Function(int bookIndex, int chapter, int verse)?
  onNavigateToPassage;

  /// Stand in for the signals to Rust, for tests.
  final void Function(GetIdioms)? sendRequest;
  final void Function(GetVerseTexts)? sendVerseTextsRequest;

  static Future<void> open(
    BuildContext context, {
    bool useEnglishBookNames = false,
    void Function(int bookIndex, int chapter, int verse)? onNavigateToPassage,
    String? initialElementId,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => IdiomsPage(
        initialElementId: initialElementId,
        useEnglishBookNames: useEnglishBookNames,
        onNavigateToPassage: onNavigateToPassage,
      ),
    ),
  );

  @override
  State<IdiomsPage> createState() => _IdiomsPageState();
}

class _IdiomsPageState extends State<IdiomsPage> {
  /// More than the review lists: every match comes in one reply.
  static const _limit = 100000;

  /// The Old Testament's books, the only ones with idioms.
  static const _otBooks = 39;
  static int _nextRequestId = 1;

  late final VerseTextCache _verseTexts = VerseTextCache(
    send: widget.sendVerseTextsRequest,
  );
  StreamSubscription<RustSignalPack<Idioms>>? _sub;
  Timer? _debounce;
  int _requestId = 0;

  /// The idioms matching the filters; null until the first reply.
  List<IdiomEntry>? _shown;

  /// Whether the database has any idioms at all, learnt from the first,
  /// unfiltered reply.
  bool? _any;

  String _query = '';

  /// A 1-based book, zero for every book.
  int _book = 0;
  bool _byFrequency = false;

  /// The idiom shown beside the list on a wide screen.
  int? _selectedId;

  /// Whether [IdiomsPage.initialElementId] has been shown.
  bool _openedInitial = false;

  @override
  void initState() {
    super.initState();
    _sub = Idioms.rustSignalStream.listen((pack) {
      final reply = pack.message;
      if (reply.requestId != _requestId || !mounted) return;
      setState(() {
        _shown = reply.entries;
        _any ??= reply.entries.isNotEmpty;
      });
      final wanted = widget.initialElementId;
      if (wanted == null || _openedInitial) return;
      _openedInitial = true;
      final idiom = reply.entries
          .where((i) => idiomElement(i).id == wanted)
          .firstOrNull;
      if (idiom == null) return;
      // Once laid out, so the page knows whether it is wide.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _choose(idiom);
      });
    });
    _request();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _debounce?.cancel();
    _verseTexts.dispose();
    super.dispose();
  }

  void _request() {
    final request = GetIdioms(
      requestId: _requestId = _nextRequestId++,
      query: _query.trim(),
      book: _book,
      byFrequency: _byFrequency,
      limit: _limit,
      offset: 0,
    );
    final send = widget.sendRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
  }

  /// Asks again once typing pauses, so a word typed is one request.
  void _search(String query) {
    _query = query;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _request);
  }

  String _bookName(int book) =>
      bookDisplayName(book - 1, useEnglish: widget.useEnglishBookNames);

  String _ref(IdiomOccurrenceEntry o) =>
      '${_bookName(o.book)} ${o.chapter}:${o.verse}';

  /// The idiom's meanings, each once, in the order of its places.
  static List<String> _meanings(IdiomEntry idiom) => [
    ...{for (final o in idiom.occurrences) o.meaning},
  ];

  static String _places(int n) => n == 1 ? '1 place' : '$n places';

  /// Opens a passage in the reader, closing the page (and an idiom's own
  /// page above it).
  VoidCallback? _open(IdiomOccurrenceEntry o) {
    final navigate = widget.onNavigateToPassage;
    if (navigate == null) return null;
    return () {
      final page = ModalRoute.of(context);
      Navigator.of(context)
        ..popUntil((route) => route == page)
        ..maybePop();
      navigate(o.book - 1, o.chapter, o.verse);
    };
  }

  /// Whether the last layout put the chosen idiom beside the list.
  bool _wide = false;

  void _choose(IdiomEntry idiom) {
    if (_wide) {
      setState(() => _selectedId = idiom.id);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(idiom.expression)),
            body: _detail(idiom, showTitle: false),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    return Scaffold(
      appBar: AppBar(title: const Text('Bible idioms')),
      body: shown == null
          ? const Center(child: CircularProgressIndicator())
          : _any == false
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'This database has no idioms. Update the app\'s data to '
                  'see them.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final wide = _wide = constraints.maxWidth >= 840;
                final list = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _controls(context, shown),
                    const Divider(height: 1),
                    Expanded(child: _list(context, shown, wide: wide)),
                  ],
                );
                if (!wide) return list;
                final selected = shown
                    .where((i) => i.id == _selectedId)
                    .firstOrNull;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 420, child: list),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: selected == null
                          ? const Center(child: Text('Choose an idiom.'))
                          : _detail(selected, showTitle: true),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _controls(BuildContext context, List<IdiomEntry> shown) {
    final theme = Theme.of(context);
    final places = shown.fold<int>(0, (n, i) => n + i.occurrences.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            key: const ValueKey('idiom-search'),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search idioms, meanings or Hebrew',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onChanged: _search,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 180,
                child: DropdownButton<int>(
                  key: const ValueKey('idiom-book'),
                  isExpanded: true,
                  value: _book,
                  items: [
                    const DropdownMenuItem(value: 0, child: Text('All books')),
                    for (var book = 1; book <= _otBooks; book++)
                      DropdownMenuItem(
                        value: book,
                        child: Text(
                          _bookName(book),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (book) {
                    setState(() => _book = book!);
                    _request();
                  },
                ),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('A–Z')),
                  ButtonSegment(value: true, label: Text('Most used')),
                ],
                selected: {_byFrequency},
                onSelectionChanged: (s) {
                  setState(() => _byFrequency = s.single);
                  _request();
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
          child: Text(
            '${shown.length == 1 ? '1 idiom' : '${shown.length} idioms'}'
            ' · ${_places(places)}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _list(
    BuildContext context,
    List<IdiomEntry> shown, {
    required bool wide,
  }) {
    if (shown.isEmpty) {
      return const Center(child: Text('No idioms match.'));
    }
    return ListView.builder(
      key: const ValueKey('idiom-list'),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: shown.length,
      itemBuilder: (context, index) {
        final idiom = shown[index];
        final meanings = _meanings(idiom);
        return ListTile(
          key: ValueKey('idiom-row-${idiom.id}'),
          dense: true,
          selected: wide && idiom.id == _selectedId,
          title: Text(idiom.expression),
          subtitle: Text(
            meanings.length > 3
                ? '${meanings.take(3).join('; ')}; …'
                : meanings.join('; '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Text('${idiom.occurrences.length}'),
          onTap: () => _choose(idiom),
        );
      },
    );
  }

  /// One idiom: its places, each with its meaning there and the verse in
  /// Hebrew and English with the idiom's words marked.
  Widget _detail(IdiomEntry idiom, {required bool showTitle}) {
    final theme = Theme.of(context);
    final hebrewStyle = TextStyle(
      fontFamily: 'Cardo',
      fontFamilyFallback: const ['Noto Serif Hebrew'],
      fontSize: 20,
      color: theme.colorScheme.onSurface,
    );
    final muted = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ListView(
      key: ValueKey('idiom-detail-${idiom.id}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (showTitle)
          Text(idiom.expression, style: theme.textTheme.headlineSmall),
        ElementActions(
          element: idiomElement(idiom),
          compact: true,
          padding: const EdgeInsets.only(top: 4),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(
            '${_places(idiom.occurrences.length)}'
            '${_book == 0 ? '' : ' in ${_bookName(_book)}'}',
            style: muted,
          ),
        ),
        for (final (i, o) in idiom.occurrences.indexed) ...[
          if (i > 0) const Divider(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  o.meaning,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                o.hebrew,
                style: hebrewStyle,
                textDirection: TextDirection.rtl,
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final englishOnly in [false, true])
            OccurrenceVerseRow(
              key: ValueKey(
                'idiom-verse-${o.book}-${o.chapter}-${o.verse}-'
                '${o.positions.join('.')}-$englishOnly',
              ),
              cache: _verseTexts,
              displayRef: _ref(o),
              bookIndex: o.book - 1,
              chapter: o.chapter,
              verse: o.verse,
              highlightWords: const [],
              positions: o.positions,
              englishOnly: englishOnly,
              useEnglishBookNames: widget.useEnglishBookNames,
              onTap: _open(o),
            ),
        ],
      ],
    );
  }
}

/// [idiom] as an element, to bookmark, comment on, link and share: known by
/// its expression, its meanings as its detail.
ElementRef idiomElement(IdiomEntry idiom) {
  final meanings = [
    ...{for (final o in idiom.occurrences) o.meaning},
  ];
  return ElementRef.idiom(
    expression: idiom.expression,
    detail: meanings.length > 3
        ? '${meanings.take(3).join('; ')}; …'
        : meanings.join('; '),
  );
}

/// The idioms of one verse, from the reader's mark: each expression with what
/// it means there and its Hebrew. Choosing one opens the idioms page on it,
/// with every place it is used.
Future<void> showVerseIdioms(
  BuildContext context, {
  required String title,
  required List<VerseIdiomEntry> idioms,
  bool useEnglishBookNames = false,
  void Function(int bookIndex, int chapter, int verse)? onNavigateToPassage,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (sheetContext) {
    final theme = Theme.of(sheetContext);
    return SafeArea(
      child: ListView(
        key: const ValueKey('verse-idioms-sheet'),
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              idioms.length == 1 ? 'Idiom in $title' : 'Idioms in $title',
              style: theme.textTheme.titleMedium,
            ),
          ),
          for (final idiom in idioms)
            ListTile(
              key: ValueKey('verse-idiom-${idiom.idiomId}'),
              title: Text(idiom.expression),
              subtitle: Text(idiom.meaning),
              trailing: Text(
                idiom.hebrew,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Cardo',
                  fontFamilyFallback: const ['Noto Serif Hebrew'],
                  fontSize: 18,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                IdiomsPage.open(
                  context,
                  useEnglishBookNames: useEnglishBookNames,
                  onNavigateToPassage: onNavigateToPassage,
                  initialElementId: ElementRef.idiom(
                    expression: idiom.expression,
                  ).id,
                );
              },
            ),
        ],
      ),
    );
  },
);
