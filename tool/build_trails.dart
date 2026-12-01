// Build assets/map/trails.json: the ways the place maps draw the land legs of
// journeys that keep to no highway, worked out ahead of time over the lie of
// the land.
//
// A leg is drawn along the highways when it keeps to them (see `RoadNetwork`
// in lib/src/widgets/road_network.dart); this tool finds the rest, the legs
// too short for a highway or far from one, among the journeys of haqor.db and
// the movements between the events of its sequences. Each is searched for
// over a grid of the ground between its ends, at a scale to suit its length,
// joined to the roads: the way a traveller on foot would take, quickest by
// Tobler's hiking function over the heights of the Terrain Tiles (SRTM, public
// domain), off the road at half the pace of one, so that a leg takes to a
// highway where one serves; round the sea and the lakes of the basemap, not
// across them. So a leg keeps to the valleys and the level ground, and climbs
// and descends no more than it must.
//
// A leg is left straight when it is under [shortest] kilometres, or crosses
// the sea: a voyage, or a jump between scenes rather than a journey.
//
//   tool/build-trails.sh    # after haqor.db or the roads change
//
// Usage: dart run tool/build_trails.dart <haqor.db> <tile-cache-dir> <out>
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:haqor/src/widgets/road_network.dart';
import 'package:image/image.dart' as img;

/// Legs shorter than this, in kilometres, are left straight: scenes in a city.
const shortest = 2.0;

/// Legs crossing more sea than this, in kilometres, are left straight.
const mostSea = 3.0;

/// Kilometres an hour on a road; off it, Tobler's pace, at most 6 on a gentle
/// descent, is divided by [offRoad].
const roadPace = 5.0;
const offRoad = 2.0;

/// Ground under the sea or a lake costs this many times more to cross: a
/// coastline drawn a little inland is crossed, open water is not.
const wet = 40.0;

/// The Terrain Tiles' zoom for a leg of [km] kilometres: about 16 metres a
/// cell at 13, twice that at each zoom below.
int zoomFor(double km) => km < 6
    ? 13
    : km < 15
    ? 12
    : km < 40
    ? 11
    : km < 100
    ? 10
    : km < 250
    ? 9
    : km < 600
    ? 8
    : 7;

/// The most cells a leg's grid may have; past it the zoom is coarser.
const mostCells = 6000000;

const tilesUrl = 'https://s3.amazonaws.com/elevation-tiles-prod/terrarium';

typedef Leg = ({double x1, double y1, double x2, double y2});

double km(double x1, double y1, double x2, double y2) {
  final dx = (x2 - x1) * math.cos((y1 + y2) / 2 * math.pi / 180);
  final dy = y2 - y1;
  return math.sqrt(dx * dx + dy * dy) * 111.2;
}

/// Web Mercator: degrees to the world's pixels at [zoom], and back.
double pixelX(double lon, int zoom) => (lon + 180) / 360 * 256 * (1 << zoom);
double pixelY(double lat, int zoom) {
  final phi = lat * math.pi / 180;
  return (1 - math.log(math.tan(phi) + 1 / math.cos(phi)) / math.pi) /
      2 *
      256 *
      (1 << zoom);
}

double lonAt(double x, int zoom) => x / (256 * (1 << zoom)) * 360 - 180;
double latAt(double y, int zoom) {
  final n = math.pi - 2 * math.pi * y / (256 * (1 << zoom));
  return 180 / math.pi * math.atan((math.exp(n) - math.exp(-n)) / 2);
}

