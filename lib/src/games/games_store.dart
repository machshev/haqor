import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color, Colors;

import '../app_settings.dart';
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

  /// The chapter questions, in the Bible's order: the signed-off ones, and
  /// in admin mode the drafts too.
  List<QuizQuestionEntry> get chapterQuiz => [
    for (final q in _games?.chapterQuiz ?? const <QuizQuestionEntry>[])
      if (q.signedOff || adminModeChanges.value) q,
  ];
  List<RiddleEntry> get riddles => _games?.riddles ?? const [];
  List<GameVerseEntry> get verses => _games?.verses ?? const [];
  List<GameEventEntry> get events => _games?.events ?? const [];
  List<GamePlaceEntry> get places => _games?.places ?? const [];
  List<FamilyQuestionEntry> get family => _games?.family ?? const [];
  List<SayingEntry> get sayings => _games?.sayings ?? const [];
  List<GamePromiseEntry> get promises => _games?.promises ?? const [];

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
      try {
        request.sendSignalToRust();
      } on ArgumentError {
        // No Rust library loaded (a widget test of the reader): no games.
      }
    }
  }

  /// Holds [games], as a reply from Rust does.
  void set(Games games) {
    _games = games;
    // The chapters' places borrow wrong names from the grades' places.
    for (final reply in _placeReplies.values) {
      _chapterPlaces[(reply.book, reply.chapter, reply.lastChapter)] =
          chapterPlaceQuestions(reply, places);
    }
    notifyListeners();
  }

  /// Questions in the selected range around [chapter], in Bible order.
  List<QuizQuestionEntry> chapterQuestions(
    QuizChapter chapter, {
    ChapterScope scope = ChapterScope.chapter,
  }) {
    final (first, last) = scope.range(chapter);
    return [
      for (final q in chapterQuiz)
        if (q.book == chapter.book && q.chapter >= first && q.chapter <= last)
          q,
    ];
  }

  /// The chapters with questions, by book (Haqor's numbering), each
  /// book's in order.
  Map<int, List<int>> get quizChapters {
    final out = <int, List<int>>{};
    for (final q in chapterQuiz) {
      final chapters = out.putIfAbsent(q.book, () => []);
      if (!chapters.contains(q.chapter)) chapters.add(q.chapter);
    }
    return out;
  }

  /// Whether [book] [chapter] has questions for any grade.
  bool hasChapterQuiz(int book, int chapter) =>
      chapterQuiz.any((q) => q.book == book && q.chapter == chapter);

  String gradeTitle(String key) =>
      grades.where((g) => g.key == key).firstOrNull?.title ?? key;

  /// Stands in for the signal asking for a chapter's places, for tests.
  void Function(GetChapterPlaces)? sendPlacesRequest;

  StreamSubscription<dynamic>? _placesSub;
  final Map<(int, int, int), List<GamePlaceEntry>> _chapterPlaces = {};
  final Set<(int, int, int)> _asked = {};

  /// The replies as they came, to be made questions of again when the
  /// games arrive after them.
  final Map<(int, int, int), ChapterPlaces> _placeReplies = {};

  /// The selected chapters' places, or null while the range is loading.
  List<GamePlaceEntry>? chapterPlaces(
    QuizChapter chapter, {
    ChapterScope scope = ChapterScope.chapter,
  }) {
    final (first, last) = scope.range(chapter);
    final at = (chapter.book, first, last);
    final have = _chapterPlaces[at];
    if (have != null || !_asked.add(at)) return have;
    final request = GetChapterPlaces(
      requestId: 0,
      book: chapter.book,
      chapter: first,
      lastChapter: last,
    );
    final send = sendPlacesRequest;
    if (send != null) {
      send(request);
    } else {
      try {
        _placesSub ??= ChapterPlaces.rustSignalStream.listen(
          (pack) => setChapterPlaces(pack.message),
        );
        request.sendSignalToRust();
      } on ArgumentError {
        // No Rust library loaded (a widget test): no places.
        _chapterPlaces[at] = const [];
      }
    }
    return _chapterPlaces[at];
  }

  /// Holds a chapter's [places], as a reply from Rust does.
  void setChapterPlaces(ChapterPlaces places) {
    final at = (places.book, places.chapter, places.lastChapter);
    // The reader also requests ranges on the shared signal stream.
    if (places.chapter != places.lastChapter && !_asked.contains(at)) return;
    _placeReplies[at] = places;
    _chapterPlaces[at] = chapterPlaceQuestions(places, this.places);
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _placesSub?.cancel();
    super.dispose();
  }
}

/// The chapter a quiz is drawn from, or with [chapter] 0 the whole book.
@immutable
class QuizChapter {
  const QuizChapter(this.book, [this.chapter = 0]);

  /// Haqor's number of the book.
  final int book;
  final int chapter;

  @override
  bool operator ==(Object other) =>
      other is QuizChapter && other.book == book && other.chapter == chapter;

