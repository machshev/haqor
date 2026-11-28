// Estimate the courses of the rivers of Eden before the flood, from the
// mountain itself, over the relief in assets/map/relief/: Haqor places Eden on
// Mount Aragats, at its highest peak, and the garden in the middle of its
// caldera (haqor-core's data/place_overrides.json and PLACE_OVERRIDES.md).
//
// "A river went out of Eden to water the garden; and from thence it was
// parted, and became into four heads" (Genesis 2:10). The one river runs from
// the peak down into the caldera to the garden, by the way of least climbing
// over the Aragats layer. The four heads part at the garden, in the caldera,
// among the four peaks, and run down the four ravines that carry most of the
// water falling on the summit, after Kevin McFarland's map of the four rivers
// of Aragats (intofarlands.com). Each is found as water finds it:
// over the Ararat layer, its hollows filled, every cell within three
// kilometres of the middle of the caldera is followed downhill, and the four
// channels most of them leave the summit by, seven kilometres out, are the
// heads. Each runs on downhill, down its ravine, to the foot of the mountain.
//
// From the foot, each head goes on to where it first meets the river it
// became, over the Armenian layer: the Pishon the Rioni, the Gihon the
// Araxes, the Hiddekel the Tigris and the Euphrates, on the courses
// place_overrides.json and OpenBible.info give them. That way is the way of
// least climbing: a step costs its length in metres and fifty metres for each
// metre it climbs, and five kilometres more for each step along another of
// the four rivers, so as not to follow it. Which head became which river is
// the matching that climbs least in all, among those whose courses do not
// cross. A head that would reach its river running downhill from the foot,
// before any other, goes as the water would instead. Today's land does not let one river run downhill from Aragats into
// all four, so each course is reported with the height it must climb above
// the lowest ground it has already passed: how far the land must have changed.
//
// Usage: dart run tool/build_eden_courses.dart <haqor-core>
// Prints, as JSON, each head's course as place_overrides.json writes a shape
// (`longitude,latitude;…`), with where it joins its river and its climb.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const referenceLatitude = 32.0;
const climbCost = 50.0;
const alongCost = 5000.0;

/// The summit whose water is followed, and how far out its channels are
/// told apart, in metres.
const summit = 3000.0, channels = 7000.0;

/// The foot of the mountain, in metres from the middle of the caldera, where
/// a head leaves its ravine for the way to its river.
const foot = 16000.0;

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