/// The legs to consider: every land leg between drawn journey stops, and
/// every movement between places the event sequences may draw: from any
/// place of an event to any of one it is known to follow directly, and
/// between the places of one event in turn.
List<Leg> legs(String db) {
  const location =
      '(SELECT longitude || \' \' || latitude FROM name_location l '
      'WHERE l.entity_id = %s ORDER BY l.ord LIMIT 1)';
  String at(String entity) => location.replaceAll('%s', entity);
  final queries = [
    '''
    WITH s AS (SELECT journey_id j, ord o, by_sea sea, ${at('js.entity_id')} p
               FROM journey_stop js WHERE drawn = 1)
    SELECT a.p, b.p FROM s a JOIN s b ON b.j = a.j
      AND b.o = (SELECT min(o) FROM s c WHERE c.j = a.j AND c.o > a.o)
    WHERE b.sea = 0
    ''',
    '''
    WITH p AS (SELECT event_id e, ord o, entity_id n, ${at('sp.entity_id')} p
               FROM event_sequence_place sp)
    SELECT a.p, b.p FROM event_sequence_edge ed
      JOIN p a ON a.e = ed.before_id JOIN p b ON b.e = ed.after_id
    WHERE a.n <> b.n
    UNION
    SELECT a.p, b.p FROM p a JOIN p b ON b.e = a.e AND b.o = a.o + 1
    ''',
  ];
  final out = <Leg>[];
  final seen = <(int, int, int, int)>{};
  for (final sql in queries) {
    final result = Process.runSync('sqlite3', ['-separator', '|', db, sql]);
    if (result.exitCode != 0) throw StateError('sqlite3: ${result.stderr}');
    for (final line in (result.stdout as String).split('\n')) {
      final ends = line.split('|');
      if (ends.length != 2 || ends[0].isEmpty || ends[1].isEmpty) continue;
      final a = ends[0].split(' ').map(double.parse).toList();
      final b = ends[1].split(' ').map(double.parse).toList();
      final leg = (x1: a[0], y1: a[1], x2: b[0], y2: b[1]);
      final key = RoadNetwork.trailKey(a[0], a[1], b[0], b[1]);
      final back = RoadNetwork.trailKey(b[0], b[1], a[0], a[1]);
      if (key == back || seen.contains(back) || !seen.add(key)) continue;
      out.add(leg);
    }
  }
  return out;
}

/// The basemap's land and lakes, as rings of longitude, latitude pairs, each
/// with its bounds.
class Water {
  Water(String path) {
    final data =
        jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    List<(Float64List, List<double>)> rings(String key) => [
      for (final ring in data[key] as List<dynamic>)
        if ((ring as List<dynamic>).length >= 6) _bounded(ring),
    ];
    land = rings('land');
    lakes = rings('lakes');
  }

  late final List<(Float64List, List<double>)> land, lakes;

  static (Float64List, List<double>) _bounded(List<dynamic> ring) {
    final v = Float64List.fromList([
      for (final n in ring) (n as num).toDouble(),
    ]);
    var box = [v[0], v[1], v[0], v[1]];
    for (var i = 0; i + 1 < v.length; i += 2) {
      box = [
        math.min(box[0], v[i]),
        math.min(box[1], v[i + 1]),
        math.max(box[2], v[i]),
        math.max(box[3], v[i + 1]),
      ];
    }
    return (v, box);
  }

  static bool _inside(
    List<(Float64List, List<double>)> rings,
    double x,
    double y,
  ) {
    // In any of them: the basemap's rings overlap, its coarse land under
    // its finer.
    for (final (v, box) in rings) {
      if (x < box[0] || x > box[2] || y < box[1] || y > box[3]) continue;
      var inside = false;
      final n = v.length ~/ 2;
      for (var i = 0, j = n - 1; i < n; j = i++) {
        final xi = v[i * 2], yi = v[i * 2 + 1];
        final xj = v[j * 2], yj = v[j * 2 + 1];
        if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
          inside = !inside;
        }
      }
      if (inside) return true;
    }
    return false;
  }

  bool isWet(double x, double y) =>
      !_inside(land, x, y) || _inside(lakes, x, y);

  /// Kilometres of sea, not lake, along the straight line of [leg].
  double seaAlong(Leg leg) {
    final length = km(leg.x1, leg.y1, leg.x2, leg.y2);
    final steps = math.max(1, (length / 0.5).ceil());
    var sea = 0;
    for (var s = 1; s < steps; s++) {
      final t = s / steps;
      final x = leg.x1 + (leg.x2 - leg.x1) * t;
      final y = leg.y1 + (leg.y2 - leg.y1) * t;
      if (!_inside(land, x, y)) sea++;
    }
    return sea * length / steps;
  }

  /// Which cells of a grid are under water: rows [y0], [y0] + 1, … of
  /// [height] cells, columns from [x0], [width] of them, at [zoom].
  Uint8List grid(int x0, int y0, int width, int height, int zoom) {
    final out = Uint8List(width * height);
    final west = lonAt(x0.toDouble(), zoom);
    final east = lonAt((x0 + width).toDouble(), zoom);
    final north = latAt(y0.toDouble(), zoom);
    final south = latAt((y0 + height).toDouble(), zoom);
    List<Float64List> near(List<(Float64List, List<double>)> rings) => [
      for (final (v, box) in rings)
        if (box[2] >= west &&
            box[0] <= east &&
            box[3] >= south &&
            box[1] <= north)
          v,
    ];
    final land = near(this.land), lakes = near(this.lakes);
    // Each row by the crossings of its middle with each ring's edges: wet
    // but where a ring of land covers it, and where a lake does.
    for (var j = 0; j < height; j++) {
      final lat = latAt(y0 + j + .5, zoom);
      final row = j * width;
      out.fillRange(row, row + width, 1);
      for (final (rings, isLake) in [(land, false), (lakes, true)]) {
        for (final v in rings) {
          final crossings = <double>[];
          final n = v.length ~/ 2;
          for (var i = 0, k = n - 1; i < n; k = i++) {
            final yi = v[i * 2 + 1], yk = v[k * 2 + 1];
            if ((yi > lat) != (yk > lat)) {
              final xi = v[i * 2], xk = v[k * 2];
              crossings.add(xi + (xk - xi) * (lat - yi) / (yk - yi));
            }
          }
          crossings.sort();
          for (var c = 0; c + 1 < crossings.length; c += 2) {
            final from = (pixelX(crossings[c], zoom) - x0).ceil();
            final to = (pixelX(crossings[c + 1], zoom) - x0).floor();
            for (var i = math.max(0, from); i <= math.min(width - 1, to); i++) {
              out[row + i] = isLake ? 1 : 0;
            }
          }
        }
      }
    }
    return out;
  }
}