  @override
  int get hashCode => Object.hash(book, chapter);
}

/// How far to look around the selected chapter for questions or places.
enum ChapterScope {
  chapter(0),
  nearby(1),
  wider(3),
  book(null);

  const ChapterScope(this.radius);
  final int? radius;

  (int, int) range(QuizChapter anchor) {
    final end = kVerseCounts[anchor.book - 1].length;
    final n = radius;
    if (n == null || anchor.chapter == 0) return (1, end);
    return (math.max(1, anchor.chapter - n), math.min(end, anchor.chapter + n));
  }
}

enum GameKind {
  quiz('Bible quiz'),
  riddle('Who am I?'),
  verse('Where is it from?'),
  order('Put it in order'),
  map('Where in the land?'),
  promise('Promise and fulfilment'),
  finish('Finish the verse'),
  family('Who was whose?'),
  saying('Who said it?');

  const GameKind(this.title);
  final String title;

  /// Whether its items are drawn from the categories.
  bool get categorised => this == quiz || this == riddle || this == saying;
}

/// A question answered by choosing from a few: "who said it?", "who was
/// whose?", "promise and fulfilment", and the youngest's places.
class ChoiceItem {
  const ChoiceItem({
    required this.prompt,
    required this.answer,
    required this.choices,
    this.quote = '',
    this.passage,
    this.refs = const [],
    this.note = '',
    this.choicePassages = const {},
  });

  /// The question: "Who said it?", "Who was Isaac's father?", a promise.
  final String prompt;

  /// Words shown large under the question: what was said.
  final String quote;

  /// Verses shown under the question: the promise's.
  final PassageSpan? passage;

  final String answer;
  final List<String> choices;

  /// The verses that give the answer, shown with it.
  final List<PassageSpan> refs;
  final String note;

  /// The choices that are passages, each with its verses: shown by its
  /// reference and the start of its English.
  final Map<String, PassageSpan> choicePassages;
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

enum TeamColor {
  red('Red', Colors.red),
  blue('Blue', Colors.blue),
  green('Green', Colors.green),
  yellow('Yellow', Colors.amber),
  purple('Purple', Colors.purple),
  orange('Orange', Colors.orange);

  const TeamColor(this.label, this.paint);
  final String label;
  final Color paint;
}

enum TeamNames {
  color('Color', []),
  apostle('Apostle', ['Peter', 'Andrew', 'James', 'John', 'Philip', 'Thomas']),
  animal('Bible animal', [
    'Lions',
    'Doves',
    'Eagles',
    'Lambs',
    'Camels',
    'Ravens',
  ]),
  place('Bible place', [
    'Jerusalem',
    'Bethlehem',
    'Nazareth',
    'Jericho',
    'Cana',
    'Hebron',
  ]);

  const TeamNames(this.label, this.names);
  final String label;
  final List<String> names;
}

/// A team, or the one player of a solo game.
class GameTeam {
  GameTeam({
    required this.name,
    required this.grade,
    this.color = TeamColor.red,
    this.customName = true,
  });

  String name;
  String grade;
  TeamColor color;
  bool customName;
  int score = 0;

  GameTeam fresh() =>
      GameTeam(name: name, grade: grade, color: color, customName: customName);
}

/// Counts by increasing difficulty, with one target per independent player.
/// An open riddle has just one player, regardless of the number of teams.
class GradePool {
  GradePool(this.counts, this.targets, {this.allTopics = const {}});

  final Set<String> allTopics;

  final Map<String, int> counts;
  final List<String> targets;
  late final _grades = counts.keys.toList();
  late final _ranks = targets.map(_grades.indexOf).toList();

  bool hasEligible(String grade) =>
      _grades.take(_grades.indexOf(grade) + 1).any((g) => counts[g]! > 0);

  int get total => counts.values.fold(0, (a, b) => a + b);

  // Every prefix of younger players must fit in the same prefix of decks.
  late final int maxRounds = _limit();
  int _limit() {
    var available = 0;
    var limit = total;
    for (var g = 0; g < _grades.length; g++) {
      available += counts[_grades[g]]!;
      final players = _ranks.where((r) => r <= g).length;
      if (players > 0) limit = math.min(limit, available ~/ players);
    }
    return limit;
  }

  late final int exactRounds = targets
      .map((grade) => counts[grade]! ~/ targets.where((g) => g == grade).length)
      .reduce(math.min);

  bool borrows(int rounds) => rounds > exactRounds;

