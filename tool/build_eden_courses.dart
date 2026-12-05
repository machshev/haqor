// Estimate the one river of Eden and the courses of its four heads before the
// flood, over the relief in assets/map/relief/: Haqor places Eden on Mount
// Aragats and the garden on its eastern slope (haqor-core's
// data/place_overrides.json and PLACE_OVERRIDES.md).
//
// "And Yahweh Elohim planted a garden eastward in Eden" (Genesis 2:8). "A
// river went out of Eden to water the garden; and from thence it was parted,
// and became into four heads" (2:10). So there is one river into the garden
// and four out of it: the river rises in Eden, runs east into the garden,
// waters it as one stream, and parts only there. As in the house Ezekiel saw,
// whose waters go out eastward as one river (Ezekiel 47:1-12).
//
// The one river runs from the highest peak down into the caldera, by the way
// of least climbing over the Aragats layer, and from the middle of the
// caldera as the water runs, over the Ararat layer with its hollows filled:
// out by the east ravine, the caldera's outlet, and down the eastern slope.
// The garden is the gentle ground on that slope: it begins where the river
// first falls less than fifty metres in a kilometre, taken over the two
// kilometres ahead, and ends where it first reaches level ground, at the
// east foot of the mountain, for a river parts only on level ground. The
// garden's pin is the middle of that stretch of the river, and the parting
// its lower end.
//
// From the parting, each head goes to where it first meets the river it
// became: the Pishon the Rioni, the Gihon the Araxes, the Hiddekel the Tigris
// and the Euphrates, on the courses place_overrides.json and OpenBible.info
// give them. The Gihon goes as the water runs today, downhill all the way.
// The others go by the way of least climbing over the Armenian layer: a step
// costs its length in metres and fifty metres for each metre it climbs, five
// kilometres more for each step along another of the four rivers, so as not
// to follow it, and fifty kilometres more for each step on or beside a head
// already drawn, so that the four stay apart once they have left the
// parting. Today's land does not let one river run downhill from Aragats
// into all four, so each course is reported with the height it must climb
// above the lowest ground it has already passed: how far the land must have
// changed.
//
// Usage: dart run tool/build_eden_courses.dart <haqor-core>
// Prints, as JSON, the one river, the garden and the parting, and each head's
// course as place_overrides.json writes a shape (`longitude,latitude;…`),
// with where it joins its river and its climb.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const referenceLatitude = 32.0;
const climbCost = 50.0;
const alongCost = 5000.0;

/// What a step on or beside a head already drawn costs, in metres, and how
/// far from the parting the heads may still run together.
const headCost = 50000.0, free = 3000.0;

/// The middle of the caldera of Aragats, where its water gathers.
const caldera = (44.2, 40.505);

/// The garden: the river falls less than [gentle] metres a kilometre over the
/// [ahead] metres before it.
const gentle = 50.0, ahead = 2000.0;

/// How near its river the water of the Gihon has met it, in metres.
const beside = 3000.0;

/// A heap of cells by cost, least first.
class Heap {
  final _keys = <double>[], _cells = <int>[];
  bool get isEmpty => _keys.isEmpty;

  void add(double key, int cell) {
    _keys.add(key);
    _cells.add(cell);
    var i = _keys.length - 1;
    while (i > 0) {
      final up = (i - 1) >> 1;
      if (_keys[up] <= _keys[i]) break;
      _swap(i, up);
      i = up;
    }
  }

  (double, int) take() {
    final out = (_keys[0], _cells[0]);
    final last = _keys.length - 1;
    _swap(0, last);
    _keys.removeLast();
    _cells.removeLast();
    var i = 0;
    while (true) {
      final l = 2 * i + 1, r = l + 1;
      var least = i;
      if (l < _keys.length && _keys[l] < _keys[least]) least = l;
      if (r < _keys.length && _keys[r] < _keys[least]) least = r;
      if (least == i) break;
      _swap(i, least);
      i = least;
    }
    return out;
  }