/// The heights, in metres, of the Terrain Tiles, fetched once into [cache].
class Heights {
  Heights(this.cache);

  final String cache;
  final _tiles = <String, Float32List>{};

  Float32List _tile(int zoom, int x, int y) =>
      _tiles.putIfAbsent('$zoom/$x/$y', () {
        final file = File('$cache/$zoom/$x/$y.png');
        if (!file.existsSync()) {
          file.parent.createSync(recursive: true);
          final result = Process.runSync('curl', [
            '-sS',
            '-L',
            '--fail',
            '--retry',
            '3',
            '--output',
            file.path,
            '$tilesUrl/$zoom/$x/$y.png',
          ]);
          if (result.exitCode != 0) {
            throw StateError('tile $zoom/$x/$y: ${result.stderr}');
          }
        }
        final image = img.decodePng(file.readAsBytesSync())!;
        final out = Float32List(256 * 256);
        for (var j = 0; j < 256; j++) {
          for (var i = 0; i < 256; i++) {
            final p = image.getPixel(i, j);
            out[j * 256 + i] = p.r * 256 + p.g + p.b / 256 - 32768.0;
          }
        }
        return out;
      });

  /// The grid of heights from world pixel [x0], [y0] at [zoom].
  Float32List grid(int x0, int y0, int width, int height, int zoom) {
    final out = Float32List(width * height);
    for (var j = 0; j < height; j++) {
      final y = y0 + j;
      for (var i = 0; i < width; i++) {
        final x = x0 + i;
        out[j * width + i] = _tile(
          zoom,
          x >> 8,
          y >> 8,
        )[(y & 255) * 256 + (x & 255)];
      }
    }
    if (_tiles.length > 400) _tiles.clear();
    return out;
  }
}

/// The roads of roads.json: each fragment's points and grade.
class Roads {
  Roads(String path) {
    final data =
        jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    final nodes = [
      for (final v in data['nodes'] as List<dynamic>) (v as num).toDouble(),
    ];
    for (final f in data['fragments'] as List<dynamic>) {
      final list = f as List<dynamic>;
      final from = list[0] as int, to = list[1] as int;
      fragments.add((
        from,
        to,
        list[2] as int,
        [
          nodes[from * 2],
          nodes[from * 2 + 1],
          for (final v in list.skip(3)) (v as num).toDouble(),
          nodes[to * 2],
          nodes[to * 2 + 1],
        ],
      ));
    }
  }

  final fragments = <(int, int, int, List<double>)>[];
}

/// A binary min-heap of costs and nodes.
class Heap {
  final _costs = <double>[];
  final _nodes = <int>[];

  bool get isNotEmpty => _costs.isNotEmpty;