  /// Take the highest usable grades first, keeping the total distance minimal.
  /// Then exchange questions to reduce the sum of squared team shortfalls.
  List<List<String>> allocate(int rounds, math.Random random) {
    if (rounds > maxRounds) throw ArgumentError.value(rounds, 'rounds');
    final left = counts.values.toList();
    final shares = [for (final _ in targets) List.filled(left.length, 0)];
    final gaps = List.filled(targets.length, 0);
    final order = List.generate(targets.length, (i) => i)..shuffle(random);
    order.sort((a, b) => _ranks[b].compareTo(_ranks[a]));
    for (final i in order) {
      var need = rounds;
      for (var g = _ranks[i]; g >= 0 && need > 0; g--) {
        final take = math.min(need, left[g]);
        shares[i][g] = take;
        left[g] -= take;
        need -= take;
        gaps[i] += take * (_ranks[i] - g);
      }
    }

    // A swap by d levels helps exactly when the gap difference exceeds d.
    // Batch identical swaps up to the midpoint for large decks.
    bool improved;
    do {
      improved = false;
      for (final i in order) {
        for (final j in order) {
          if (gaps[i] <= gaps[j] + 1) continue;
          for (var hi = math.min(_ranks[i], _ranks[j]); hi > 0; hi--) {
            for (var lo = 0; lo < hi && shares[j][hi] > 0; lo++) {
              final d = hi - lo;
              final diff = gaps[i] - gaps[j];
              if (diff <= d || shares[i][lo] == 0) continue;
              final take = math.min(
                math.min(shares[i][lo], shares[j][hi]),
                (diff + d) ~/ (2 * d),
              );
              shares[i][lo] -= take;
              shares[i][hi] += take;
              shares[j][hi] -= take;
              shares[j][lo] += take;
              gaps[i] -= take * d;
              gaps[j] += take * d;
              improved = true;
            }
          }
        }
      }
    } while (improved);
    return [
      for (final share in shares)
        [for (final (g, n) in share.indexed) ...List.filled(n, _grades[g])]
          ..shuffle(random),
    ];
  }
}

/// What a game is set up to be.
class GameSetup {
  GameSetup({
    required this.kind,
    required this.teams,
    this.teamNames = TeamNames.color,
    required this.rounds,
    this.style = RiddleStyle.turns,
    this.openGrade,
    this.categories = const {},
    this.verseSource = VerseSource.known,
    this.verseLevel = VerseLevel.book,
    this.chapter,
    this.quizScope = ChapterScope.chapter,
    this.placeChapter,
    this.placeScope = ChapterScope.chapter,
    this.chapterPlaces,
  });

  final GameKind kind;

  /// One for a solo game.
  final List<GameTeam> teams;
  final TeamNames teamNames;

  /// Questions per team, or riddles in all for an [RiddleStyle.open] game.
  final int rounds;
  final RiddleStyle style;

  /// The grade of an open game's riddles, which every team shares.
  final String? openGrade;

  /// The categories drawn from; empty for all.
  final Set<String> categories;

  final VerseSource verseSource;
  final VerseLevel verseLevel;

  /// For the quiz, the chapter its questions are on; null for the topical
  /// quiz, drawn from [categories].
  final QuizChapter? chapter;
  final ChapterScope quizScope;

  /// For "where in the land?", the chapter its places are named in, and
  /// those places (see [chapterPlaceQuestions]), which every grade plays;
  /// null for the grades' own places.
  final QuizChapter? placeChapter;
  final ChapterScope placeScope;
  final List<GamePlaceEntry>? chapterPlaces;

  List<String> get targets => open
      ? [openGrade ?? teams.first.grade]
      : [for (final t in teams) t.grade];

  /// The same filtered decks drive the setup limit and the scheduled draws.
  GradePool? gradePool(GamesStore store) {
    final players = targets;
    final highest = players.map(store.gradeRank).reduce(math.max);
    final counts = {for (final g in store.grades.take(highest + 1)) g.key: 0};
    if (!players.every(counts.containsKey)) return null;
    final unfiltered = <String, int>{};
    void add(String grade, [String? category]) {
      if (!counts.containsKey(grade)) return;
      unfiltered[grade] = (unfiltered[grade] ?? 0) + 1;
      if (category == null ||
          categories.isEmpty ||
          categories.contains(category)) {
        counts[grade] = counts[grade]! + 1;
      }
    }

    switch (kind) {
      case GameKind.quiz:
        if (chapter == null) {
          for (final q in store.quiz) {
            add(q.grade, q.category);
          }
        } else {
          for (final q in store.chapterQuestions(chapter!, scope: quizScope)) {
            add(q.grade);
          }
        }
      case GameKind.riddle:
        for (final r in store.riddles) {
          add(r.grade, r.category);
        }
      case GameKind.saying:
        for (final s in store.sayings) {
          add(s.grade, s.category);
        }
      case GameKind.family:
        for (final f in store.family) {
          add(f.grade);
        }
      case GameKind.map:
        if (placeChapter != null || chapterPlaces != null) return null;
        for (final p in store.places) {
          add(p.grade);
        }
      case GameKind.verse:
      case GameKind.finish:
        if (kind == GameKind.verse && verseSource == VerseSource.anywhere) {
          return null;
        }
        for (final v in store.verses) {
          add(v.grade);
        }
        if (kind == GameKind.finish) {
          counts.updateAll((_, n) => n < 4 ? 0 : n);
        }
      case GameKind.order:
      case GameKind.promise:
        return null;
    }
    final selected = GradePool(counts, players);
    if (kind == GameKind.verse) {
      // Players without any eligible known verse draw randomly as before.
      final listed = players.where(selected.hasEligible).toList();
      return listed.isEmpty ? null : GradePool(counts, listed);
    }
    // Prefer lower grades in the chosen topics. Only use the all-topic
    // fallback if the selection cannot supply even one complete round.
    if (!kind.categorised || categories.isEmpty || selected.maxRounds > 0) {
      return selected;
    }
    final fallback = {
      for (final g in players)
        if (counts[g] == 0 && (unfiltered[g] ?? 0) > 0) g,
    };
    return GradePool(
      {
        for (final g in counts.keys)
          g: fallback.contains(g) ? unfiltered[g]! : counts[g]!,
      },
      players,
      allTopics: fallback,
    );
  }

