import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../bindings/bindings.dart';
import '../verse_counts.dart';

/// Haqor's games, from the core: the grades, categories, quiz questions and
/// riddles, asked for once and kept.
class GamesStore extends ChangeNotifier {
  GamesStore();

  /// The one the app shares.
  static final instance = GamesStore();

  static int _nextRequestId = 1;

  StreamSubscription<dynamic>? _sub;
  int _requestId = 0;
  Games? _games;

  bool get loaded => _games != null;
  List<GameGradeEntry> get grades => _games?.grades ?? const [];
  List<GameCategoryEntry> get categories => _games?.categories ?? const [];
  List<QuizQuestionEntry> get quiz => _games?.quiz ?? const [];
  List<RiddleEntry> get riddles => _games?.riddles ?? const [];
  List<GameVerseEntry> get verses => _games?.verses ?? const [];

  /// Where [grade] stands among the grades, youngest 0.
  int gradeRank(String grade) =>
      math.max(0, grades.indexWhere((g) => g.key == grade));

  /// Asks Rust for them, once; [send] stands in for the signal, for tests.
  void load({void Function(GetGames)? send}) {
    if (_sub != null || loaded) return;
    _sub = Games.rustSignalStream.listen((pack) {
      if (pack.message.requestId != _requestId) return;
      set(pack.message);
    });
    final request = GetGames(requestId: _requestId = _nextRequestId++);
    if (send != null) {
      send(request);
    } else {
      request.sendSignalToRust();
    }
  }

  /// Holds [games], as a reply from Rust does.
  void set(Games games) {
    _games = games;
    notifyListeners();
  }

  String gradeTitle(String key) =>
      grades.where((g) => g.key == key).firstOrNull?.title ?? key;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

enum GameKind {
  quiz('Bible quiz'),
  riddle('Who am I?'),
  verse('Where is it from?');

  const GameKind(this.title);
  final String title;
}

/// How teams play "who am I?": each its own riddle in turn, choosing from
/// answers, or one riddle for everyone, called out and then revealed.
enum RiddleStyle { turns, open }

/// Where "where is it from?" draws its verses: the grade's well-known ones,
/// or anywhere in the Bible.
enum VerseSource { known, anywhere }

/// How closely "where is it from?" is placed: the book; then, hard, the
/// chapter too; then, very hard, the verse as well.
enum VerseLevel {
  book('Book'),
  chapter('Chapter'),
  verse('Verse');

  const VerseLevel(this.title);
  final String title;
}

/// What a "where is it from?" guess is being made of now.
enum VerseStep { book, chapter, verse }

/// How near a chapter or verse guess came.
enum Nearness { exact, near, wide }

/// A team, or the one player of a solo game, with the grade its questions
/// are drawn from.
class GameTeam {
  GameTeam({required this.name, required this.grade});

  String name;
  String grade;
  int score = 0;
}

/// What a game is set up to be.
class GameSetup {
  GameSetup({
    required this.kind,
    required this.teams,
    required this.rounds,
    this.style = RiddleStyle.turns,
    this.openGrade,
    this.categories = const {},
    this.verseSource = VerseSource.known,
    this.verseLevel = VerseLevel.book,
  });

  final GameKind kind;

  /// One for a solo game.
  final List<GameTeam> teams;

  /// Questions per team, or riddles in all for an [RiddleStyle.open] game.
  final int rounds;
  final RiddleStyle style;

  /// The grade of an open game's riddles, which every team shares.
  final String? openGrade;

  /// The categories drawn from; empty for all.
  final Set<String> categories;

  final VerseSource verseSource;
  final VerseLevel verseLevel;

  bool get solo => teams.length == 1;

  /// Whether every team calls out answers to the same riddle.
  bool get open => kind == GameKind.riddle && style == RiddleStyle.open;
}

/// Draws items of each grade at random without repeating one until the
/// grade's are used up.
class GameDeck<T> {
  GameDeck(this._items, this._gradeOf, this._random);

  final List<T> _items;
  final String Function(T) _gradeOf;
  final math.Random _random;
  final Map<String, List<T>> _left = {};

  bool has(String grade) => _items.any((i) => _gradeOf(i) == grade);

