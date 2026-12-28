import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/event_sequence.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/widgets/event_parallels_page.dart';
import 'package:haqor/src/widgets/event_sequence_page.dart';
import 'package:haqor/src/widgets/place_map.dart';
import 'package:haqor/src/widgets/sequence_map_page.dart';

final _basemap = Basemap.parse('{"land":[[30,28,40,28,40,36,30,36]]}');

ThematicTarget _at(int book, int chapter, int verse) => ThematicTarget(
  book: book,
  chapter: chapter,
  verse: verse,
  lastChapter: chapter,
  lastVerse: verse,
);

NameSummaryEntry _name(int id, String name, String kind) => NameSummaryEntry(
  id: id,
  key: 'k$id@Gen.1.1',
  name: name,
  kind: kind,
  description: '',
  origin: '',
  occurrences: 0,
  newTestamentVerses: 0,
);

final _peter = _name(900, 'Peter', 'person');

BibleEventEntry _event(
  int id,
  String title,
  ThematicTarget passage, {
  List<NameSummaryEntry> people = const [],
}) => BibleEventEntry(
  id: id,
  title: title,
  year: 27,
  duration: 0,
  unit: '',
  passages: [passage],
  people: people,
  places: const [],
  note: '',
  estimated: false,
);

final _events = {
  for (final e in [
    _event(1, 'Baptism', _at(41, 1, 9)),
    _event(2, 'Water to Wine', _at(43, 2, 1)),
    _event(3, 'Temple Cleansing', _at(43, 2, 13)),
    _event(4, 'Fishers of Men', _at(41, 1, 16), people: [_peter]),
    _event(5, "Peter's Mother-in-law", _at(41, 1, 29), people: [_peter]),
  ])
    e.id: e,
};

SequencePlaceEntry _place(int id, String name, double lat, double lon) =>
    SequencePlaceEntry(
      place: _name(id, name, 'place'),
      label: name,
      location: PlaceLocationEntry(
        latitude: lat,
        longitude: lon,
        confidence: -1,
        kind: 'settlement',
        label: '',
        area: const [],
        line: const [],
        estimated: false,
      ),
    );

SequenceEventDetailsEntry _details(
  int event,
  List<String> kinds,
  String region, [
  List<SequencePlaceEntry> places = const [],
]) => SequenceEventDetailsEntry(
  tracks: const [],
  event: event,
  kinds: kinds,
  region: region,
  places: places,
);

final _cana = _place(800, 'Cana', 32.75, 35.34);
final _jerusalem = _place(801, 'Jerusalem', 31.78, 35.23);
final _capernaum = _place(802, 'Capernaum', 32.88, 35.57);

SequenceEdgeEntry _edge(int before, int after) =>
    SequenceEdgeEntry(before: before, after: after, bases: ["Mark's order"]);

