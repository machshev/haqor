import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/commentary.dart';
import 'package:haqor/src/commentary_links.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/widgets/commentary_view.dart';
import 'package:haqor/src/widgets/markdown_note.dart';

CommentaryNote _note(String text) => CommentaryNote(
  id: 'n',
  anchors: const [StudyPassage(bookIndex: 0, chapter: 1, verse: 1)],
  text: text,
  created: DateTime.fromMillisecondsSinceEpoch(1),
  updated: DateTime.fromMillisecondsSinceEpoch(1),
);

void main() {
  _inlineLinkTests();
  _panelTests();
  Future<int> linesIn(WidgetTester tester, double height) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 280,
              height: height,
              child: CommentaryNoteSummary(
                note: _note('**Long** note. ' * 80),
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    return tester.widget<Text>(find.byType(Text)).maxLines!;
  }

  testWidgets('a margin note shows as many lines as its verse is tall', (
    tester,
  ) async {
    final short = await linesIn(tester, 20);
    final tall = await linesIn(tester, 120);
    expect(short, 1);
    expect(tall, greaterThan(4));
    // Its text alone, without the markdown.
    expect(find.textContaining('**'), findsNothing);
  });

  testWidgets('tapping a margin note opens the whole of it', (tester) async {
    final note = _note('The whole note');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => CommentaryNoteSummary(
              note: note,
              onTap: () => showCommentaryNote(
                context,
                note: note,
                useEnglishBookNames: true,
                onAction: (_, _) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('commentary-n')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('commentary-popout-n')), findsOneWidget);
    expect(find.byType(CommentaryReferences), findsOneWidget);
  });
}

void _inlineLinkTests() {
  testWidgets('what the text links is left out of the line above', (
    tester,
  ) async {
    final opened = <ElementRef>[];
    final adam = ElementRef.name(record: 'k77@Gen.1.1', name: 'Adam');
    final noah = ElementRef.name(record: 'k2199@Gen.1.1', name: 'Noah');
    final note = CommentaryNote(
      id: 'n',
      anchors: const [
        StudyPassage(bookIndex: 0, chapter: 2, verse: 15),
        StudyPassage(bookIndex: 0, chapter: 3, verse: 23),
      ],
      refs: [adam, noah],
      text:
          '[Adam](${elementHref(adam)}) is sent out in '
          '[3:23](haqor:/Gen.3.23), and Noah is not linked.',
      created: DateTime.fromMillisecondsSinceEpoch(1),
      updated: DateTime.fromMillisecondsSinceEpoch(1),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CommentaryNoteCard(
            note: note,
            useEnglishBookNames: true,
            onAction: (_, _) {},
            onOpen: opened.add,
          ),
        ),
      ),
    );
    final heading = tester.widget<CommentaryReferences>(
      find.byType(CommentaryReferences),
    );
    // 2:15 and Noah, which the text does not link, stay; Adam and 3:23 are
    // linked in the text.
    expect(heading.elements.map((e) => e.label), ['Genesis 2:15', 'Noah']);

    // Linking all it is on leaves the line empty.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CommentaryNoteCard(
            note: note.copyWith(
              text:
                  '${note.text} [2:15](haqor:/Gen.2.15), '
                  '[Noah](${elementHref(noah)}).',
            ),
            useEnglishBookNames: true,
            onAction: (_, _) {},
            onOpen: opened.add,
          ),
        ),
      ),
    );
    expect(
      tester
          .widget<CommentaryReferences>(find.byType(CommentaryReferences))
          .elements,
      isEmpty,
    );

    final body = tester.widget<MarkdownNote>(find.byType(MarkdownNote));
    body.onOpenElement!(elementFromHref(elementHref(adam))!);
    expect(opened.single.key, adam.key);
  });

  testWidgets('the editor links the selection to a verse typed', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'See the river.');
    controller.selection = const TextSelection(baseOffset: 8, extentOffset: 13);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownNoteField(
            controller: controller,
            label: 'Commentary',
            linkTargets: const [],
            contextBook: 0,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Link to a verse or element'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('element-link-reference')),
      '2:10',
    );
    await tester.pump();
    expect(find.text('Genesis 2:10'), findsOneWidget);
    expect(find.text('Reads: river (2:10)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('element-link-confirm')));
    await tester.pumpAndSettle();
    expect(controller.text, 'See the river ([2:10](haqor:/Gen.2.10)).');
  });
}

void _panelTests() {
  testWidgets('the chapter panel groups notes by the verse they start at, '
      'stepping through several', (tester) async {
    CommentaryNote note(String id, int verse) => CommentaryNote(
      id: id,
      anchors: [StudyPassage(bookIndex: 0, chapter: 2, verse: verse)],
      text: 'Note $id',
      created: DateTime.fromMillisecondsSinceEpoch(1),
      updated: DateTime.fromMillisecondsSinceEpoch(1),
    );
    final store = CommentaryStore(sendRequest: (_) {})
      ..receive([
        for (final n in [
          note('a', 8),
          note('b', 8),
          note('c', 8),
          note('d', 15),
        ])
          CommentaryNoteEntry(id: n.id, noteJson: jsonEncode(n.toJson())),
      ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CommentaryPanel(
            store: store,
            bookIndex: 0,
            chapter: 2,
            useEnglishBookNames: true,
            onAdd: () {},
            onAction: (_, _) {},
            onOpen: (_) {},
            onBrowse: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verse 8 · 3 notes'), findsOneWidget);
    expect(find.text('Verse 15'), findsOneWidget);
    // One note of verse 8 at a time, whole.
    expect(find.text('Note a'), findsOneWidget);
    expect(find.text('Note b'), findsNothing);
    expect(find.text('Note d'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('commentary-verse-2:8-next')));
    await tester.pump();
    expect(find.text('Note a'), findsNothing);
    expect(find.text('Note b'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('commentary-verse-2:8-count')),
          )
          .data,
      '2/3',
    );
    // Verse 15's single note has no arrows.
    expect(
      find.byKey(const ValueKey('commentary-verse-2:15-next')),
      findsNothing,
    );
  });
}
