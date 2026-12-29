import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rinf/rinf.dart';

import '../bindings/bindings.dart';

/// How [ChapterWordsSheet] shows its words, kept by whoever opens it so that
/// the next chapter's are shown alike.
@immutable
class ChapterWordsView {
  const ChapterWordsView({
    this.list = false,
    this.names = true,
    this.small = false,
    this.english = false,
  });

  /// A list rather than a cloud.
  final bool list;

  /// Whether names, and small words (prepositions, pronouns and the like),
  /// are shown among the roots.
  final bool names;
  final bool small;

  /// Whether the cloud is of the words' English rather than their letters.
  final bool english;

  ChapterWordsView copyWith({
    bool? list,
    bool? names,
    bool? small,
    bool? english,
  }) => ChapterWordsView(
    list: list ?? this.list,
    names: names ?? this.names,
    small: small ?? this.small,
    english: english ?? this.english,
  );

  bool shows(ChapterWordEntry word) => switch (word.kind) {
    'name' => names,
    'small' => small,
    _ => true,
  };
}

/// The commonest roots of a chapter, or a run of them, as a word cloud or a
/// list.
class ChapterWordsSheet extends StatefulWidget {
  const ChapterWordsSheet({
    super.key,
    required this.bookIndex,
    required this.chapter,
    this.lastChapter,
    this.ntGreek = false,
    this.view = const ChapterWordsView(),
    this.onViewChanged,
    this.onOpenWord,
    this.sendRequest,
  });

  /// Zero-based, as the reader counts books.
  final int bookIndex;
  final int chapter;

  /// The last of a run of chapters from [chapter], or none for [chapter]
  /// alone.
  final int? lastChapter;

  /// Whether the New Testament is counted in the Greek, not the Peshitta.
  final bool ntGreek;

  final ChapterWordsView view;
  final ValueChanged<ChapterWordsView>? onViewChanged;

  /// Opens a word, at the first place the chapters use it.
  final ValueChanged<ChapterWordEntry>? onOpenWord;

  /// Where the request goes, in place of Rust, for tests.
  final void Function(GetChapterWords)? sendRequest;

  @override
  State<ChapterWordsSheet> createState() => _ChapterWordsSheetState();
}

class _ChapterWordsSheetState extends State<ChapterWordsSheet> {
  static int _nextRequestId = 1;
  StreamSubscription<RustSignalPack<ChapterWords>>? _sub;
  int? _requestId;
  List<ChapterWordEntry>? _words;

  @override
  void initState() {
    super.initState();
    _sub = ChapterWords.rustSignalStream.listen((pack) {
      final reply = pack.message;
      if (!mounted || reply.requestId != _requestId) return;
      setState(() => _words = reply.words);
    });
    final request = GetChapterWords(
      requestId: _requestId = _nextRequestId++,
      book: widget.bookIndex + 1,
      chapter: widget.chapter,
      lastChapter: widget.lastChapter ?? widget.chapter,
      greek: widget.ntGreek,
    );
    final send = widget.sendRequest;
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _set(ChapterWordsView view) => widget.onViewChanged?.call(view);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    // A side panel opening passes through widths too narrow for anything.
    builder: (context, constraints) =>
        constraints.maxWidth < 120 ? const SizedBox() : _contents(context),
  );