  bool get solo => teams.length == 1;

  /// Whether every team calls out answers to the same riddle.
  bool get open => kind == GameKind.riddle && style == RiddleStyle.open;
}

/// "Who was Isaac's father?"
String familyQuestion(FamilyQuestionEntry f) {
  final whose = f.person.endsWith('s') ? "${f.person}'" : "${f.person}'s";
  return 'Who was $whose ${f.relation}?';
}

/// A place's names to choose between: its own wrong ones, or else the
/// grade's other answers.
List<String> placeChoices(
  GamePlaceEntry p,
  List<GamePlaceEntry> all,
  math.Random random,
) {
  final wrong = p.wrong.isNotEmpty
      ? p.wrong.toList()
      : {
          for (final o in all)
            if (o.grade == p.grade &&
                o.answer.toLowerCase() != p.answer.toLowerCase())
              o.answer,
        }.toList();
  wrong.shuffle(random);
  return [p.answer, ...wrong.take(3)]..shuffle(random);
}

/// Kilometres between two points on the earth, along its surface.
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// The most any round of any game scores, at every grade. The older have
/// more to place, more clues or a pin to drop where the younger choose, so
/// rounds score a share of this rather than a point a step, and no grade
/// earns more for being given more.
const kRoundPointsMost = 5;

/// [got] of [most] as a share of [kRoundPointsMost]: rounded down, but at
/// least one for anything, and all of it only for all.
int sharePoints(int got, int most) {
  if (most <= 0 || got <= 0) return 0;
  if (got >= most) return kRoundPointsMost;
  return (kRoundPointsMost * got ~/ most).clamp(1, kRoundPointsMost - 1);
}

/// The indexes into [order] of a longest run, not necessarily side by side,
/// that rises: the most events already in order among themselves. A lone
/// event is in order with nothing, so fewer than two is none.
List<int> longestInOrder(List<int> order) {
  final n = order.length;
  final length = List.filled(n, 1);
  final previous = List.filled(n, -1);
  var best = n == 0 ? -1 : 0;
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < i; j++) {
      if (order[j] < order[i] && length[j] + 1 > length[i]) {
        length[i] = length[j] + 1;
        previous[i] = j;
      }
    }
    if (length[i] > length[best]) best = i;
  }
  if (best < 0 || length[best] < 2) return const [];
  final run = <int>[];
  for (var i = best; i >= 0; i = previous[i]) {
    run.insert(0, i);
  }
  return run;
}

/// The most a map guess scores.
const kMapPointsMost = kRoundPointsMost;

/// The points a map guess [km] off the place scores at grade [rank]: five
/// on it, then fewer out to one at 50 km. The younger have more room.
int mapPoints(double km, int rank) {
  final room = rank <= 1 ? 2.5 : (rank == 2 ? 1.5 : 1.0);
  const reach = [2.0, 5.0, 12.0, 25.0, 50.0];
  if (km <= 0) return kMapPointsMost;
  for (final (i, d) in reach.indexed) {
    if (km <= d * room) return kMapPointsMost - i;
  }
  return 0;
}

/// How far from [p] a guess counts as on it: a town's own ground, the banks
/// of a river and the slopes of a mountain; nothing beyond an outline.
double placeSlackKm(GamePlaceEntry p) {
  if (p.area.isNotEmpty) return 0;
  return switch (p.kind) {
    'river' || 'stream' || 'wadi' => 3,
    'mountain' || 'hill' || 'mountain range' => 3,
    // A sea or a land without an outline, marked by one point in it.
    'body of water' || 'region' => 25,
    _ => 1.5,
  };
}

