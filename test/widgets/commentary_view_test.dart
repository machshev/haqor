import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/commentary.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/widgets/commentary_view.dart';

CommentaryNote _note(String text) => CommentaryNote(
  id: 'n',
  anchors: const [StudyPassage(bookIndex: 0, chapter: 1, verse: 1)],
  text: text,
  created: DateTime.fromMillisecondsSinceEpoch(1),
  updated: DateTime.fromMillisecondsSinceEpoch(1),
);

void main() {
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
