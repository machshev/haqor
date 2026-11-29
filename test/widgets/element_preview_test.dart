import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/commentary_links.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/widgets/element_preview.dart';
import 'package:haqor/src/widgets/markdown_note.dart';

void main() {
  testWidgets('a link in a note previews its element, and opens it on asking', (
    tester,
  ) async {
    final opened = <ElementRef>[];
    final adam = ElementRef.name(
      id: 77,
      name: 'Adam',
      description: 'the first man',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownNote(
            '[Adam](${elementHref(adam)}) is set down.',
            onOpenElement: opened.add,
          ),
        ),
      ),
    );
    tester.widget<MarkdownBody>(find.byType(MarkdownBody)).onTapLink!(
      'Adam',
      elementHref(adam),
      '',
    );
    await tester.pumpAndSettle();
    // Not left yet: a preview over the note.
    expect(opened, isEmpty);
    expect(find.byKey(const ValueKey('element-preview')), findsOneWidget);
    expect(find.text('the first man'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('element-preview-open')));
    await tester.pumpAndSettle();
    expect(opened.single.key, adam.key);
    expect(find.byKey(const ValueKey('element-preview')), findsNothing);
  });

  testWidgets('while writing, a preview does not offer to open', (
    tester,
  ) async {
    final adam = ElementRef.name(id: 77, name: 'Adam');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownNote(
            '[Adam](${elementHref(adam)})',
            openElements: false,
            onOpenElement: (_) => fail('opened while writing'),
          ),
        ),
      ),
    );
    tester.widget<MarkdownBody>(find.byType(MarkdownBody)).onTapLink!(
      'Adam',
      elementHref(adam),
      '',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('element-preview')), findsOneWidget);
    expect(find.byKey(const ValueKey('element-preview-open')), findsNothing);
  });

  testWidgets('a passage previews its verses', (tester) async {
    final asked = <List<(int, int)>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElementPreviewDialog(
            element: ElementRef.passage(
              const StudyPassage(
                bookIndex: 0,
                chapter: 2,
                verse: 10,
                endVerse: 11,
              ),
            ),
            onOpen: (_) {},
            fetchVerses: (book, verses) async {
              asked.add(verses);
              return [
                for (final (c, v) in verses)
                  (
                    chapter: c,
                    verse: v,
                    source: 'נָהָר $v',
                    english: 'river $v',
                  ),
              ];
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(asked.single, [(2, 10), (2, 11)]);
    expect(find.text('river 10'), findsOneWidget);
    expect(find.text('river 11'), findsOneWidget);
    expect(find.text('Go to passage'), findsOneWidget);
  });
}
