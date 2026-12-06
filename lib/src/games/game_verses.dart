import 'package:flutter/material.dart';

import '../bindings/bindings.dart';
import '../verse_counts.dart';
import '../widgets/apologetics_page.dart' show apologeticPassageLabel;
import '../widgets/verse_text_cache.dart';

/// The most verses of one passage shown; a longer passage ends in "…".
const _maxVerses = 6;

/// The verses behind an answer, each passage named and its English shown, so
/// that every answer is read from the text.
class GameVerses extends StatelessWidget {
  const GameVerses({
    super.key,
    required this.passages,
    required this.cache,
    this.useEnglishBookNames = true,
  });

  final List<PassageSpan> passages;
  final VerseTextCache cache;
  final bool useEnglishBookNames;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final p in passages)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  apologeticPassageLabel(p, useEnglish: useEnglishBookNames),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                PassageText(passage: p, cache: cache),
              ],
            ),
          ),
      ],
    );
  }
}

/// The chapter and verse of each verse of [p], at most [_maxVerses].
List<(int, int)> passageVerseList(PassageSpan p) {
  final verses = <(int, int)>[];
  for (var c = p.chapter; c <= p.lastChapter; c++) {
    final first = c == p.chapter ? p.verse : 1;
    final last = c == p.lastChapter
        ? p.lastVerse
        : (verseCount(p.book - 1, c) ?? p.lastVerse);
    for (var v = first; v <= last; v++) {
      verses.add((c, v));
      if (verses.length > _maxVerses) return verses;
    }
  }
  return verses;
}

/// The English of [passage], its verses numbered when there are several, without
/// its reference.
class PassageText extends StatelessWidget {
  const PassageText({
    super.key,
    required this.passage,
    required this.cache,
    this.style,
  });

  final PassageSpan passage;
  final VerseTextCache cache;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final verses = passageVerseList(passage);
    final more = verses.length > _maxVerses;
    final shown = verses.take(_maxVerses).toList();
    final theme = Theme.of(context);
    final texts = [
      for (final (c, v) in shown)
        cache.textFor(
          book: passage.book,
          chapter: c,
          verse: v,
          englishOnly: true,
          // The New Testament's English is the Greek's.
          greek: passage.book >= 40,
        ),
    ];
    return ListenableBuilder(
      listenable: Listenable.merge(texts),
      builder: (context, _) => Text.rich(
        TextSpan(
          children: [
            for (final (i, (_, v)) in shown.indexed) ...[
              if (shown.length > 1)
                TextSpan(text: '$v ', style: theme.textTheme.labelSmall),
              TextSpan(text: '${verseEnglish(texts[i].value)} '),
            ],
            if (more) const TextSpan(text: '…'),
          ],
        ),
        style: style ?? theme.textTheme.bodyMedium,
      ),
    );
  }
}

/// The English of a verse to read aloud: without the translation's "(object)"
/// marks for the Hebrew's object marker.
String verseEnglish(VerseTextData? data) {
  if (data == null) return '…';
  final text = data.translation.isNotEmpty
      ? data.translation.map((s) => s.text).join()
      : data.text;
  return text.replaceAll(RegExp(r'\s*\(object\)'), '').trim();
}