  void push(double cost, int node) {
    _costs.add(cost);
    _nodes.add(node);
    var i = _costs.length - 1;
    while (i > 0) {
      final parent = (i - 1) >> 1;
      if (_costs[parent] <= cost) break;
      _costs[i] = _costs[parent];
      _nodes[i] = _nodes[parent];
      i = parent;
    }
    _costs[i] = cost;
    _nodes[i] = node;
  }

  (double, int) pop() {
    final top = (_costs[0], _nodes[0]);
    final cost = _costs.removeLast(), node = _nodes.removeLast();
    if (_costs.isEmpty) return top;
    var i = 0;
    final n = _costs.length;
    while (true) {
      final l = i * 2 + 1;
      if (l >= n) break;
      final r = l + 1;
      final c = r < n && _costs[r] < _costs[l] ? r : l;
      if (_costs[c] >= cost) break;
      _costs[i] = _costs[c];
      _nodes[i] = _nodes[c];
      i = c;
    }
    _costs[i] = cost;
    _nodes[i] = node;
    return top;
  }
}

/// The moves from a cell: to its eight neighbours and the knight's moves
/// between, so that a way across open ground need not zigzag.
const moves = [
  (1, 0),
  (-1, 0),
  (0, 1),
  (0, -1),
  (1, 1),
  (1, -1),
  (-1, 1),
  (-1, -1),
  (1, 2),
  (2, 1),
  (-1, 2),
  (-2, 1),
  (1, -2),
  (2, -1),
  (-1, -2),
  (-2, -1),
];

