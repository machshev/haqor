// Build assets/map/basemap.json, the coastlines, lakes and rivers the place
// maps draw, from Natural Earth (public domain, naturalearthdata.com) and,
// over Israel and Transjordan, OpenBible.info's Bible geocoding data (its
// OpenStreetMap geometry, ODbL 1.0).
//
// The app draws its maps offline, so the base layer is bundled: land, lakes
// and rivers clipped to the lands of the Bible, from Spain to Persia (the
// lesser rivers only over the Levant and the Armenian highlands), and
// simplified until they weigh a few hundred kilobytes. Natural Earth's 1:10m
// land forms a single coastline with finer detail across the Levant and
// its Mediterranean shore and Elat traced from ESA WorldCover. The lakes and
// rivers are OpenStreetMap's as OpenBible.info gathers them: the Sea of
// Galilee, the Dead Sea's two basins and Lake Huleh as it was before it was
// drained; the Jordan, the Jabbok, the Arnon and the other rivers; and the
// wadis, which the app draws only close in.
//
//   tool/fetch-basemap.sh    # downloads the pinned layers and runs this
//
// Usage: dart run tool/build_basemap.dart <natural-earth-geojson-dir>
//            <openbible-checkout> <haqor.db> <out>
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

/// [west, south, east, north] in degrees.
typedef Box = List<double>;

const Box world = [-12, 4, 64, 48];
const Box levant = [31, 27.5, 40, 37.5];
const Box israel = [34.2, 29.4, 36.9, 33.6];

/// The Armenian highlands, where the rivers of Eden are traced: the heads of
/// the Euphrates and the Tigris, the Araxes and the Rioni.
const Box armenia = [38.8, 37.0, 47.0, 43.3];

/// Douglas–Peucker tolerances, in degrees.
const coarse = 0.03;
const fine = 0.004;
const finest = 0.0003;

/// OpenBible.info's lake outlines, by geometry id: OpenStreetMap's Sea of
/// Galilee and Dead Sea (its northern basin and its southern, now
/// evaporation ponds), and OpenBible's own outline of Lake Huleh, drained in
/// the 1950s.
const israelLakes = ['gdea47d', 'g3971fe', 'gcd2026', 'gb1a444'];

typedef Ring = List<math.Point<double>>;

Iterable<Ring> rings(Map<String, dynamic> geometry) sync* {
  Ring ring(List<dynamic> coordinates) => [
    for (final c in coordinates)
      math.Point((c[0] as num).toDouble(), (c[1] as num).toDouble()),
  ];
  final coordinates = geometry['coordinates'] as List<dynamic>;
  switch (geometry['type']) {
    case 'Polygon':
      for (final r in coordinates) {
        yield ring(r as List<dynamic>);
      }
    case 'MultiPolygon':
      for (final polygon in coordinates) {
        for (final r in polygon as List<dynamic>) {
          yield ring(r as List<dynamic>);
        }
      }
    case 'LineString':
      yield ring(coordinates);
    case 'MultiLineString':
      for (final line in coordinates) {
        yield ring(line as List<dynamic>);
      }
  }
}

/// Clip a closed ring to [box] (Sutherland–Hodgman, one edge at a time).
Ring clipPolygon(Ring ring, Box box) {
  var out = ring;
  final edges =
      <
        (
          bool Function(math.Point<double>),
          math.Point<double> Function(math.Point<double>, math.Point<double>),
        )
      >[
        ((p) => p.x >= box[0], (a, b) => _atX(a, b, box[0])),
        ((p) => p.x <= box[2], (a, b) => _atX(a, b, box[2])),
        ((p) => p.y >= box[1], (a, b) => _atY(a, b, box[1])),
        ((p) => p.y <= box[3], (a, b) => _atY(a, b, box[3])),
      ];
  for (final (inside, cross) in edges) {
    if (out.isEmpty) break;
    final input = out;
    out = [];
    for (var i = 0; i < input.length; i++) {
      final current = input[i];
      final previous = input[(i + input.length - 1) % input.length];
      if (inside(current)) {
        if (!inside(previous)) out.add(cross(previous, current));
        out.add(current);
      } else if (inside(previous)) {
        out.add(cross(previous, current));
      }
    }
  }
  return out;
}

