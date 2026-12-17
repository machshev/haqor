import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../bible_data.dart';
import '../bindings/bindings.dart';
import '../verse_counts.dart';
import '../widgets/verse_text_cache.dart';
import 'game_verses.dart';
import '../widgets/apologetics_page.dart' show apologeticPassageLabel;
import 'games_store.dart';
import '../widgets/place_map.dart';

part 'more_game_cards.dart';

IconData gameIcon(GameKind k) => switch (k) {
  GameKind.quiz => Icons.quiz_outlined,
  GameKind.riddle => Icons.psychology_alt_outlined,
  GameKind.verse => Icons.format_quote_outlined,
  GameKind.order => Icons.sort,
  GameKind.map => Icons.place_outlined,
  GameKind.promise => Icons.handshake_outlined,
  GameKind.finish => Icons.short_text,
  GameKind.family => Icons.family_restroom,
  GameKind.saying => Icons.record_voice_over_outlined,
};

/// The setup a new game starts from: the last one played this session.
GameSetup? _lastSetup;

/// The preferred number of rounds before applying the current deck limit.
int _lastRounds = 10;

/// The games: a Bible quiz and "who am I?", graded by age, played alone or
/// with teams keeping score. Every answer shows the verses that give it.
class GamesPage extends StatefulWidget {
  const GamesPage({
    super.key,
    this.store,
    this.useEnglishBookNames = true,
    this.random,
    this.verseTexts,
    this.initialChapter,
    this.initialPlaceChapter,
    this.readerChapter,
  });

  /// Open on the quiz of this chapter, as the reader's menu does.
  final QuizChapter? initialChapter;

  /// Open on "where in the land?" drawn from this chapter's places, as the
  /// reader's menu does.
  final QuizChapter? initialPlaceChapter;

  /// The chapter being read, which a game on one chapter starts on.
  final QuizChapter? readerChapter;

  /// The games, by default the app's.
  final GamesStore? store;
  final bool useEnglishBookNames;

  /// For tests, a seeded source of the shuffles.
  final math.Random? random;

  /// For tests, where the answers' verses come from.
  final VerseTextCache? verseTexts;

  static Future<void> open(
    BuildContext context, {
    bool useEnglishBookNames = true,
    QuizChapter? chapter,
    QuizChapter? placeChapter,
    QuizChapter? readerChapter,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => GamesPage(
        useEnglishBookNames: useEnglishBookNames,
        initialChapter: chapter,
        initialPlaceChapter: placeChapter,
        readerChapter: readerChapter,
      ),
    ),
  );

  @override
  State<GamesPage> createState() => _GamesPageState();
}

class _GamesPageState extends State<GamesPage> {
  late final GamesStore _store = widget.store ?? GamesStore.instance;

  GameKind _kind = GameKind.quiz;
  bool _teamsMode = false;
  RiddleStyle _style = RiddleStyle.turns;
  String? _soloGrade;
  String? _openGrade;
  TeamNames _names = TeamNames.color;
  final List<GameTeam> _teams = [];
  Set<String> _categories = {};
  int _rounds = 10;
  VerseSource _verseSource = VerseSource.known;
  VerseLevel _verseLevel = VerseLevel.book;

  /// The chapter the quiz is drawn from; null for the topics.
  QuizChapter? _chapter;

  /// The chapter "where in the land?" draws its places from; null for the
  /// grades' own.
  QuizChapter? _placeChapter;