/// The way for [leg], longitude, latitude pairs from end to end.
List<double> trail(Leg leg, Heights heights, Water water, Roads roads) {
  final length = km(leg.x1, leg.y1, leg.x2, leg.y2);
  final margin = math.max(length * .4, 3.0);
  var zoom = zoomFor(length);
  late int x0, y0, width, height;
  while (true) {
    // A world pixel's size in kilometres at the leg's middle.
    final cell =
        40075.016 *
        math.cos((leg.y1 + leg.y2) / 2 * math.pi / 180) /
        (256 * (1 << zoom));
    final pad = margin / cell;
    final ax = pixelX(leg.x1, zoom), ay = pixelY(leg.y1, zoom);
    final bx = pixelX(leg.x2, zoom), by = pixelY(leg.y2, zoom);
    x0 = (math.min(ax, bx) - pad).floor();
    y0 = (math.min(ay, by) - pad).floor();
    width = (math.max(ax, bx) + pad).ceil() - x0;
    height = (math.max(ay, by) + pad).ceil() - y0;
    if (width * height <= mostCells) break;
    zoom--;
  }
  final cells = width * height;
  final ground = heights.grid(x0, y0, width, height, zoom);
  final wetCells = water.grid(x0, y0, width, height, zoom);
  // Each row's cell size in kilometres, and middle latitude.
  final rowKm = Float64List(height), rowLat = Float64List(height);
  for (var j = 0; j < height; j++) {
    rowLat[j] = latAt(y0 + j + .5, zoom);
    rowKm[j] =
        40075.016 * math.cos(rowLat[j] * math.pi / 180) / (256 * (1 << zoom));
  }
  final west = lonAt(x0.toDouble(), zoom),
      east = lonAt((x0 + width).toDouble(), zoom);
  final north = latAt(y0.toDouble(), zoom),
      south = latAt((y0 + height).toDouble(), zoom);
  int? cellAt(double lon, double lat) {
    final i = (pixelX(lon, zoom) - x0).floor();
    final j = (pixelY(lat, zoom) - y0).floor();
    if (i < 0 || j < 0 || i >= width || j >= height) return null;
    return j * width + i;
  }

  // A place on the shore, where the basemap's coast may run a little inland
  // of it, stands on dry ground for a kilometre and a half round.
  for (final (x, y) in [(leg.x1, leg.y1), (leg.x2, leg.y2)]) {
    final c = cellAt(x, y)!;
    final ci = c % width, cj = c ~/ width;
    final r = (1.5 / rowKm[cj]).ceil();
    for (var j = math.max(0, cj - r); j <= math.min(height - 1, cj + r); j++) {
      for (var i = math.max(0, ci - r); i <= math.min(width - 1, ci + r); i++) {
        if ((i - ci) * (i - ci) + (j - cj) * (j - cj) <= r * r) {
          wetCells[j * width + i] = 0;
        }
      }
    }
  }

  // The roads crossing the grid, as nodes after the cells: every fragment
  // with a point within it, its points closer together than a cell, each
  // joined to the cell it lies in.
  final roadPoints = <double>[];
  final roadLinks = <List<(int, double)>>[];
  final junctions = <int, int>{};
  final cellRoads = <int, List<int>>{};
  final step = rowKm[height ~/ 2];
  int roadNode(double x, double y, [int? junction]) {
    if (junction != null) {
      final n = junctions[junction];
      if (n != null) return n;
    }
    final n = cells + roadPoints.length ~/ 2;
    roadPoints.addAll([x, y]);
    roadLinks.add([]);
    if (junction != null) junctions[junction] = n;
    if (cellAt(x, y) case final c?) (cellRoads[c] ??= []).add(n);
    return n;
  }

  for (final (from, to, grade, points) in roads.fragments) {
    var near = false;
    for (var i = 0; i + 1 < points.length; i += 2) {
      final x = points[i], y = points[i + 1];
      if (x >= west && x <= east && y >= south && y <= north) {
        near = true;
        break;
      }
    }
    if (!near) continue;
    final weight = (1 + .15 * grade) / roadPace;
    var last = roadNode(points[0], points[1], from);
    final n = points.length ~/ 2;
    for (var k = 1; k < n; k++) {
      final ax = points[k * 2 - 2], ay = points[k * 2 - 1];
      final bx = points[k * 2], by = points[k * 2 + 1];
      final d = km(ax, ay, bx, by);
      final pieces = math.max(1, (d / step).ceil());
      for (var p = 1; p <= pieces; p++) {
        final t = p / pieces;
        final node = p == pieces && k == n - 1
            ? roadNode(bx, by, to)
            : roadNode(ax + (bx - ax) * t, ay + (by - ay) * t);
        final cost = d / pieces * weight;
        roadLinks[last - cells].add((node, cost));
        roadLinks[node - cells].add((last, cost));
        last = node;
      }
    }
  }
  final nodes = cells + roadPoints.length ~/ 2;

  // A* from the cell of one end to that of the other.
  final start = cellAt(leg.x1, leg.y1)!, goal = cellAt(leg.x2, leg.y2)!;
  final cost = Float64List(nodes)..fillRange(0, nodes, double.infinity);
  final previous = Int32List(nodes)..fillRange(0, nodes, -1);
  final done = Uint8List(nodes);
  final best = 1 / roadPace;
  final goalLon = leg.x2, goalLat = leg.y2;
  double lonOf(int n) => n < cells
      ? lonAt(x0 + n % width + .5, zoom)
      : roadPoints[(n - cells) * 2];
  double latOf(int n) =>
      n < cells ? rowLat[n ~/ width] : roadPoints[(n - cells) * 2 + 1];
  double guess(int n) => km(lonOf(n), latOf(n), goalLon, goalLat) * best;
  final heap = Heap()..push(guess(start), start);
  cost[start] = 0;
  void relax(int from, int to, double c) {
    final total = cost[from] + c;
    if (total < cost[to]) {
      cost[to] = total;
      previous[to] = from;
      heap.push(total + guess(to), to);
    }
  }

  while (heap.isNotEmpty) {
    final (_, n) = heap.pop();
    if (done[n] == 1) continue;
    done[n] = 1;
    if (n == goal) break;
    if (n >= cells) {
      for (final (m, c) in roadLinks[n - cells]) {
        relax(n, m, c);
      }
      if (cellAt(roadPoints[(n - cells) * 2], roadPoints[(n - cells) * 2 + 1])
          case final c?) {
        relax(n, c, 0);
      }
      continue;
    }
    for (final r in cellRoads[n] ?? const <int>[]) {
      relax(n, r, 0);
    }
    final i = n % width, j = n ~/ width;
    for (final (di, dj) in moves) {
      final ni = i + di, nj = j + dj;
      if (ni < 0 || nj < 0 || ni >= width || nj >= height) continue;
      final m = nj * width + ni;
      final distance =
          math.sqrt(di * di + dj * dj) * (rowKm[j] + rowKm[nj]) / 2;
      final slope = (ground[m] - ground[n]) / (distance * 1000);
      // Tobler's hiking function, in kilometres an hour.
      final pace = 6 * math.exp(-3.5 * (slope + .05).abs());
      var c = distance / pace * offRoad;
      if (wetCells[m] == 1 || wetCells[n] == 1) c *= wet;
      relax(n, m, c);
    }
  }
  if (previous[goal] < 0 && goal != start) {
    throw StateError('no way for $leg');
  }

  final path = <double>[];
  for (var n = goal; n >= 0; n = previous[n]) {
    path.addAll([latOf(n), lonOf(n)]);
  }
  // Reversed, and the ends exactly the places.
  final points = <double>[leg.x1, leg.y1];
  for (var i = path.length - 4; i >= 2; i -= 2) {
    points.addAll([path[i + 1], path[i]]);
  }
  points.addAll([leg.x2, leg.y2]);
  // Simplified to within about a cell.
  return simplify(points, step / 111.2 * .7);
}

