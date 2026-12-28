import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/app_settings.dart';
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/games/games_page.dart';
import 'package:haqor/src/games/games_store.dart';
import 'package:haqor/src/verse_counts.dart';
import 'package:haqor/src/widgets/verse_text_cache.dart';
import 'package:haqor/src/widgets/place_map.dart';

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

QuizQuestionEntry _quiz(
  String key,
  String grade, {
  String category = 'a',
  int book = 0,
  int chapter = 0,
  bool signedOff = true,
}) => QuizQuestionEntry(
  key: key,
  grade: grade,
  category: category,
  question: 'Question $key?',
  answer: 'Answer $key',
  wrong: ['Wrong $key 1', 'Wrong $key 2', 'Wrong $key 3'],
  refs: [_span(1, 1, 1)],
  note: '',
  book: book,
  chapter: chapter,
  signedOff: signedOff,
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

GamePlaceEntry _place(
  String key,
  String grade,
  double lat,
  double lon, {
  String kind = 'settlement',
  List<List<double>> area = const [],
  List<List<double>> line = const [],
}) => GamePlaceEntry(
  key: key,
  grade: grade,
  question: 'Where is $key?',
  answer: 'Place $key',
  place: '$key@Gen.1.1',
  latitude: lat,
  longitude: lon,
  kind: kind,
  area: area,
  line: line,
  wrong: const [],
  refs: [_span(1, 12, 1)],
  note: '',
);

GamePromiseEntry _promise(int id, String theme, int book, int chapter) =>
    GamePromiseEntry(
      prophecy: id,
      title: 'Promise $id',
      theme: theme,
      passage: _span(1, id, 1),
      fulfilment: _span(book, chapter, 1),
      kind: 'quotation',
    );

GamesStore _store({
  List<GameVerseEntry>? verses,
  List<QuizQuestionEntry> extraChapterQuiz = const [],
}) => GamesStore()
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
      chapterQuiz: [
        for (var i = 0; i < 3; i++)
          _quiz('rom3-$i', 'adult', category: '', book: 45, chapter: 3),
        _quiz(
          'rom4-draft',
          'adult',
          category: '',
          book: 45,
          chapter: 4,
          signedOff: false,
        ),
        _quiz('rom5-0', 'adult', category: '', book: 45, chapter: 5),
        ...extraChapterQuiz,
      ],
      riddles: [
        for (var i = 0; i < 4; i++) _riddle('l$i', 'little'),
        _riddle('a0', 'adult', wrong: ['X', 'Y', 'Z']),
      ],
      verses:
          verses ??
          [GameVerseEntry(grade: 'little', passage: _span(43, 3, 16))],
      events: [
        for (var i = 0; i < 8; i++)
          GameEventEntry(
            key: 'e$i',
            grade: 'little',
            text: 'Event $i',
            refs: [_span(1, i + 1, 1)],
          ),
      ],
      places: [
        _place('jerusalem', 'adult', 31.778, 35.235),
        _place('bethlehem', 'adult', 31.705, 35.200),
        _place('nazareth', 'little', 32.702, 35.297),
        _place('jericho', 'little', 31.871, 35.444),
        _place('hebron', 'little', 31.524, 35.110),
        _place('dan', 'little', 33.249, 35.652),
      ],
      family: [
        FamilyQuestionEntry(
          key: 'f',
          grade: 'little',
          person: 'Isaac',
          relation: 'father',
          answer: 'Abraham',
          wrong: ['Noah', 'Moses', 'David'],
          refs: [_span(1, 21, 3)],
          note: '',
        ),
      ],
      sayings: [
        SayingEntry(
          key: 's',
          grade: 'little',
          category: 'a',
          quote: 'Here I am.',
          speaker: 'Samuel',
          wrong: ['Eli', 'Saul', 'David'],
          refs: [_span(8, 3, 4)],
          note: '',
        ),
      ],
      promises: [
        _promise(1, 'davidic', 40, 1),
        _promise(1, 'davidic', 40, 2),
        _promise(2, 'davidic', 41, 1),
        _promise(3, 'servant', 42, 1),
        _promise(4, 'kingdom', 43, 1),
      ],
    ),
  );