  @override
  void initState() {
    super.initState();
    _store.addListener(_changed);
    _store.load();
    final last = _lastSetup;
    if (last != null) {
      _kind = last.kind;
      _names = last.teamNames;
      _teamsMode = !last.solo;
      _style = last.style;
      _rounds = _lastRounds;
      _categories = last.categories.toSet();
      _openGrade = last.openGrade;
      _verseSource = last.verseSource;
      _verseLevel = last.verseLevel;
      _chapter = last.chapter;
      _placeChapter = last.placeChapter == null
          ? null
          : widget.readerChapter ?? last.placeChapter;
      if (last.solo) {
        _soloGrade = last.teams.first.grade;
      } else {
        _teams.addAll([for (final t in last.teams) t.fresh()]);
      }
    }
    final initial = widget.initialChapter;
    if (initial != null) {
      _kind = GameKind.quiz;
      _chapter = initial;
    }
    final places = widget.initialPlaceChapter;
    if (places != null) {
      _kind = GameKind.map;
      _placeChapter = places;
    }
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  /// The grade new players start at: the last chosen, or the youngest.
  String get _defaultGrade =>
      _soloGrade ?? _store.grades.firstOrNull?.key ?? 'little';

  void _ensureTeams() {
    while (_teams.length < 2) {
      _addTeam();
    }
  }

  void _addTeam() {
    final color = TeamColor.values.firstWhere(
      (c) => !_teams.any((t) => t.color == c),
    );
    _teams.add(
      GameTeam(
        name: _names == TeamNames.color
            ? '${color.label}s'
            : _names.names.firstWhere(
                (name) => !_teams.any((t) => t.name == name),
              ),
        grade: _teams.lastOrNull?.grade ?? _defaultGrade,
        color: color,
        customName: false,
      ),
    );
  }

  void _changeNames(TeamNames names) {
    _names = names;
    final available = names.names
        .where((name) => !_teams.any((t) => t.customName && t.name == name))
        .iterator;
    for (final team in _teams) {
      if (team.customName) continue;
      if (names == TeamNames.color) {
        team.name = '${team.color.label}s';
      } else if (available.moveNext()) {
        team.name = available.current;
      }
    }
  }

  void _changeColor(GameTeam team, TeamColor color) {
    void assign(GameTeam target, TeamColor next) {
      target.color = next;
      if (_names == TeamNames.color && !target.customName) {
        target.name = '${next.label}s';
      }
    }

    final other = _teams.where((t) => t.color == color).firstOrNull;
    if (other != null) assign(other, team.color);
    assign(team, color);
  }

  int _available(String grade, {bool allTopics = false}) {
    bool within(String c) =>
        allTopics || _categories.isEmpty || _categories.contains(c);
    return switch (_kind) {
      GameKind.verse => _store.verses.where((v) => v.grade == grade).length,
      GameKind.quiz when _chapter != null =>
        _store
            .chapterQuestions(_chapter!)
            .where((q) => q.grade == grade)
            .length,
      GameKind.quiz =>
        _store.quiz.where((q) => q.grade == grade && within(q.category)).length,
      GameKind.riddle =>
        _store.riddles
            .where((r) => r.grade == grade && within(r.category))
            .length,
      GameKind.saying =>
        _store.sayings
            .where((s) => s.grade == grade && within(s.category))
            .length,
      GameKind.order => _store.events.where((e) => e.grade == grade).length,
      GameKind.map when _placeChapter != null =>
        _store.chapterPlaces(_placeChapter!)?.length ?? 0,
      GameKind.map => _store.places.where((p) => p.grade == grade).length,
      GameKind.family => _store.family.where((f) => f.grade == grade).length,
      GameKind.promise => _store.promises.map((p) => p.prophecy).toSet().length,
      GameKind.finish => _finishCount(grade),
    };
  }

  int _finishCount(String grade) {
    final own = _store.verses.where((v) => v.grade == grade).length;
    final count = own == 0 ? _store.verses.length : own;
    return count < 4 ? 0 : count;
  }

  // Each deck supplies one question per player using it per round.
  // Generated event arrangements and random verses have no fixed deck.
  ({int total, int rounds})? _capacity(
    Map<String, int> players,
    Map<String, int> counts,
  ) {
    if (_kind == GameKind.order) {
      return counts.values.any((n) => n < 2) ? (total: 0, rounds: 0) : null;
    }
    final playerCount = players.values.reduce((a, b) => a + b);
    if (_kind == GameKind.promise ||
        (_kind == GameKind.map && _placeChapter != null)) {
      final total = counts.values.first;
      return (total: total, rounds: total ~/ playerCount);
    }
    var total = 0;
    int? limit;
    for (final grade in players.keys) {
      var count = counts[grade]!;
      if (_kind == GameKind.verse &&
          (_verseSource == VerseSource.anywhere || count == 0)) {
        continue;
      }
      if (count == 0 &&
          _kind.categorised &&
          !(_kind == GameKind.quiz && _chapter != null)) {
        count = _available(grade, allTopics: true);
      }
      total += count;
      final rounds = count ~/ players[grade]!;
      limit = limit == null ? rounds : math.min(limit, rounds);
    }
    if (_kind == GameKind.finish &&
        players.keys.any((g) => !_store.verses.any((v) => v.grade == g))) {
      total = _store.verses.length;
      limit = math.min(limit!, total ~/ playerCount);
    }
    return limit == null ? null : (total: total, rounds: limit);
  }

  void _start(int rounds) {
    final chapter = _kind == GameKind.quiz ? _chapter : null;
    final placeChapter = _kind == GameKind.map ? _placeChapter : null;
    final open =
        _kind == GameKind.riddle && _teamsMode && _style == RiddleStyle.open;
    final setup = GameSetup(
      kind: _kind,
      teamNames: _names,
      teams: _teamsMode
          ? [for (final t in _teams) t.fresh()]
          : [GameTeam(name: 'You', grade: _defaultGrade)],
      rounds: rounds,
      style: _style,
      openGrade: open ? (_openGrade ?? _defaultGrade) : null,
      categories: _categories.toSet(),
      verseSource: _verseSource,
      verseLevel: _verseLevel,
      chapter: chapter,
      placeChapter: placeChapter,
      chapterPlaces: placeChapter == null
          ? null
          : _store.chapterPlaces(placeChapter),
    );
    _lastSetup = setup;
    _lastRounds = _rounds;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GamePlayPage(
          setup: setup,
          store: _store,
          useEnglishBookNames: widget.useEnglishBookNames,
          random: widget.random,
          verseTexts: widget.verseTexts,
        ),
      ),
    );
  }

  /// The first chapter with questions, to start the chapter choice on.
  QuizChapter? _firstChapter() {
    final first = _store.quizChapters.entries.firstOrNull;
    return first == null ? null : QuizChapter(first.key, first.value.first);
  }

  /// "Where in the land?": the grades' own places, or those one chapter
  /// names, of any book.
  Widget _placeSource(ThemeData theme) {
    final chosen = _placeChapter;
    String name(int book) =>
        bookDisplayName(book - 1, useEnglish: widget.useEnglishBookNames);
    final places = chosen == null ? null : _store.chapterPlaces(chosen);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Drawn from', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            key: const Key('place-source'),
            segments: const [
              ButtonSegment(value: false, label: Text('Each age\'s places')),
              ButtonSegment(value: true, label: Text('A chapter')),
            ],
            selected: {chosen != null},
            onSelectionChanged: (s) => setState(() {
              _placeChapter = s.first
                  ? widget.readerChapter ?? const QuizChapter(1, 2)
                  : null;
            }),
          ),
          if (chosen != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DropdownButton<int>(
                  key: const Key('place-book'),
                  value: chosen.book,
                  onChanged: (b) => b == null
                      ? null
                      : setState(() => _placeChapter = QuizChapter(b, 1)),
                  items: [
                    for (var b = 1; b <= kVerseCounts.length; b++)
                      DropdownMenuItem(value: b, child: Text(name(b))),
                  ],
                ),
                DropdownButton<int>(
                  key: const Key('place-chapter'),
                  value: chosen.chapter,
                  onChanged: (c) => c == null
                      ? null
                      : setState(
                          () => _placeChapter = QuizChapter(chosen.book, c),
                        ),
                  items: [
                    for (
                      var c = 1;
                      c <= kVerseCounts[chosen.book - 1].length;
                      c++
                    )
                      DropdownMenuItem(value: c, child: Text('Chapter $c')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              places == null
                  ? 'Finding the places this chapter names…'
                  : places.isEmpty
                  ? 'This chapter names no place whose site is known.'
                  : places.length == 1
                  ? 'One place this chapter names: ${places.first.answer}.'
                  : '${places.length} places this chapter names, for every '
                        'age.',
              key: const Key('place-count'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: places != null && places.isEmpty
                    ? theme.colorScheme.error
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The book and chapter the quiz is drawn from: only those with
  /// questions, or a whole book.
  Widget _chapterPicker(ThemeData theme, List<String> short) {
    final chapters = _store.quizChapters;
    final chosen = _chapter!;
    final books = chapters.keys.toList();
    if (!books.contains(chosen.book)) books.add(chosen.book);
    final inBook = chapters[chosen.book] ?? const <int>[];
    String name(int book) =>
        bookDisplayName(book - 1, useEnglish: widget.useEnglishBookNames);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButton<int>(
              key: const Key('quiz-book'),
              value: chosen.book,
              onChanged: (b) => b == null
                  ? null
                  : setState(
                      () => _chapter = QuizChapter(
                        b,
                        chapters[b]?.firstOrNull ?? 0,
                      ),
                    ),
              items: [
                for (final b in books)
                  DropdownMenuItem(value: b, child: Text(name(b))),
              ],
            ),
            DropdownButton<int>(
              key: const Key('quiz-chapter'),
              value: chosen.chapter,
              onChanged: (c) => c == null
                  ? null
                  : setState(() => _chapter = QuizChapter(chosen.book, c)),
              items: [
                const DropdownMenuItem(value: 0, child: Text('Whole book')),
                for (final c in {
                  ...inBook,
                  if (chosen.chapter != 0) chosen.chapter,
                })
                  DropdownMenuItem(value: c, child: Text('Chapter $c')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          short.isEmpty
              ? 'Questions on what the chapter says, each asked once.'
              : 'No questions here yet for ${short.join(', ')}.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: short.isEmpty ? null : theme.colorScheme.error,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!_store.loaded) {
      return Scaffold(
        appBar: AppBar(title: const Text('Games')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_store.grades.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Games')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'The games are not in this copy of the Bible data. '
              'Update the app to play them.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    if (_teamsMode) _ensureTeams();
    final open =
        _kind == GameKind.riddle && _teamsMode && _style == RiddleStyle.open;

    Widget gradePicker(
      String value,
      ValueChanged<String> onChanged, {
      Key? key,
    }) => DropdownButton<String>(
      key: key,
      value: _store.grades.any((g) => g.key == value)
          ? value
          : _store.grades.first.key,
      onChanged: (v) => v == null ? null : onChanged(v),
      items: [
        for (final g in _store.grades)
          DropdownMenuItem(value: g.key, child: Text('${g.title} (${g.ages})')),
      ],
    );

    Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );

    final players = <String, int>{};
    if (open || !_teamsMode) {
      players[open ? _openGrade ?? _defaultGrade : _defaultGrade] = 1;
    } else {
      for (final team in _teams) {
        players[team.grade] = (players[team.grade] ?? 0) + 1;
      }
    }
    final grades = players.keys;
    final counts = {for (final g in grades) g: _available(g)};
    final capacity = _capacity(players, counts);
    final maxRounds = capacity?.rounds;
    final rounds = maxRounds == null ? _rounds : math.min(_rounds, maxRounds);
    final options = <int>{
      if (maxRounds != null && maxRounds <= 5)
        for (var i = 1; i <= maxRounds; i++) i,
      for (final n in [5, 10, 15, 20])
        if (maxRounds == null || n <= maxRounds) n,
      if (rounds > 0) rounds,
      if (maxRounds != null && maxRounds > 0) maxRounds,
    }.toList()..sort();
    final unlisted = [
      for (final g in grades)
        if (!_store.verses.any((v) => v.grade == g)) _store.gradeTitle(g),
    ];
    final short = [
      for (final g in grades)
        if (counts[g] == 0) _store.gradeTitle(g),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Games')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          section('Game', [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final k in GameKind.values)
                  ChoiceChip(
                    key: Key('game-${k.name}'),
                    avatar: Icon(gameIcon(k), size: 18),
                    label: Text(k.title),
                    selected: _kind == k,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(switch (_kind) {
              GameKind.quiz =>
                'Choose the right answer from four. Each answer shows the '
                    'verses that give it.',
              GameKind.riddle =>
                'Clues are shown one at a time, hardest first. The sooner '
                    'you know who, what or where, the more points you score.',
              GameKind.verse =>
                'A verse is shown without its reference: which book is it '
                    'from? Harder, guess the chapter as well, and then the '
                    'verse: a share for one off. A point less if you need the '
                    'next verse too.',
              GameKind.order =>
                'Put a few events in the order they happened: a share of '
                    'the points for the most you have in order among themselves, '
                    'wherever they are.',
              GameKind.map =>
                'Where did it happen? Tap the place on the map: all the '
                    'points on it (in a land or sea, or by a river or a '
                    'town), fewer further off. The youngest choose from '
                    'names.',
              GameKind.promise =>
                'A promise of God in the Old Testament: where did it come '
                    'true? Choose the passage from four. Best for teens and '
                    'adults.',
              GameKind.finish =>
                'A well-known verse is begun: choose how it ends.',
              GameKind.family =>
                "Whose father, mother, wife or brother? Choose from four.",
              GameKind.saying =>
                'Words someone said in the Bible: who said them? Choose '
                    'from four.',
            }, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              'Every round is worth $kRoundPointsMost points at every age: '
              'all of them for a right answer, a share for a near one.',
              style: theme.textTheme.bodySmall,
            ),
          ]),
          section('Players', [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.person_outline),
                  label: Text('Solo'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.groups_outlined),
                  label: Text('Teams'),
                ),
              ],
              selected: {_teamsMode},
              onSelectionChanged: (s) => setState(() => _teamsMode = s.first),
            ),
            const SizedBox(height: 8),
            if (!_teamsMode)
              Row(
                children: [
                  const Text('Grade  '),
                  gradePicker(
                    _defaultGrade,
                    (g) => setState(() => _soloGrade = g),
                    key: const Key('solo-grade'),
                  ),
                ],
              )
            else ...[
              if (_kind == GameKind.riddle) ...[
                SegmentedButton<RiddleStyle>(
                  segments: const [
                    ButtonSegment(
                      value: RiddleStyle.turns,
                      label: Text('Take turns'),
                    ),
                    ButtonSegment(
                      value: RiddleStyle.open,
                      label: Text('Everyone guesses'),
                    ),
                  ],
                  selected: {_style},
                  onSelectionChanged: (s) => setState(() => _style = s.first),
                ),
                const SizedBox(height: 6),
                Text(
                  _style == RiddleStyle.turns
                      ? 'Each team has its own riddles at its own grade, '
                            'and chooses its answer from four.'
                      : 'One riddle for everyone. Teams call out their '
                            'guesses; then reveal the answer and tap the '
                            'teams that had it.',
                  style: theme.textTheme.bodySmall,
                ),
                if (open)
                  Row(
                    children: [
                      const Text('Grade  '),
                      gradePicker(
                        _openGrade ?? _defaultGrade,
                        (g) => setState(() => _openGrade = g),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  const Text('Default names  '),
                  Expanded(
                    child: DropdownButton<TeamNames>(
                      isExpanded: true,
                      value: _names,
                      items: [
                        for (final names in TeamNames.values)
                          DropdownMenuItem(
                            value: names,
                            child: Text(names.label),
                          ),
                      ],
                      onChanged: (names) {
                        if (names != null && names != _names) {
                          setState(() => _changeNames(names));
                        }
                      },
                    ),
                  ),
                ],
              ),
              for (final (i, team) in _teams.indexed)
                _TeamRow(
                  key: ObjectKey(team),
                  teams: _teams,
                  team: team,
                  onColor: (color) => setState(() => _changeColor(team, color)),
                  gradePicker: open
                      ? null
                      : gradePicker(
                          team.grade,
                          (g) => setState(() => team.grade = g),
                        ),
                  onRemove: _teams.length > 2
                      ? () => setState(() => _teams.removeAt(i))
                      : null,
                ),
              if (_teams.length < TeamColor.values.length)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Add a team'),
                    onPressed: () => setState(_addTeam),
                  ),
                ),
            ],
          ]),
          section(open ? 'Riddles' : 'Questions each', [
            if (capacity != null)
              Text(
                '${capacity.total} ${capacity.total == 1 ? "question" : "questions"} available'
                '${rounds == 0
                    ? " · Not enough for a full round"
                    : _teamsMode && !open
                    ? " · Up to $maxRounds each"
                    : ""}',
                key: const Key('question-count'),
                style: theme.textTheme.bodySmall,
              ),
            Wrap(
              spacing: 6,
              children: [
                for (final n in options)
                  ChoiceChip(
                    key: Key('rounds-$n'),
                    label: Text('$n'),
                    selected: n == rounds,
                    onSelected: (_) => setState(() => _rounds = n),
                  ),
              ],
            ),
          ]),
          if (_kind == GameKind.verse)
            section('Verses', [
              SegmentedButton<VerseSource>(
                segments: const [
                  ButtonSegment(
                    value: VerseSource.known,
                    label: Text('Well-known'),
                  ),
                  ButtonSegment(
                    value: VerseSource.anywhere,
                    label: Text('Anywhere'),
                  ),
                ],
                selected: {_verseSource},
                onSelectionChanged: (s) =>
                    setState(() => _verseSource = s.first),
              ),
              if (_verseSource == VerseSource.known && unlisted.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${unlisted.join(', ')} play verses from anywhere.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ]),
          if (_kind == GameKind.verse)
            section('Guess', [
              SegmentedButton<VerseLevel>(
                segments: const [
                  ButtonSegment(value: VerseLevel.book, label: Text('Book')),
                  ButtonSegment(
                    value: VerseLevel.chapter,
                    label: Text('Chapter'),
                  ),
                  ButtonSegment(value: VerseLevel.verse, label: Text('Verse')),
                ],
                selected: {_verseLevel},
                onSelectionChanged: (s) =>
                    setState(() => _verseLevel = s.first),
              ),
              const SizedBox(height: 6),
              Text(switch (_verseLevel) {
                VerseLevel.book => 'Just the book.',
                VerseLevel.chapter => 'Hard: the book, then the chapter.',
                VerseLevel.verse =>
                  'Very hard: the book, the chapter, then the verse.',
              }, style: theme.textTheme.bodySmall),
            ]),
          if (_kind == GameKind.map) _placeSource(theme),
          if (!_kind.categorised &&
              _kind != GameKind.verse &&
              (_kind != GameKind.map || _placeChapter == null) &&
              short.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Nothing here yet for ${short.join(', ')}.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          if (_kind.categorised)
            section('Drawn from', [
              if (_kind == GameKind.quiz &&
                  (_store.chapterQuiz.isNotEmpty || _chapter != null)) ...[
                SegmentedButton<bool>(
                  key: const Key('quiz-source'),
                  segments: const [
                    ButtonSegment(value: false, label: Text('Topics')),
                    ButtonSegment(value: true, label: Text('A chapter')),
                  ],
                  selected: {_chapter != null},
                  onSelectionChanged: (s) => setState(() {
                    _chapter = s.first ? _firstChapter() : null;
                  }),
                ),
                const SizedBox(height: 8),
              ],
              if (_kind == GameKind.quiz && _chapter != null)
                _chapterPicker(theme, short)
              else ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    FilterChip(
                      label: const Text('Everything'),
                      selected: _categories.isEmpty,
                      onSelected: (_) => setState(() => _categories = {}),
                    ),
                    for (final c in _store.categories)
                      FilterChip(
                        label: Text(c.title),
                        selected: _categories.contains(c.key),
                        onSelected: (on) => setState(() {
                          _categories = _categories.toSet();
                          on
                              ? _categories.add(c.key)
                              : _categories.remove(c.key);
                        }),
                      ),
                  ],
                ),
                if (short.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Nothing here yet for ${short.join(', ')}: they will be '
                      'asked from every category.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ]),
          const SizedBox(height: 28),
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start'),
            onPressed: rounds == 0 ? null : () => _start(rounds),
          ),
        ],
      ),
    );
  }
}

class _TeamRow extends StatelessWidget {
  const _TeamRow({
    super.key,
    required this.team,
    required this.onColor,
    required this.teams,
    required this.gradePicker,
    required this.onRemove,
  });

  final GameTeam team;
  final ValueChanged<TeamColor> onColor;
  final List<GameTeam> teams;
  final Widget? gradePicker;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        PopupMenuButton<TeamColor>(
          tooltip: 'Change team color (${team.color.label})',
          initialValue: team.color,
          icon: CircleAvatar(radius: 10, backgroundColor: team.color.paint),
          onSelected: onColor,
          itemBuilder: (_) => [
            for (final color in TeamColor.values)
              PopupMenuItem(
                value: color,
                child: Row(
                  children: [
                    CircleAvatar(radius: 8, backgroundColor: color.paint),
                    const SizedBox(width: 12),
                    Text(color.label),
                    if (color != team.color &&
                        teams.any((t) => t.color == color)) ...[
                      const SizedBox(width: 12),
                      const Text("(swap)"),
                    ],
                  ],
                ),
              ),
          ],
        ),
        Expanded(
          child: TextFormField(
            key: ValueKey(team.customName ? null : team.name),
            initialValue: team.name,
            decoration: const InputDecoration(isDense: true),
            onChanged: (v) {
              team.customName = true;
              team.name = v.trim().isEmpty ? 'Team' : v.trim();
            },
          ),
        ),
        if (gradePicker != null) ...[const SizedBox(width: 8), gradePicker!],
        IconButton(
          tooltip: 'Remove team',
          icon: const Icon(Icons.close),
          onPressed: onRemove,
        ),
      ],
    ),
  );
}

