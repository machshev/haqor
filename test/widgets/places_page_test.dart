import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/place_map.dart';
import 'package:haqor/src/widgets/places_page.dart';

/// A square of land round the Levant.
final _basemap = Basemap.parse('{"land":[[30,28,40,28,40,36,30,36]]}');

PlaceListEntry _place(
  int id,
  String name, {
  String kind = 'settlement',
  List<String> otherNames = const [],
  List<int> regions = const [],
  int occurrences = 1,
  int newTestamentVerses = 0,
  List<List<double>> area = const [],
  bool estimated = false,
}) => PlaceListEntry(
  place: NameSummaryEntry(
    id: id,
    key: 'k$id@Gen.1.1',
    name: name,
    kind: 'place',
    description: '',
    origin: '',
    occurrences: occurrences,
    newTestamentVerses: newTestamentVerses,
  ),
  location: PlaceLocationEntry(
    latitude: 31.7,
    longitude: 35.2,
    confidence: 1000,
    kind: kind,
    label: '',
    area: area,
    line: const [],
    estimated: estimated,
  ),
  otherNames: otherNames,
  regions: regions,
);

JourneyStopEntry _stop(
  PlaceListEntry place, {
  required int book,
  required int chapter,
  required int verse,
  String? label,
  bool bySea = false,
  bool drawn = true,
  List<double> via = const [],
  String note = '',
}) => JourneyStopEntry(
  place: place.place,
  label: label ?? place.place.name,
  location: place.location,
  book: book,
  chapter: chapter,
  verse: verse,
  bySea: bySea,
  drawn: drawn,
  via: via,
  note: note,
);

/// Where the reader was sent: book (from 0), chapter and verse.
final _readAt = <(int, int, int)>[];

Future<void> _pumpPlaces(
  WidgetTester tester, {
  int? initialJourneyId,
  PlacesPassage? initialPassage,
  List<PlaceListEntry> more = const [],
}) async {
  final requests = <GetPlaces>[];
  final journeyRequests = <GetJourneys>[];
  _readAt.clear();
  tester.view.physicalSize = const Size(600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: PlacesPage(
        useEnglishBookNames: true,
        sendRequest: requests.add,
        sendJourneysRequest: journeyRequests.add,
        initialJourneyId: initialJourneyId,
        initialPassage: initialPassage,
        basemap: _basemap,
        onNavigateToPassage: (book, chapter, verse) =>
            _readAt.add((book, chapter, verse)),
      ),
    ),
  );
  // Nazareth's site stands in for one Haqor only estimates.
  final nazareth = _place(4, 'Nazareth', occurrences: 0, estimated: true);
  final bethlehem = _place(1, 'Bethlehem');
  final egypt = _place(5, 'Egypt', kind: 'region');
  assignRustSignal['Journeys']!(
    Journeys(
      requestId: journeyRequests.single.requestId,
      journeys: [
        JourneyEntry(
          id: 1,
          name: 'The flight into Egypt',
          summary: 'Joseph takes the child to Egypt.',
          stops: [
            _stop(bethlehem, book: 40, chapter: 2, verse: 1),
            _stop(
              egypt,
              book: 40,
              chapter: 2,
              verse: 14,
              drawn: false,
              note: 'Until Herod is dead.',
            ),
            _stop(
              nazareth,
              book: 40,
              chapter: 2,
              verse: 23,
              label: 'Nazareth of Galilee',
              bySea: true,
              via: const [34, 31],
            ),
          ],
        ),
      ],
    ).bincodeSerialize(),
    Uint8List(0),
  );
  assignRustSignal['Places']!(
    Places(
      requestId: requests.single.requestId,
      places: [
        _place(
          1,
          'Bethlehem',
          otherNames: const ['Beth-lehem', 'בֵּית לֶ֫חֶם'],
          regions: const [10],
          occurrences: 41,
        ),
        _place(
          2,
          'Capernaum',
          regions: const [11],
          occurrences: 0,
          area: const [
            [35.5, 32.8, 35.6, 32.8, 35.6, 32.9],
          ],
        ),
        _place(
          10,
          'Judea',
          kind: 'region',
          area: const [
            [35, 31, 35.5, 31, 35.5, 32, 35, 32],
          ],
        ),
        _place(11, 'Galilee', kind: 'region'),
        _place(3, 'Jordan', kind: 'river', regions: const [10, 11]),
        ...more,
      ],
      regions: [
        PlaceRegionEntry(id: 10, name: 'Judea', group: 'Land of Israel'),
        PlaceRegionEntry(id: 11, name: 'Galilee', group: 'Land of Israel'),
      ],
    ).bincodeSerialize(),
    Uint8List(0),
  );
  await tester.pumpAndSettle();
}