  T? draw(String grade) {
    var left = _left[grade];
    if (left == null || left.isEmpty) {
      left = _left[grade] = _items.where((i) => _gradeOf(i) == grade).toList()
        ..shuffle(_random);
    }
    return left.isEmpty ? null : left.removeLast();
  }
}

/// The answers to choose between: the answer and up to three wrong ones, in a
/// random order.
List<String> quizChoices(QuizQuestionEntry q, math.Random random) =>
    [q.answer, ...(q.wrong.toList()..shuffle(random)).take(3)]..shuffle(random);

/// A riddle's answers to choose between: its own wrong answers, or else those
/// of the grade's other riddles of its kind.
List<String> riddleChoices(
  RiddleEntry r,
  List<RiddleEntry> all,
  math.Random random,
) {
  final wrong = r.wrong.isNotEmpty
      ? r.wrong.toList()
      : {
          for (final o in all)
            if (o.kind == r.kind &&
                o.grade == r.grade &&
                o.answer.toLowerCase() != r.answer.toLowerCase())
              o.answer,
        }.toList();
  wrong.shuffle(random);
  return [r.answer, ...wrong.take(3)]..shuffle(random);
}

/// The parts of the Bible, as book indices (in [kBooks]' order): the law,
/// the history, the poetry and wisdom, the prophets, the gospels and Acts, and
/// the letters and Revelation.
const List<List<int>> kBookSections = [
  [0, 1, 2, 3, 4],
  [5, 6, 7, 8, 9, 10, 30, 33, 35, 36, 37, 38],
  [26, 27, 28, 29, 31, 32],
  [11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 34],
  [39, 40, 41, 42, 43],
  [
    44,
    45,
    46,
    47,
    48,
    49,
    50,
    51,
    52,
    53,
    54,
    55,
    56,
    57,
    58,
    59,
    60,
    61,
    62,
    63,
    64,
    65,
  ],
];

int bookSection(int book) => kBookSections.indexWhere((s) => s.contains(book));

/// The books to choose between for a verse of [book]: it and three others,
/// in a random order. The youngest ([rank] 0 and 1) choose between books from
/// different parts of the Bible; the oldest (3 and up) between books of the
/// same part, where it has enough.
List<int> bookChoices(int book, int rank, math.Random random) {
  final own = bookSection(book);
  final List<int> pool;
  if (rank <= 1) {
    final others = [
      for (final (i, s) in kBookSections.indexed)
        if (i != own) s,
    ]..shuffle(random);
    pool = [for (final s in others.take(3)) s[random.nextInt(s.length)]];
  } else if (rank >= 3 && kBookSections[own].length > 3) {
    pool = kBookSections[own].where((b) => b != book).toList();
  } else {
    pool = [
      for (var b = 0; b < kVerseCounts.length; b++)
        if (b != book) b,
    ];
  }
  pool.shuffle(random);
  return [book, ...pool.take(3)]..shuffle(random);
}

/// A verse anywhere in the Bible, every verse as likely as any other, as a
/// 1-based book [PassageSpan] like the core's.
PassageSpan randomVerse(math.Random random) {
  var total = 0;
  for (final chapters in kVerseCounts) {
    for (final n in chapters) {
      total += n;
    }
  }
  var pick = random.nextInt(total);
  for (final (b, chapters) in kVerseCounts.indexed) {
    for (final (c, n) in chapters.indexed) {
      if (pick < n) {
        return PassageSpan(
          book: b + 1,
          chapter: c + 1,
          verse: pick + 1,
          lastChapter: c + 1,
          lastVerse: pick + 1,
        );
      }
      pick -= n;
    }
  }
  return PassageSpan(
    book: 1,
    chapter: 1,
    verse: 1,
    lastChapter: 1,
    lastVerse: 1,
  );
}

/// "Who am I?", "What am I?", "Where am I?".
String riddleQuestion(String kind) => switch (kind) {
  'place' => 'Where am I?',
  'thing' => 'What am I?',
  _ => 'Who am I?',
};

/// A game being played: whose turn it is, the item before them and what has
/// been chosen or revealed of it. Nothing of the answer shows until a choice
/// or a reveal, so whoever holds the phone can play on a team.
class GameSession extends ChangeNotifier {
  GameSession(this.setup, GamesStore store, {math.Random? random})
    : _random = random ?? math.Random(),
      _riddles = store.riddles,
      _store = store,
      _verseDeck = GameDeck(
        store.verses,
        (v) => v.grade,
        random ?? math.Random(),
      ),
      _quizDeck = GameDeck(
        _within(store.quiz, setup.categories, (q) => q.category),
        (q) => q.grade,
        random ?? math.Random(),
      ),
      _riddleDeck = GameDeck(
        _within(store.riddles, setup.categories, (r) => r.category),
        (r) => r.grade,
        random ?? math.Random(),
      ) {
    _next();
  }

