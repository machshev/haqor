import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../bindings/bindings.dart' show GetVerseTexts;
import '../widgets/verse_text_cache.dart';
import 'memorial_kjv.dart';
import 'service.dart';

// Each curated short range starts with the verse introducing the quotation.
// Luke 22:20 continues beyond the reading, so its closing mark is absent.
String spokenWords(List<String> verses) {
  final opening = verses.first.indexOf(RegExp('[“"]'));
  if (opening < 0) return '';
  final speech = [
    verses.first.substring(opening + 1),
    ...verses.skip(1),
  ].join(' ');
  final closing = speech.indexOf(RegExp('[”"]'));
  return (closing < 0 ? speech : speech.substring(0, closing)).trim();
}

class MemorialReading extends StatefulWidget {
  const MemorialReading({
    super.key,
    required this.passage,
    required this.prefs,
    this.send,
  });

  final SharedPreferences prefs;
  final MemorialRange passage;
  final ValueChanged<GetVerseTexts>? send;

  @override
  State<MemorialReading> createState() => _MemorialReadingState();
}

class _MemorialReadingState extends State<MemorialReading> {
  static const _kjvKey = 'presiding.memorial.kjv';
  late bool kjv = widget.prefs.getBool(_kjvKey) ?? false;
  late final cache = VerseTextCache(send: widget.send);

  @override
  void dispose() {
    cache.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      title: Text(widget.passage.reference),
      content: SizedBox(
        width: 520,
        child: kjv ? _kjvReading() : _haqorReading(),
      ),
      actions: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Haqor')),
            ButtonSegment(value: true, label: Text('KJV')),
          ],
          selected: {kjv},
          onSelectionChanged: (choice) {
            setState(() => kjv = choice.single);
            widget.prefs.setBool(_kjvKey, kjv);
          },
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _haqorReading() {
    final verses = [
      for (
        var verse = widget.passage.first;
        verse <= widget.passage.last;
        verse++
      )
        cache.textFor(
          book: widget.passage.book,
          chapter: widget.passage.chapter,
          verse: verse,
          englishOnly: true,
          greek: true,
        ),
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(verses),
      builder: (context, _) {
        if (verses.any((v) => v.value == null)) {
          return const Center(
            heightFactor: 2,
            child: CircularProgressIndicator(),
          );
        }
        // Never present glosses or a partial passage as the reading.
        final lines = [
          for (final verse in verses)
            verse.value!.translation.map((span) => span.text).join().trim(),
        ];
        final speech = widget.passage.wordsOnly ? spokenWords(lines) : null;
        if (lines.any((text) => text.isEmpty) || speech == '') {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('The full passage could not be loaded.'),
              TextButton(
                onPressed: cache.invalidate,
                child: const Text('Retry'),
              ),
            ],
          );
        }
        return _reading(lines, speech);
      },
    );
  }

  Widget _kjvReading() {
    final lines = kjvLines(widget.passage);
    return _reading(lines, widget.passage.wordsOnly ? lines.join(' ') : null);
  }

  Widget _reading(List<String> lines, String? speech) {
    final theme = Theme.of(context);
    if (speech != null) {
      return SingleChildScrollView(
        child: Text(
          speech,
          style: theme.textTheme.headlineSmall?.copyWith(height: 1.45),
        ),
      );
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, line) in lines.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${widget.passage.first + index}  ',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    TextSpan(text: line),
                  ],
                ),
                style: theme.textTheme.titleLarge?.copyWith(height: 1.45),
              ),
            ),
        ],
      ),
    );
  }
}
