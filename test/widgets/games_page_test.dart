import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/games/games_page.dart';
import 'package:haqor/src/games/games_store.dart';
import 'package:haqor/src/widgets/verse_text_cache.dart';

/// A cache that never reaches the core.
VerseTextCache _texts() => VerseTextCache(send: (_) {});

/// A tall phone, so a whole question and its answer are on screen.
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

PassageSpan _span(int book, int chapter, int verse) => PassageSpan(
  book: book,
  chapter: chapter,
  verse: verse,
  lastChapter: chapter,
  lastVerse: verse,
);

QuizQuestionEntry _quiz(String key, String grade, {String category = 'a'}) =>
    QuizQuestionEntry(
      key: key,
      grade: grade,
      category: category,
      question: 'Question $key?',
      answer: 'Answer $key',
      wrong: ['Wrong $key 1', 'Wrong $key 2', 'Wrong $key 3'],
      refs: [_span(1, 1, 1)],
      note: '',
    );

RiddleEntry _riddle(
  String key,
  String grade, {
  List<String> wrong = const [],
}) => RiddleEntry(
  key: key,
  grade: grade,
  category: 'a',
  kind: 'person',
  answer: 'Person $key',
  wrong: wrong,
  clues: [
    for (var i = 1; i <= 3; i++)
      RiddleClueEntry(text: 'Clue $i of $key.', refs: [_span(1, 6, i)]),
  ],
  note: '',
);

GamesStore _store() => GamesStore()
  ..set(
    Games(
      requestId: 0,
      grades: [
        GameGradeEntry(key: 'little', title: 'Little ones', ages: '4–7'),
        GameGradeEntry(key: 'adult', title: 'Adults', ages: '16+'),
      ],
      categories: [
        GameCategoryEntry(key: 'a', title: 'In the beginning'),
        GameCategoryEntry(key: 'b', title: 'The hope'),
      ],
      quiz: [
        for (var i = 0; i < 4; i++) _quiz('l$i', 'little'),
        _quiz('lb', 'little', category: 'b'),
        for (var i = 0; i < 4; i++) _quiz('a$i', 'adult'),
      ],
      riddles: [
        for (var i = 0; i < 4; i++) _riddle('l$i', 'little'),
        _riddle('a0', 'adult', wrong: ['X', 'Y', 'Z']),
      ],
    ),
  );