  /// The items in [categories], or every item when none of them is there.
  static List<T> _within<T>(
    List<T> items,
    Set<String> categories,
    String Function(T) categoryOf,
  ) {
    if (categories.isEmpty) return items;
    final within = items
        .where((i) => categories.contains(categoryOf(i)))
        .toList();
    return within.isEmpty ? items : within;
  }

  final GameSetup setup;
  final math.Random _random;
  final List<RiddleEntry> _riddles;
  final GameDeck<QuizQuestionEntry> _quizDeck;
  final GameDeck<RiddleEntry> _riddleDeck;
  final GamesStore _store;
  final GameDeck<GameVerseEntry> _verseDeck;

  /// How many items have been played, this one included.
  int played = 0;

  /// The team whose turn it is; in an open game, every team's.
  int turn = 0;

  QuizQuestionEntry? question;
  RiddleEntry? riddle;
  List<String> choices = const [];

  /// "Where is it from?": the verse, its books to choose between (0-based),
  /// the one chosen, and whether the next verse has been shown as a hint.
  PassageSpan? passage;
  List<int> books = const [];
  int? chosenBook;
  bool context = false;

  /// "Where is it from?" placed closer: what is being guessed now, and the
  /// chapter and verse guessed with how near each came.
  VerseStep step = VerseStep.book;
  int? chosenChapter;
  Nearness? chapterNearness;
  int? chosenVerse;
  Nearness? verseNearness;

  /// The verse's points so far, before the hint's point comes off.
  int _placed = 0;

  /// The quiz answer chosen, or null before one is.
  String? chosen;

  /// How many of the riddle's clues are showing.
  int revealed = 1;

  /// Whether the riddle's answers are on show to choose between.
  bool guessing = false;

  /// The riddle's answers tried and found wrong.
  final Set<String> eliminated = {};

  /// Whether the item is over and its answer on show.
  bool done = false;

  /// The points the item earned, once [done]: in an open game, each team's
  /// that knew it.
  int earned = 0;

  int get total =>
      setup.open ? setup.rounds : setup.rounds * setup.teams.length;
  bool get finished =>
      played > total || (question == null && riddle == null && passage == null);
  GameTeam get team => setup.teams[turn];

  /// The grade the item is drawn from.
  String get grade => setup.open ? (setup.openGrade ?? team.grade) : team.grade;

  /// What the item can now earn: a riddle, a point for each clue still hidden
  /// and one for the last; a verse, two for each step it is placed by, a
  /// point less for the hint.
  int get worth => passage != null
      ? _verseWorth
      : riddle == null
      ? 0
      : riddle!.clues.length - revealed + 1;

  bool get right => done && earned > 0;

  void _next() {
    played++;
    chosen = null;
    revealed = 1;
    guessing = false;
    eliminated.clear();
    done = false;
    earned = 0;
    question = null;
    riddle = null;
    passage = null;
    chosenBook = null;
    context = false;
    step = VerseStep.book;
    chosenChapter = null;
    chapterNearness = null;
    chosenVerse = null;
    verseNearness = null;
    _placed = 0;
    if (played > total) return;
    if (setup.kind == GameKind.verse) {
      final known =
          setup.verseSource == VerseSource.known && _verseDeck.has(grade)
          ? _verseDeck.draw(grade)
          : null;
      passage = known?.passage ?? randomVerse(_random);
      books = bookChoices(passage!.book - 1, _store.gradeRank(grade), _random);
    } else if (setup.kind == GameKind.quiz) {
      question = _quizDeck.draw(grade);
      choices = question == null ? const [] : quizChoices(question!, _random);
    } else {
      riddle = _riddleDeck.draw(grade);
      choices = riddle == null
          ? const []
          : riddleChoices(riddle!, _riddles, _random);
    }
  }

  /// The quiz: [answer] chosen. A right one scores a point.
  void choose(String answer) {
    if (done || question == null) return;
    chosen = answer;
    done = true;
    earned = answer == question!.answer ? 1 : 0;
    team.score += earned;
    notifyListeners();
  }

  /// "Where is it from?": [book] (0-based) chosen. The right one scores two
  /// and, placing it closer, goes on to the chapter; a wrong one ends it.
  void chooseBook(int book) {
    if (done || passage == null || step != VerseStep.book) return;
    chosenBook = book;
    if (book != passage!.book - 1) return _placedAll();
    _placed += 2;
    if (setup.verseLevel == VerseLevel.book) return _placedAll();
    step = VerseStep.chapter;
    notifyListeners();
  }

