import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/games/games_page.dart';
import 'package:haqor/src/games/games_store.dart';
import 'package:haqor/src/reader_page.dart';

Games _games({bool quiz = true}) => Games(
  requestId: 0,
  grades: [GameGradeEntry(key: 'adult', title: 'Adults', ages: '16+')],
  categories: const [],
  quiz: const [],
  chapterQuiz: [
    if (quiz)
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

ChapterPlaceEntry _place(int id, String name, int chapter) => ChapterPlaceEntry(
  place: NameSummaryEntry(
    id: id,
    key: 'p$id@Rom.$chapter.1',
    name: name,
    kind: 'place',
    description: '',
    origin: '',
    occurrences: 1,
    newTestamentVerses: 0,
  ),
  location: PlaceLocationEntry(
    latitude: 31 + id / 10,
    longitude: 35,
    confidence: 800,
    kind: 'settlement',
    label: '',
    area: const [],
    line: const [],
    estimated: false,
  ),
  verses: [ChapterVerseEntry(chapter: chapter, verse: 1)],
);

ChapterPlaces _places(int chapter) => ChapterPlaces(
  requestId: 0,
  book: 45,
  chapter: chapter,
  lastChapter: chapter,
  places: [_place(1, 'Rome', chapter), _place(2, 'Jerusalem', chapter)],
);

/// The reader on Romans [chapter], asking the store for nothing of Rust.
Future<void> _pumpReader(WidgetTester tester, int chapter) async {
  tester.view.physicalSize = const Size(1251, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'book': 44, 'chapter': chapter});
  GamesStore.instance.sendPlacesRequest = (_) {};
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
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final button = find.byKey(const ValueKey('reader-chapter-games'));

  testWidgets('the reader bar offers the quiz of a chapter that has one, '
      'once the games are in', (tester) async {
    await _pumpReader(tester, 1);
    expect(button, findsNothing);
    GamesStore.instance.set(_games());
    await tester.pump(const Duration(milliseconds: 300));
    expect(button, findsOneWidget);
    await tester.tap(button);
    await _settle(tester);
    expect(find.byType(GamesPage), findsOneWidget);
    expect(find.byKey(const Key('quiz-chapter')), findsOneWidget);
  });

  testWidgets('a chapter with places and no quiz opens on finding them', (
    tester,
  ) async {
    GamesStore.instance.set(_games(quiz: false));
    await _pumpReader(tester, 2);
    expect(button, findsNothing);
    GamesStore.instance.setChapterPlaces(_places(2));
    await tester.pump(const Duration(milliseconds: 300));
    expect(button, findsOneWidget);
    await tester.tap(button);
    await _settle(tester);
    expect(find.byType(GamesPage), findsOneWidget);
    expect(find.byKey(const Key('place-source')), findsOneWidget);
    expect(find.text('2 places this chapter names, for every age.'), findsOne);
  });

  testWidgets('a chapter with a quiz and places gives the choice', (
    tester,
  ) async {
    GamesStore.instance.set(_games());
    GamesStore.instance.setChapterPlaces(_places(1));
    await _pumpReader(tester, 1);
    await tester.tap(button);
    await _settle(tester);
    expect(find.byType(GamesPage), findsNothing);
    expect(find.text('One question on the chapter'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chapter-game-places')));
    await _settle(tester);
    expect(find.byType(GamesPage), findsOneWidget);
    expect(find.byKey(const Key('place-source')), findsOneWidget);
  });
}