/// A game in play, then its scores.
class GamePlayPage extends StatefulWidget {
  const GamePlayPage({
    super.key,
    required this.setup,
    required this.store,
    this.useEnglishBookNames = true,
    this.random,
    this.verseTexts,
  });

  final GameSetup setup;
  final GamesStore store;
  final bool useEnglishBookNames;
  final math.Random? random;

  /// For tests, where the answers' verses come from; by default the core.
  final VerseTextCache? verseTexts;

  @override
  State<GamePlayPage> createState() => _GamePlayPageState();
}

class _GamePlayPageState extends State<GamePlayPage> {
  late GameSession _session = _newSession();
  late final VerseTextCache _verses = widget.verseTexts ?? VerseTextCache();

  GameSession _newSession() {
    for (final t in widget.setup.teams) {
      t.score = 0;
    }
    return GameSession(widget.setup, widget.store, random: widget.random)
      ..addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _session.removeListener(_changed);
    if (widget.verseTexts == null) _verses.dispose();
    super.dispose();
  }

  void _again() => setState(() {
    _session.removeListener(_changed);
    _session = _newSession();
  });

  Future<bool> _confirmQuit() async =>
      _session.finished ||
      (await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('End this game?'),
              content: const Text('The scores so far will be lost.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Keep playing'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('End game'),
                ),
              ],
            ),
          ) ??
          false);

  @override
  Widget build(BuildContext context) {
    final s = _session;
    return PopScope(
      canPop: s.finished,
      onPopInvokedWithResult: (popped, _) async {
        if (popped) return;
        final navigator = Navigator.of(context);
        if (await _confirmQuit() && mounted) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.setup.kind.title),
          bottom: s.finished
              ? null
              : PreferredSize(
                  preferredSize: const Size.fromHeight(44),
                  child: _Scoreboard(session: s),
                ),
        ),
        body: SafeArea(
          child: s.finished
              ? _Results(
                  session: s,
                  onAgain: _again,
                  onNew: () => Navigator.of(context).pop(),
                )
              // The map game fills the screen with its map, unscrolled, so
              // dragging moves the map rather than the page.
              : s.place != null
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TurnHeader(
                        session: s,
                        gradeTitle: widget.store.gradeTitle(s.grade),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: _MapCard(
                          session: s,
                          verses: _verses,
                          useEnglishBookNames: widget.useEnglishBookNames,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    _TurnHeader(
                      session: s,
                      gradeTitle: widget.store.gradeTitle(s.grade),
                    ),
                    const SizedBox(height: 12),
                    if (s.question != null)
                      _QuizCard(
                        session: s,
                        verses: _verses,
                        useEnglishBookNames: widget.useEnglishBookNames,
                      )
                    else if (s.riddle != null)
                      _RiddleCard(
                        session: s,
                        verses: _verses,
                        useEnglishBookNames: widget.useEnglishBookNames,
                      )
                    else if (s.passage != null)
                      _VerseCard(
                        session: s,
                        verses: _verses,
                        useEnglishBookNames: widget.useEnglishBookNames,
                      )
                    else if (s.item != null)
                      _ChoiceItemCard(
                        session: s,
                        verses: _verses,
                        useEnglishBookNames: widget.useEnglishBookNames,
                      )
                    else if (s.arrangement.isNotEmpty)
                      _OrderCard(
                        session: s,
                        useEnglishBookNames: widget.useEnglishBookNames,
                      )
                    else if (s.finish.isNotEmpty)
                      _FinishCard(
                        session: s,
                        verses: _verses,
                        useEnglishBookNames: widget.useEnglishBookNames,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Scoreboard extends StatelessWidget {
  const _Scoreboard({required this.session});

  final GameSession session;

  @override
  Widget build(BuildContext context) {
    final teams = session.setup.teams;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: [
          for (final (i, t) in teams.indexed)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                avatar: teams.length > 1
                    ? CircleAvatar(backgroundColor: t.color.paint)
                    : null,
                side:
                    !session.setup.open && session.turn == i && teams.length > 1
                    ? BorderSide(color: t.color.paint, width: 2)
                    : null,
                label: Text(
                  '${t.name}  ${t.score}',
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TurnHeader extends StatelessWidget {
  const _TurnHeader({required this.session, required this.gradeTitle});

  final GameSession session;
  final String gradeTitle;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final theme = Theme.of(context);
    final teams = s.setup.teams;
    final count = '${s.played} of ${s.total}';
    final who = s.setup.solo || s.setup.open
        ? null
        : Text(
            "${s.team.name}'s turn",
            style: theme.textTheme.titleLarge?.copyWith(
              color: s.team.color.paint,
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?who,
        Text(
          teams.length > 1 && !s.setup.open ? '$count · $gradeTitle' : count,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// One answer to choose: its colour once the item is over.
class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.text,
    required this.onTap,
    this.right = false,
    this.wrong = false,
    this.struck = false,
  });

  final String text;
  final VoidCallback? onTap;
  final bool right;
  final bool wrong;
  final bool struck;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = right
        ? Colors.green
        : wrong
        ? scheme.error
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          backgroundColor: color?.withValues(alpha: 0.15),
          side: color == null ? null : BorderSide(color: color, width: 2),
        ),
        onPressed: onTap,
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 17,
                  decoration: struck ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            if (right) const Icon(Icons.check_circle, color: Colors.green),
            if (wrong) Icon(Icons.cancel, color: scheme.error),
          ],
        ),
      ),
    );
  }
}

/// What the answer was and the verses that give it, with the way on.
class _Answer extends StatelessWidget {
  const _Answer({
    required this.title,
    required this.answer,
    required this.note,
    required this.passages,
    required this.verses,
    required this.useEnglishBookNames,
    required this.action,
    this.good,
  });

  final String title;
  final String answer;
  final String note;
  final List<PassageSpan> passages;
  final VerseTextCache verses;
  final bool useEnglishBookNames;
  final Widget action;

  /// Whether it was got right: colours the title; null for neither.
  final bool? good;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: good == null
                    ? null
                    : good!
                    ? Colors.green.shade700
                    : theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 4),
            Text(answer, style: theme.textTheme.headlineSmall),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(note, style: theme.textTheme.bodyMedium),
            ],
            GameVerses(
              passages: passages,
              cache: verses,
              useEnglishBookNames: useEnglishBookNames,
            ),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerRight, child: action),
          ],
        ),
      ),
    );
  }
}

