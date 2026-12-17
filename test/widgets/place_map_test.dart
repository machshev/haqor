import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/widgets/place_map.dart';
import 'package:haqor/src/widgets/road_network.dart';

final _basemap = Basemap.parse(
  '{"land":[[30,28,40,28,40,36,30,36]],"lakes":[],"rivers":[],'
  '"wadis":[[35.3,31.8,35.4,31.7]]}',
);

/// A square of land about [longitude], [latitude], [half] degrees each way.
List<double> _square(double longitude, double latitude, double half) => [
  longitude - half,
  latitude - half,
  longitude + half,
  latitude - half,
  longitude + half,
  latitude + half,
  longitude - half,
  latitude + half,
];

Future<MapPin?> _tapMap(
  WidgetTester tester,
  List<MapPin> pins,
  Offset at,
) async {
  MapPin? tapped;
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 400,
          child: PlaceMap(
            basemap: _basemap,
            pins: pins,
            onPinTap: (pin) => tapped = pin,
          ),
        ),
      ),
    ),
  );
  final map = tester.getTopLeft(find.byType(PlaceMap));
  await tester.tapAt(map + at);
  // Past the double-tap timeout, which holds a single tap back.
  await tester.pump(const Duration(milliseconds: 500));
  return tapped;
}

void main() {
  _fitFocusTests();
  _legendTests();
  test('the basemap reads its wadis', () {
    expect(_basemap.wadis.single, [35.3, 31.8, 35.4, 31.7]);
  });

  test('relief layers say where they are and when they are drawn', () {
    final [overview, detail] = Relief.parse(
      '{"layers":['
      '{"file":"a.png","bounds":[-12,4,64,48],"lowest":-450,"highest":5200,'
      '"fade":2,"minScale":0},'
      '{"file":"b.png","bounds":[35,31.5,35.5,32],"lowest":-450,'
      '"highest":2850,"fade":0.04,"minScale":400}]}',
    );
    expect(overview.file, 'a.png');
    expect(detail.minScale, 400);
    // Jerusalem's surroundings, within the detailed layer and clear of its
    // faded edges.
    const jerusalem = Rect.fromLTRB(35.15, 31.7, 35.3, 31.85);
    expect(detail.overlaps(jerusalem), isTrue);
    expect(detail.covers(jerusalem), isTrue);
    // Galilee is outside it.
    const galilee = Rect.fromLTRB(35.4, 32.7, 35.7, 32.9);
    expect(detail.overlaps(galilee), isFalse);
    // A view running into its faded edge is not covered.
    const edge = Rect.fromLTRB(35.01, 31.7, 35.3, 31.85);
    expect(detail.covers(edge), isFalse);
    final layers = [overview, detail];
    expect(Relief.needed(layers, jerusalem, 400), [detail]);
    expect(Relief.needed(layers, jerusalem, 399), [overview]);
    expect(Relief.needed(layers, edge, 400), [detail, overview]);
    expect(Relief.needed(layers, galilee, 400), [overview]);
  });

  test('regions are ground, settlements and rivers are pins', () {
    const egypt = MapPin(
      latitude: 30,
      longitude: 31,
      label: 'Egypt',
      kind: 'region',
    );
    const bethel = MapPin(
      latitude: 31.93,
      longitude: 35.22,
      label: 'Bethel',
      kind: 'settlement',
    );
    const jordan = MapPin(
      latitude: 32,
      longitude: 35.55,
      label: 'Jordan',
      kind: 'river',
    );
    expect(egypt.isArea, isTrue);
    expect(bethel.isArea, isFalse);
    expect(jordan.isArea, isFalse);
  });

  testWidgets('a tap inside a region opens it', (tester) async {
    // A lone region: the map fits its ground, so the map's middle is inside
    // it, and a tap below its name, away from any pin, still finds it.
    final edom = MapPin(
      latitude: 30.5,
      longitude: 35.5,
      label: 'Edom',
      id: 1,
      kind: 'region',
      area: [_square(35.5, 30.5, 0.4)],
    );
    expect(await _tapMap(tester, [edom], const Offset(200, 260)), edom);
    // Outside its ground, nothing.
    expect(await _tapMap(tester, [edom], const Offset(10, 10)), isNull);
  });

  testWidgets('a tap on a river opens it', (tester) async {
    final jordan = MapPin(
      latitude: 32.3,
      longitude: 35.55,
      label: 'Jordan',
      id: 2,
      kind: 'river',
      line: const [
        [35.55, 32.7, 35.55, 31.8],
      ],
    );
    // The map fits the course, so it runs down the middle; a tap beside it,
    // well away from the pin, finds it.
    expect(await _tapMap(tester, [jordan], const Offset(204, 260)), jordan);
  });

  testWidgets('a pin is found before the region around it', (tester) async {
    final judah = MapPin(
      latitude: 31.5,
      longitude: 35.1,
      label: 'Judah',
      id: 1,
      kind: 'region',
      area: [_square(35.1, 31.5, 0.5)],
    );
    const hebron = MapPin(
      latitude: 31.2,
      longitude: 35.1,
      label: 'Hebron',
      id: 2,
      kind: 'settlement',
    );
    MapPin? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 400,
            height: 400,
            child: PlaceMap(
              basemap: _basemap,
              pins: [judah, hebron],
              onPinTap: (pin) => tapped = pin,
            ),
          ),
        ),
      ),
    );
    final state = tester.getTopLeft(find.byType(PlaceMap));
    // The map fits Judah's ground, at least 1.6 degrees with a margin of
    // 0.3 times that, to its 400 pixels; Hebron is 0.3 degrees below the
    // middle.
    const perDegree = 400 / (1.6 * 1.3);
    await tester.tapAt(state + const Offset(200, 200 + .3 * perDegree));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tapped, hebron);
  });
}