math.Point<double> _atX(math.Point<double> a, math.Point<double> b, double x) =>
    math.Point(x, a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x));

math.Point<double> _atY(math.Point<double> a, math.Point<double> b, double y) =>
    math.Point(a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y), y);

bool _inBox(math.Point<double> p, Box box) =>
    p.x >= box[0] && p.x <= box[2] && p.y >= box[1] && p.y <= box[3];

/// The runs of a line inside [box]. Points outside are dropped, which cuts a
/// river at the edge to within a segment of it: enough at map scale.
List<Ring> clipLine(Ring line, Box box) {
  final out = <Ring>[];
  var run = <math.Point<double>>[];
  for (final p in line) {
    if (_inBox(p, box)) {
      run.add(p);
    } else if (run.isNotEmpty) {
      out.add(run);
      run = [];
    }
  }
  if (run.isNotEmpty) out.add(run);
  return out.where((r) => r.length >= 2).toList();
}

// Index tenths of a degree around every mapped identification, including
// alternatives. Only the builder needs the gazetteer, not the map painter.
class PlaceDetail {
  PlaceDetail(String db) {
    final rows = Process.runSync('sqlite3', [
      '-readonly',
      '-separator',
      '|',
      db,
      'SELECT longitude, latitude FROM name_location '
          'UNION SELECT longitude, latitude FROM game_place',
    ]);
    if (rows.exitCode != 0) throw StateError('sqlite3: ${rows.stderr}');
    for (final row in const LineSplitter().convert(rows.stdout as String)) {
      final [lon, lat] = row.split('|').map(double.parse).toList();
      for (var x = (lon * 10).floor() - 1; x <= (lon * 10).floor() + 1; x++) {
        for (var y = (lat * 10).floor() - 1; y <= (lat * 10).floor() + 1; y++) {
          _cells.add((x, y));
        }
      }
    }
  }

  final _cells = <(int, int)>{};
  bool near(math.Point<double> p) =>
      _cells.contains(((p.x * 10).floor(), (p.y * 10).floor()));
}

Ring simplify(Ring points, double tolerance, {PlaceDetail? detail}) {
  if (points.length < 3) return points;
  // Weight each vertex once. Use one continuous ring, since drawing
  // coarse land beneath a finer outline fills in bays.
  double limit(math.Point<double> p) {
    if (detail == null) return tolerance;
    if (_inBox(p, israel) || detail.near(p)) return 0.0001;
    if (_inBox(p, levant)) return 0.001;
    return tolerance;
  }

  final limits = points.map(limit).toList();
  final keep = List.filled(points.length, false);
  keep[0] = keep[points.length - 1] = true;
  final stack = <(int, int)>[(0, points.length - 1)];
  while (stack.isNotEmpty) {
    final (first, last) = stack.removeLast();
    var furthest = -1;
    var distance = 0.0;
    for (var i = first + 1; i < last; i++) {
      final p = points[i];
      final d = _segmentDistance(p, points[first], points[last]) / limits[i];
      if (d > distance) {
        distance = d;
        furthest = i;
      }
    }
    if (furthest >= 0 && distance > 1) {
      keep[furthest] = true;
      stack
        ..add((first, furthest))
        ..add((furthest, last));
    }
  }
  return [
    for (var i = 0; i < points.length; i++)
      if (keep[i]) points[i],
  ];
}

double _segmentDistance(
  math.Point<double> p,
  math.Point<double> a,
  math.Point<double> b,
) {
  final dx = b.x - a.x, dy = b.y - a.y;
  final length = dx * dx + dy * dy;
  if (length == 0) return p.distanceTo(a);
  final t = (((p.x - a.x) * dx + (p.y - a.y) * dy) / length).clamp(0.0, 1.0);
  return p.distanceTo(math.Point(a.x + t * dx, a.y + t * dy));
}