/// Kilometres from a guess to [p]: none inside its outline; else to the
/// nearest point of its outline or course, or to its position.
double placeDistanceKm(GamePlaceEntry p, double latitude, double longitude) {
  if (p.area.isNotEmpty) {
    if (insideRings(p.area, longitude, latitude)) return 0;
    return _nearestKm(p.area, latitude, longitude, closed: true);
  }
  if (p.line.isNotEmpty) {
    return _nearestKm(p.line, latitude, longitude, closed: false);
  }
  return distanceKm(latitude, longitude, p.latitude, p.longitude);
}

/// Whether a point lies within rings of longitude, latitude pairs, by the
/// even-odd rule over them all.
bool insideRings(List<List<double>> rings, double longitude, double latitude) {
  var inside = false;
  for (final r in rings) {
    final n = r.length ~/ 2;
    for (var i = 0; i < n; i++) {
      final x0 = r[2 * i], y0 = r[2 * i + 1];
      final j = (i + 1) % n;
      final x1 = r[2 * j], y1 = r[2 * j + 1];
      if ((y0 > latitude) != (y1 > latitude) &&
          longitude < x0 + (latitude - y0) / (y1 - y0) * (x1 - x0)) {
        inside = !inside;
      }
    }
  }
  return inside;
}

/// Kilometres from a point to the nearest point of [parts]' segments, on a
/// flat map about the point: near enough over a few hundred kilometres.
double _nearestKm(
  List<List<double>> parts,
  double latitude,
  double longitude, {
  required bool closed,
}) {
  final kx = 111.32 * math.cos(latitude * math.pi / 180), ky = 110.57;
  var best = double.infinity;
  for (final part in parts) {
    final n = part.length ~/ 2;
    if (n == 0) continue;
    final segments = closed ? n : n - 1;
    for (var i = 0; i < math.max(segments, 1); i++) {
      final j = (i + 1) % n;
      final ax = (part[2 * i] - longitude) * kx;
      final ay = (part[2 * i + 1] - latitude) * ky;
      final bx = (part[2 * j] - longitude) * kx;
      final by = (part[2 * j + 1] - latitude) * ky;
      final dx = bx - ax, dy = by - ay;
      final len = dx * dx + dy * dy;
      final t = len == 0 ? 0.0 : ((-ax * dx - ay * dy) / len).clamp(0.0, 1.0);
      final px = ax + t * dx, py = ay + t * dy;
      best = math.min(best, math.sqrt(px * px + py * py));
    }
  }
  return best;
}

/// A verse split in two to finish: the words shown and the rest, about
/// half way, at a pause if there is one near. Null for a verse too short.
(String, String)? splitVerse(String text) {
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length < 6) return null;
  final middle = words.length ~/ 2;
  var at = middle;
  // The pause nearest the middle, within a third of the verse either way.
  final reach = math.max(1, words.length ~/ 3);
  for (var d = 0; d <= reach; d++) {
    for (final i in [middle - d, middle + d]) {
      if (i >= 2 &&
          i <= words.length - 2 &&
          RegExp(r'[,;:]$').hasMatch(words[i - 1])) {
        at = i;
        d = reach + 1;
        break;
      }
    }
  }
  return (words.take(at).join(' '), words.skip(at).join(' '));
}