List<String> _listed(WidgetTester tester) => [
  for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
    (tile.title as Text).data!,
];

void main() {
  test('a search ignores points, hyphens and case', () {
    expect(placeSearchKey('Beth-lehem'), placeSearchKey('bethlehem'));
    expect(placeSearchKey('בֵּית לֶ֫חֶם'), 'ביתלחם');
  });

  testWidgets("a passage's places are shown until its chip is cleared", (
    tester,
  ) async {
    await _pumpPlaces(
      tester,
      initialPassage: const PlacesPassage('Matthew 4', {2, 11, 3}),
    );
    expect(find.text('In Matthew 4'), findsOneWidget);
    expect(_listed(tester), ['Capernaum', 'Galilee', 'Jordan']);
    // Its regions are among its places on the map.
    final map = tester.widget<PlaceMap>(find.byType(PlaceMap));
    expect(map.pins.map((p) => p.label), ['Capernaum', 'Galilee', 'Jordan']);

    await tester.tap(find.byTooltip('All places'));
    await tester.pumpAndSettle();
    expect(find.text('In Matthew 4'), findsNothing);
    expect(_listed(tester), hasLength(5));
  });

  testWidgets('places are found by name in English or Hebrew', (tester) async {
    await _pumpPlaces(tester);
    expect(_listed(tester), [
      'Bethlehem',
      'Capernaum',
      'Judea',
      'Galilee',
      'Jordan',
    ]);
    // Regions are not drawn as ground until asked for.
    final map = tester.widget<PlaceMap>(find.byType(PlaceMap));
    expect(map.pins.map((p) => p.label), ['Bethlehem', 'Capernaum', 'Jordan']);
    // Nor any place's ground among all kinds.
    expect(map.pins.every((p) => p.area.isEmpty), isTrue);

    await tester.enterText(find.byKey(const ValueKey('places-search')), 'לחם');
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Bethlehem']);
    expect(find.textContaining('Judea'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('places-search')),
      'beth lehem',
    );
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Bethlehem']);
  });

  testWidgets('a region narrows the list and is drawn on the map', (
    tester,
  ) async {
    await _pumpPlaces(tester);
    await tester.tap(find.byKey(const ValueKey('places-region')));
    await tester.pumpAndSettle();
    expect(find.text('Land of Israel'), findsOneWidget);
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<int>, 'Galilee'));
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Capernaum', 'Jordan']);
    final map = tester.widget<PlaceMap>(find.byType(PlaceMap));
    expect(map.pins.map((p) => p.label), ['Galilee', 'Capernaum', 'Jordan']);

    await tester.tap(find.byKey(const ValueKey('places-kinds')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'Water'));
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Jordan']);
  });

  testWidgets(
    'Eden and the ark shows Eden, its rivers and Noah on the mountain',
    (tester) async {
      await _pumpPlaces(
        tester,
        more: [
          _place(3429, 'Eden', kind: 'mountain'),
          _place(3486, 'Euphrates', kind: 'river'),
          _place(
            10003,
            'Cush',
            kind: 'region',
            area: const [
              [45, 39, 49, 39, 49, 41],
            ],
          ),
          _place(3226, 'Assyria', kind: 'region'),
        ],
      );
      expect(_listed(tester), contains('Bethlehem'));
      await tester.tap(find.byKey(const ValueKey('places-pre-flood')));
      await tester.pumpAndSettle();
      expect(_listed(tester), ['Eden', 'Euphrates', 'Cush', 'Assyria']);
      final map = tester.widget<PlaceMap>(find.byType(PlaceMap));
      // Its lands are on the map too, as ground.
      expect(map.pins.map((p) => p.label), [
        'Eden',
        'Euphrates',
        'Cush',
        'Assyria',
      ]);
      expect(map.pins[2].area, isNotEmpty);
      expect(map.focus, preFloodFocus);
      expect(map.fitFocus, isTrue);

      await tester.tap(find.byKey(const ValueKey('places-pre-flood')));
      await tester.pumpAndSettle();
      expect(_listed(tester), contains('Bethlehem'));
    },
  );

  testWidgets('the table of the nations shows the lands of Noah\'s sons', (
    tester,
  ) async {
    await _pumpPlaces(
      tester,
      more: [
        _place(3429, 'Eden', kind: 'mountain'),
        _place(
          3784,
          'Media',
          kind: 'region',
          area: const [
            [46, 33, 50, 33, 50, 37],
          ],
        ),
        _place(3857, 'Nineveh'),
      ],
    );
    await tester.tap(find.byKey(const ValueKey('places-nations')));
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Media', 'Nineveh']);
    final map = tester.widget<PlaceMap>(find.byType(PlaceMap));
    // The lands are pins: their grounds overlap too much to draw.
    expect(map.pins.map((p) => p.label), ['Media', 'Nineveh']);
    expect(map.pins.first.area, isEmpty);

    // Eden and the ark is another view, not a narrowing of this one.
    await tester.tap(find.byKey(const ValueKey('places-pre-flood')));
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Eden']);
    await tester.tap(find.byKey(const ValueKey('places-nations')));
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Media', 'Nineveh']);
  });

  testWidgets('the most named come first when asked', (tester) async {
    await _pumpPlaces(tester);
    await tester.tap(find.byKey(const ValueKey('places-kinds')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'Settlements'));
    await tester.pumpAndSettle();
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('places-order')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<PlaceOrder>, 'Most named first'),
    );
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Bethlehem', 'Capernaum']);
    // A chosen kind's ground is drawn.
    final settlements = tester.widget<PlaceMap>(find.byType(PlaceMap));
    expect(settlements.pins.last.area, isNotEmpty);
    expect(find.textContaining('Named 41 times'), findsOneWidget);
  });

  testWidgets('New Testament mentions count in the order and on the row', (
    tester,
  ) async {
    await _pumpPlaces(
      tester,
      more: [
        _place(21, 'Sidon', occurrences: 2, newTestamentVerses: 4),
        _place(22, 'Zoar', occurrences: 3),
        _place(20, 'Rome', occurrences: 0, newTestamentVerses: 8),
      ],
    );
    await tester.tap(find.byKey(const ValueKey('places-kinds')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'Settlements'));
    await tester.pumpAndSettle();
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('places-order')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<PlaceOrder>, 'Most named first'),
    );
    await tester.pumpAndSettle();
    expect(_listed(tester), [
      'Bethlehem',
      'Rome',
      'Sidon',
      'Zoar',
      'Capernaum',
    ]);

    final subtitles = {
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
        (tile.title as Text).data!: (tile.subtitle as Text).data!,
    };
    expect(subtitles['Rome'], 'settlement · Named in 8 New Testament verses');
    expect(
      subtitles['Sidon'],
      'settlement · Named 2 times in the Hebrew Bible · '
      'in 4 New Testament verses',
    );
    // Named in neither, it is not given a zero.
    expect(subtitles['Capernaum'], 'settlement · Galilee');
  });

  _journeyTests();
}

