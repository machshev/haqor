// Build lib/src/walkthrough/<site>_land_data.dart: the lie of the land about
// a place where the tabernacle walkthrough pitches the mishkan (Sinai,
// Kadesh, the plains of Moab, Shiloh, Gibeon).
//
// The heights are the Terrain Tiles' (Terrarium; SRTM, public domain), read
// at zoom 13 (about 17 m a pixel) and averaged over each cell of a raster,
// laid in cubits east (x) and south (z) of the site's middle and kept in
// decimetres above the held ground there. The walkthrough meshes it finely
// where the ground is rough or near, coarsely where it is level or far.
//
//   tool/build-site-land.sh <site>
//
// Usage: dart run tool/build_site_land.dart <site> <tile-cache-dir> <out.dart>
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'build_trails.dart' show Heights, pixelX, pixelY;

/// A royal cubit in metres, as the walkthroughs draw.
const cubit = .525;

class Site {
  const Site({
    required this.name,
    required this.lat,
    required this.lon,
    required this.step,
    required this.count,
    this.origin,
    this.sand = 400,
    double? sandZ,
    this.flattest = 0,
    this.places = const {},
    this.sea = false,
  }) : sandZ = sandZ ?? sand;

  /// Where it is, for the header.
  final String name;

  /// The middle, or where to look from for the flattest ground.
  final double lat, lon;

  /// The raster's spacing in cubits, and its lines each way (odd, with the
  /// cells a multiple of 32).
  final double step;
  final int count;

  /// The raster's first line west and north of the middle, in cubits; by
  /// default the middle is the raster's.
  final double? origin;

  /// Half the held rectangle's length east and west, and its width north
  /// and south, in cubits; each a multiple of [step].
  final double sand, sandZ;

  /// When more than 0, the middle is moved to the flattest ground within so
  /// many metres: where the held square varies least.
  final double flattest;

  /// Places to mark, each looked for as the highest ground within the
  /// metres given of the coordinates, or (0) taken as given.
  final Map<String, (double, double, double)> places;

  /// Whether the raster reaches the sea: ground at or below sea level is
  /// laid flat a metre below it, the water's face.
  final bool sea;
}

const sites = <String, Site>{
  // Beside the rock some call Aaron's altar (Exodus 32:5), on the plain
  // east of Jabal Maqla; the flattest ground within half a kilometre of it,
  // some 250 m south-west of it, the rock at the camp's north-east edge.
  'sinai': Site(
    name: 'Jabal al-Lawz',
    lat: 28.58038,
    lon: 35.39392,
    step: 100,
    count: 289,
    // Further west and north, where the range lies.
    origin: -19200,
    places: {
      // The blackened peak (Arabic "burnt mountain"), its cap dark hornfels.
      'maqla': (28.5967, 35.3355, 700),
      // The range's highest summit.
      'lawz': (28.6542, 35.3045, 900),
      // The rock with cattle carved on it that proponents take for the altar
      // of the calf.
      'altar': (28.581465, 35.396110, 0),
    },
  ),
  // Ein el-Qudeirat, the strongest spring of the northern Sinai, in the wadi
  // that carries its name; the camp on the flattest ground near it.
  'kadesh': Site(
    name: 'Ein el-Qudeirat',
    lat: 30.6483,
    lon: 34.4222,
    step: 100,
    count: 289,
    flattest: 3000,
    places: {
      'spring': (30.6483, 34.4222, 0),
      // Jebel el-Qudeirat, the height over the wadi to the south-east.
      'height': (30.635, 34.44, 1500),
    },
  ),
  // The plains of Moab, from Beth-jeshimoth to Abel-shittim (Numbers
  // 33:49), over against Jericho, with Nebo above them to the east.
  'moab': Site(
    name: 'the plains of Moab',
    lat: 31.815,
    lon: 35.645,
    step: 260,
    count: 289,
    sand: 520,
    flattest: 1500,
    places: {
      'abelShittim': (31.8402, 35.6737, 0),
      'bethJeshimoth': (31.7826, 35.6213, 0),
      'jericho': (31.8717, 35.4446, 0),
      'nebo': (31.7680, 35.7258, 800),
      // Where the Jordan runs nearest the camp.
      'jordan': (31.815, 35.556, 0),
    },
  ),
  // The level court north of the tell at Khirbet Seilun, some 25 m wide
  // between rock north and south and 100 m long.
  'shiloh': Site(
    name: 'Shiloh',
    lat: 32.0571,
    lon: 35.2893,
    step: 40,
    count: 257,
    sand: 80,
    sandZ: 40,
    places: {'tell': (32.0557, 35.2895, 150)},
  ),
  // The great high place (1 Kings 3:4), on Nebi Samwil's summit over el-Jib.
  'gibeon': Site(
    name: 'Gibeon',
    lat: 31.8327,
    lon: 35.1802,
    step: 40,
    count: 257,
    sand: 80,
    sandZ: 40,
    places: {'gibeon': (31.8475, 35.1834, 300)},
  ),
  // The shore under Carmel south of its headland, where the great sea meets
  // the land (Daniel 7:2–3): a beach, the coastal plain, and the ridge
  // rising behind. The middle on the plain three hundred metres inland.
  'carmel': Site(
    name: 'the shore under Carmel',
    lat: 32.7900,
    lon: 34.9555,
    step: 60,
    count: 257,
    sand: 120,
    sandZ: 480,
    sea: true,
    places: {
      // The ridge's height over the plain.
      'carmel': (32.7840, 34.9900, 1200),
      // Its headland over the bay.
      'headland': (32.8260, 34.9700, 600),
    },
  ),
};

