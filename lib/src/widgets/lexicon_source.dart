import 'package:flutter/material.dart';

/// The Hebrew and Aramaic keys identify the morphology index behind a
/// Haqor gloss. Greek keys identify the dictionaries. The hub sends
/// them in `BdbSummary.source`.
enum LexiconSource {
  bdb('H', 'Haqor lexicon · Hebrew and Biblical Aramaic'),
  sedra('H', 'Haqor lexicon · Peshitta'),
  abbottSmith('A', "Abbott-Smith's Manual Greek Lexicon of the New Testament"),
  thayer('T', "Thayer's Greek-English Lexicon of the New Testament");

  const LexiconSource(this.letter, this.title);

  /// The badge's monogram.
  final String letter;

  /// The full name, for the badge's tooltip and screen readers.
  final String title;

  /// The source named by [key], BDB when the key is empty or unknown.
  static LexiconSource of(String key) => switch (key) {
    'sedra' => LexiconSource.sedra,
    'abbott-smith' => LexiconSource.abbottSmith,
    'thayer' => LexiconSource.thayer,
    _ => LexiconSource.bdb,
  };
}

/// A small monogram naming which lexicon an entry comes from, so entries of
/// one lexeme from different texts or Greek dictionaries
/// can be told apart at a glance.
class LexiconSourceBadge extends StatelessWidget {
  const LexiconSourceBadge({super.key, required this.source});

  /// The hub's source key: `bdb`, `sedra`, `abbott-smith` or `thayer`.
  final String source;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lexicon = LexiconSource.of(source);
    final (background, foreground) = switch (lexicon) {
      LexiconSource.bdb => (scheme.primaryContainer, scheme.onPrimaryContainer),
      LexiconSource.sedra => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      LexiconSource.abbottSmith => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      LexiconSource.thayer => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
    };
    return Tooltip(
      message: lexicon.title,
      child: Semantics(
        label: lexicon.title,
        excludeSemantics: true,
        child: Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: background, shape: BoxShape.circle),
          child: Text(
            lexicon.letter,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