  Widget _contents(BuildContext context) {
    final view = widget.view;
    final all = _words;
    final shown = [...?all?.where(view.shows)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<bool>(
                key: const ValueKey('chapter-words-view'),
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                segments: const [
                  ButtonSegment(value: false, label: Text('Cloud')),
                  ButtonSegment(value: true, label: Text('List')),
                ],
                selected: {view.list},
                onSelectionChanged: (picked) =>
                    _set(view.copyWith(list: picked.single)),
              ),
              FilterChip(
                visualDensity: VisualDensity.compact,
                label: const Text('Names'),
                selected: view.names,
                onSelected: (on) => _set(view.copyWith(names: on)),
              ),
              FilterChip(
                visualDensity: VisualDensity.compact,
                label: const Text('Small words'),
                tooltip: 'Prepositions, pronouns, particles and adverbs',
                selected: view.small,
                onSelected: (on) => _set(view.copyWith(small: on)),
              ),
              // The list gives the English beside each word anyway.
              if (!view.list)
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('English'),
                  selected: view.english,
                  onSelected: (on) => _set(view.copyWith(english: on)),
                ),
            ],
          ),
        ),
        Expanded(
          child: all == null
              ? const Center(child: CircularProgressIndicator())
              : shown.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No words to show here.'),
                  ),
                )
              : view.list
              ? ListView.builder(
                  key: const ValueKey('chapter-words-list'),
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: shown.length,
                  itemBuilder: (context, i) => _WordTile(
                    word: shown[i],
                    most: shown.first.count,
                    onOpen: widget.onOpenWord,
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: _WordCloud(
                    words: shown,
                    english: view.english,
                    onOpen: widget.onOpenWord,
                  ),
                ),
        ),
      ],
    );
  }
}

String _times(int count) => count == 1 ? 'once' : '$count times';

/// [text] kept from reordering what stands beside it: Hebrew among English.
String _isolate(String text) => '\u2068$text\u2069';

/// The first meaning of a dictionary gloss, for where there is room for no
/// more: "son; child, descendant" is "son", "to come/go" "to come".
String shortGloss(String gloss) => gloss
    .replaceAll(RegExp(r'\([^)]*\)'), '')
    .split(RegExp(r'[;,:/]'))
    .map((part) => part.trim())
    .firstWhere((part) => part.isNotEmpty, orElse: () => '');

Color _wordColor(ColorScheme scheme, ChapterWordEntry word) =>
    switch (word.kind) {
      'name' => scheme.tertiary,
      'small' => scheme.onSurfaceVariant,
      _ => scheme.primary,
    };

const _wordFace = TextStyle(
  fontFamily: 'Noto Serif Hebrew',
  fontFamilyFallback: ['Cardo'],
);

class _WordTile extends StatelessWidget {
  const _WordTile({required this.word, required this.most, this.onOpen});

  final ChapterWordEntry word;