class _QuizCard extends StatelessWidget {
  const _QuizCard({
    required this.session,
    required this.verses,
    required this.useEnglishBookNames,
  });

  final GameSession session;
  final VerseTextCache verses;
  final bool useEnglishBookNames;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final q = s.question!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!q.signedOff)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Draft question',
              key: const Key('quiz-draft'),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        Text(q.question, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 16),
        for (final c in s.choices)
          _ChoiceButton(
            text: c,
            onTap: s.done ? null : () => s.choose(c),
            right: s.done && c == q.answer,
            wrong: s.done && c == s.chosen && c != q.answer,
          ),
        if (s.done)
          _Answer(
            title: s.right ? 'Right!' : 'Not quite',
            good: s.right,
            answer: q.answer,
            note: q.note,
            passages: q.refs,
            verses: verses,
            useEnglishBookNames: useEnglishBookNames,
            action: FilledButton(
              onPressed: s.advance,
              child: Text(s.played >= s.total ? 'See the scores' : 'Next'),
            ),
          ),
      ],
    );
  }
}

class _RiddleCard extends StatefulWidget {
  const _RiddleCard({
    required this.session,
    required this.verses,
    required this.useEnglishBookNames,
  });

  final GameSession session;
  final VerseTextCache verses;
  final bool useEnglishBookNames;