Iterable<List<int>> permutations(List<int> items) sync* {
  if (items.length <= 1) {
    yield items;
    return;
  }
  for (final first in items) {
    for (final rest in permutations([...items]..remove(first))) {
      yield [first, ...rest];
    }
  }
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
  // The river goes out of Eden, at the peak, to the garden, where it parts.
  final eden = first('Eden@Gen.2.8');
  final garden = first('Garden_of_Eden@Gen.2.8');
  final parting = (garden['longitude'] as double, garden['latitude'] as double);
  final rivers = {
    'Pishon@Gen.2.11': course(first('Pishon@Gen.2.11')['shape'] as String),
    'Gihon@Gen.2.13': course(first('Gihon@Gen.2.13')['shape'] as String),
    'Tigris@Gen.2.14': course(openbible['Tigris@Gen.2.14']!),
    'Euphrates@Gen.2.14': course(openbible['Euphrates@Gen.2.14']!),
  };

  // The heads, down the ravines.
  final ararat = Grid('assets/map/relief/ararat.png', [
    43.75,
    39.55,
    44.8,
    40.8,
  ], 800);
  final to = ararat.downhill();
  final exits = <int, List<int>>{};
  for (var i = 0; i < ararat.width * ararat.height; i++) {
    if (Grid.apart(ararat.lonLat(i), parting) > summit) continue;
    var at = i;
    while (to[at] >= 0 && Grid.apart(ararat.lonLat(at), parting) < channels) {
      at = to[at];
    }
    (exits[at] ??= []).add(i);
  }
  final ranked = exits.keys.toList()
    ..sort((a, b) => exits[b]!.length.compareTo(exits[a]!.length));
  // Each channel's head, from the cell of its summit nearest the parting down
  // to the foot; four that stay apart all the way, the most watered first.
  List<int> wayDown(int exit) {
    final start = exits[exit]!.reduce(
      (a, b) =>
          Grid.apart(ararat.lonLat(a), parting) <=
              Grid.apart(ararat.lonLat(b), parting)
          ? a
          : b,
    );
    final way = [start];
    while (to[way.last] >= 0 &&
        Grid.apart(ararat.lonLat(way.last), parting) < foot) {
      way.add(to[way.last]);
    }
    return way;
  }

  final heads = <List<int>>[];
  final taken = <int>{};
  for (final e in ranked) {
    final way = wayDown(e);
    final (lon, lat) = ararat.lonLat(e);
    final bearing =
        (math.atan2(
                  (lon - parting.$1) * math.cos(lat * math.pi / 180),
                  lat - parting.$2,
                ) *
                180 /
                math.pi +
            360) %
        360;
    final apart = way.skip(1).every((i) => !taken.contains(i));
    stderr.writeln(
      '${apart ? 'head ${heads.length + 1}' : 'joins another'}: '
      '${exits[e]!.length} cells of the summit, bearing ${bearing.round()}°, '
      'foot at ${ararat.lonLat(way.last)}, ${ararat.metres[way.last].round()} m',
    );
    if (!apart) continue;
    heads.add(way);
    taken.addAll(way);
    if (heads.length == 4) break;
  }

  // From the foot of each head to each river.
  final armenia = Grid('assets/map/relief/armenia.png', [
    38.8,
    37.0,
    47.0,
    43.3,
  ], 220);
  final keys = rivers.keys.toList();
  final rasters = [for (final k in keys) armenia.raster(rivers[k]!)];
  final fields = [
    for (var r = 0; r < keys.length; r++)
      armenia.toward(rasters[r], {
        for (var o = 0; o < keys.length; o++)
          if (o != r) ...rasters[o],
      }),
  ];
  // Where water runs on the Armenian layer, for a head that reaches its river
  // downhill from the foot, as the water would, before any other.
  final down = armenia.downhill();
  List<(double, double)>? downTo(int at, int river) {
    final line = <(double, double)>[];
    while (!rasters[river].contains(at)) {
      for (var o = 0; o < keys.length; o++) {
        if (o != river && rasters[o].contains(at)) return null;
      }
      at = down[at];
      if (at < 0) return null;
      line.add(armenia.lonLat(at));
    }
    return line;
  }

  List<(double, double)> wayOf(int head, int river) {
    final line = [for (final i in heads[head]) ararat.lonLat(i)];
    final (lon, lat) = line.last;
    var at = armenia.cell(lat, lon);
    final downhill = downTo(at, river);
    if (downhill != null) return [parting, ...line, ...downhill];
    final next = fields[river].$2;
    while (next[at] >= 0) {
      at = next[at];
      line.add(armenia.lonLat(at));
    }
    return [parting, ...line];
  }

  List<int>? best;
  var least = double.infinity;
  for (final match in permutations([0, 1, 2, 3])) {
    var cost = 0.0;
    for (var h = 0; h < 4; h++) {
      final (lon, lat) = ararat.lonLat(heads[h].last);
      cost += fields[match[h]].$1[armenia.cell(lat, lon)];
    }
    if (cost >= least) continue;
    final ways = [for (var h = 0; h < 4; h++) wayOf(h, match[h])];
    var crossing = false;
    for (var a = 0; a < 4 && !crossing; a++) {
      for (var b = a + 1; b < 4 && !crossing; b++) {
        crossing = cross(ways[a], ways[b]);
      }
    }
    if (crossing) continue;
    least = cost;
    best = match;
  }
  if (best == null) throw StateError('every matching crosses');

  final out = <String, dynamic>{};
  final aragats = Grid('assets/map/relief/aragats.png', [
    44.05,
    40.36,
    44.33,
    40.6,
  ], 3200);
  final (_, toGarden) = aragats.toward({
    aragats.cell(parting.$2, parting.$1),
  }, {});
  final river = [aragats.cell(eden['latitude'], eden['longitude'])];
  while (toGarden[river.last] >= 0) {
    river.add(toGarden[river.last]);
  }
  out['Eden@Gen.2.8'] = {
    'shape': encode(
      simplify(
        [for (final i in river) aragats.lonLat(i)]..last = parting,
        .0003,
      ),
    ),
    'climb': climb([for (final i in river) aragats.metres[i]]).round(),
    'km':
        [
          for (var i = 0; i + 1 < river.length; i++)
            Grid.apart(aragats.lonLat(river[i]), aragats.lonLat(river[i + 1])),
        ].fold(0.0, (a, b) => a + b) ~/
        100 /
        10,
  };
  for (var h = 0; h < 4; h++) {
    final way = wayOf(h, best[h]);
    final heights = [
      for (final i in heads[h]) ararat.metres[i],
      for (final p in way.skip(heads[h].length + 1))
        armenia.metres[armenia.cell(p.$2, p.$1)],
    ];
    var km = 0.0;
    for (var i = 0; i + 1 < way.length; i++) {
      km += Grid.apart(way[i], way[i + 1]) / 1000;
    }
    final line = simplify(way, .002);
    final (lon, lat) = line.last;
    // The river from where the head meets it down: what it became. Above,
    // its course today is the land's since the flood.
    final river = rivers[keys[best[h]]]!;
    var meet = 0;
    for (var i = 1; i < river.length; i++) {
      if (Grid.apart(river[i], line.last) <
          Grid.apart(river[meet], line.last)) {
        meet = i;
      }
    }
    out[keys[best[h]]] = {
      'head': h + 1,
      'shape': encode(line),
      'below': encode([line.last, ...river.skip(meet + 1)]),
      'joins': [(lat * 1e5).round() / 1e5, (lon * 1e5).round() / 1e5],
      'climb': climb(heights).round(),
      'km': km.round(),
    };
  }
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(out));
}