  /// The commonest word's count, whose bar is full.
  final int most;
  final ValueChanged<ChapterWordEntry>? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _wordColor(theme.colorScheme, word);
    final lemmas = word.lemmas;
    // A root's words here, each with its share of the count.
    final breakdown = word.kind == 'root' && lemmas.length > 1
        ? [
            for (final l in lemmas)
              '${_isolate(l.lemma)} ${shortGloss(l.gloss)} ${l.count}',
          ].join(' · ')
        : null;
    return ListTile(
      visualDensity: VisualDensity.compact,
      onTap: onOpen == null ? null : () => onOpen!(word),
      title: Row(
        children: [
          Text(
            word.label,
            style: _wordFace.copyWith(fontSize: 22, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              breakdown == null
                  ? lemmas.firstOrNull?.gloss ?? ''
                  : shortGloss(lemmas.first.gloss),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (breakdown != null)
            Text(
              breakdown,
              textDirection: TextDirection.ltr,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 4),
          FractionallySizedBox(
            widthFactor: word.count / most,
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
      trailing: Text('${word.count}×', style: theme.textTheme.labelLarge),
    );
  }
}

/// Places boxes of [sizes] so that none overlaps another, the first at the
/// middle and each after it as near the middle as it fits, going round in a
/// spiral [aspect] times as wide as it is high. Gives each one's rectangle,
/// about a middle of zero.
List<Rect> layoutWordCloud(List<Size> sizes, {double aspect = 1}) {
  final placed = <Rect>[];
  final stretch = math.sqrt(aspect.clamp(0.25, 4.0));
  for (final (i, size) in sizes.indexed) {
    // Each sets off in another direction, so that the cloud grows evenly.
    final start = i * 2.4;
    for (var t = 0.0; ; t += 0.15) {
      // About three units further out each turn.
      final r = 0.5 * t;
      final rect = Rect.fromCenter(
        center: Offset(
          r * math.cos(start + t) * stretch,
          r * math.sin(start + t) / stretch,
        ),
        width: size.width,
        height: size.height,
      );
      if (!placed.any(rect.overlaps)) {
        placed.add(rect);
        break;
      }
    }
  }
  return placed;
}

class _CloudWord {
  const _CloudWord(this.word, this.label, this.fontSize, this.rect);

  final ChapterWordEntry word;
  final String label;
  final double fontSize;
  final Rect rect;
}

/// The words set larger the oftener they come, the commonest in the middle.
class _WordCloud extends StatefulWidget {
  const _WordCloud({required this.words, required this.english, this.onOpen});

  final List<ChapterWordEntry> words;
  final bool english;
  final ValueChanged<ChapterWordEntry>? onOpen;

  @override
  State<_WordCloud> createState() => _WordCloudState();
}

class _WordCloudState extends State<_WordCloud> {
  /// The cloud last laid out, and what it was laid out for.
  List<_CloudWord> _cloud = const [];
  Object? _laidFor;

  static const _smallest = 14.0;
  static const _largest = 60.0;

  static TextStyle _style(double size) =>
      _wordFace.copyWith(fontSize: size, height: 1.2);

  List<_CloudWord> _layOut(Size area, TextScaler scaler) {
    // As many as there is room for at a size to be read.
    final room = (area.width * area.height / 3000).floor().clamp(12, 80);
    final words = widget.words.take(room).toList();
    final most = math.sqrt(words.first.count);
    final least = math.sqrt(words.last.count);
    final labels = <String>[];
    final fonts = <double>[];
    final sizes = <Size>[];
    for (final word in words) {
      final gloss = widget.english
          ? shortGloss(word.lemmas.firstOrNull?.gloss ?? '')
          : '';
      final label = gloss.isEmpty ? word.label : gloss;
      // By the square root, so that a word's area goes by its count.
      final share = most == least
          ? 0.4
          : (math.sqrt(word.count) - least) / (most - least);
      final font = _smallest + share * (_largest - _smallest);
      final painter = TextPainter(
        text: TextSpan(text: label, style: _style(font)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      labels.add(label);
      fonts.add(font);
      sizes.add(Size(painter.width + 8, painter.height));
      painter.dispose();
    }
    final rects = layoutWordCloud(sizes, aspect: area.width / area.height);
    return [
      for (final (i, word) in words.indexed)
        _CloudWord(word, labels[i], fonts[i], rects[i]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        // A panel opening has no width at first.
        if (area.width < 40 || area.height < 40) return const SizedBox();
        final key = (
          area,
          scaler,
          widget.english,
          Object.hashAll(widget.words.map(identityHashCode)),
        );
        if (key != _laidFor) {
          _laidFor = key;
          _cloud = _layOut(area, scaler);
        }
        final bounds = _cloud
            .map((w) => w.rect)
            .reduce((a, b) => a.expandToInclude(b));
        return Center(
          // To fill the panel, but not a few words to an absurd size.
          child: SizedBox(
            width: math.min(area.width, bounds.width * 1.6),
            height: math.min(area.height, bounds.height * 1.6),
            child: FittedBox(
              child: SizedBox(
                key: const ValueKey('chapter-words-cloud'),
                width: bounds.width,
                height: bounds.height,
                child: Stack(
                  children: [
                    for (final w in _cloud)
                      Positioned.fromRect(
                        rect: w.rect.shift(-bounds.topLeft),
                        child: _cloudWord(w, scheme),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _cloudWord(_CloudWord w, ColorScheme scheme) {
    final gloss = w.word.lemmas.firstOrNull?.gloss ?? '';
    return Tooltip(
      message: [
        _isolate(w.word.label),
        if (gloss.isNotEmpty) shortGloss(gloss),
        _times(w.word.count),
      ].join(' · '),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: widget.onOpen == null ? null : () => widget.onOpen!(w.word),
        child: Center(
          child: Text(
            w.label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: _style(
              w.fontSize,
            ).copyWith(color: _wordColor(scheme, w.word)),
          ),
        ),
      ),
    );
  }
}