  @override
  State<_RiddleCard> createState() => _RiddleCardState();
}

class _RiddleCardState extends State<_RiddleCard> {
  /// An open game: the teams marked as having known the answer.
  final Set<int> _winners = {};
  RiddleEntry? _for;

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final r = s.riddle!;
    if (_for != r) {
      _for = r;
      _winners.clear();
    }
    final theme = Theme.of(context);
    final open = s.setup.open;
    final last = s.played >= s.total;

    final clues = [
      for (final (i, c) in r.clues.take(s.revealed).indexed)
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(c.text, style: theme.textTheme.titleMedium),
            subtitle: s.done
                ? GameVerses(
                    passages: c.refs,
                    cache: widget.verses,
                    useEnglishBookNames: widget.useEnglishBookNames,
                  )
                : null,
          ),
        ),
    ];

    final Widget controls;
    if (s.done) {
      final points = s.worth;
      controls = open
          ? _Answer(
              title: 'The answer',
              answer: r.answer,
              note: r.note,
              passages: const [],
              verses: widget.verses,
              useEnglishBookNames: widget.useEnglishBookNames,
              action: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Who had it? ($points '
                      '${points == 1 ? 'point' : 'points'} each)',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final (i, t) in s.setup.teams.indexed)
                        FilterChip(
                          avatar: CircleAvatar(backgroundColor: t.color.paint),
                          label: Text(t.name),
                          selected: _winners.contains(i),
                          onSelected: (on) => setState(
                            () => on ? _winners.add(i) : _winners.remove(i),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => s.award(_winners.toSet()),
                    child: Text(
                      _winners.isEmpty
                          ? (last ? 'No one · see the scores' : 'No one · next')
                          : (last ? 'Award · see the scores' : 'Award · next'),
                    ),
                  ),
                ],
              ),
            )
          : _Answer(
              title: s.right
                  ? 'Right! ${s.earned} ${s.earned == 1 ? 'point' : 'points'}'
                  : 'The answer was',
              good: s.right,
              answer: r.answer,
              note: r.note,
              passages: const [],
              verses: widget.verses,
              useEnglishBookNames: widget.useEnglishBookNames,
              action: FilledButton(
                onPressed: s.advance,
                child: Text(last ? 'See the scores' : 'Next'),
              ),
            );
    } else {
      final more = s.revealed < r.clues.length;
      controls = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Worth ${s.worth} ${s.worth == 1 ? 'point' : 'points'} now',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          if (!open && s.guessing)
            for (final c in s.choices)
              _ChoiceButton(
                text: c,
                struck: s.eliminated.contains(c),
                wrong: s.eliminated.contains(c),
                onTap: s.eliminated.contains(c) ? null : () => s.tryAnswer(c),
              ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.lightbulb_outline),
                label: const Text('Next clue'),
                onPressed: more ? s.nextClue : null,
              ),
              if (open)
                FilledButton.icon(
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Reveal the answer'),
                  onPressed: s.reveal,
                )
              else if (!s.guessing)
                FilledButton.icon(
                  icon: const Icon(Icons.front_hand_outlined),
                  label: const Text('I know!'),
                  onPressed: s.guess,
                )
              else
                TextButton(onPressed: s.reveal, child: const Text('Give up')),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          riddleQuestion(r.kind),
          style: theme.textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        ...clues,
        controls,
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.session,
    required this.onAgain,
    required this.onNew,
  });

  final GameSession session;
  final VoidCallback onAgain;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final teams = session.setup.teams;
    final standings = session.standings;
    final best = standings.first.score;
    final winners = standings.where((t) => t.score == best).toList();
    final String headline;
    if (session.setup.solo) {
      headline = 'You scored ${teams.first.score}';
    } else if (winners.length > 1) {
      headline = "It's a draw!";
    } else {
      headline = '${winners.first.name} win!';
    }
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(
          Icons.emoji_events_outlined,
          size: 64,
          color: Colors.amber.shade700,
        ),
        const SizedBox(height: 8),
        Text(
          headline,
          style: theme.textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        if (!session.setup.solo)
          for (final t in standings)
            ListTile(
              leading: CircleAvatar(backgroundColor: t.color.paint),
              title: Text(t.name),
              trailing: Text('${t.score}', style: theme.textTheme.titleLarge),
            ),
        const SizedBox(height: 24),
        FilledButton.icon(
          icon: const Icon(Icons.replay),
          label: const Text('Play again'),
          onPressed: onAgain,
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: onNew, child: const Text('New game')),
      ],
    );
  }
}

