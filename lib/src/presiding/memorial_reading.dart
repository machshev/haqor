import 'package:flutter/material.dart';

import '../bindings/bindings.dart' show GetVerseTexts;
import '../widgets/verse_text_cache.dart';
import 'service.dart';

class MemorialReading extends StatefulWidget {
  const MemorialReading({super.key, required this.passage, this.send});

  final MemorialPassage passage;
  final ValueChanged<GetVerseTexts>? send;

  @override
  State<MemorialReading> createState() => _MemorialReadingState();
}

class _MemorialReadingState extends State<MemorialReading> {
  late final cache = VerseTextCache(send: widget.send);
  late final verses = [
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

  @override
  void dispose() {
    cache.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      title: Text(widget.passage.reference),
      content: SizedBox(
        width: 520,
        child: ListenableBuilder(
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
            if (lines.any((text) => text.isEmpty)) {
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
                        style: theme.textTheme.titleLarge?.copyWith(
                          height: 1.45,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