  /// "Where is it from?" placed closer: [chapter] chosen. The right one
  /// scores two and, placing the verse too, goes on to it; one off scores
  /// one and ends it, as any other does.
  void chooseChapter(int chapter) {
    if (done || passage == null || step != VerseStep.chapter) return;
    final p = passage!;
    chosenChapter = chapter;
    chapterNearness = _nearness(chapter, p.chapter, p.lastChapter);
    _placed += _points(chapterNearness!);
    if (chapterNearness != Nearness.exact ||
        setup.verseLevel != VerseLevel.verse) {
      return _placedAll();
    }
    step = VerseStep.verse;
    notifyListeners();
  }

  /// "Where is it from?" placed to the verse: [verse] of [chosenChapter]
  /// chosen, two for the right one, one for one off.
  void chooseVerse(int verse) {
    if (done || passage == null || step != VerseStep.verse) return;
    final p = passage!;
    final chapter = chosenChapter!;
    chosenVerse = verse;
    // A passage running into the next chapter starts or ends at its edge.
    final first = chapter == p.chapter ? p.verse : 1;
    final last = chapter == p.lastChapter
        ? p.lastVerse
        : verseCount(p.book - 1, chapter) ?? first;
    verseNearness = _nearness(verse, first, last);
    _placed += _points(verseNearness!);
    _placedAll();
  }

  static Nearness _nearness(int guess, int first, int last) {
    final off = guess < first
        ? first - guess
        : guess > last
        ? guess - last
        : 0;
    return off == 0
        ? Nearness.exact
        : off == 1
        ? Nearness.near
        : Nearness.wide;
  }

  static int _points(Nearness n) => switch (n) {
    Nearness.exact => 2,
    Nearness.near => 1,
    Nearness.wide => 0,
  };

  /// The verse placed as closely as it will be: it scores what it earned,
  /// a point less if the hint was shown.
  void _placedAll() {
    done = true;
    earned = math.max(0, _placed - (context ? 1 : 0));
    team.score += earned;
    notifyListeners();
  }

  /// The most "where is it from?" can earn: two for each step, a point less
  /// for the hint.
  int get _verseWorth {
    final steps = switch (setup.verseLevel) {
      VerseLevel.book => 1,
      VerseLevel.chapter => 2,
      VerseLevel.verse => 3,
    };
    return 2 * steps - (context ? 1 : 0);
  }

  /// "Where is it from?": show the next verse too, for a point less.
  void showContext() {
    if (done || passage == null) return;
    context = true;
    notifyListeners();
  }

  /// The riddle: another clue, worth a point less.
  void nextClue() {
    if (done || riddle == null || revealed >= riddle!.clues.length) return;
    revealed++;
    notifyListeners();
  }

  /// The riddle: show its answers to choose between.
  void guess() {
    if (done) return;
    guessing = true;
    notifyListeners();
  }

  /// The riddle: [answer] tried. A right one scores [worth]; a wrong one is
  /// struck out and the next clue shown, or, with none left, the riddle is
  /// lost.
  void tryAnswer(String answer) {
    if (done || riddle == null || eliminated.contains(answer)) return;
    if (answer == riddle!.answer) {
      earned = worth;
      team.score += earned;
      done = true;
    } else {
      eliminated.add(answer);
      if (revealed < riddle!.clues.length) {
        revealed++;
      } else {
        done = true;
      }
    }
    notifyListeners();
  }

  /// Show the answer without scoring: given up, or, in an open game, called
  /// out and to be checked.
  void reveal() {
    if (done) return;
    done = true;
    notifyListeners();
  }

  /// An open game: the teams at [winners] knew the answer, and score what it
  /// was worth when revealed.
  void award(Set<int> winners) {
    final points = worth;
    for (final i in winners) {
      setup.teams[i].score += points;
    }
    earned = winners.isEmpty ? 0 : points;
    advance();
  }

  /// On to the next item and, taking turns, the next team.
  void advance() {
    if (!setup.open) turn = (turn + 1) % setup.teams.length;
    _next();
    notifyListeners();
  }

  /// The teams from first to last.
  List<GameTeam> get standings =>
      setup.teams.toList()..sort((a, b) => b.score.compareTo(a.score));
}