/// The verse after [p], or, after a book's last, the one before it.
PassageSpan contextVerse(PassageSpan p) {
  final count = verseCount(p.book - 1, p.lastChapter) ?? 0;
  final chapters = kVerseCounts[p.book - 1].length;
  final (int, int) at = p.lastVerse < count
      ? (p.lastChapter, p.lastVerse + 1)
      : p.lastChapter < chapters
      ? (p.lastChapter + 1, 1)
      : p.verse > 1
      ? (p.chapter, p.verse - 1)
      : (p.chapter - 1, verseCount(p.book - 1, p.chapter - 1) ?? 1);
  return PassageSpan(
    book: p.book,
    chapter: at.$1,
    verse: at.$2,
    lastChapter: at.$1,
    lastVerse: at.$2,
  );
}

class _VerseCard extends StatelessWidget {
  const _VerseCard({
    required this.session,
    required this.verses,
    required this.useEnglishBookNames,
  });

  final GameSession session;
  final VerseTextCache verses;
  final bool useEnglishBookNames;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final p = s.passage!;
    final theme = Theme.of(context);
    final quote = theme.textTheme.titleLarge?.copyWith(
      fontStyle: FontStyle.italic,
      height: 1.4,
    );
    final book = p.book - 1;
    final last = s.played >= s.total;
    final nextVerse = contextVerse(p);
    final before =
        nextVerse.chapter < p.chapter ||
        (nextVerse.chapter == p.chapter && nextVerse.verse < p.verse);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Where is it from?',
          style: theme.textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PassageText(passage: p, cache: verses, style: quote),
                if (s.context) ...[
                  const Divider(height: 24),
                  Text(
                    before ? 'The verse before' : 'The next verse',
                    style: theme.textTheme.labelMedium,
                  ),
                  const SizedBox(height: 4),
                  PassageText(
                    passage: nextVerse,
                    cache: verses,
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (!s.done)
          Text(
            'Worth ${s.worth} ${s.worth == 1 ? 'point' : 'points'} now',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        for (final b in s.books)
          _ChoiceButton(
            text: bookDisplayName(b, useEnglish: useEnglishBookNames),
            onTap: s.step == VerseStep.book && !s.done
                ? () => s.chooseBook(b)
                : null,
            right: (s.done || s.chosenBook != null) && b == book,
            wrong: s.done && b == s.chosenBook && b != book,
          ),
        if (s.step != VerseStep.book)
          _NumberGrid(
            title: 'Which chapter?',
            name: 'chapter',
            count: kVerseCounts[book].length,
            onTap: s.step == VerseStep.chapter && !s.done
                ? s.chooseChapter
                : null,
            colour: (n) => _placedColour(
              n,
              chosen: s.chosenChapter,
              nearness: s.chapterNearness,
              right: s.done && n >= p.chapter && n <= p.lastChapter,
            ),
          ),
        if (s.step == VerseStep.verse)
          _NumberGrid(
            title: 'Which verse?',
            name: 'verse',
            count: verseCount(book, s.chosenChapter!) ?? 0,
            onTap: s.done ? null : s.chooseVerse,
            colour: (n) => _placedColour(
              n,
              chosen: s.chosenVerse,
              nearness: s.verseNearness,
              right: s.done && _inPassage(p, s.chosenChapter!, n),
            ),
          ),
        if (!s.done && !s.context)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.lightbulb_outline),
                label: Text(
                  before ? 'Show the verse before' : 'Show the next verse',
                ),
                onPressed: s.showContext,
              ),
            ),
          ),
        if (s.done)
          _Answer(
            title: _verseTitle(s),
            good: s.chosenBook == book ? s.earned > 0 : false,
            answer: apologeticPassageLabel(p, useEnglish: useEnglishBookNames),
            note: _verseNote(s),
            passages: const [],
            verses: verses,
            useEnglishBookNames: useEnglishBookNames,
            action: FilledButton(
              onPressed: s.advance,
              child: Text(last ? 'See the scores' : 'Next'),
            ),
          ),
      ],
    );
  }
}