void main(List<String> args) {
  if (args.length != 3 || !sites.containsKey(args[0])) {
    stderr.writeln(
      'usage: dart run tool/build_site_land.dart '
      '<${sites.keys.join('|')}> <tile-cache> <out>',
    );
    exit(64);
  }
  final key = args[0];
  final site = sites[key]!;
  final heights = Heights(args[1]);
  const zoom = 13;
  final origin = site.origin ?? -site.step * (site.count - 1) / 2;
  final far = origin + site.step * (site.count - 1);
  final metresPerDegLon = 111320 * math.cos(site.lat * math.pi / 180);
  const metresPerDegLat = 110574.0;
  // Room for the search for the flattest ground.
  final slack = site.flattest / cubit + site.sand;

  double lonAt(double lon0, double x) => lon0 + x * cubit / metresPerDegLon;
  double latAt(double lat0, double z) => lat0 - z * cubit / metresPerDegLat;
  final px0 = pixelX(lonAt(site.lon, origin - slack), zoom).floor() - 4;
  final px1 = pixelX(lonAt(site.lon, far + slack), zoom).ceil() + 4;
  final py0 = pixelY(latAt(site.lat, origin - slack), zoom).floor() - 4;
  final py1 = pixelY(latAt(site.lat, far + slack), zoom).ceil() + 4;
  final w = px1 - px0, h = py1 - py0;
  final dem = heights.grid(px0, py0, w, h, zoom);

  double sample(double lat, double lon) {
    final fx = pixelX(lon, zoom) - px0 - .5, fy = pixelY(lat, zoom) - py0 - .5;
    final i = fx.floor().clamp(0, w - 2), j = fy.floor().clamp(0, h - 2);
    final u = (fx - i).clamp(0.0, 1.0), v = (fy - j).clamp(0.0, 1.0);
    final a = dem[j * w + i], b = dem[j * w + i + 1];
    final c = dem[(j + 1) * w + i], d = dem[(j + 1) * w + i + 1];
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v;
  }

  // The mean over a box [half] cubits each way about (x, z) from the point
  // (lat0, lon0), so each height carries the ground about it and not one
  // pixel's.
  double mean(
    double lat0,
    double lon0,
    double x,
    double z,
    double half, [
    double? halfZ,
  ]) {
    const pixel = 17 / cubit;
    final hz = halfZ ?? half;
    final n = math.max(1, math.min(24, (half * 2 / pixel).ceil()));
    final m = math.max(1, math.min(24, (hz * 2 / pixel).ceil()));
    var sum = 0.0;
    for (var a = 0; a < n; a++) {
      for (var c = 0; c < m; c++) {
        final sx = n == 1 ? x : x - half + (a + .5) * half * 2 / n;
        final sz = m == 1 ? z : z - hz + (c + .5) * hz * 2 / m;
        sum += sample(latAt(lat0, sz), lonAt(lon0, sx));
      }
    }
    return sum / (n * m);
  }

  // The flattest ground near the given point: the least spread of heights
  // over the held square.
  var lat0 = site.lat, lon0 = site.lon;
  if (site.flattest > 0) {
    var best = double.infinity;
    final reach = site.flattest;
    for (var dy = -reach; dy <= reach; dy += 50) {
      for (var dx = -reach; dx <= reach; dx += 50) {
        if (dx * dx + dy * dy > reach * reach) continue;
        final la = site.lat + dy / metresPerDegLat;
        final lo = site.lon + dx / metresPerDegLon;
        var lo_ = double.infinity, hi = -double.infinity;
        for (var a = -4; a <= 4; a++) {
          for (var c = -4; c <= 4; c++) {
            final v = sample(
              latAt(la, c * site.sandZ / 4),
              lonAt(lo, a * site.sand / 4),
            );
            lo_ = math.min(lo_, v);
            hi = math.max(hi, v);
          }
        }
        if (hi - lo_ < best) {
          best = hi - lo_;
          lat0 = la;
          lon0 = lo;
        }
      }
    }
    stdout.writeln(
      'flattest: ${lat0.toStringAsFixed(5)}, ${lon0.toStringAsFixed(5)}, '
      '${best.toStringAsFixed(1)} m of relief',
    );
  }

  // The held ground: the mean over the held square.
  final level = mean(lat0, lon0, 0, 0, site.sand, site.sandZ);
  final count = site.count;
  final data = ByteData(count * count * 2);
  final grid = Float64List(count * count);
  for (var j = 0; j < count; j++) {
    for (var i = 0; i < count; i++) {
      grid[j * count + i] = mean(
        lat0,
        lon0,
        origin + i * site.step,
        origin + j * site.step,
        site.step / 2,
      );
    }
  }
  if (site.sea) {
    // The open sea: what lies at its level and is reached from the
    // raster's edge without crossing dry ground; ponds and lagoons behind
    // the shore are land.
    const low = .3;
    final open = Uint8List(count * count);
    final todo = <int>[];
    for (var k = 0; k < count; k++) {
      for (final c in [
        k,
        (count - 1) * count + k,
        k * count,
        k * count + count - 1,
      ]) {
        if (grid[c] <= low && open[c] == 0) {
          open[c] = 1;
          todo.add(c);
        }
      }
    }
    while (todo.isNotEmpty) {
      final c = todo.removeLast();
      final i = c % count, j = c ~/ count;
      for (final (di, dj) in [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final ni = i + di, nj = j + dj;
        if (ni < 0 || nj < 0 || ni >= count || nj >= count) continue;
        final n = nj * count + ni;
        if (open[n] == 0 && grid[n] <= low) {
          open[n] = 1;
          todo.add(n);
        }
      }
    }
    for (var c = 0; c < grid.length; c++) {
      grid[c] = open[c] == 1 ? -1 : math.max(grid[c], low + .1);
    }
  }
  var top = -1e9, bottom = 1e9;
  for (var j = 0; j < count; j++) {
    for (var i = 0; i < count; i++) {
      final m = grid[j * count + i];
      top = math.max(top, m);
      bottom = math.min(bottom, m);
      data.setInt16(
        (j * count + i) * 2,
        ((m - level) * 10).round(),
        Endian.little,
      );
    }
  }

  // The places, at their highest ground nearby.
  final marked = <String, (double, double, double)>{};
  for (final MapEntry(key: name, value: (lat, lon, search))
      in site.places.entries) {
    var best = (lat, lon, sample(lat, lon));
    if (search > 0) {
      final steps = (search / 15).ceil();
      for (var a = -steps; a <= steps; a++) {
        for (var c = -steps; c <= steps; c++) {
          if (a * a + c * c > steps * steps) continue;
          final la = lat + c * 15 / metresPerDegLat;
          final lo = lon + a * 15 / metresPerDegLon;
          final v = sample(la, lo);
          if (v > best.$3) best = (la, lo, v);
        }
      }
    }
    final x = (best.$2 - lon0) * metresPerDegLon / cubit;
    final z = -(best.$1 - lat0) * metresPerDegLat / cubit;
    marked[name] = (x, z, best.$3);
    stdout.writeln(
      '$name ${best.$1.toStringAsFixed(5)}, ${best.$2.toStringAsFixed(5)}: '
      '${best.$3.round()} m, x ${x.round()} z ${z.round()} cubits',
    );
  }

  final out = StringBuffer()
    ..writeln(
      '// Generated by tool/build_site_land.dart from the Terrain Tiles '
      '(Terrarium;',
    )
    ..writeln(
      '// SRTM, public domain). Do not edit; run '
      'tool/build-site-land.sh $key.',
    )
    ..writeln('//')
    ..writeln(
      '// The land about ${site.name}, about the middle at '
      '${lat0.toStringAsFixed(5)} N, ${lon0.toStringAsFixed(5)} E.',
    )
    ..writeln()
    ..writeln("import 'site_land.dart';")
    ..writeln()
    ..writeln('const ${key}Land = LandData(')
    ..writeln('  level: ${level.toStringAsFixed(1)},')
    ..writeln('  origin: ${origin.toStringAsFixed(1)},')
    ..writeln('  step: ${site.step.toStringAsFixed(1)},')
    ..writeln('  count: $count,')
    ..writeln('  sand: ${site.sand.toStringAsFixed(1)},')
    ..writeln('  sandZ: ${site.sandZ.toStringAsFixed(1)},')
    ..writeln('  places: {');
  for (final MapEntry(key: name, value: (x, z, m)) in marked.entries) {
    out.writeln("    '$name': (${x.round()}, ${z.round()}, ${m.round()}),");
  }
  out
    ..writeln('  },')
    ..writeln('  heights:')
    ..writeln("      '${base64.encode(data.buffer.asUint8List())}',")
    ..writeln(');');
  File(args[2]).writeAsStringSync(out.toString());
  stdout.writeln(
    'raster $count x $count every ${site.step} cubits; held '
    '${level.toStringAsFixed(1)} m, lowest ${bottom.round()} m, '
    'top ${top.round()} m',
  );
}