/// A key for [p], as a choice between passages.
String passageKey(PassageSpan p) =>
    '${p.book}.${p.chapter}.${p.verse}-${p.lastChapter}.${p.lastVerse}';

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
      _placeDeck = GameDeck(
        setup.chapterPlaces ?? store.places,
        (p) => p.grade,
        random ?? math.Random(),
      ),
      _familyDeck = GameDeck(
        store.family,
        (f) => f.grade,
        random ?? math.Random(),
      ),
      _sayingDeck = GameDeck(
        _within(
          store.sayings,
          setup.categories,
          (s) => s.category,
          (s) => s.grade,
        ),
        (s) => s.grade,
        random ?? math.Random(),
      ),
      _promiseDeck = GameDeck(
        {for (final p in store.promises) p.prophecy}.toList(),
        (_) => '',
        random ?? math.Random(),
      ),
      _verseDeck = GameDeck(
        store.verses,
        (v) => v.grade,
        random ?? math.Random(),
      ),
      _quizDeck = GameDeck(
        setup.chapter == null
            ? _within(
                store.quiz,
                setup.categories,
                (q) => q.category,
                (q) => q.grade,
              )
            : store.chapterQuestions(setup.chapter!, scope: setup.quizScope),
        (q) => q.grade,
        random ?? math.Random(),
      ),
      _riddleDeck = GameDeck(
        _within(
          store.riddles,
          setup.categories,
          (r) => r.category,
          (r) => r.grade,
        ),
        (r) => r.grade,
        random ?? math.Random(),
      ) {
    final pool = setup.gradePool(store);
    if (pool != null &&
        setup.rounds <= pool.maxRounds &&
        pool.borrows(setup.rounds)) {
      final plan = pool.allocate(setup.rounds, _random).iterator;
      _schedule = [
        for (final target in setup.targets)
          if (pool.hasEligible(target) && plan.moveNext())
            plan.current
          else
            List.filled(setup.rounds, target),
      ];
    }
    _next();
  }

  List<List<String>>? _schedule;

  /// Fall back to every topic only for grades with no matching items.
  static List<T> _within<T>(
    List<T> items,
    Set<String> categories,
    String Function(T) categoryOf,
    String Function(T) gradeOf,
  ) {
    if (categories.isEmpty) return items;
    final covered = {
      for (final item in items)
        if (categories.contains(categoryOf(item))) gradeOf(item),
    };
    return [
      for (final item in items)
        if (!covered.contains(gradeOf(item)) ||
            categories.contains(categoryOf(item)))
          item,
    ];
  }

  final GameSetup setup;
  final math.Random _random;
  final List<RiddleEntry> _riddles;
  final GameDeck<QuizQuestionEntry> _quizDeck;
  final GameDeck<RiddleEntry> _riddleDeck;
  final GamesStore _store;
  final GameDeck<GameVerseEntry> _verseDeck;
  final GameDeck<GamePlaceEntry> _placeDeck;
  final GameDeck<FamilyQuestionEntry> _familyDeck;
  final GameDeck<SayingEntry> _sayingDeck;
  final GameDeck<int> _promiseDeck;

  /// A question answered from a few choices; see [ChoiceItem].
  ChoiceItem? item;

  /// "Put it in order": the events drawn, as the player has them; and each
  /// one's place in the grade's order, to check them by.
  List<GameEventEntry> arrangement = const [];
  final Map<String, int> _eventOrder = {};

  /// "Where in the land?" on the map: the place, and where it was guessed.
  GamePlaceEntry? place;
  (double, double)? pin;
  double? distance;

  /// "Finish the verse": the verse, then three others whose endings are
  /// offered with its own.
  List<PassageSpan> finish = const [];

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
      played > total ||
      (question == null &&
          riddle == null &&
          passage == null &&
          item == null &&
          arrangement.isEmpty &&
          place == null &&
          finish.isEmpty);
  GameTeam get team => setup.teams[turn];

  /// The grade the item is drawn from.
  String get grade {
    final schedule = _schedule;
    if (schedule == null || played > total) {
      return setup.open ? (setup.openGrade ?? team.grade) : team.grade;
    }
    return schedule[turn][(played - 1) ~/ schedule.length];
  }

  /// What the item can now earn, out of [kRoundPointsMost]: a riddle, its
  /// share for the clues still hidden and the last; a verse, a point less
  /// for the hint.
  int get worth => passage != null
      ? kRoundPointsMost - (context ? 1 : 0)
      : riddle == null
      ? kRoundPointsMost
      : sharePoints(riddle!.clues.length - revealed + 1, riddle!.clues.length);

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
    item = null;
    arrangement = const [];
    inOrder = const {};
    place = null;
    pin = null;
    distance = null;
    finish = const [];
    if (played > total) return;
    final rank = _store.gradeRank(grade);
    switch (setup.kind) {
      case GameKind.order:
        _drawEvents(rank);
        return;
      case GameKind.map:
        final p = _placeDeck.draw(
          setup.chapterPlaces == null ? grade : kChapterPlaceGrade,
        );
        if (p == null) return;
        if (rank == 0) {
          item = ChoiceItem(
            prompt: p.question,
            answer: p.answer,
            choices: placeChoices(
              p,
              setup.chapterPlaces ?? _store.places,
              _random,
            ),
            refs: p.refs,
            note: p.note,
          );
        } else {
          place = p;
        }
        return;
      case GameKind.family:
        final f = _familyDeck.draw(grade);
        if (f == null) return;
        item = ChoiceItem(
          prompt: familyQuestion(f),
          answer: f.answer,
          choices: [f.answer, ...(f.wrong.toList()..shuffle(_random)).take(3)]
            ..shuffle(_random),
          refs: f.refs,
          note: f.note,
        );
        return;
      case GameKind.saying:
        final s = _sayingDeck.draw(grade);
        if (s == null) return;
        item = ChoiceItem(
          prompt: 'Who said it?',
          quote: s.quote,
          answer: s.speaker,
          choices: [s.speaker, ...(s.wrong.toList()..shuffle(_random)).take(3)]
            ..shuffle(_random),
          refs: s.refs,
          note: s.note,
        );
        return;
      case GameKind.promise:
        item = _drawPromise(rank);
        return;
      case GameKind.finish:
        _drawFinish();
        return;
      case GameKind.quiz || GameKind.riddle || GameKind.verse:
    }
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

  /// The quiz or a [ChoiceItem]: [answer] chosen. A right one scores all
  /// [kRoundPointsMost].
  void choose(String answer) {
    final right = question?.answer ?? item?.answer;
    if (done || right == null) return;
    settle(answer, answer == right);
  }

  /// [answer] chosen, [right] or not: a right one scores all
  /// [kRoundPointsMost].
  void settle(String answer, bool right) {
    if (done) return;
    chosen = answer;
    done = true;
    earned = right ? kRoundPointsMost : 0;
    team.score += earned;
    notifyListeners();
  }

  void _drawEvents(int rank) {
    final all = _store.events.where((e) => e.grade == grade).toList();
    final count = math.min(all.length, rank == 0 ? 3 : (rank == 1 ? 4 : 5));
    if (count < 2) return;
    // The older choose from events nearer together, harder to tell apart.
    final window = math.min(
      all.length,
      rank >= 3 ? 12 : (rank == 2 ? 25 : all.length),
    );
    final start = _random.nextInt(all.length - window + 1);
    final drawn = (all.sublist(
      start,
      start + window,
    )..shuffle(_random)).take(count).toList();
    _eventOrder
      ..clear()
      ..addAll({for (final e in drawn) e.key: all.indexOf(e)});
    do {
      drawn.shuffle(_random);
    } while (_inOrder(drawn));
    arrangement = drawn;
  }

  bool _inOrder(List<GameEventEntry> events) {
    for (var i = 1; i < events.length; i++) {
      if (_eventOrder[events[i - 1].key]! > _eventOrder[events[i].key]!) {
        return false;
      }
    }
    return true;
  }

  /// "Put it in order": the events in the order they happened.
  List<GameEventEntry> get eventsInOrder =>
      arrangement.toList()
        ..sort((a, b) => _eventOrder[a.key]!.compareTo(_eventOrder[b.key]!));

  /// "Put it in order": the event at [from] moved to [to], as a reorderable
  /// list reports it.
  void moveEvent(int from, int to) {
    if (done) return;
    final list = arrangement.toList();
    final e = list.removeAt(from);
    list.insert(to > from ? to - 1 : to, e);
    arrangement = list;
    notifyListeners();
  }

  /// "Put it in order", once checked: the keys of the most events the player
  /// had in the right order among themselves, whatever their places.
  Set<String> inOrder = const {};

  /// "Put it in order": checked, scored by the share of the events in order
  /// among themselves ([inOrder], [sharePoints]). One event out of place
  /// leaves the rest in order: `5 1 2 3 4` has four of five.
  void checkOrder() {
    if (done || arrangement.isEmpty) return;
    inOrder = longestInOrder([
      for (final e in arrangement) _eventOrder[e.key]!,
    ]).map((i) => arrangement[i].key).toSet();
    earned = sharePoints(inOrder.length, arrangement.length);
    done = true;
    team.score += earned;
    notifyListeners();
  }

  /// "Where in the land?": longitude, latitude corners round all the
  /// grade's places, for a first view of the map that gives none away. A
  /// chapter's few places are shown with the whole land round them, so the
  /// view does not point to them.
  List<double> get placeBounds {
    const land = [34.2, 29.5, 36.4, 33.5];
    final chapter = setup.chapterPlaces;
    if (chapter != null) {
      return [
        chapter.map((p) => p.longitude).fold(land[0], math.min),
        chapter.map((p) => p.latitude).fold(land[1], math.min),
        chapter.map((p) => p.longitude).fold(land[2], math.max),
        chapter.map((p) => p.latitude).fold(land[3], math.max),
      ];
    }
    final ps = _store.places.where((p) => p.grade == grade);
    if (ps.isEmpty) return land;
    return [
      ps.map((p) => p.longitude).reduce(math.min),
      ps.map((p) => p.latitude).reduce(math.min),
      ps.map((p) => p.longitude).reduce(math.max),
      ps.map((p) => p.latitude).reduce(math.max),
    ];
  }

  /// "Where in the land?": the map tapped at [latitude], [longitude].
  void placePin(double latitude, double longitude) {
    if (done || place == null) return;
    pin = (latitude, longitude);
    notifyListeners();
  }

  /// "Where in the land?": the pin settled on, scored by how far it is off
  /// the place: a town by the distance from it, a river from its course, a
  /// land or sea from its outline, none inside it. A sea without an outline
  /// takes any guess [onWater] near its mark.
  void confirmPin({bool onWater = false}) {
    if (done || place == null || pin == null) return;
    final p = place!;
    var km = placeDistanceKm(p, pin!.$1, pin!.$2);
    if (p.kind == 'body of water' && p.area.isEmpty && onWater && km < 150) {
      km = 0;
    }
    distance = math.max(0, km - placeSlackKm(p));
    earned = mapPoints(distance!, _store.gradeRank(grade));
    done = true;
    team.score += earned;
    notifyListeners();
  }

  ChoiceItem? _drawPromise(int rank) {
    final id = _promiseDeck.draw('');
    if (id == null) return null;
    final rows = _store.promises.where((p) => p.prophecy == id).toList();
    final p = rows[_random.nextInt(rows.length)];
    final right = passageKey(p.fulfilment);
    // The oldest choose between fulfilments of promises of the same theme.
    final others = _store.promises
        .where((o) => o.prophecy != id && passageKey(o.fulfilment) != right)
        .toList();
    final kin = others
        .where((o) => o.theme.isNotEmpty && o.theme == p.theme)
        .toList();
    final pool =
        rank >= 3 && {for (final o in kin) passageKey(o.fulfilment)}.length >= 3
        ? kin
        : others;
    pool.shuffle(_random);
    final wrong = <String, PassageSpan>{};
    final fulfilsThis = {for (final r in rows) passageKey(r.fulfilment)};
    for (final o in pool) {
      final k = passageKey(o.fulfilment);
      if (fulfilsThis.contains(k) || wrong.containsKey(k)) continue;
      wrong[k] = o.fulfilment;
      if (wrong.length == 3) break;
    }
    return ChoiceItem(
      prompt: p.title,
      passage: p.passage,
      answer: right,
      choices: [right, ...wrong.keys]..shuffle(_random),
      refs: [p.fulfilment],
      choicePassages: {right: p.fulfilment, ...wrong},
    );
  }

  void _drawFinish() {
    // A grade without well-known verses finishes everyone's.
    final own = _store.verses.where((v) => v.grade == grade).toList();
    final from = own.isNotEmpty ? own : _store.verses.toList();
    if (from.length < 4) return;
    final v = _verseDeck.draw(own.isNotEmpty ? grade : from.first.grade);
    final pick = own.isNotEmpty || v == null
        ? v
        : from[_random.nextInt(from.length)];
    if (pick == null) return;
    final others = from.where((o) => o != pick).toList()..shuffle(_random);
    PassageSpan first(PassageSpan p) => PassageSpan(
      book: p.book,
      chapter: p.chapter,
      verse: p.verse,
      lastChapter: p.chapter,
      lastVerse: p.verse,
    );
    finish = [
      first(pick.passage),
      for (final o in others.take(3)) first(o.passage),
    ];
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

  /// The verse placed as closely as it will be: two for each step right,
  /// one for one off, as a share of [kRoundPointsMost] (all of it placed as
  /// closely as the game asks), a point less if the hint was shown.
  void _placedAll() {
    done = true;
    final steps = switch (setup.verseLevel) {
      VerseLevel.book => 1,
      VerseLevel.chapter => 2,
      VerseLevel.verse => 3,
    };
    earned = math.max(0, sharePoints(_placed, 2 * steps) - (context ? 1 : 0));
    team.score += earned;
    notifyListeners();
  }

  /// "Where is it from?": show the next verse too, for a point less.
  void showContext() {
    if (done || passage == null) return;
    context = true;
    notifyListeners();
  }

  /// The riddle: another clue, worth a smaller share.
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

/// The grade a chapter's places are drawn under: every grade plays them.
const kChapterPlaceGrade = '';

/// The most verses a chapter place shows with its answer.
const _maxPlaceRefs = 3;

/// "Where in the land?" asks once for each place in the selected chapters
/// whose site is known (not Haqor's own estimate, nor a doubtful
/// identification), one to a name. The wrong names to choose between are
/// the chapter's other places, made up to three from [others] (the grades'
/// places) when it names fewer.
List<GamePlaceEntry> chapterPlaceQuestions(
  ChapterPlaces chapter,
  List<GamePlaceEntry> others,
) {
  bool known(PlaceLocationEntry l) =>
      !l.estimated && (l.confidence < 0 || l.confidence >= 500);
  final seen = <String>{};
  final kept = [
    for (final p in chapter.places)
      if (known(p.location) && seen.add(p.place.name.toLowerCase())) p,
  ];
  final names = [for (final p in kept) p.place.name];
  return [
    for (final p in kept)
      GamePlaceEntry(
        key: p.place.key,
        grade: kChapterPlaceGrade,
        question: 'Where is ${p.place.name}?',
        answer: p.place.name,
        place: p.place.key,
        latitude: p.location.latitude,
        longitude: p.location.longitude,
        kind: p.location.kind,
        area: p.location.area,
        line: p.location.line,
        wrong: () {
          // For a large range let placeChoices draw from the shared deck
          // instead of caching every other name on every question.
          if (names.length >= 4) return const <String>[];
          final wrong = [
            for (final n in names)
              if (n != p.place.name) n,
          ];
          for (final o in others) {
            if (wrong.length >= 3) break;
            final lower = o.answer.toLowerCase();
            if (seen.contains(lower) || wrong.contains(o.answer)) continue;
            wrong.add(o.answer);
          }
          return wrong;
        }(),
        refs: [
          for (final v in p.verses.take(_maxPlaceRefs))
            PassageSpan(
              book: chapter.book,
              chapter: v.chapter,
              verse: v.verse,
              lastChapter: v.chapter,
              lastVerse: v.verse,
            ),
        ],
        note: p.place.description,
      ),
  ];
}
