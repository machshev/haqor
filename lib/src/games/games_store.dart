import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../bindings/bindings.dart';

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
  riddle('Who am I?');

  const GameKind(this.title);
  final String title;
}

/// How teams play "who am I?": each its own riddle in turn, choosing from
/// answers, or one riddle for everyone, called out and then revealed.
enum RiddleStyle { turns, open }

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

  /// How many items have been played, this one included.
  int played = 0;

  /// The team whose turn it is; in an open game, every team's.
  int turn = 0;

  QuizQuestionEntry? question;
  RiddleEntry? riddle;
  List<String> choices = const [];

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
  bool get finished => played > total || (question == null && riddle == null);
  GameTeam get team => setup.teams[turn];

  /// The grade the item is drawn from.
  String get grade => setup.open ? (setup.openGrade ?? team.grade) : team.grade;

  /// What guessing the riddle now earns: a point for each clue still hidden,
  /// and one for the last.
  int get worth => riddle == null ? 0 : riddle!.clues.length - revealed + 1;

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
    if (played > total) return;
    if (setup.kind == GameKind.quiz) {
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