String _points(int n) => '$n ${n == 1 ? 'point' : 'points'}';

/// Whether [chapter]:[verse] is in [p].
bool _inPassage(PassageSpan p, int chapter, int verse) =>
    (chapter > p.chapter || (chapter == p.chapter && verse >= p.verse)) &&
    (chapter < p.lastChapter ||
        (chapter == p.lastChapter && verse <= p.lastVerse));

/// The verse game's result: right only when placed as closely as the game
/// asks, every step exact.
String _verseTitle(GameSession s) {
  if (s.chosenBook != s.passage!.book - 1) return 'It is from';
  final exact = switch (s.setup.verseLevel) {
    VerseLevel.book => true,
    VerseLevel.chapter => s.chapterNearness == Nearness.exact,
    VerseLevel.verse =>
      s.chapterNearness == Nearness.exact && s.verseNearness == Nearness.exact,
  };
  if (exact) return 'Right! ${_points(s.earned)}';
  return s.earned == 0 ? 'No points' : _points(s.earned);
}

/// How near each step came, when the game asks for more than the book.
String _verseNote(GameSession s) {
  if (s.setup.verseLevel == VerseLevel.book) return '';
  if (s.chosenBook != s.passage!.book - 1) return 'Wrong book.';
  String near(String what, Nearness? n) => switch (n) {
    Nearness.exact => 'right $what',
    Nearness.near => '$what one off',
    Nearness.wide => 'wrong $what',
    null => '',
  };
  final parts = [
    'Right book',
    near('chapter', s.chapterNearness),
    if (s.verseNearness != null) near('verse', s.verseNearness),
  ];
  final hint = s.context ? ', less a point for the hint' : '';
  return '${parts.join(' · ')}$hint.';
}