  void _swap(int a, int b) {
    final k = _keys[a], c = _cells[a];
    _keys[a] = _keys[b];
    _cells[a] = _cells[b];
    _keys[b] = k;
    _cells[b] = c;
  }
}

class Grid {
  Grid(String file, this.box, this.perDegree) {
    final image = img.decodePng(File(file).readAsBytesSync())!;
    width = image.width;
    height = image.height;
    metres = Float64List(width * height);
    for (var r = 0; r < height; r++) {
      for (var c = 0; c < width; c++) {
        metres[r * width + c] = -450 + 5650 * image.getPixel(c, r).g / 255;
      }
    }
  }

  final List<double> box;
  final double perDegree;
  late final int width, height;
  late final Float64List metres;
  double get lonPerDegree =>
      perDegree * math.cos(referenceLatitude * math.pi / 180);

  int cell(double lat, double lon) =>
      ((box[3] - lat) * perDegree).floor().clamp(0, height - 1) * width +
      ((lon - box[0]) * lonPerDegree).floor().clamp(0, width - 1);
  (double, double) lonLat(int i) => (
    box[0] + (i % width + .5) / lonPerDegree,
    box[3] - (i ~/ width + .5) / perDegree,
  );

  /// Metres between two points.
  static double apart((double, double) a, (double, double) b) {
    final (lon0, lat0) = a;
    final (lon1, lat1) = b;
    final x = (lon1 - lon0) * 111320 * math.cos(lat0 * math.pi / 180);
    return math.sqrt(x * x + math.pow((lat1 - lat0) * 111320, 2));
  }

  /// The cells about [i], with the metres to each.
  Iterable<(int, double)> around(int i) sync* {
    final c = i % width, r = i ~/ width;
    final (_, lat) = lonLat(i);
    final ex = 111320 * math.cos(lat * math.pi / 180) / lonPerDegree;
    final ey = 111320 / perDegree;
    for (var j = -1; j <= 1; j++) {
      for (var e = -1; e <= 1; e++) {
        if (e == 0 && j == 0) continue;
        final cc = c + e, rr = r + j;
        if (cc < 0 || rr < 0 || cc >= width || rr >= height) continue;
        yield (
          rr * width + cc,
          math.sqrt(math.pow(e * ex, 2) + math.pow(j * ey, 2)),
        );
      }
    }
  }

  /// Where water runs from each cell: the steepest way down, once the
  /// hollows are filled so that every cell drains to the edge (Barnes's
  /// priority flood); -1 at the edge.
  Int32List downhill() {
    final filled = Float64List.fromList(metres);
    final done = Uint8List(width * height);
    final heap = Heap();
    for (var i = 0; i < width * height; i++) {
      final c = i % width, r = i ~/ width;
      if (c == 0 || r == 0 || c == width - 1 || r == height - 1) {
        heap.add(filled[i], i);
        done[i] = 1;
      }
    }
    while (!heap.isEmpty) {
      final (h, i) = heap.take();
      for (final (n, _) in around(i)) {
        if (done[n] == 1) continue;
        done[n] = 1;
        filled[n] = math.max(filled[n], h + .01);
        heap.add(filled[n], n);
      }
    }
    final to = Int32List(width * height)..fillRange(0, width * height, -1);
    for (var i = 0; i < width * height; i++) {
      var steepest = 0.0;
      for (final (n, d) in around(i)) {
        final fall = (filled[i] - filled[n]) / d;
        if (fall > steepest) {
          steepest = fall;
          to[i] = n;
        }
      }
    }
    return to;
  }