void _fitFocusTests() {
  testWidgets('fitFocus zooms in to fit the focus', (tester) async {
    const a = MapPin(latitude: 31, longitude: 35, label: 'A', id: 1);
    const b = MapPin(latitude: 31, longitude: 35.05, label: 'B', id: 2);
    const c = MapPin(latitude: 35, longitude: 38, label: 'C', id: 3);
    MapPin? tapped;
    Widget map(List<double>? focus) => MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 400,
          child: PlaceMap(
            basemap: _basemap,
            pins: const [a, b, c],
            focus: focus,
            fitFocus: true,
            onPinTap: (pin) => tapped = pin,
          ),
        ),
      ),
    );
    await tester.pumpWidget(map(null));
    await tester.pumpWidget(map(const [35, 31, 35.05, 31]));
    await tester.pump();
    // A quarter of the 1.6 degrees fills 80% of 400 pixels: 800 a degree,
    // so A and B lie about 17 pixels either side of the middle.
    final middle = tester.getCenter(find.byType(PlaceMap));
    final half = .025 * math.cos(32 * math.pi / 180) * 800;
    await tester.tapAt(middle - Offset(half, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tapped, a);
    await tester.tapAt(middle + Offset(half, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tapped, b);
  });
}

void _legendTests() {
  // A trail between two places, its middle segment on a road.
  final roads = RoadNetwork.parse(jsonEncode({'nodes': [], 'fragments': []}))
    ..addTrails(
      jsonEncode({
        'trails': [
          [35.0, 31.0, 35.3, 31.0, 35.1, 31.05, 35.2, 31.05],
        ],
        'roads': [
          [1, 2],
        ],
      }),
    );
  Widget map(List<double> leg) => MaterialApp(
    home: Center(
      child: SizedBox(
        width: 400,
        height: 400,
        child: PlaceMap(
          basemap: _basemap,
          roads: roads,
          pins: const [],
          legs: [MapLeg(leg)],
        ),
      ),
    ),
  );

  testWidgets('a leg partly on a highway brings the road legend', (
    tester,
  ) async {
    await tester.pumpWidget(map(const [35.0, 31.0, 35.3, 31.0]));
    await tester.pump();
    expect(find.byKey(const ValueKey('route-legend')), findsOneWidget);
    expect(find.text('On a highway'), findsOneWidget);
    expect(find.text('Across country'), findsOneWidget);
  });

  testWidgets('a leg off every highway has no legend', (tester) async {
    await tester.pumpWidget(map(const [35.0, 31.0, 35.05, 31.2]));
    await tester.pump();
    expect(find.byKey(const ValueKey('route-legend')), findsNothing);
  });
}