double _area(Ring r) {
  var sum = 0.0;
  for (var i = 0; i < r.length; i++) {
    final a = r[i], b = r[(i + 1) % r.length];
    sum += a.x * b.y - b.x * a.y;
  }
  return sum.abs() / 2;
}

/// A ring as the asset stores it: longitude, latitude, … to [places]
/// decimal places (three, about 100 m, the precision the maps can show but
/// over Israel and Transjordan, where they show four).
List<num> flat(Ring ring, {int places = 3}) {
  final scale = math.pow(10, places);
  return [
    for (final p in ring) ...[
      (p.x * scale).round() / scale,
      (p.y * scale).round() / scale,
    ],
  ];
}

List<Map<String, dynamic>> features(Directory dir, String name) {
  final file = File('${dir.path}/$name.geojson');
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return (json['features'] as List<dynamic>).cast<Map<String, dynamic>>();
}

// Generalised shoreline at Elat, traced from water class 80 in ESA
// WorldCover 2021 v200, tile N27E033 (https://doi.org/10.5281/zenodo.7254221).
// Follow the open bay, omitting modern marina basins and harbour works.
// The two endpoints are vertices of the pinned Natural Earth 10m coast.
const _elat = [
  (34.976085, 29.477037),
  (34.9815, 29.4810),
  (34.9847, 29.4850),
  (34.9865, 29.4910),
  (34.9895, 29.4970),
  (34.9922, 29.5010),
  (34.9935, 29.5090),
  (34.9957, 29.5150),
  (35.0002, 29.5210),
  (35.0008, 29.5250),
  (34.9997, 29.5300),
  (34.9937, 29.5335),
  (34.9877, 29.5375),
  (34.9817, 29.5408),
  (34.9777, 29.5428),
  (34.9717, 29.5453),
  (34.9677, 29.5470),
  (34.9617, 29.5488),
  (34.9577, 29.5495),
  (34.9557, 29.5498),
  (34.9537, 29.5483),
  (34.9517, 29.5435),
  (34.9477, 29.5408),
  (34.9457, 29.5388),
  (34.9437, 29.5357),
  (34.9417, 29.5313),
  (34.9352, 29.5250),
  (34.9290, 29.5190),
  (34.9263, 29.5130),
  (34.9227, 29.5090),
  (34.9188, 29.5050),
  (34.9163, 29.5010),
  (34.9142, 29.4990),
  (34.9068, 29.4950),
  (34.9032, 29.4910),
  (34.893728, 29.490546),
];

List<List<num>> coastlines(Directory dir, PlaceDetail detail) {
  // ESA WorldCover 2021 v200, tiles N30E033 and N33E033. The trace follows
  // the open sea (class 80), averaged over 2x2 pixels and smoothed with a
  // Gaussian (sigma 1.4 averaged pixels). The 50% contour is simplified
  // to 0.0001 degrees. Keep those vertices when simplifying the rest.
  final feature =
      jsonDecode(File('tool/levant-coast.geojson').readAsStringSync())
          as Map<String, dynamic>;
  final shore = rings(feature['geometry'] as Map<String, dynamic>).single;
  const south = math.Point(34.047048, 31.229193);
  const north = math.Point(35.47047, 33.902086);
  var traced = false;
  final out = <List<num>>[];
  final bay = [for (final (x, y) in _elat) math.Point(x, y)];
  var replaced = false;
  for (final feature in features(dir, 'ne_10m_land')) {
    for (final ring in rings(feature['geometry'] as Map<String, dynamic>)) {
      final land = clipPolygon(ring, world);
      if (land.length < 3) continue;
      final start = land.indexOf(bay.first);
      if (start >= 0) {
        final end = land.indexOf(bay.last, start);
        if (end < 0 || replaced) throw StateError('Unexpected Elat coastline');
        land.replaceRange(start, end + 1, bay);
        replaced = true;
      }
      final middle = _middle(land);
      final minArea = detail.near(middle)
          ? 0.00001
          : _inBox(middle, levant)
          ? 0.002
          : 0.05;
      if (_area(land) < minArea) continue;
      final from = land.indexOf(south);
      final Ring simple;
      if (from >= 0) {
        final to = land.indexOf(north, from);
        if (to < 0 || traced) {
          throw StateError('Unexpected Mediterranean coastline');
        }
        simple = [
          ...simplify(land.sublist(0, from), 0.01, detail: detail),
          ...shore,
          ...simplify(land.sublist(to), 0.01, detail: detail),
        ];
        traced = true;
      } else {
        simple = simplify(land, 0.01, detail: detail);
      }
      if (simple.length >= 3) out.add(flat(simple, places: 5));
    }
  }
  if (!traced) throw StateError('Missing Mediterranean coastline');
  if (!replaced) throw StateError('Missing Elat coastline');
  return out;
}

