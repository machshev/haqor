import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/commentary_links.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/widgets/element_preview.dart';
import 'package:haqor/src/widgets/element_summary.dart';
import 'package:haqor/src/widgets/markdown_note.dart';

void main() {
  // No core to ask in a test: a summary not given is not known.
  setUp(() => defaultElementSummaryFetch = (_) async => null);

  testWidgets('a link in a note previews its element, and opens it on asking', (
    tester,
  ) async {
    final opened = <ElementRef>[];
    final adam = ElementRef.name(
      record: 'k77@Gen.1.1',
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
    final adam = ElementRef.name(record: 'k77@Gen.1.1', name: 'Adam');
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

  testWidgets('a person previews what is known of them', (tester) async {
    final asked = <ElementRef>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElementPreviewDialog(
            element: ElementRef.name(record: 'k77@Gen.1.1', name: 'Adam'),
            fetchSummary: (element) async {
              asked.add(element);
              return const ElementSummary(
                kind: 'Person · Hebrew',
                lead: 'the first man',
                body: 'Formed from the ground.',
                facts: [('Children', 'Cain, Abel, Seth')],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(asked.single.key, 'name:k77@Gen.1.1');
    expect(find.byKey(const ValueKey('element-summary')), findsOneWidget);
    expect(find.text('Person · Hebrew'), findsOneWidget);
    expect(find.text('the first man'), findsOneWidget);
    expect(find.text('Formed from the ground.'), findsOneWidget);
    expect(
      find.textContaining('Cain, Abel, Seth', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('with nothing more known, a preview shows the detail', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElementPreviewDialog(
            element: ElementRef.find(
              findKey: 'kurkh-monolith',
              name: 'Kurkh Monolith',
              detail: 'Shalmaneser III',
            ),
            fetchSummary: (_) async => throw StateError('no core'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Shalmaneser III'), findsOneWidget);
    expect(find.byKey(const ValueKey('element-summary')), findsNothing);
  });

  testWidgets('a link previews both its verses', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElementPreviewDialog(
            element: ElementRef.link(
              const (bookIndex: 26, chapter: 110, verse: 1),
              const (bookIndex: 39, chapter: 22, verse: 44),
            ),
            fetchVerses: (book, verses) async => [
              for (final (c, v) in verses)
                (chapter: c, verse: v, source: '', english: 'text $book'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Psalms 110:1'), findsOneWidget);
    expect(find.text('Matthew 22:44'), findsOneWidget);
    expect(find.text('1 text 26'), findsOneWidget);
    expect(find.text('44 text 39'), findsOneWidget);
  });

  testWidgets('a name from a link takes its icon from its record', (
    tester,
  ) async {
    final eden = ElementRef.fromKey('name', '11030', label: 'Garden of Eden')!;
    // The link does not say: neither person nor place until the record says.
    expect(eden.data['nameKind'], '');
    final summary = Completer<ElementSummary?>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElementPreviewDialog(
            element: eden,
            fetchSummary: (_) => summary.future,
          ),
        ),
      ),
    );
    IconData icon() => tester
        .widget<Icon>(find.byKey(const ValueKey('element-preview-icon')))
        .icon!;
    expect(icon(), isNot(Icons.person_outline));
    summary.complete(
      const ElementSummary(kind: 'Place', icon: Icons.place_outlined),
    );
    await tester.pumpAndSettle();
    expect(icon(), Icons.place_outlined);
  });
}
