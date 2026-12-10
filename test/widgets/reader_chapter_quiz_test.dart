import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/games/games_page.dart';
import 'package:haqor/src/games/games_store.dart';
import 'package:haqor/src/reader_page.dart';

Games _games() => Games(
  requestId: 0,
  grades: [GameGradeEntry(key: 'adult', title: 'Adults', ages: '16+')],
  categories: const [],
  quiz: const [],
  chapterQuiz: [
    QuizQuestionEntry(
      key: 'rom1',
      grade: 'adult',
      category: '',
      question: 'Q?',
      answer: 'A',
      wrong: const ['B', 'C', 'D'],
      refs: const [],
      note: '',
      book: 45,
      chapter: 1,
      signedOff: true,
    ),
  ],
  riddles: const [],
  verses: const [],
  events: const [],
  places: const [],
  family: const [],
  sayings: const [],
  promises: const [],
);

void main() {
  testWidgets('the reader bar offers the quiz of a chapter that has one, '
      'once the games are in', (tester) async {
    tester.view.physicalSize = const Size(1251, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'book': 44, 'chapter': 1});
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: (_) {},
          sendStudyStateRequest: (_) {},
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: (_) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final button = find.byKey(const ValueKey('reader-chapter-quiz'));
    expect(button, findsNothing);
    GamesStore.instance.set(_games());
    await tester.pump(const Duration(milliseconds: 300));
    expect(button, findsOneWidget);
    await tester.tap(button);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(GamesPage), findsOneWidget);
    expect(find.byKey(const Key('quiz-chapter')), findsOneWidget);
  });
}