  /// The least cost from every cell to the nearest of [to], climbing costing
  /// [climbCost] a metre and a step on [others] [alongCost] more; with the
  /// next cell on the way from each.
  (Float64List, Int32List) toward(Set<int> to, Set<int> others) {
    final cost = Float64List(width * height)
      ..fillRange(0, width * height, double.infinity);
    final next = Int32List(width * height)..fillRange(0, width * height, -1);
    final heap = Heap();
    for (final i in to) {
      cost[i] = 0;
      heap.add(0, i);
    }
    while (!heap.isEmpty) {
      final (k, i) = heap.take();
      if (k > cost[i]) continue;
      // A step from n to i.
      for (final (n, d) in around(i)) {
        final step =
            d +
            climbCost * math.max(0, metres[i] - metres[n]) +
            (others.contains(i) ? alongCost : 0);
        if (k + step < cost[n]) {
          cost[n] = k + step;
          next[n] = i;
          heap.add(k + step, n);
        }
      }
    }
    return (cost, next);
  }

  /// The cells a course of `longitude,latitude` pairs passes through.
  Set<int> raster(List<(double, double)> course) {
    final out = <int>{};
    for (var i = 0; i + 1 < course.length; i++) {
      final (lon0, lat0) = course[i];
      final (lon1, lat1) = course[i + 1];
      final steps =
          (Grid.apart(course[i], course[i + 1]) / (111320 / perDegree) * 4)
              .ceil() +
          1;
      for (var s = 0; s <= steps; s++) {
        final t = s / steps;
        final lat = lat0 + (lat1 - lat0) * t, lon = lon0 + (lon1 - lon0) * t;
        // Only within the layer, not its edge.
        if (lon > box[0] && lon < box[2] && lat > box[1] && lat < box[3]) {
          out.add(cell(lat, lon));
        }
      }
    }
    return out;
  }
}

/// How far a course must climb above the lowest ground it has passed.
double climb(List<double> heights) {
  var lowest = double.infinity, most = 0.0;
  for (final h in heights) {
    lowest = math.min(lowest, h);
    most = math.max(most, h - lowest);
  }
  return most;
}

/// Douglas–Peucker, in degrees.
List<(double, double)> simplify(List<(double, double)> line, double tolerance) {
  if (line.length < 3) return line;
  var worst = 0.0, at = 0;
  final (ax, ay) = line.first;
  final (bx, by) = line.last;
  final length = math.sqrt(math.pow(bx - ax, 2) + math.pow(by - ay, 2));
  for (var i = 1; i < line.length - 1; i++) {
    final (px, py) = line[i];
    final d = length == 0
        ? math.sqrt(math.pow(px - ax, 2) + math.pow(py - ay, 2))
        : ((bx - ax) * (ay - py) - (ax - px) * (by - ay)).abs() / length;
    if (d > worst) {
      worst = d;
      at = i;
    }
  }
  if (worst <= tolerance) return [line.first, line.last];
  return [
    ...simplify(line.sublist(0, at + 1), tolerance),
    ...simplify(line.sublist(at), tolerance).skip(1),
  ];
}

/// Whether the line from [p] to [q] crosses [line], other than at a shared
/// end.
bool crosses(
  (double, double) p,
  (double, double) q,
  List<(double, double)> line,
) {
  double side((double, double) a, (double, double) b, (double, double) c) =>
      (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);
  for (var j = 0; j + 1 < line.length; j++) {
    final (r, s) = (line[j], line[j + 1]);
    if (side(p, q, r) * side(p, q, s) < 0 &&
        side(r, s, p) * side(r, s, q) < 0) {
      return true;
    }
  }
  return false;
}

/// Whether two courses cross, other than where they start together.
bool cross(List<(double, double)> a, List<(double, double)> b) {
  double side((double, double) p, (double, double) q, (double, double) r) =>
      (q.$1 - p.$1) * (r.$2 - p.$2) - (q.$2 - p.$2) * (r.$1 - p.$1);
  for (var i = 1; i + 1 < a.length; i++) {
    for (var j = 1; j + 1 < b.length; j++) {
      final (p, q, r, s) = (a[i], a[i + 1], b[j], b[j + 1]);
      if (side(p, q, r) * side(p, q, s) < 0 &&
          side(r, s, p) * side(r, s, q) < 0) {
        return true;
      }
    }
  }
  return false;
}