final _sequence = EventSequenceEntry(
  setAside: const [],
  key: 'test-ministry',
  title: 'Ministry',
  note: 'Ordered, not dated.',
  expands: null,
  events: [1, 2, 3, 4, 5],
  edges: [_edge(1, 2), _edge(2, 3), _edge(3, 4), _edge(4, 5)],
  groupings: [
    SequenceGroupingEntry(
      key: 'parts',
      title: 'Parts',
      note: 'By parts.',
      groups: [
        SequenceGroupEntry(
          title: 'Beginnings',
          note: '§§1–2',
          parent: null,
          events: [1, 2],
        ),
        SequenceGroupEntry(
          title: 'In Galilee',
          note: '',
          parent: null,
          events: [],
        ),
        SequenceGroupEntry(
          title: 'The Passover',
          note: '',
          parent: 1,
          events: [3, 4],
        ),
        SequenceGroupEntry(
          title: 'Capernaum',
          note: '',
          parent: 1,
          events: [5],
        ),
      ],
    ),
  ],
  milestones: [
    SequenceMilestoneEntry(
      event: 3,
      feast: 'pesach',
      label: 'Passover',
      book: 43,
      chapter: 2,
      verse: 13,
    ),
  ],
  details: [
    _details(1, ['revelation'], 'judea'),
    _details(2, ['sign'], 'galilee', [_cana]),
    _details(3, ['feast', 'conflict'], 'judea', [_jerusalem]),
    _details(4, ['calling'], 'galilee', [_capernaum]),
    _details(5, ['healing'], 'galilee', [_capernaum]),
  ],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// The page opened from a page beneath it, so that a passage it opens
  /// closes it; the passages opened.
  Future<List<StudyPassage>> open(
    WidgetTester tester, {
    Size size = const Size(900, 1400),
    EventSequenceEntry? sequence,
    Map<int, BibleEventEntry>? events,
  }) async {
    final shown = sequence ?? _sequence;
    final opened = <StudyPassage>[];
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => EventSequencePage.open(
              context,
              sequence: shown,
              sequences: BibleSequences([shown]),
              events: events ?? _events,
              useEnglishBookNames: true,
              onOpenPassage: opened.add,
              basemap: _basemap,
              sendVerseTextsRequest: (_) {},
              sendChapterRequest: (_) {},
              sendTranslationRequest: (_) {},
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return opened;
  }

  Finder key(String k) => find.byKey(ValueKey(k));

  double opacity(WidgetTester tester, String k) => tester
      .widget<Opacity>(
        find.ancestor(of: key(k), matching: find.byType(Opacity)).first,
      )
      .opacity;

  Future<void> menu(WidgetTester tester, String item) async {
    await tester.tap(key('sequence-menu'));
    await tester.pumpAndSettle();
    await tester.tap(key(item));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'journey highlighting preserves synchronisation and carries into the map',
    (tester) async {
      final sequence = _sequence.copyWith(
        groupings: [],
        details: [
          for (final d in _sequence.details)
            d.copyWith(tracks: d.event == 2 ? ['John'] : ['Jesus']),
        ],
      );
      await open(tester, sequence: sequence);
      await tester.tap(key('sequence-track-John'));
      await tester.pumpAndSettle();
      expect(opacity(tester, 'sequence-event-2'), 1);
      expect(opacity(tester, 'sequence-event-3'), lessThan(1));
      // Chronological cross-track links are still available in the event panel.
      await tester.tap(key('sequence-event-2'));
      await tester.pumpAndSettle();
      expect(key('sequence-related-3'), findsOneWidget);
      await tester.tap(key('sequence-outline'));
      await tester.pumpAndSettle();
      expect(key('sequence-outline-event-3'), findsOneWidget);
      expect(find.textContaining('John · Galilee'), findsOneWidget);
      await tester.tap(key('sequence-map'));
      await tester.pumpAndSettle();
      final map = tester.widget<SequenceMapPage>(find.byType(SequenceMapPage));
      expect(map.initialTrack, 'John');
      expect(map.tracks[3], ['Jesus']);
      expect(find.byKey(const ValueKey('sequence-map-stop-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('sequence-map-stop-3')), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(key('sequence-outline'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('Acts kinds, regions, source books and map links work together', (
    tester,
  ) async {
    final rome = _place(803, 'Rome', 41.9, 12.5);
    final events = {
      301: _event(301, 'Preaching at Rome', _at(44, 28, 31)),
      302: _event(302, 'Baptism', _at(44, 16, 15)),
      303: _event(303, 'Ecclesial life', _at(44, 2, 42)),
      304: _event(304, 'Letter to Galatians', _at(48, 1, 1)),
    };
    final sequence = EventSequenceEntry(
      setAside: const [],
      key: 'test-acts',
      title: 'Acts',
      note: '',
      expands: null,
      events: events.keys.toList(),
      edges: const [],
      groupings: const [],
      milestones: const [],
      details: [
        _details(301, ['preaching', 'testimony'], 'italy', [rome]),
        _details(302, ['baptism'], 'macedonia'),
        _details(303, ['ecclesia'], 'judea', [_jerusalem]),
        _details(304, ['letter'], ''),
      ],
    );
    await open(
      tester,
      sequence: sequence,
      events: events,
      size: const Size(360, 900),
    );
    for (final family in ['teaching', 'baptisms', 'ecclesial', 'letters']) {
      expect(key('sequence-kind-$family'), findsOneWidget);
    }
    expect(key('sequence-kind-baptist'), findsNothing);
    expect(find.text('Mt'), findsNothing);
    expect(find.text('Gal'), findsWidgets);
    await tester.tap(key('sequence-kind-baptisms'));
    await tester.pumpAndSettle();
    expect(opacity(tester, 'sequence-event-302'), 1);
    expect(opacity(tester, 'sequence-event-301'), lessThan(1));
    await tester.tap(key('sequence-clear-filters'));
    await tester.pumpAndSettle();
    await menu(tester, 'sequence-lanes');
    expect(find.text('Italy'), findsWidgets);
    expect(find.text('Macedonia'), findsWidgets);
    await tester.tap(key('sequence-map'));
    await tester.pumpAndSettle();
    final map = tester.widget<SequenceMapPage>(find.byType(SequenceMapPage));
    expect(map.stops.singleWhere((s) => s.event == 304).places, isEmpty);
    expect(
      map.stops.singleWhere((s) => s.event == 301).places.single.label,
      'Rome',
    );
    await tester.tap(key('sequence-map-open-301'));
    await tester.pumpAndSettle();
    expect(find.byType(SequenceMapPage), findsNothing);
    expect(find.text('Preaching at Rome'), findsWidgets);
    await menu(tester, 'sequence-lanes');
    expect(tester.takeException(), isNull);
  });

  testWidgets('folds into its groups, each unfolded on its own', (
    tester,
  ) async {
    await open(tester);
    expect(key('sequence-group-0'), findsOneWidget);
    expect(key('sequence-group-1'), findsOneWidget);
    expect(key('sequence-event-1'), findsNothing);
    expect(find.text('5 events in order'), findsOneWidget);

    await tester.tap(key('sequence-unfold-1'));
    await tester.pumpAndSettle();
    expect(key('sequence-group-1'), findsNothing);
    expect(key('sequence-group-2'), findsOneWidget);
    expect(key('sequence-group-3'), findsOneWidget);

    await tester.tap(key('sequence-unfold-2'));
    await tester.pumpAndSettle();
    expect(key('sequence-event-3'), findsOneWidget);
    expect(key('sequence-event-4'), findsOneWidget);
    // The Passover is marked across the graph before its event.
    expect(key('sequence-milestone-3'), findsOneWidget);
    expect(
      tester.getTopLeft(key('sequence-event-3')).dy,
      greaterThan(tester.getBottomLeft(key('sequence-milestone-3')).dy),
    );
    // Below the group before it, and above the one after.
    expect(
      tester.getTopLeft(key('sequence-event-3')).dy,
      greaterThan(tester.getBottomLeft(key('sequence-group-0')).dy),
    );
    expect(
      tester.getTopLeft(key('sequence-group-3')).dy,
      greaterThan(tester.getBottomLeft(key('sequence-event-4')).dy),
    );

    // Picking an event shows what it is, and what is known around it.
    await tester.tap(key('sequence-event-3'));
    await tester.pumpAndSettle();
    expect(find.text('Before: 2'), findsOneWidget);
    expect(
      find.descendant(
        of: key('sequence-panel'),
        matching: find.text('Conflict'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Judea · Jerusalem'), findsOneWidget);

    // Folded again, the group stands for it.
    await tester.tap(key('sequence-fold-1'));
    await tester.pumpAndSettle();
    expect(key('sequence-group-1'), findsOneWidget);
    expect(key('sequence-event-3'), findsNothing);
    expect(find.textContaining('Unfold: 3 events'), findsOneWidget);
  });

  testWidgets('a related event folded away is unfolded to', (tester) async {
    await open(tester);
    await tester.tap(key('sequence-unfold-0'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-event-2'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-related-3'));
    await tester.pumpAndSettle();
    expect(key('sequence-event-3'), findsOneWidget);
    expect(find.text('Before: 2'), findsOneWidget);
  });

  testWidgets('lights the events of a kind, or of a person', (tester) async {
    await open(tester);
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    expect(opacity(tester, 'sequence-event-2'), 1);

    await tester.tap(key('sequence-kind-miracles'));
    await tester.pumpAndSettle();
    expect(opacity(tester, 'sequence-event-2'), 1);
    expect(opacity(tester, 'sequence-event-5'), 1);
    expect(opacity(tester, 'sequence-event-4'), lessThan(1));
    await tester.tap(key('sequence-kind-miracles'));
    await tester.pumpAndSettle();

    await tester.tap(key('sequence-person'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-person-900'));
    await tester.pumpAndSettle();
    expect(opacity(tester, 'sequence-event-4'), 1);
    expect(opacity(tester, 'sequence-event-5'), 1);
    expect(opacity(tester, 'sequence-event-2'), lessThan(1));

    // Folded, a group says how many of its events are lit.
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3 events'), findsOneWidget);
    expect(opacity(tester, 'sequence-group-0'), lessThan(1));
  });

  testWidgets('lays its events in lanes by region, kept', (tester) async {
    await open(tester);
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    await menu(tester, 'sequence-lanes');
    expect(find.text('Galilee'), findsOneWidget);
    expect(find.text('Judea'), findsOneWidget);
    // Galilee's lane before Judea's.
    final galilee = tester.getTopLeft(key('sequence-event-2')).dx;
    expect(tester.getTopLeft(key('sequence-event-1')).dx, greaterThan(galilee));
    expect(tester.getTopLeft(key('sequence-event-4')).dx, galilee);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(eventSequenceLanesKey), isTrue);

    await menu(tester, 'sequence-lanes');
    expect(find.text('Galilee'), findsNothing);
  });

  testWidgets('reads as an outline, its feasts between its events', (
    tester,
  ) async {
    final opened = await open(tester);
    await tester.tap(key('sequence-outline'));
    await tester.pumpAndSettle();
    expect(key('sequence-graph'), findsNothing);
    expect(key('sequence-outline-group-0'), findsOneWidget);
    expect(key('sequence-outline-event-1'), findsNothing);

    await tester.tap(key('sequence-outline-group-1'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-outline-group-2'));
    await tester.pumpAndSettle();
    expect(key('sequence-outline-event-3'), findsOneWidget);
    expect(
      tester.getTopLeft(key('sequence-outline-event-3')).dy,
      greaterThan(tester.getTopLeft(key('sequence-outline-milestone-3')).dy),
    );

    // The feast tells what the moʿadim say of it, and opens its verse.
    await tester.tap(key('sequence-outline-milestone-3'));
    await tester.pumpAndSettle();
    expect(find.text('Pesach (the passing over)'), findsOneWidget);
    await tester.tap(find.widgetWithText(ActionChip, 'John 2:13'));
    await tester.pumpAndSettle();
    expect(opened.single.reference, '2:13');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(eventSequenceOutlineKey), isTrue);
    // Drawn as a graph again for the next test.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-outline'));
    await tester.pumpAndSettle();
    expect(key('sequence-graph'), findsOneWidget);
  });

  testWidgets('shows a group on the map, joined where the order is known', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(key('sequence-group-1'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-panel-map'));
    await tester.pumpAndSettle();
    final map = tester.widget<SequenceMapPage>(find.byType(SequenceMapPage));
    expect(map.stops.map((s) => s.event), [3, 4, 5]);
    expect(find.text('3 of 3 events placed'), findsOneWidget);
    final placeMap = tester.widget<PlaceMap>(key('sequence-map'));
    // Capernaum twice, one pin; one way, Jerusalem to Capernaum.
    expect(placeMap.pins.map((p) => p.label), [
      'Jerusalem (1)',
      'Capernaum (2, 3)',
    ]);
    expect(placeMap.legs, hasLength(1));
    expect(placeMap.legs.single.highlighted, isFalse);

    // Tapping an event picks out its place and the way to it, on the map.
    await tester.tap(key('sequence-map-stop-4'));
    await tester.pumpAndSettle();
    expect(find.byType(SequenceMapPage), findsOneWidget);
    var picked = tester.widget<PlaceMap>(key('sequence-map'));
    expect(picked.pins.where((p) => p.highlighted).map((p) => p.label), [
      'Capernaum (2, 3)',
    ]);
    expect(picked.legs.single.highlighted, isTrue);
    expect(picked.focus, picked.legs.single.points);
    expect(
      tester.widget<ListTile>(key('sequence-map-stop-4')).selected,
      isTrue,
    );

    // The next, at the same place, picks out the place with no way to it.
    await tester.tap(key('sequence-map-stop-5'));
    await tester.pumpAndSettle();
    picked = tester.widget<PlaceMap>(key('sequence-map'));
    expect(picked.pins.where((p) => p.highlighted), hasLength(1));
    expect(picked.legs.where((l) => l.highlighted), isEmpty);

    // Tapped again, it is let go.
    await tester.tap(key('sequence-map-stop-5'));
    await tester.pumpAndSettle();
    picked = tester.widget<PlaceMap>(key('sequence-map'));
    expect(picked.pins.where((p) => p.highlighted), isEmpty);

    // Its button picks it out on the sequence.
    await tester.tap(key('sequence-map-open-4'));
    await tester.pumpAndSettle();
    expect(key('sequence-event-4'), findsOneWidget);
    expect(find.text('Before: 3'), findsOneWidget);
  });

  testWidgets('groups by another grouping, or none', (tester) async {
    await open(tester);
    await tester.tap(key('sequence-grouping'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-grouping-none').last);
    await tester.pumpAndSettle();
    for (final e in _sequence.events) {
      expect(key('sequence-event-$e'), findsOneWidget);
    }
    expect(key('sequence-group-0'), findsNothing);

    // Kept for the sequence; back to its parts for the other tests.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(key('sequence-group-0'), findsNothing);
    await tester.tap(key('sequence-grouping'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-grouping-parts').last);
    await tester.pumpAndSettle();
    expect(key('sequence-group-0'), findsOneWidget);
  });

  testWidgets('on a narrow screen every chip can be reached', (tester) async {
    await open(tester, size: const Size(360, 800));
    // Compact, it takes no more than two lines of the screen.
    expect(tester.getSize(key('sequence-filters')).height, lessThan(80));
    for (final family in ['miracles', 'callings', 'conflict', 'feasts']) {
      await tester.tap(key('sequence-kind-$family'));
      await tester.pumpAndSettle();
    }
    expect(
      tester.widget<FilterChip>(key('sequence-kind-feasts')).selected,
      isTrue,
    );
    await tester.tap(key('sequence-clear-filters'));
    await tester.pumpAndSettle();
    expect(key('sequence-clear-filters'), findsNothing);
    expect(
      tester.widget<FilterChip>(key('sequence-kind-feasts')).selected,
      isFalse,
    );
  });

  testWidgets('one button unfolds every group, and folds them again', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    for (final e in _sequence.events) {
      expect(key('sequence-event-$e'), findsOneWidget);
    }
    // The Passover's group ends where Capernaum's begins, one event leading
    // straight to the next: the boxes are stacked, with no arrow's room
    // between, only the one's foot and the other's title.
    expect(
      tester.getTopLeft(key('sequence-event-5')).dy -
          tester.getBottomLeft(key('sequence-event-4')).dy,
      lessThan(50),
    );
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    expect(key('sequence-group-0'), findsOneWidget);
    expect(key('sequence-group-1'), findsOneWidget);
    expect(key('sequence-event-1'), findsNothing);
  });

  testWidgets('stacks a one-to-one chain, with arrows only where it branches', (
    tester,
  ) async {
    // Baptism leads to two: Water to Wine one to one to Fishers of Men, and
    // Temple Cleansing beside them; both then lead to Peter's Mother-in-law.
    await open(
      tester,
      sequence: EventSequenceEntry(
        setAside: const [],
        key: 'test-branching',
        title: 'Branching',
        note: '',
        expands: null,
        events: [1, 2, 3, 4, 5],
        edges: [
          _edge(1, 2),
          _edge(1, 3),
          _edge(2, 4),
          _edge(4, 5),
          _edge(3, 5),
        ],
        groupings: const [],
        milestones: const [],
        details: const [],
      ),
    );
    double gap(int above, int below) =>
        tester.getTopLeft(key('sequence-event-$below')).dy -
        tester.getBottomLeft(key('sequence-event-$above')).dy;
    // Each card fitted to its one line of title.
    expect(tester.getSize(key('sequence-event-1')).height, lessThan(56));
    // Where Baptism branches, and where the two meet, room for the arrows.
    expect(gap(1, 2), greaterThan(20));
    expect(gap(4, 5), greaterThan(20));
    // One to one, stacked straight beneath, the longer edge passing beside.
    expect(gap(2, 4), lessThan(8));
    expect(
      tester.getTopLeft(key('sequence-event-4')).dx,
      tester.getTopLeft(key('sequence-event-2')).dx,
    );
  });

  testWidgets('stacks the birth sequence branches', (tester) async {
    // Matthew and Luke's branches, in the runtime database's event order.
    // The longer wise-men/Egypt chain must align beside the shorter
    // circumcision/presentation chain, without a grouping to separate them.
    final titles = [
      "John's birth predicted",
      'Gabriel sent to Mary',
      'Mary Visits Elizabeth',
      'Birth of John the Baptist',
      'Birth of Jesus',
      'Jesus circumcised',
      'Temple Presentation of Jesus',
      'Joseph and Mary return to Nazareth',
      'Childhood of Jesus',
      'Jesus as a child in the Temple',
      'Jesus Growing Up',
      'Espousal of Mary',
      'An Angel Speaks to Joseph in a Dream',
      'Wise Men Visit Herod',
      'Wise Men Visit Jesus',
      'Joseph and Mary Flee to Egypt',
      'Herod slays male children',
      'Joseph and Mary return from Egypt',
    ];
    final chains = [
      [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
      [12, 13, 5, 14, 15, 16, 17, 18, 8],
      [12, 2],
    ];
    final seq = EventSequenceEntry(
      setAside: const [],
      key: 'test-birth',
      title: 'Birth and childhood of Jesus',
      note: '',
      expands: null,
      events: [12, 1, 13, 2, 3, 4, 14, 15, 16, 17, 18, 8, 5, 6, 7, 9, 10, 11],
      edges: [
        for (final chain in chains)
          for (var i = 1; i < chain.length; i++) _edge(chain[i - 1], chain[i]),
      ],
      groupings: [],
      milestones: [],
      details: [],
    );
    await open(
      tester,
      sequence: seq,
      events: {
        for (final (i, t) in titles.indexed)
          i + 1: _event(i + 1, t, _at(42, 1, 1)),
      },
    );
    for (final horizontal in [false, true]) {
      if (horizontal) {
        await tester.tap(key('sequence-orientation'));
        await tester.pumpAndSettle();
      }
      double gap(int a, int b) => horizontal
          ? tester.getTopLeft(key('sequence-event-$b')).dx -
                tester.getTopRight(key('sequence-event-$a')).dx
          : tester.getTopLeft(key('sequence-event-$b')).dy -
                tester.getBottomLeft(key('sequence-event-$a')).dy;
      for (final (a, b) in [
        (2, 3),
        (3, 4),
        (6, 7),
        (14, 15),
        (15, 16),
        (16, 17),
        (17, 18),
        (8, 9),
        (9, 10),
        (10, 11),
      ]) {
        expect(
          gap(a, b),
          closeTo(4, 0.01),
          reason: '${titles[a - 1]} → ${titles[b - 1]}',
        );
      }
      // The split at Jesus' birth and the reunion at Nazareth keep arrows.
      expect(gap(5, 14), greaterThan(20));
      expect(gap(18, 8), greaterThan(20));
    }
    await tester.tap(key('sequence-orientation'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('takes a longer edge beside the stack it would pass behind', (
    tester,
  ) async {
    // Baptism leads one to one down to Fishers of Men, and on to Peter's
    // Mother-in-law in the next group, straight beneath them.
    await open(
      tester,
      sequence: EventSequenceEntry(
        setAside: const [],
        key: 'test-detour',
        title: 'Detour',
        note: '',
        expands: null,
        events: [1, 2, 3, 4, 5],
        edges: [_edge(1, 2), _edge(2, 3), _edge(3, 4), _edge(1, 5)],
        groupings: [
          SequenceGroupingEntry(
            key: 'parts',
            title: 'Parts',
            note: '',
            groups: [
              SequenceGroupEntry(
                title: 'First',
                note: '',
                parent: null,
                events: [1, 2, 3, 4],
              ),
              SequenceGroupEntry(
                title: 'Second',
                note: '',
                parent: null,
                events: [5],
              ),
            ],
          ),
        ],
        milestones: const [],
        details: const [],
      ),
    );
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    final painter =
        tester
                .widgetList<CustomPaint>(find.byType(CustomPaint))
                .map((p) => p.painter)
                .firstWhere((p) => p.runtimeType.toString() == '_EdgePainter')
            as dynamic;
    final long = (painter.edges as List).singleWhere(
      (e) => (e.to.dy - e.from.dy) > 150,
    );
    // Beside the cards between, half a card's width from the line their
    // middles lie on.
    final width = tester.getSize(key('sequence-event-3')).width;
    expect(long.via, isNotNull);
    expect((long.via.across - long.from.dx).abs(), greaterThan(width / 2));
  });

  /// The title the panel heads, of the event picked out.
  Finder panelTitle(String title) =>
      find.descendant(of: key('sequence-panel'), matching: find.text(title));

  testWidgets('steps to the event before and after, kept to those lit', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-event-1'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 5'), findsOneWidget);
    expect(
      tester.widget<IconButton>(key('sequence-previous')).onPressed,
      isNull,
    );
    await tester.tap(key('sequence-next'));
    await tester.pumpAndSettle();
    expect(panelTitle('Water to Wine'), findsOneWidget);
    expect(find.text('2 of 5'), findsOneWidget);

    // Lit only by Mark, the next steps over John's events.
    await tester.tap(key('sequence-previous'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-gospel'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-gospel-41'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-next'));
    await tester.pumpAndSettle();
    expect(panelTitle('Fishers of Men'), findsOneWidget);
  });

  testWidgets('finds an event by its people, unfolding to it', (tester) async {
    await open(tester);
    expect(key('sequence-event-5'), findsNothing);
    await tester.tap(key('sequence-search'));
    await tester.pumpAndSettle();
    await tester.enterText(key('sequence-search-field'), 'peter');
    await tester.pumpAndSettle();
    expect(key('sequence-found-4'), findsOneWidget);
    expect(key('sequence-found-5'), findsOneWidget);
    expect(key('sequence-found-1'), findsNothing);
    // By a passage too.
    await tester.enterText(key('sequence-search-field'), 'john 2:13');
    await tester.pumpAndSettle();
    expect(key('sequence-found-3'), findsOneWidget);
    expect(key('sequence-found-2'), findsNothing);
    await tester.enterText(key('sequence-search-field'), 'peter mother');
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-found-5'));
    await tester.pumpAndSettle();
    expect(key('sequence-event-5'), findsOneWidget);
    expect(panelTitle("Peter's Mother-in-law"), findsOneWidget);
  });

  testWidgets('lights what a Gospel tells, or tells alone', (tester) async {
    final events = {
      ..._events,
      2: _events[2]!.copyWith(passages: [_at(43, 2, 1), _at(41, 1, 21)]),
    };
    await open(tester, events: events);
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-gospel'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-gospel-43'));
    await tester.pumpAndSettle();
    expect(opacity(tester, 'sequence-event-2'), 1);
    expect(opacity(tester, 'sequence-event-3'), 1);
    expect(opacity(tester, 'sequence-event-1'), lessThan(1));

    await tester.tap(key('sequence-gospel'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-gospel-43-only'));
    await tester.pumpAndSettle();
    expect(find.text('Only Jn'), findsOneWidget);
    expect(opacity(tester, 'sequence-event-2'), lessThan(1));
    expect(opacity(tester, 'sequence-event-3'), 1);

    await tester.tap(key('sequence-clear-filters'));
    await tester.pumpAndSettle();
    expect(opacity(tester, 'sequence-event-1'), 1);
    expect(key('sequence-gospel-none'), findsOneWidget);
  });

  testWidgets('opens the passages an ordering rests on', (tester) async {
    final sequence = _sequence.copyWith(
      groupings: [],
      edges: [
        SequenceEdgeEntry(
          before: 1,
          after: 2,
          bases: ["Mark's order", 'Mark 1:14; John 2:1-2: then'],
        ),
        ..._sequence.edges.skip(1),
      ],
    );
    final opened = await open(tester, sequence: sequence);
    await tester.tap(key('sequence-event-2'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Mark's order; "), findsOneWidget);
    await tester.tap(key('sequence-basis-John 2:1-2'));
    await tester.pumpAndSettle();
    expect(opened.single.bookIndex, 42);
    expect(opened.single.reference, '2:1–2');
  });

  testWidgets('lights the orderings one witness gives', (tester) async {
    final sequence = _sequence.copyWith(
      groupings: [],
      edges: [
        for (final e in _sequence.edges)
          SequenceEdgeEntry(
            before: e.before,
            after: e.after,
            bases: [
              "Robertson's harmony (1922)",
              if (e.before >= 3) "Mark's order",
            ],
          ),
      ],
    );
    await open(tester, sequence: sequence);
    await tester.tap(key('sequence-witness'));
    await tester.pumpAndSettle();
    // The witness ordering the most first.
    expect(
      tester.getTopLeft(key("sequence-witness-Robertson's harmony (1922)")).dy,
      lessThan(tester.getTopLeft(key("sequence-witness-Mark's order")).dy),
    );
    expect(find.text("Mark's order · 3 events"), findsOneWidget);
    await tester.tap(key("sequence-witness-Mark's order"));
    await tester.pumpAndSettle();
    expect(opacity(tester, 'sequence-event-3'), 1);
    expect(opacity(tester, 'sequence-event-5'), 1);
    expect(opacity(tester, 'sequence-event-2'), lessThan(1));
  });

  testWidgets('wide, the panel stands beside the graph', (tester) async {
    await open(tester, size: const Size(1400, 900));
    final panel = tester.getRect(key('sequence-panel'));
    final graph = tester.getRect(key('sequence-graph'));
    expect(panel.left, greaterThanOrEqualTo(graph.right));
    expect(panel.height, greaterThan(graph.height * 0.8));
  });

  testWidgets('an event told more than once is read side by side', (
    tester,
  ) async {
    final events = {
      ..._events,
      4: _events[4]!.copyWith(passages: [_at(41, 1, 16), _at(40, 4, 18)]),
    };
    await open(tester, events: events);
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-event-5'));
    await tester.pumpAndSettle();
    expect(key('sequence-panel-parallels'), findsNothing);
    await tester.tap(key('sequence-event-4'));
    await tester.pumpAndSettle();
    await tester.tap(key('sequence-panel-parallels'));
    await tester.pumpAndSettle();
    expect(find.byType(EventParallelsPage), findsOneWidget);
    expect(find.text('2 accounts'), findsOneWidget);
  });

  testWidgets('marks the years where the order reaches them, kept', (
    tester,
  ) async {
    final events = {
      for (final e in _events.values)
        e.id: e.copyWith(year: e.id <= 2 ? 26 : (e.id == 3 ? 28 : 27)),
    };
    await open(tester, events: events);
    await tester.tap(key('sequence-fold-toggle'));
    await tester.pumpAndSettle();
    expect(find.text('AD 26'), findsOneWidget);
    expect(find.text('AD 28'), findsOneWidget);
    // Not marked back from 28 to 27.
    expect(find.text('AD 27'), findsNothing);
    final mark = tester.getTopLeft(key('sequence-year-28')).dy;
    expect(mark, lessThan(tester.getTopLeft(key('sequence-event-3')).dy));
    expect(mark, greaterThan(tester.getTopLeft(key('sequence-event-2')).dy));

    await tester.tap(key('sequence-outline'));
    await tester.pumpAndSettle();
    expect(key('sequence-outline-year-26'), findsOneWidget);
    expect(key('sequence-outline-year-28'), findsOneWidget);
    await tester.tap(key('sequence-outline'));
    await tester.pumpAndSettle();

    await menu(tester, 'sequence-years');
    expect(find.text('AD 26'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(eventSequenceYearsKey), isFalse);
    await menu(tester, 'sequence-years');
  });

  testWidgets('a sequence of one year marks none', (tester) async {
    await open(tester);
    await tester.tap(key('sequence-menu'));
    await tester.pumpAndSettle();
    expect(key('sequence-years'), findsNothing);
  });

  testWidgets('an order set aside is told in the panel and drawn apart', (
    tester,
  ) async {
    final sequence = _sequence.copyWith(
      groupings: [],
      setAside: [
        SequenceSetAsideEntry(
          basis: "Luke's order",
          why: 'Luke 4:38–5:11 heals first; Mark is kept.',
          events: [5, 4],
        ),
      ],
    );
    final opened = await open(tester, sequence: sequence);
    expect(key('sequence-set-aside-edges'), findsNothing);
    await tester.tap(key('sequence-event-3'));
    await tester.pumpAndSettle();
    expect(find.text('Set aside'), findsNothing);

    await tester.tap(key('sequence-event-4'));
    await tester.pumpAndSettle();
    expect(find.text('Set aside'), findsOneWidget);
    await tester.tap(key('sequence-panel-set-aside'));
    await tester.pumpAndSettle();
    expect(key('sequence-set-aside-edges'), findsOneWidget);
    // The menu turns them off again.
    await menu(tester, 'sequence-set-aside');
    expect(key('sequence-set-aside-edges'), findsNothing);

    await tester.tap(key('sequence-set-aside-event-5'));
    await tester.pumpAndSettle();
    expect(panelTitle("Peter's Mother-in-law"), findsOneWidget);
    await tester.tap(key('sequence-basis-Luke 4:38–5:11'));
    await tester.pumpAndSettle();
    expect(opened.single.bookIndex, 41);
    expect(opened.single.reference, '4:38–5:11');
  });
}