void main() {
  group('grade allocation', () {
    test(
      'mixed teams can fill every offered round without overdrawing a grade',
      () {
        final random = math.Random(71);
        const grades = ['a', 'b', 'c', 'd', 'e'];
        for (var sample = 0; sample < 500; sample++) {
          final counts = {for (final g in grades) g: random.nextInt(12)};
          final targets = List.generate(
            1 + random.nextInt(6),
            (_) => grades[random.nextInt(grades.length)],
          );
          final pool = GradePool(counts, targets);
          final plan = pool.allocate(pool.maxRounds, random);
          final left = Map.of(counts);
          for (final (i, questions) in plan.indexed) {
            expect(questions, hasLength(pool.maxRounds));
            for (final grade in questions) {
              expect(
                grades.indexOf(grade),
                lessThanOrEqualTo(grades.indexOf(targets[i])),
              );
              left[grade] = left[grade]! - 1;
            }
          }
          expect(left.values, everyElement(greaterThanOrEqualTo(0)));
          // No unused question could replace a lower one on an eligible team.
          for (final (i, questions) in plan.indexed) {
            for (final g in grades.take(grades.indexOf(targets[i]) + 1)) {
              if (left[g]! > 0) {
                expect(
                  questions.any((q) => grades.indexOf(q) < grades.indexOf(g)),
                  isFalse,
                );
              }
            }
          }
        }
      },
    );

    test('reserves limited younger decks and prefers the nearest grade', () {
      final pool = GradePool(
        {'little': 3, 'middle': 4, 'adult': 2},
        ['adult', 'little'],
      );
      expect(pool.maxRounds, 3);
      final plan = pool.allocate(3, math.Random(0));
      expect(plan.first, unorderedEquals(['adult', 'adult', 'middle']));
      expect(plan.last, everyElement('little'));
      expect(
        GradePool(
          {'little': 1, 'adult': 20},
          ['little', 'little', 'adult'],
        ).maxRounds,
        0,
      );
    });

    test(
      'balances distance across different targets, even when a team has enough of its own',
      () {
        final pool = GradePool(
          {'little': 4, 'middle': 4, 'adult': 0},
          ['middle', 'adult'],
        );
        final plan = pool.allocate(4, math.Random(1));
        // Both teams finish four grade steps below their target in total.
        expect(plan.first, everyElement('little'));
        expect(plan.last, everyElement('middle'));
      },
    );

    test('shares shortfalls between teams with the same target', () {
      final pool = GradePool(
        {'little': 4, 'middle': 2, 'adult': 3},
        ['adult', 'adult', 'adult'],
      );
      for (var seed = 0; seed < 10; seed++) {
        final plan = pool.allocate(3, math.Random(seed));
        for (final team in plan) {
          final gap = team.fold<int>(
            0,
            (sum, g) => sum + ['adult', 'middle', 'little'].indexOf(g),
          );
          expect(gap, inInclusiveRange(3, 4));
        }
      }
    });

    test(
      'a full game shares real questions once, without changing target grades',
      () {
        final setup = GameSetup(
          kind: GameKind.quiz,
          teams: [
            for (final name in ['A', 'B']) GameTeam(name: name, grade: 'adult'),
          ],
          rounds: 4,
        );
        final s = GameSession(setup, _store(), random: math.Random(1));
        final asked = <String>{};
        final adults = [0, 0];
        for (var i = 0; i < 8; i++) {
          expect(s.team.grade, 'adult');
          expect(s.grade, s.question!.grade);
          expect(asked.add(s.question!.key), isTrue);
          if (s.grade == 'adult') adults[s.turn]++;
          s.advance();
        }
        expect(adults, [2, 2]);
        expect(s.finished, isTrue);
      },
    );

    test('open riddles borrow once per round for the whole group', () {
      final setup = GameSetup(
        kind: GameKind.riddle,
        style: RiddleStyle.open,
        openGrade: 'adult',
        teams: [
          for (final name in ['A', 'B']) GameTeam(name: name, grade: 'little'),
        ],
        rounds: 5,
      );
      final s = GameSession(setup, _store(), random: math.Random(2));
      final asked = <String>{};
      while (!s.finished) {
        asked.add(s.riddle!.key);
        s.advance();
      }
      expect(asked, hasLength(5));
    });
  });

  testWidgets('higher grades can choose the full eligible pool', (
    tester,
  ) async {
    _tall(tester);
    await tester.pumpWidget(MaterialApp(home: GamesPage(store: _store())));
    await tester.tap(find.byKey(const Key('solo-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adults (16+)').last);
    await tester.pumpAndSettle();
    expect(find.text('9 questions available'), findsOneWidget);
    expect(find.byKey(const Key('rounds-9')), findsOneWidget);
    expect(find.textContaining('lower-grade'), findsOneWidget);
    await tester.tap(find.byKey(const Key('rounds-4')));
    await tester.pumpAndSettle();
    expect(find.textContaining('lower-grade'), findsNothing);
    await tester.tap(find.text('The hope'));
    await tester.pumpAndSettle();
    expect(find.text('1 question available'), findsOneWidget);
    expect(find.textContaining('lower-grade'), findsOneWidget);
  });

  testWidgets('round choices track topics and teams sharing a grade', (
    tester,
  ) async {
    _tall(tester);
    await tester.pumpWidget(MaterialApp(home: GamesPage(store: _store())));
    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    Finder option(int n) => find.byKey(Key('rounds-$n'));
    expect(find.text('5 questions available'), findsOneWidget);
    expect(tester.widget<ChoiceChip>(option(5)).selected, isTrue);
    expect(option(10), findsNothing);
    await tap('Teams');
    expect(find.text('5 questions available · Up to 2 each'), findsOneWidget);
    expect(tester.widget<ChoiceChip>(option(2)).selected, isTrue);
    expect(option(5), findsNothing);
    await tap('The hope');
    expect(
      find.text('1 question available · Not enough for a full round'),
      findsOneWidget,
    );
    expect(option(1), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Start'))
          .onPressed,
      isNull,
    );
    await tap('Everything');
    await tap('Add a team');
    expect(tester.widget<ChoiceChip>(option(1)).selected, isTrue);
    await tap('Solo');
    expect(tester.widget<ChoiceChip>(option(5)).selected, isTrue);
    await tester.tap(find.byKey(const Key('game-riddle')));
    await tester.pumpAndSettle();
    await tap('Teams');
    expect(find.text('4 questions available · Up to 1 each'), findsOneWidget);
    await tap('Everyone guesses');
    expect(find.text('4 questions available'), findsOneWidget);
    expect(tester.widget<ChoiceChip>(option(4)).selected, isTrue);
  });

  testWidgets(
    'team colors survive removal and custom names survive scheme changes',
    (tester) async {
      _tall(tester);
      await tester.pumpWidget(MaterialApp(home: GamesPage(store: _store())));
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      List<String> names() => tester
          .widgetList<TextField>(find.byType(TextField))
          .map((field) => field.controller!.text)
          .toList();
      Finder color(String label) =>
          find.byTooltip('Change team color ($label)');
      await tap(find.text('Teams'));
      await tap(find.text('Add a team'));
      await tap(find.byTooltip('Remove team').at(1));
      expect(names(), ['Reds', 'Greens']);
      expect(color('Green'), findsOneWidget);
      expect(color('Blue'), findsNothing);
      await tap(find.text('Add a team'));
      expect(names(), ['Reds', 'Greens', 'Blues']);
      await tap(color('Green'));
      await tap(find.text('Purple'));
      expect(names(), ['Reds', 'Purples', 'Blues']);
      await tester.enterText(find.byType(TextField).first, 'Custom');
      await tap(color('Red'));
      await tap(find.text('Blue'));
      expect(names(), ['Custom', 'Purples', 'Reds']);
      await tap(find.text('Color'));
      await tap(find.text('Apostle').last);
      expect(names(), ['Custom', 'Peter', 'Andrew']);
      await tap(find.text('Apostle'));
      await tap(find.text('Bible animal').last);
      expect(names(), ['Custom', 'Lions', 'Doves']);
      await tap(find.text('Bible animal'));
      await tap(find.text('Bible place').last);
      expect(names(), ['Custom', 'Jerusalem', 'Bethlehem']);
      await tap(find.text('Bible place'));
      await tap(find.text('Color').last);
      expect(names(), ['Custom', 'Purples', 'Reds']);
    },
  );

  moreGames();
  mapFills();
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
      expect(setup.teams[0].score, kRoundPointsMost);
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

    test('a riddle is worth a smaller share for each clue shown', () {
      final setup = GameSetup(
        kind: GameKind.riddle,
        teams: [GameTeam(name: 'You', grade: 'little')],
        rounds: 1,
      );
      final s = GameSession(setup, _store(), random: math.Random(5));
      expect(s.worth, 5);
      final wrong = s.choices.firstWhere((c) => c != s.riddle!.answer);
      s.tryAnswer(wrong);
      expect(s.revealed, 2);
      expect(s.worth, 3);
      expect(s.done, isFalse);
      s.tryAnswer(s.riddle!.answer);
      expect(s.done, isTrue);
      expect(setup.teams.first.score, 3);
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
      expect([for (final t in setup.teams) t.score], [3, 0, 3]);
      expect(s.turn, 0);
    });

    test('topics fall back independently for each grade', () {
      final setup = GameSetup(
        kind: GameKind.quiz,
        teams: [
          GameTeam(name: 'Reds', grade: 'little'),
          GameTeam(name: 'Blues', grade: 'adult'),
        ],
        rounds: 1,
        categories: {'b'},
      );
      final s = GameSession(setup, _store(), random: math.Random(7));
      expect(s.question!.key, 'lb');
      s.choose(s.question!.answer);
      s.advance();
      expect(s.question!.grade, 'adult');
      expect(s.question!.category, 'a');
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
        GameTeam(name: 'Greens', grade: 'little', color: TeamColor.green),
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
    expect(find.text('Reds  5'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(
      tester.widget<Text>(find.text("Greens's turn")).style?.color,
      Colors.green,
    );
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
  testWidgets('a chapter quiz asks only that chapter, each question once', (
    tester,
  ) async {
    _tall(tester);
    final texts = _texts();
    final store = _store();
    expect(store.hasChapterQuiz(45, 3), isTrue);
    expect(store.hasChapterQuiz(45, 4), isFalse);
    expect(store.quizChapters, {
      45: [3, 5],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: GamesPage(
          store: store,
          random: math.Random(10),
          verseTexts: texts,
          initialChapter: const QuizChapter(45, 3),
        ),
      ),
    );
    expect(find.byKey(const Key('quiz-chapter')), findsOneWidget);
    // Only adults have questions on Romans 3.
    await tester.tap(find.byKey(const Key('solo-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Little ones (4–7)').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('No questions here yet for Little'), findsOne);
    await tester.tap(find.byKey(const Key('solo-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adults (16+)').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('each asked once'), findsOneWidget);
    expect(find.text('3 questions available'), findsOneWidget);
    expect(find.byKey(const Key('rounds-5')), findsNothing);
    await tester.scrollUntilVisible(find.text('Start'), 200);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Question rom3-'), findsOneWidget);
    expect(
      tester.widget<GamePlayPage>(find.byType(GamePlayPage)).setup.rounds,
      3,
    );
    expect(find.textContaining('Question rom5-'), findsNothing);
    final session = GameSession(
      GameSetup(
        kind: GameKind.quiz,
        teams: [GameTeam(name: 'You', grade: 'adult')],
        rounds: 3,
        chapter: const QuizChapter(45, 3),
      ),
      store,
      random: math.Random(1),
    );
    final asked = <String>{};
    for (var i = 0; i < 3; i++) {
      asked.add(session.question!.key);
      session.choose(session.question!.answer);
      session.advance();
    }
    expect(asked, {'rom3-0', 'rom3-1', 'rom3-2'});
    texts.dispose();
  });

  testWidgets(
    'Bible quiz widens an empty chapter and plays only the chosen range',
    (tester) async {
      _tall(tester);
      final texts = _texts();
      final store = _store(
        extraChapterQuiz: [
          _quiz('rom7', 'little', book: 45, chapter: 7),
          _quiz('rom9', 'adult', book: 45, chapter: 9),
          _quiz('other', 'adult', book: 46, chapter: 4),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: GamesPage(
            store: store,
            initialChapter: const QuizChapter(45, 4),
            verseTexts: texts,
          ),
        ),
      );
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.byKey(const Key('solo-grade')));
      await tap(find.text('Adults (16+)').last);
      expect(find.textContaining('0 questions available'), findsOneWidget);
      await tap(find.text('Chapters 3–5'));
      expect(find.text('4 questions available'), findsOneWidget);
      await tap(find.text('Whole book'));
      expect(find.text('6 questions available'), findsOneWidget);
      await tap(find.text('Chapters 1–7'));
      expect(find.text('5 questions available'), findsOneWidget);
      expect(find.textContaining('lower-grade'), findsOneWidget);
      await tap(find.text('Start'));
      final setup = tester
          .widget<GamePlayPage>(find.byType(GamePlayPage))
          .setup;
      expect(setup.quizScope, ChapterScope.wider);
      expect(setup.rounds, 5);
      final session = GameSession(setup, store, random: math.Random(7));
      final keys = <String>{};
      while (!session.finished) {
        keys.add(session.question!.key);
        session.advance();
      }
      expect(keys, {'rom3-0', 'rom3-1', 'rom3-2', 'rom5-0', 'rom7'});
      texts.dispose();
    },
  );

  testWidgets('a draft chapter question plays only in admin mode', (
    tester,
  ) async {
    _tall(tester);
    addTearDown(() => adminModeChanges.value = false);
    final store = _store();
    expect(store.hasChapterQuiz(45, 4), isFalse);
    adminModeChanges.value = true;
    expect(store.hasChapterQuiz(45, 4), isTrue);
    expect(store.quizChapters, {
      45: [3, 4, 5],
    });
    final texts = _texts();
    await tester.pumpWidget(
      MaterialApp(
        home: GamesPage(
          store: store,
          random: math.Random(10),
          verseTexts: texts,
          initialChapter: const QuizChapter(45, 4),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('solo-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adults (16+)').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Start'), 200);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Question rom4-draft?'), findsOneWidget);
    expect(find.byKey(const Key('quiz-draft')), findsOneWidget);
    texts.dispose();
  });

  group('where is it from?', () {
    test(
      'the youngest choose between parts of the Bible, the oldest within one',
      () {
        final random = math.Random(11);
        for (var i = 0; i < 20; i++) {
          final easy = bookChoices(44, 0, random);
          expect(easy, contains(44));
          expect(easy.map(bookSection).toSet(), hasLength(4));
          final hard = bookChoices(44, 3, random);
          expect(hard, hasLength(4));
          expect(hard.map(bookSection).toSet(), {bookSection(44)});
        }
      },
    );

    test('a random verse is a verse of the Bible', () {
      final random = math.Random(12);
      for (var i = 0; i < 200; i++) {
        final v = randomVerse(random);
        expect(
          v.verse,
          inInclusiveRange(1, verseCount(v.book - 1, v.chapter)!),
        );
      }
    });

    test('a well-known verse scores five, or four after the next verse', () {
      final setup = GameSetup(
        kind: GameKind.verse,
        teams: [GameTeam(name: 'You', grade: 'little')],
        rounds: 2,
      );
      final s = GameSession(setup, _store(), random: math.Random(13));
      expect(s.passage!.book, 43);
      expect(s.books, contains(42));
      s.chooseBook(42);
      expect(setup.teams.first.score, 5);
      s.advance();
      s.showContext();
      expect(s.worth, 4);
      s.chooseBook(s.passage!.book - 1);
      expect(setup.teams.first.score, 5 + 4);
    });

    GameSession placing(VerseLevel level, int seed) => GameSession(
      GameSetup(
        kind: GameKind.verse,
        teams: [GameTeam(name: 'You', grade: 'little')],
        rounds: 1,
        verseLevel: level,
      ),
      _store(),
      random: math.Random(seed),
    );

    test('hard: the right book goes on to the chapter, all five for it', () {
      final s = placing(VerseLevel.chapter, 15);
      expect(s.worth, 5);
      s.chooseBook(42);
      expect((s.done, s.step), (false, VerseStep.chapter));
      s.chooseChapter(3);
      expect(s.done, isTrue);
      expect(s.team.score, 5);
    });

    test(
      'a chapter one off scores a share and ends it, even placing verses',
      () {
        final s = placing(VerseLevel.verse, 16);
        expect(s.worth, 5);
        s.chooseBook(42);
        s.chooseChapter(4);
        expect(s.chapterNearness, Nearness.near);
        expect(s.done, isTrue);
        expect(s.team.score, 2);
      },
    );

    test('very hard: the verse too, less a point for the hint', () {
      final s = placing(VerseLevel.verse, 17);
      s.showContext();
      expect(s.worth, 4);
      s.chooseBook(42);
      s.chooseChapter(3);
      expect(s.step, VerseStep.verse);
      s.chooseVerse(17);
      expect(s.verseNearness, Nearness.near);
      expect(s.team.score, 4 - 1);
    });

    test('a wrong book ends it with nothing', () {
      final s = placing(VerseLevel.verse, 18);
      s.chooseBook(s.books.firstWhere((b) => b != 42));
      expect((s.done, s.step, s.team.score), (true, VerseStep.book, 0));
    });

    test(
      'the next verse runs on into the next chapter, or back at the end',
      () {
        expect(contextVerse(_span(1, 1, 31)).chapter, 2);
        final last = contextVerse(_span(66, 22, 21));
        expect((last.chapter, last.verse), (22, 20));
      },
    );
  });

  testWidgets('a verse is shown without its reference until chosen', (
    tester,
  ) async {
    _tall(tester);
    final texts = _texts();
    final setup = GameSetup(
      kind: GameKind.verse,
      teams: [GameTeam(name: 'You', grade: 'little')],
      rounds: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GamePlayPage(
          setup: setup,
          store: _store(),
          random: math.Random(14),
          verseTexts: texts,
        ),
      ),
    );
    expect(find.text('Where is it from?'), findsWidgets);
    expect(find.textContaining('3:16'), findsNothing);
    await tester.tap(find.text('John'));
    await tester.pump();
    expect(find.text('John 3:16'), findsOneWidget);
    expect(find.text('Right! 5 points'), findsOneWidget);
    texts.dispose();
  });

  testWidgets('very hard: chapter and verse are chosen from numbers', (
    tester,
  ) async {
    _tall(tester);
    final texts = _texts();
    final setup = GameSetup(
      kind: GameKind.verse,
      teams: [GameTeam(name: 'You', grade: 'little')],
      rounds: 1,
      verseLevel: VerseLevel.verse,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GamePlayPage(
          setup: setup,
          store: _store(),
          random: math.Random(19),
          verseTexts: texts,
        ),
      ),
    );
    expect(find.text('Which chapter?'), findsNothing);
    await tester.tap(find.text('John'));
    await tester.pump();
    expect(find.text('Which chapter?'), findsOneWidget);
    expect(find.textContaining('3:16'), findsNothing);
    await tester.tap(find.byKey(const Key('chapter-3')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('verse-16')));
    await tester.tap(find.byKey(const Key('verse-16')));
    await tester.pump();
    expect(find.text('Right! 5 points'), findsOneWidget);
    expect(find.text('John 3:16'), findsOneWidget);
    texts.dispose();
  });
  chapterPlaces();
}

GameSession _solo(
  GameKind kind, {
  String grade = 'little',
  int seed = 20,
  GamesStore? store,
}) => GameSession(
  GameSetup(
    kind: kind,
    teams: [GameTeam(name: 'You', grade: grade)],
    rounds: 1,
  ),
  store ?? _store(),
  random: math.Random(seed),
);

void moreGames() {
  group('put it in order', () {
    test('scored by relative order, not by places', () {
      List<int> run(List<int> o) => longestInOrder(o);
      // The first moved to the end: the other four are still in order.
      expect(run([5, 1, 2, 3, 4]), [1, 2, 3, 4]);
      // First and last swapped: the middle three.
      expect(run([5, 2, 3, 4, 1]), [1, 2, 3]);
      expect(run([1, 2, 3]), [0, 1, 2]);
      // All backwards: no two in order, so none.
      expect(run([3, 2, 1]), isEmpty);
      expect(run(const []), isEmpty);
    });

    test('one event moved still scores the rest', () {
      final s = _solo(GameKind.order);
      final sorted = s.eventsInOrder;
      expect(sorted, hasLength(3));
      s.arrangement = [...sorted.skip(1), sorted.first];
      s.checkOrder();
      expect(s.inOrder, {for (final e in sorted.skip(1)) e.key});
      // Two of three in order, though neither is in its place.
      expect(s.team.score, sharePoints(2, 3));
    });

    test('points are a share of five, the same however many events', () {
      // 3 to 5 events or riddle clues, by grade: all is always five.
      expect([for (var k = 0; k <= 3; k++) sharePoints(k, 3)], [0, 1, 3, 5]);
      expect([for (var k = 0; k <= 4; k++) sharePoints(k, 4)], [0, 1, 2, 3, 5]);
      expect(
        [for (var k = 0; k <= 5; k++) sharePoints(k, 5)],
        [0, 1, 2, 3, 4, 5],
      );
    });

    test('a few events, shuffled, all put in place score five', () {
      final s = _solo(GameKind.order);
      expect(s.arrangement, hasLength(3));
      final keys = [for (final e in s.arrangement) e.key];
      final sorted = [for (final e in s.eventsInOrder) e.key];
      expect(keys, isNot(sorted));
      // Put them in order by moves, as the buttons do.
      for (var target = 0; target < sorted.length; target++) {
        final at = s.arrangement.indexWhere((e) => e.key == sorted[target]);
        while (s.arrangement[target].key != sorted[target]) {
          s.moveEvent(at, target);
        }
      }
      s.checkOrder();
      expect((s.inOrder.length, s.team.score), (3, kRoundPointsMost));
    });
  });

  group('where in the land?', () {
    test('a tap on the place scores five; far off, none', () {
      final s = _solo(GameKind.map, grade: 'adult');
      final p = s.place!;
      s.placePin(p.latitude, p.longitude);
      s.confirmPin();
      expect((s.distance, s.team.score), (0.0, 5));
      final far = _solo(GameKind.map, grade: 'adult', seed: 21);
      far.placePin(35.0, 40.0);
      far.confirmPin();
      expect(far.team.score, 0);
    });

    test('the youngest choose from the names of the grade\'s places', () {
      final s = _solo(GameKind.map);
      expect(s.place, isNull);
      expect(s.item!.choices, hasLength(4));
      expect(s.item!.choices, contains(s.item!.answer));
    });

    test('distances and points', () {
      expect(distanceKm(31.778, 35.235, 31.705, 35.2), closeTo(8.8, 0.5));
      expect(mapPoints(0, 3), 5);
      expect(mapPoints(4, 3), 4);
      expect(mapPoints(10, 3), 3);
      expect(mapPoints(50, 3), 1);
      expect(mapPoints(10, 1), 4);
      expect(mapPoints(500, 1), 0);
    });

    test('a land is scored from its outline, a river from its course', () {
      final egypt = _place(
        'egypt',
        'adult',
        26.8,
        30.8,
        kind: 'region',
        area: [
          [25.0, 22.0, 34.0, 22.0, 34.0, 31.5, 25.0, 31.5],
        ],
      );
      // Anywhere in it, however far from its mark.
      expect(placeDistanceKm(egypt, 30.0, 31.2), 0);
      expect(placeSlackKm(egypt), 0);
      // Beyond its border, from the border: 1° of longitude east.
      expect(placeDistanceKm(egypt, 28.0, 35.0), closeTo(98, 3));
      final jordan = _place(
        'jordan',
        'adult',
        32.0,
        35.55,
        kind: 'river',
        line: [
          [35.6, 32.7, 35.55, 32.0, 35.55, 31.8],
        ],
      );
      // On its course far from its mark, and a little off its bank.
      expect(placeDistanceKm(jordan, 32.35, 35.575), lessThan(0.5));
      expect(placeDistanceKm(jordan, 32.0, 35.57), closeTo(1.9, 0.2));
      expect(placeSlackKm(jordan), greaterThan(1.9));
    });

    test('a sea without an outline takes any water near its mark', () {
      final store = GamesStore()
        ..set(
          Games(
            requestId: 0,
            grades: [
              GameGradeEntry(key: 'little', title: 'Little ones', ages: ''),
              GameGradeEntry(key: 'adult', title: 'Adults', ages: ''),
            ],
            categories: const [],
            quiz: const [],
            chapterQuiz: const [],
            riddles: const [],
            verses: const [],
            events: const [],
            places: [
              for (var i = 0; i < 4; i++)
                _place('sea$i', 'adult', 28.5, 33.5, kind: 'body of water'),
            ],
            family: const [],
            sayings: const [],
            promises: const [],
          ),
        );
      final s = _solo(GameKind.map, grade: 'adult', store: store);
      s.placePin(29.4, 32.6);
      s.confirmPin(onWater: true);
      expect(s.team.score, 5);
    });
  });

  test('who was whose? asks of the person', () {
    final s = _solo(GameKind.family);
    expect(s.item!.prompt, "Who was Isaac's father?");
    s.choose('Abraham');
    expect(s.team.score, kRoundPointsMost);
    expect(
      familyQuestion(
        FamilyQuestionEntry(
          key: 'm',
          grade: 'little',
          person: 'Moses',
          relation: 'sister',
          answer: 'Miriam',
          wrong: const [],
          refs: const [],
          note: '',
        ),
      ),
      "Who was Moses' sister?",
    );
  });

  test('promise and fulfilment offers four passages, none its own twice', () {
    final s = _solo(GameKind.promise, grade: 'adult');
    final item = s.item!;
    expect(item.choices, hasLength(4));
    expect(item.choices.toSet(), hasLength(4));
    expect(item.choices, contains(item.answer));
    expect(item.choicePassages.keys.toSet(), item.choices.toSet());
  });

  test('finish the verse draws a verse and three others', () {
    final s = _solo(
      GameKind.finish,
      store: _store(
        verses: [
          for (var i = 1; i <= 5; i++)
            GameVerseEntry(grade: 'little', passage: _span(43, i, 1)),
        ],
      ),
    );
    expect(s.finish, hasLength(4));
    expect(s.finish.map(passageKey).toSet(), hasLength(4));
    final (start, end) = splitVerse(
      'For God so loved the world, that he gave his only Son',
    )!;
    expect(start, 'For God so loved the world,');
    expect(end, 'that he gave his only Son');
    expect(splitVerse('Jesus wept.'), isNull);
  });

  testWidgets('who said it? shows the words, not the speaker', (tester) async {
    _tall(tester);
    final texts = _texts();
    final setup = GameSetup(
      kind: GameKind.saying,
      teams: [GameTeam(name: 'You', grade: 'little')],
      rounds: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GamePlayPage(
          setup: setup,
          store: _store(),
          random: math.Random(22),
          verseTexts: texts,
        ),
      ),
    );
    expect(find.text('“Here I am.”'), findsOneWidget);
    expect(find.text('Right!'), findsNothing);
    await tester.tap(find.text('Samuel'));
    await tester.pump();
    expect(find.text('Right!'), findsOneWidget);
    expect(find.text('1 Samuel 3:4'), findsOneWidget);
    texts.dispose();
  });

  testWidgets('put it in order: moved, checked, the order shown', (
    tester,
  ) async {
    _tall(tester);
    final texts = _texts();
    final setup = GameSetup(
      kind: GameKind.order,
      teams: [GameTeam(name: 'You', grade: 'little')],
      rounds: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GamePlayPage(
          setup: setup,
          store: _store(),
          random: math.Random(23),
          verseTexts: texts,
        ),
      ),
    );
    expect(find.text('Put them in order'), findsOneWidget);
    expect(find.text('The order'), findsNothing);
    await tester.tap(find.text('Check the order'));
    await tester.pump();
    expect(find.text('The order'), findsOneWidget);
    texts.dispose();
  });
}

void mapFills() {
  testWidgets('where in the land? fills the screen with its map', (
    tester,
  ) async {
    _tall(tester);
    final texts = _texts();
    final setup = GameSetup(
      kind: GameKind.map,
      teams: [GameTeam(name: 'You', grade: 'adult')],
      rounds: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GamePlayPage(
          setup: setup,
          store: _store(),
          random: math.Random(24),
          verseTexts: texts,
        ),
      ),
    );
    expect(tester.getSize(find.byType(PlaceMap)).height, greaterThan(1800));
    texts.dispose();
  });
}

ChapterPlaceEntry _chapterPlace(
  int id,
  String name, {
  int chapter = 12,
  int confidence = 800,
  bool estimated = false,
  List<int> verses = const [1],
}) => ChapterPlaceEntry(
  place: NameSummaryEntry(
    id: id,
    key: 'p$id@Gen.12.1',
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
    confidence: confidence,
    kind: 'settlement',
    label: '',
    area: const [],
    line: const [],
    estimated: estimated,
  ),
  verses: [
    for (final v in verses) ChapterVerseEntry(chapter: chapter, verse: v),
  ],
);

ChapterPlaces _gen12() => ChapterPlaces(
  requestId: 0,
  book: 1,
  chapter: 12,
  lastChapter: 12,
  places: [
    _chapterPlace(1, 'Haran', verses: [4, 5]),
    _chapterPlace(2, 'Shechem', verses: [6]),
    _chapterPlace(3, 'Bethel', confidence: -1, verses: [8]),
    _chapterPlace(4, 'Ai', confidence: 300),
    _chapterPlace(5, 'Somewhere', estimated: true),
    _chapterPlace(6, 'Shechem', verses: [7]),
  ],
);

void chapterPlaces() {
  test('a chapter plays the places it names whose site is known', () {
    final qs = chapterPlaceQuestions(_gen12(), [
      _place('x', 'adult', 0, 0),
      _place('y', 'adult', 0, 0),
    ]);
    // Not the doubtful Ai, the estimated site, nor Shechem twice.
    expect(qs.map((q) => q.answer), ['Haran', 'Shechem', 'Bethel']);
    final haran = qs.first;
    expect(haran.question, 'Where is Haran?');
    expect(haran.grade, kChapterPlaceGrade);
    expect(haran.refs.map((r) => r.verse), [4, 5]);
    // The chapter's other places, made up to three from the grades'.
    expect(haran.wrong, ['Shechem', 'Bethel', 'Place x']);
  });

  testWidgets('where in the land? can draw from the chapter being read', (
    tester,
  ) async {
    _tall(tester);
    final texts = _texts();
    final store = _store();
    final asked = <GetChapterPlaces>[];
    store.sendPlacesRequest = asked.add;
    await tester.pumpWidget(
      MaterialApp(
        home: GamesPage(
          store: store,
          random: math.Random(3),
          verseTexts: texts,
          readerChapter: const QuizChapter(1, 12),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('game-map')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A chapter'));
    await tester.pumpAndSettle();
    expect(asked.single.book, 1);
    expect(asked.single.chapter, 12);
    expect(find.textContaining('Finding the places'), findsOneWidget);
    store.setChapterPlaces(_gen12());
    await tester.pumpAndSettle();
    expect(find.text('3 places this chapter names, for every age.'), findsOne);
    await tester.scrollUntilVisible(find.text('Start'), 200);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(RegExp(r'Where is (Haran|Shechem|Bethel)\?')),
      findsOneWidget,
    );
    texts.dispose();
  });

  test('nearby chapters stay inside the book', () {
    expect(ChapterScope.nearby.range(const QuizChapter(1, 1)), (1, 2));
    expect(ChapterScope.wider.range(const QuizChapter(1, 50)), (47, 50));
    expect(ChapterScope.book.range(const QuizChapter(1, 12)), (1, 50));
    expect(ChapterScope.wider.range(const QuizChapter(31, 2)), (1, 4));
  });

  testWidgets(
    'expand a sparse chapter and play the distinct places in the book',
    (tester) async {
      _tall(tester);
      final texts = _texts();
      final store = _store();
      final asked = <GetChapterPlaces>[];
      store.sendPlacesRequest = asked.add;
      await tester.pumpWidget(
        MaterialApp(
          home: GamesPage(
            store: store,
            initialPlaceChapter: const QuizChapter(1, 1),
            verseTexts: texts,
          ),
        ),
      );
      Future<void> tap(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      void reply(int last, List<ChapterPlaceEntry> places) {
        store.setChapterPlaces(
          ChapterPlaces(
            requestId: 0,
            book: 1,
            chapter: 1,
            lastChapter: last,
            places: places,
          ),
        );
      }

      reply(1, []);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No places with a known location'),
        findsOneWidget,
      );
      await tap('Chapters 1–2');
      await tap('Chapters 1–4');
      await tap('Whole book');
      expect(asked.map((r) => (r.chapter, r.lastChapter)), [
        (1, 1),
        (1, 2),
        (1, 4),
        (1, 50),
      ]);

      // A stale reply to a shorter range with the same start is cached separately.
      reply(2, [_chapterPlace(8, 'Eden', chapter: 2)]);
      await tester.pumpAndSettle();
      expect(find.textContaining('Finding the places'), findsOneWidget);
      expect(find.text('Counting places…'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Start'))
            .onPressed,
        isNull,
      );
      reply(50, [_chapterPlace(8, 'Eden', chapter: 2), ..._gen12().places]);
      await tester.pumpAndSettle();
      expect(find.text('4 distinct places for every age.'), findsOneWidget);
      await tap('Chapters 1–2');
      expect(find.textContaining('Eden'), findsOneWidget);
      await tap('Whole book');
      expect(asked, hasLength(4));
      await tap('Start');
      final setup = tester
          .widget<GamePlayPage>(find.byType(GamePlayPage))
          .setup;
      expect(setup.placeScope, ChapterScope.book);
      expect(setup.rounds, 4);
      final places = setup.chapterPlaces!;
      expect(places.map((p) => p.answer), [
        'Eden',
        'Haran',
        'Shechem',
        'Bethel',
      ]);
      expect(places.first.refs.single.chapter, 2);
      expect(places.last.refs.single.chapter, 12);
      expect(
        placeChoices(places.first, places, math.Random(0)),
        unorderedEquals(places.map((p) => p.answer)),
      );
      texts.dispose();
    },
  );
}