void _journeyTests() {
  testWidgets('a journey lists its stops and draws its legs', (tester) async {
    await _pumpPlaces(tester);
    // A place on a journey says so.
    expect(find.textContaining('On The flight into Egypt'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('places-journey')));
    await tester.pumpAndSettle();
    expect(find.text('New Testament'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<int>, 'The flight into Egypt'),
    );
    await tester.pumpAndSettle();

    expect(_listed(tester), ['Bethlehem', 'Egypt', 'Nazareth of Galilee']);
    expect(find.text('Joseph takes the child to Egypt.'), findsOneWidget);
    expect(find.textContaining('not on the map'), findsOneWidget);
    expect(find.textContaining('Until Herod is dead.'), findsOneWidget);
    expect(find.textContaining('low certainty'), findsOneWidget);
    // The stop with no site is passed over: one leg, by sea, by its point.
    final map = tester.widget<PlaceMap>(find.byType(PlaceMap));
    expect(map.pins.map((p) => p.label), ['Bethlehem', 'Nazareth of Galilee']);
    expect(map.pins.map((p) => p.estimated), [false, true]);
    expect(map.legs, hasLength(1));
    expect(map.legs.single.bySea, isTrue);
    expect(map.legs.single.points, [35.2, 31.7, 34, 31, 35.2, 31.7]);

    // Matthew is book 40, the reader's 39.
    await tester.tap(find.byTooltip('Read Matthew 2:23'));
    await tester.pumpAndSettle();
    expect(_readAt, [(39, 2, 23)]);
  });

  testWidgets("steps through a journey's stops, fitting each", (tester) async {
    await _pumpPlaces(tester);
    await tester.tap(find.byKey(const ValueKey('places-journey')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<int>, 'The flight into Egypt'),
    );
    await tester.pumpAndSettle();
    IconButton button(String key) =>
        tester.widget<IconButton>(find.byKey(ValueKey(key)));
    PlaceMap map() => tester.widget<PlaceMap>(find.byType(PlaceMap));
    expect(button('journey-back').onPressed, isNull);
    expect(map().fitFocus, isTrue);
    expect(map().focus, isNull);

    // Next picks the first stop on the map.
    await tester.tap(find.byKey(const ValueKey('journey-next')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListTile>(find.byKey(const ValueKey('stop-0'))).selected,
      isTrue,
    );
    expect(map().pins.where((p) => p.highlighted).map((p) => p.label), [
      'Bethlehem',
    ]);
    expect(map().focus, [35.2, 31.7]);

    // Then the next drawn, passing over Egypt, with the leg to it.
    await tester.tap(find.byKey(const ValueKey('journey-next')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListTile>(find.byKey(const ValueKey('stop-2'))).selected,
      isTrue,
    );
    expect(map().legs.single.highlighted, isTrue);
    expect(map().focus, [35.2, 31.7, 35.2, 31.7]);
    expect(button('journey-next').onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('journey-back')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListTile>(find.byKey(const ValueKey('stop-0'))).selected,
      isTrue,
    );

    // Tapping a stop picks it; its button opens the place.
    await tester.tap(find.byKey(const ValueKey('stop-2')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListTile>(find.byKey(const ValueKey('stop-2'))).selected,
      isTrue,
    );
  });

  testWidgets('opens on a journey given at the start', (tester) async {
    await _pumpPlaces(tester, initialJourneyId: 1);
    expect(_listed(tester), ['Bethlehem', 'Egypt', 'Nazareth of Galilee']);
    expect(tester.widget<PlaceMap>(find.byType(PlaceMap)).legs, hasLength(1));
  });

  testWidgets('leaving a journey brings back the places', (tester) async {
    await _pumpPlaces(tester);
    await tester.tap(find.byKey(const ValueKey('places-journey')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<int>, 'The flight into Egypt'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('No journey'));
    await tester.pumpAndSettle();
    expect(_listed(tester), hasLength(5));
    expect(tester.widget<PlaceMap>(find.byType(PlaceMap)).legs, isEmpty);
  });
}