String encode(List<(double, double)> line) => [
  for (final (lon, lat) in line)
    '${(lon * 1e5).round() / 1e5},${(lat * 1e5).round() / 1e5}',
].join(';');

/// The last part of a shape: a river's own course, after any head drawn
/// before it.
List<(double, double)> course(String shape) => [
  for (final point in shape.split(':').last.split('|').last.split(';'))
    switch (point.split(',')) {
      [final lon, final lat] => (double.parse(lon), double.parse(lat)),
      _ => throw FormatException('a point $point'),
    },
];

/// The way of least cost over [grid] from [start] to the nearest of [to]:
/// climbing costs [climbCost] a metre, a step on [others] [alongCost] more,
/// and a step on [heads], beyond [free] metres of the start, [headCost] more;
/// a step onto [barrier] is not taken.
List<int> wayTo(
  Grid grid,
  int start,
  Set<int> to,
  Set<int> others,
  Set<int> heads,
  Set<int> barrier,
) {
  final cost = Float64List(grid.width * grid.height)
    ..fillRange(0, grid.width * grid.height, double.infinity);
  final from = Int32List(grid.width * grid.height)
    ..fillRange(0, grid.width * grid.height, -1);
  final heap = Heap()..add(0, start);
  final origin = grid.lonLat(start);
  cost[start] = 0;
  while (!heap.isEmpty) {
    final (k, i) = heap.take();
    if (k > cost[i]) continue;
    if (to.contains(i)) {
      final way = [i];
      while (from[way.last] >= 0) {
        way.add(from[way.last]);
      }
      return way.reversed.toList();
    }
    for (final (n, d) in grid.around(i)) {
      if (barrier.contains(n)) continue;
      final step =
          d +
          climbCost * math.max(0, grid.metres[n] - grid.metres[i]) +
          (others.contains(n) ? alongCost : 0) +
          (heads.contains(n) && Grid.apart(grid.lonLat(n), origin) > free
              ? headCost
              : 0);
      if (k + step < cost[n]) {
        cost[n] = k + step;
        from[n] = i;
        heap.add(k + step, n);
      }
    }
  }
  throw StateError('no way to the river');
}

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('usage: build_eden_courses.dart <haqor-core>');
    exit(64);
  }
  final core = args[0];
  final overrides =
      jsonDecode(File('$core/data/place_overrides.json').readAsStringSync())
          as Map<String, dynamic>;
  Map<String, dynamic> first(String key) =>
      ((overrides['places'] as List).firstWhere((p) => p['key'] == key)
              as Map<String, dynamic>)['locations'][0]
          as Map<String, dynamic>;
  final openbible = {
    for (final line in File(
      '$core/src_texts/OpenBible-Geocoding/places.tsv',
    ).readAsLinesSync())
      line.split('\t')[1]: line.split('\t')[7],
  };
  final eden = first('3eedaen@Gen.2.8');
  final rivers = {
    'Gihon@Gen.2.13': course(first('ggiy7won@Gen.2.13')['shape'] as String),
    'Tigris@Gen.2.14': course(openbible['Tigris@Gen.2.14']!),
    'Euphrates@Gen.2.14': course(openbible['Euphrates@Gen.2.14']!),
    'Pishon@Gen.2.11': course(first('ppiyxwon@Gen.2.11')['shape'] as String),
  };

  // The one river: from the peak into the caldera, by the least climbing.
  final aragats = Grid('assets/map/relief/aragats.png', [
    44.05,
    40.36,
    44.33,
    40.6,
  ], 3200);
  final (_, toCaldera) = aragats.toward({
    aragats.cell(caldera.$2, caldera.$1),
  }, {});
  final upper = [aragats.cell(eden['latitude'], eden['longitude'])];
  while (toCaldera[upper.last] >= 0) {
    upper.add(toCaldera[upper.last]);
  }

  // And on from the caldera as the water runs, out by the east ravine.
  final ararat = Grid('assets/map/relief/ararat.png', [
    43.75,
    39.55,
    44.8,
    40.8,
  ], 800);
  final to = ararat.downhill();
  final water = [ararat.cell(caldera.$2, caldera.$1)];
  final along = [0.0];
  while (to[water.last] >= 0) {
    along.add(
      along.last +
          Grid.apart(ararat.lonLat(water.last), ararat.lonLat(to[water.last])),
    );
    water.add(to[water.last]);
  }
  // The fall of the river over the two kilometres ahead, in metres a
  // kilometre.
  double fall(int i) {
    var j = i;
    while (j < water.length - 1 && along[j] - along[i] < ahead) {
      j++;
    }
    return (ararat.metres[water[i]] - ararat.metres[water[j]]) /
        (along[j] - along[i]) *
        1000;
  }

  final top = Iterable.generate(
    water.length,
  ).firstWhere((i) => fall(i) < gentle);
  final parts = Iterable.generate(
    water.length,
  ).skip(top).firstWhere((i) => fall(i) <= 0);
  final middle = Iterable.generate(
    water.length,
  ).firstWhere((i) => along[i] >= (along[top] + along[parts]) / 2);
  final parting = ararat.lonLat(water[parts]);
  List<double> pin(int i) {
    final (lon, lat) = ararat.lonLat(water[i]);
    return [(lat * 1e5).round() / 1e5, (lon * 1e5).round() / 1e5];
  }

  final out = <String, dynamic>{};
  final one = [
    for (final i in upper) aragats.lonLat(i),
    for (final i in water.take(parts + 1)) ararat.lonLat(i),
  ];
  out['Eden@Gen.2.8'] = {
    'shape': encode(simplify(one, .0006)),
    'climb': climb([
      for (final i in upper) aragats.metres[i],
      for (final i in water.take(parts + 1)) ararat.metres[i],
    ]).round(),
    'km':
        [
          for (var i = 0; i + 1 < one.length; i++)
            Grid.apart(one[i], one[i + 1]),
        ].fold(0.0, (a, b) => a + b) ~/
        100 /
        10,
  };
  out['Garden_of_Eden@Gen.2.8'] = {
    'top': pin(top),
    'top_km': along[top] ~/ 100 / 10,
    'top_m': ararat.metres[water[top]].round(),
    'pin': pin(middle),
    'pin_m': ararat.metres[water[middle]].round(),
    'parting': pin(parts),
    'parting_km': along[parts] ~/ 100 / 10,
    'parting_m': ararat.metres[water[parts]].round(),
  };

  // The Gihon: on as the water runs, to the Araxes.
  // The plain is too level for the relief to tell the last of the way, so
  // the water has met the river once it runs within [beside] of its course.
  final araxes = [
    for (final i in ararat.raster(rivers['Gihon@Gen.2.13']!)) ararat.lonLat(i),
  ];
  bool met(int i) =>
      araxes.any((p) => Grid.apart(p, ararat.lonLat(water[i])) < beside);
  var meets = parts;
  while (meets < water.length - 1 && !met(meets)) {
    meets++;
  }
  if (!met(meets)) {
    throw StateError('the water does not reach the Araxes');
  }
  final ways = <String, List<(double, double)>>{
    'Gihon@Gen.2.13': [
      for (final i in water.sublist(parts, meets + 1)) ararat.lonLat(i),
    ],
  };
  final heights = <String, List<double>>{
    'Gihon@Gen.2.13': [
      for (final i in water.sublist(parts, meets + 1)) ararat.metres[i],
    ],
  };

  // The other three, by the least climbing, each apart from those before.
  final armenia = Grid('assets/map/relief/armenia.png', [
    38.8,
    37.0,
    47.0,
    43.3,
  ], 220);
  final keys = rivers.keys.toList();
  final rasters = {for (final k in keys) k: armenia.raster(rivers[k]!)};
  // Each head's own cells, and the cells about them.
  final taken = <int>{};
  final heads = <int>{};
  void keepApart(List<(double, double)> way) {
    for (final i in armenia.raster(way)) {
      heads.add(i);
      taken.add(i);
      for (final (n, _) in armenia.around(i)) {
        heads.add(n);
      }
    }
  }

  keepApart(ways['Gihon@Gen.2.13']!);
  // No head crosses the one river above the parting: its cells and those
  // about them are barred, but for the ring about the parting itself, where
  // the heads go out.
  final start = armenia.cell(parting.$2, parting.$1);
  final barrier = <int>{};
  for (final i in armenia.raster(one)) {
    barrier.add(i);
    for (final (n, _) in armenia.around(i)) {
      barrier.add(n);
    }
  }
  barrier
    ..remove(start)
    ..removeAll([for (final (n, _) in armenia.around(start)) n]);
  for (final k in keys.skip(1)) {
    final way = wayTo(
      armenia,
      armenia.cell(parting.$2, parting.$1),
      rasters[k]!,
      {
        for (final o in keys)
          if (o != k) ...rasters[o]!,
      },
      heads,
      barrier,
    );
    // Near the parting a head may run on a head drawn before it. So that
    // the four part at the one place, the stretch it shares goes straight
    // from the parting to where it leaves the other, if that line touches
    // neither the one river nor the others.
    var leaves = 0;
    for (var j = 1; j < way.length; j++) {
      if (taken.contains(way[j]) &&
          Grid.apart(armenia.lonLat(way[j]), parting) <= free) {
        leaves = j + 1;
      }
    }
    if (leaves > 1 && leaves < way.length) {
      final to = armenia.lonLat(way[leaves]);
      final clear =
          !crosses(parting, to, one) &&
          ways.values.every((w) => !crosses(parting, to, w));
      stderr.writeln(
        '$k shares ${leaves - 1} cells from the parting: '
        '${clear ? 'straightened' : 'left, the straight way is not clear'}',
      );
      if (clear) way.replaceRange(1, leaves, const []);
    }
    ways[k] = [parting, for (final i in way.skip(1)) armenia.lonLat(i)];
    heights[k] = [for (final i in way) armenia.metres[i]];
    keepApart(ways[k]!);
  }
  for (final k in keys) {
    if (cross(one, ways[k]!)) stderr.writeln('$k crosses the one river');
  }
  for (var a = 0; a < keys.length; a++) {
    for (var b = a + 1; b < keys.length; b++) {
      if (cross(ways[keys[a]]!, ways[keys[b]]!)) {
        stderr.writeln('${keys[a]} crosses ${keys[b]}');
      }
    }
  }

  for (final k in keys) {
    final way = ways[k]!;
    var km = 0.0;
    for (var i = 0; i + 1 < way.length; i++) {
      km += Grid.apart(way[i], way[i + 1]) / 1000;
    }
    final line = simplify(way, .002);
    final (lon, lat) = line.last;
    final bearing =
        (math.atan2(
                  (lon - parting.$1) * math.cos(lat * math.pi / 180),
                  lat - parting.$2,
                ) *
                180 /
                math.pi +
            360) %
        360;
    // The river from where the head meets it down: what it became. Above,
    // its course today is the land's since the flood.
    final river = rivers[k]!;
    var meet = 0;
    for (var i = 1; i < river.length; i++) {
      if (Grid.apart(river[i], line.last) <
          Grid.apart(river[meet], line.last)) {
        meet = i;
      }
    }
    out[k] = {
      'shape': encode(line),
      'below': encode([line.last, ...river.skip(meet + 1)]),
      'joins': [(lat * 1e5).round() / 1e5, (lon * 1e5).round() / 1e5],
      'bearing': bearing.round(),
      'climb': climb(heights[k]!).round(),
      'highest': heights[k]!.reduce(math.max).round(),
      'km': km.round(),
    };
  }
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(out));
}