const coastCredit =
    'Elat and Gaza to Beirut shorelines adapted from ESA WorldCover 2021 v200 (CC BY 4.0)';

/// Polygons of [layer] within [box], simplified, those smaller than
/// [minArea] square degrees left out, and those whose middle is in [except]
/// too.
List<List<num>> polygons(
  Directory dir,
  String layer,
  Box box,
  double tolerance, {
  double minArea = 0.002,
  Box? except,
  PlaceDetail? detail,
  int places = 3,
}) {
  final out = <List<num>>[];
  for (final feature in features(dir, layer)) {
    final geometry = feature['geometry'] as Map<String, dynamic>?;
    if (geometry == null) continue;
    for (final ring in rings(geometry)) {
      if (except != null && _inBox(_middle(ring), except)) continue;
      var clipped = clipPolygon(ring, box);
      if (clipped.length < 3) continue;
      clipped = simplify(clipped, tolerance, detail: detail);
      if (clipped.length < 3 || _area(clipped) < minArea) continue;
      out.add(flat(clipped, places: places));
    }
  }
  return out;
}

/// The middle of a shape's bounding box.
math.Point<double> _middle(Ring ring) {
  final xs = ring.map((p) => p.x), ys = ring.map((p) => p.y);
  return math.Point(
    (xs.reduce(math.min) + xs.reduce(math.max)) / 2,
    (ys.reduce(math.min) + ys.reduce(math.max)) / 2,
  );
}

/// OpenBible.info's water over [israel]: its lakes, and the courses of the
/// places it calls rivers, and those it calls wadis or valleys, each as
/// OpenStreetMap draws it.
({List<List<num>> lakes, List<List<num>> rivers, List<List<num>> wadis})
openBibleWater(Directory checkout) {
  final index = <String, Map<String, dynamic>>{
    for (final line in File(
      '${checkout.path}/data/geometry.jsonl',
    ).readAsLinesSync())
      if (line.isNotEmpty)
        (jsonDecode(line) as Map<String, dynamic>)['id'] as String:
            jsonDecode(line) as Map<String, dynamic>,
  };
  Map<String, dynamic> geometry(String id) {
    final file = index[id]!['geojson_file'] as String;
    final json = jsonDecode(
      File('${checkout.path}/geometry/$file').readAsStringSync(),
    );
    return (json as Map<String, dynamic>)['geometry'] as Map<String, dynamic>;
  }

  final lakes = [
    for (final id in israelLakes)
      for (final ring in rings(geometry(id)))
        flat(simplify(ring, 0.00004), places: 5),
  ];

  // What each course is, by the kind of the places that resolve to it.
  final kinds = <String, Set<String>>{};
  for (final line in File(
    '${checkout.path}/data/ancient.jsonl',
  ).readAsLinesSync()) {
    if (line.isEmpty) continue;
    final place = jsonDecode(line) as Map<String, dynamic>;
    for (final identification
        in (place['identifications'] as List<dynamic>? ?? const [])) {
      for (final resolution
          in ((identification as Map<String, dynamic>)['resolutions']
                  as List<dynamic>? ??
              const [])) {
        final r = resolution as Map<String, dynamic>;
        final id = r['precise_geometry_id'] ?? r['geometry_id'];
        final kind = r['type'];
        if (id is String && kind is String) {
          (kinds[id] ??= {}).add(kind);
        }
      }
    }
  }
  final rivers = <List<num>>[], wadis = <List<num>>[];
  for (final MapEntry(key: id, value: entry) in index.entries) {
    if (entry['format'] != 'osm' || entry['geometry'] != 'path') continue;
    if (entry['land_or_water'] != 'water') continue;
    final kind = kinds[id] ?? const {};
    final List<List<num>> into;
    if (kind.contains('river')) {
      into = rivers;
    } else if (kind.contains('wadi') || kind.contains('valley')) {
      into = wadis;
    } else {
      continue;
    }
    for (final line in rings(geometry(id))) {
      for (final run in clipLine(line, israel)) {
        final simple = simplify(run, finest);
        if (simple.length >= 2) into.add(flat(simple, places: 4));
      }
    }
  }
  return (lakes: lakes, rivers: rivers, wadis: wadis);
}