/// A guessed number's colour: the guess by how near it came, and once
/// done the right one.
Color? _placedColour(
  int n, {
  required int? chosen,
  required Nearness? nearness,
  required bool right,
}) {
  if (right) return Colors.green;
  if (n != chosen) return null;
  return switch (nearness) {
    Nearness.exact => Colors.green,
    Nearness.near => Colors.amber.shade700,
    _ => Colors.red,
  };
}

/// Numbers 1 to [count] to choose a chapter or verse from.
class _NumberGrid extends StatelessWidget {
  const _NumberGrid({
    required this.title,
    required this.name,
    required this.count,
    required this.onTap,
    required this.colour,
  });

  final String title;

  /// Keys each number, as "chapter-3".
  final String name;
  final int count;
  final ValueChanged<int>? onTap;
  final Color? Function(int) colour;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var n = 1; n <= count; n++)
                Builder(
                  builder: (context) {
                    final c = colour(n);
                    return SizedBox(
                      width: 48,
                      height: 44,
                      child: OutlinedButton(
                        key: Key('$name-$n'),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor: c?.withValues(alpha: 0.2),
                          side: c == null
                              ? null
                              : BorderSide(color: c, width: 2),
                        ),
                        onPressed: onTap == null ? null : () => onTap!(n),
                        child: Text('$n'),
                      ),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