List<double> simplify(List<double> points, double tolerance) {
  final n = points.length ~/ 2;
  if (n < 3) return points;
  final keep = List.filled(n, false);
  keep[0] = keep[n - 1] = true;
  final stack = <(int, int)>[(0, n - 1)];
  while (stack.isNotEmpty) {
    final (first, last) = stack.removeLast();
    final ax = points[first * 2], ay = points[first * 2 + 1];
    final bx = points[last * 2], by = points[last * 2 + 1];
    final dx = bx - ax, dy = by - ay;
    final l = dx * dx + dy * dy;
    var furthest = -1;
    var distance = 0.0;
    for (var i = first + 1; i < last; i++) {
      final px = points[i * 2], py = points[i * 2 + 1];
      final t = l == 0
          ? 0.0
          : (((px - ax) * dx + (py - ay) * dy) / l).clamp(0.0, 1.0);
      final ex = px - (ax + t * dx), ey = py - (ay + t * dy);
      final d = math.sqrt(ex * ex + ey * ey);
      if (d > distance) {
        distance = d;
        furthest = i;
      }
    }
    if (furthest >= 0 && distance > tolerance) {
      keep[furthest] = true;
      stack
        ..add((first, furthest))
        ..add((furthest, last));
    }
  }
  return [
    for (var i = 0; i < n; i++)
      if (keep[i]) ...[points[i * 2], points[i * 2 + 1]],
  ];
}

double round4(double v) => (v * 1e4).round() / 1e4;

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln(
      'usage: build_trails.dart <haqor.db> <tile-cache-dir> <out>',
    );
    exit(64);
  }
  final network = RoadNetwork.parse(File(RoadNetwork.asset).readAsStringSync());
  final roads = Roads(RoadNetwork.asset);
  final water = Water('assets/map/basemap.json');
  final heights = Heights(args[1]);
  final trails = <List<double>>[];
  var onRoads = 0, short = 0, voyages = 0;
  for (final leg in legs(args[0])) {
    final length = km(leg.x1, leg.y1, leg.x2, leg.y2);
    if (length < shortest) {
      short++;
      continue;
    }
    if (network.highway(leg.x1, leg.y1, leg.x2, leg.y2) != null) {
      onRoads++;
      continue;
    }
    final sea = water.seaAlong(leg);
    if (sea > mostSea) {
      stdout.writeln(
        '${leg.x1},${leg.y1} -> ${leg.x2},${leg.y2}: '
        'left straight, ${sea.toStringAsFixed(1)} km of sea',
      );
      voyages++;
      continue;
    }
    final way = trail(leg, heights, water, roads);
    var drawn = 0.0;
    for (var i = 0; i + 3 < way.length; i += 2) {
      drawn += km(way[i], way[i + 1], way[i + 2], way[i + 3]);
    }
    stdout.writeln(
      '${leg.x1},${leg.y1} -> ${leg.x2},${leg.y2}: '
      '${length.toStringAsFixed(1)} km straight, '
      '${drawn.toStringAsFixed(1)} km drawn, ${way.length ~/ 2} points',
    );
    trails.add([
      round4(leg.x1),
      round4(leg.y1),
      round4(leg.x2),
      round4(leg.y2),
      for (final v in way.sublist(2, way.length - 2)) round4(v),
    ]);
  }
  File(args[2]).writeAsStringSync(
    jsonEncode({
      'source':
          'Worked out by tool/build_trails.dart over the Terrain Tiles '
          '(Terrarium; SRTM and other public elevation data) and the roads',
      // Each trail: its first end, its last, longitude, latitude, then the
      // pairs between.
      'trails': trails,
    }),
  );
  stdout.writeln(
    '${trails.length} trails; $onRoads legs on the highways, $short short, '
    '$voyages over the sea',
  );
}