void main() {
  group('GameDeck', () {
    test('draws each item of a grade once before repeating', () {
      final deck = GameDeck(
        [for (var i = 0; i < 5; i++) i],
        (i) => i.isEven ? 'even' : 'odd',
        math.Random(1),
      );
      final drawn = [for (var i = 0; i < 3; i++) deck.draw('even')];
      expect(drawn.toSet(), {0, 2, 4});
      expect(deck.draw('even'), isNotNull);
      expect(deck.draw('none'), isNull);
    });
  });

  group('choices', () {
    test('a quiz offers the answer and three wrong ones', () {
      final choices = quizChoices(_quiz('q', 'little'), math.Random(2));
      expect(choices, hasLength(4));
      expect(choices, contains('Answer q'));
    });

    test('a riddle without wrong answers borrows its kind and grade\'s', () {
      final store = _store();
      final r = store.riddles.first;
      final choices = riddleChoices(r, store.riddles, math.Random(3));
      expect(choices, hasLength(4));
      expect(choices, contains(r.answer));
      expect(choices.where((c) => c.startsWith('Person l')), hasLength(4));
    });
  });

  group('GameSession', () {
    test('teams take turns, each at its own grade', () {
      final setup = GameSetup(
        kind: GameKind.quiz,
        teams: [
          GameTeam(name: 'Reds', grade: 'little'),
          GameTeam(name: 'Blues', grade: 'adult'),
        ],
        rounds: 2,
      );
      final s = GameSession(setup, _store(), random: math.Random(4));
      expect(s.total, 4);
      expect(s.question!.grade, 'little');
      s.choose(s.question!.answer);
      expect(setup.teams[0].score, 1);
      s.advance();
      expect(s.turn, 1);
      expect(s.question!.grade, 'adult');
      s.choose(s.question!.wrong.first);
      expect(setup.teams[1].score, 0);
      s.advance();
      s.advance();
      s.advance();
      expect(s.finished, isTrue);
    });

    test('a riddle is worth a point less for each clue shown', () {
      final setup = GameSetup(
        kind: GameKind.riddle,
        teams: [GameTeam(name: 'You', grade: 'little')],
        rounds: 1,
      );
      final s = GameSession(setup, _store(), random: math.Random(5));
      expect(s.worth, 3);
      final wrong = s.choices.firstWhere((c) => c != s.riddle!.answer);
      s.tryAnswer(wrong);
      expect(s.revealed, 2);
      expect(s.worth, 2);
      expect(s.done, isFalse);
      s.tryAnswer(s.riddle!.answer);
      expect(s.done, isTrue);
      expect(setup.teams.first.score, 2);
    });

    test('an open riddle awards every team that had it', () {
      final setup = GameSetup(
        kind: GameKind.riddle,
        teams: [
          GameTeam(name: 'Reds', grade: 'little'),
          GameTeam(name: 'Blues', grade: 'little'),
          GameTeam(name: 'Greens', grade: 'little'),
        ],
        rounds: 2,
        style: RiddleStyle.open,
        openGrade: 'little',
      );
      final s = GameSession(setup, _store(), random: math.Random(6));
      expect(s.total, 2);
      s.nextClue();
      s.reveal();
      s.award({0, 2});
      expect([for (final t in setup.teams) t.score], [2, 0, 2]);
      expect(s.turn, 0);
    });

    test('categories narrow the questions', () {
      final setup = GameSetup(
        kind: GameKind.quiz,
        teams: [GameTeam(name: 'You', grade: 'little')],
        rounds: 1,
        categories: {'b'},
      );
      final s = GameSession(setup, _store(), random: math.Random(7));
      expect(s.question!.key, 'lb');
    });
  });

  testWidgets('a quiz hides its answer until one is chosen', (tester) async {
    _tall(tester);
    final texts = _texts();
    final store = _store();
    final setup = GameSetup(
      kind: GameKind.quiz,
      teams: [
        GameTeam(name: 'Reds', grade: 'little'),
        GameTeam(name: 'Blues', grade: 'little'),
      ],
      rounds: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GamePlayPage(
          setup: setup,
          store: store,
          random: math.Random(8),
          verseTexts: texts,
        ),
      ),
    );
    expect(find.text("Reds's turn"), findsOneWidget);
    expect(find.text('Right!'), findsNothing);
    expect(find.text('Not quite'), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsNothing);
    final question = store.quiz.firstWhere(
      (q) => find.text(q.question).evaluate().isNotEmpty,
    );
    await tester.tap(find.text(question.answer));
    await tester.pump();
    expect(find.text('Right!'), findsOneWidget);
    expect(find.text('Genesis 1:1'), findsOneWidget);
    expect(find.text('Reds  1'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.text("Blues's turn"), findsOneWidget);
    texts.dispose();
  });

  testWidgets('everyone guesses: reveal, then award the teams that had it', (
    tester,
  ) async {
    _tall(tester);
    final texts = _texts();
    final setup = GameSetup(
      kind: GameKind.riddle,
      teams: [
        GameTeam(name: 'Reds', grade: 'little'),
        GameTeam(name: 'Blues', grade: 'little'),
      ],
      rounds: 1,
      style: RiddleStyle.open,
      openGrade: 'little',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GamePlayPage(
          setup: setup,
          store: _store(),
          random: math.Random(9),
          verseTexts: texts,
        ),
      ),
    );
    expect(find.text('Who am I?'), findsWidgets);
    expect(find.textContaining('Person '), findsNothing);
    expect(find.text('I know!'), findsNothing);
    await tester.tap(find.text('Next clue'));
    await tester.pump();
    await tester.tap(find.text('Reveal the answer'));
    await tester.pump();
    expect(find.textContaining('Person l'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterChip, 'Blues'));
    await tester.pump();
    await tester.tap(find.text('Award · see the scores'));
    await tester.pump();
    expect(find.text('Blues win!'), findsOneWidget);
    texts.dispose();
  });

  testWidgets('the setup page starts a solo game at the chosen grade', (
    tester,
  ) async {
    _tall(tester);
    final texts = _texts();
    await tester.pumpWidget(
      MaterialApp(
        home: GamesPage(
          store: _store(),
          random: math.Random(10),
          verseTexts: texts,
        ),
      ),
    );
    expect(find.text('Little ones (4–7)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('solo-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adults (16+)').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Start'), 200);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Question a'), findsOneWidget);
    texts.dispose();
  });
}