void main(List<String> args) {
  if (args.length != 4) {
    stderr.writeln(
      'usage: build_basemap.dart <natural-earth-geojson-dir> '
      '<openbible-checkout> <haqor.db> <out>',
    );
    exit(64);
  }
  final dir = Directory(args[0]);
  final water = openBibleWater(Directory(args[1]));
  final detail = PlaceDetail(args[2]);
  final land = coastlines(dir, detail);
  final lakes = [
    ...polygons(
      dir,
      'ne_10m_lakes',
      world,
      fine,
      minArea: 0.01,
      except: israel,
      detail: detail,
      places: 4,
    ),
    ...water.lakes,
  ];
  final rivers = <List<num>>[];
  for (final feature in features(dir, 'ne_10m_rivers_lake_centerlines')) {
    final properties = feature['properties'] as Map<String, dynamic>;
    // The major rivers everywhere; every river near the Levant and in the
    // Armenian highlands.
    final rank = (properties['scalerank'] as num?) ?? 10;
    final geometry = feature['geometry'] as Map<String, dynamic>?;
    if (geometry == null) continue;
    for (final line in rings(geometry)) {
      // OpenBible.info's courses replace Natural Earth's (the Jordan's) here.
      if (_inBox(_middle(line), israel)) continue;
      for (final run in [
        if (rank <= 5) ...clipLine(line, world),
        if (rank > 5) ...clipLine(line, levant),
        if (rank > 5) ...clipLine(line, armenia),
      ]) {
        final simple = simplify(run, rank <= 5 ? coarse / 2 : fine);
        if (simple.length >= 2) rivers.add(flat(simple));
      }
    }
  }
  // Natural Earth leaves the Rioni out of its rivers but for its supplement
  // over Europe, which has it and the lesser rivers of Armenia: these over
  // the Armenian highlands.
  for (final feature in features(dir, 'ne_10m_rivers_europe')) {
    final geometry = feature['geometry'] as Map<String, dynamic>?;
    if (geometry == null) continue;
    for (final line in rings(geometry)) {
      for (final run in clipLine(line, armenia)) {
        final simple = simplify(run, fine);
        if (simple.length >= 2) rivers.add(flat(simple));
      }
    }
  }
  rivers.addAll(water.rivers);
  final out = {
    'source':
        'Natural Earth (public domain), naturalearthdata.com, v5.1.2; over '
        'Israel and Transjordan, OpenBible.info Bible Geocoding Data (CC BY '
        '4.0) and its OpenStreetMap geometry (© OpenStreetMap contributors, '
        'ODbL 1.0); $coastCredit',
    'bounds': world,
    'land': land,
    'lakes': lakes,
    'rivers': rivers,
    'wadis': water.wadis,
  };
  File(args[3])
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode(out));
  stdout.writeln(
    'Wrote ${land.length} land, ${lakes.length} lake, ${rivers.length} river '
    'and ${water.wadis.length} wadi shapes to ${args[3]}',
  );
}
