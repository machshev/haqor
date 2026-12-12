// Build lib/src/walkthrough/aragats_land_data.dart: the lie of the land of
// Mount Aragats, on which Haqor places both Eden and the resting place of
// the ark (haqor-core's data/place_overrides.json), for the walkthroughs
// "The garden of Eden" and "The ark on the mountains of Ararat".
//
// Two rasters, both laid in cubits east (x) and south (z) of the middle of
// the fine one and kept in decimetres above 2,000 m:
//
// * the fine raster, a height every 200 cubits (105 m) over the mountain,
//   from the ark's slope and Agarak in the south to the caldera's northern
//   rim, and from west of the summit to east of where the river parted;
// * the far raster, a height every 3,200 cubits (1.7 km), its lines on the
//   fine raster's edges, reaching south over the plain of the Araxes to
//   Masis (Mount Ararat), so the mountains of Ararat stand on the skyline;
//   each its highest ground within half a cell, so the peaks keep their
//   height.
//
// The heights are the Terrain Tiles' (Terrarium; SRTM, public domain),
// averaged over each cell, lowered for the curve of the earth (with the
// usual allowance for the bending of light, an earth 7/6 as large).
//
// The one river of Eden and its four heads are read from place_overrides.json
// (the courses tool/build_eden_courses.dart estimated), smoothed, and cut
// into the fine raster: each its water's height running down from its
// source, the ground along it lowered to that height, but never more than
// [carve] metres, so where a head climbs over today's land (as the Pishon,
// the Hiddekel and the Euphrates do) it is drawn climbing.
//
//   tool/build-aragats-land.sh
//
// Usage: dart run tool/build_aragats_land.dart <tile-cache> <haqor-core> <out>
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'build_trails.dart' show Heights, pixelX, pixelY;

/// A royal cubit in metres, as the walkthroughs draw.
const cubit = .525;

/// The fine raster's middle.
const midLat = 40.4415, midLon = 44.2755;

/// The fine raster: [fineX] by [fineZ] cells of [fineStep] cubits, its
/// middle at ([midLat], [midLon]).
const fineStep = 200.0, fineX = 320, fineZ = 352;
const fineOriginX = -fineX * fineStep / 2, fineOriginZ = -fineZ * fineStep / 2;

/// The far raster's cells, on the fine raster's lines.
const farStep = 3200.0;
const farOriginX = fineOriginX - 20 * farStep, farX = 60;
const farOriginZ = fineOriginZ - 10 * farStep, farZ = 77;

/// The heights are kept above this, in metres.
const base = 2000.0;

/// How deep a river may cut into today's land, in metres.
const carve = 10.0;

/// The earth's radius for the curve, in metres: 7/6 of 6,371 km.
const earth = 6371000.0 * 7 / 6;

/// The rivers' records in place_overrides.json, in drawing order: the one
/// river, then the four heads as Genesis 2:11–14 names them.
const rivers = <String, String>{
  'river': '3eedaen@Gen.2.8',
  'pishon': 'ppiyxwon@Gen.2.11',
  'gihon': 'ggiy7won@Gen.2.13',
  'hiddekel': '7iddaeqael@Gen.2.14',
  'euphrates': 'pperaat@Gen.2.14',
};

/// Places to mark, each the highest ground within [search] metres of the
/// coordinates given, or (search 0) taken as given.
const places = <String, (double, double, double)>{
  // Aragats's highest peak, the northern, above the river source.
  'summit': (40.5142, 44.1769, 500),
  // The caldera's middle, where its water gathers.
  'caldera': (40.505, 44.2, 0),
  // The garden's pin and the parting, the river's end.
  'garden': (40.50437, 44.36538, 0),
  // The resting place of the ark (Tirinkatar) and Kizil Ziyaret.
  'ark': (40.414569, 44.152289, 0),
  'altar': (40.41386, 44.15333, 0),
  // Agarak, the vineyard's candidate, and the Naver mounds.
  'vineyard': (40.29568, 44.27787, 0),
  'tomb': (40.282, 44.337, 0),
  // Masis and Sis (Great and Little Ararat).
  'masis': (39.7025, 44.2983, 3000),
  'sis': (39.6517, 44.4031, 2000),
};

/// The ark: 300 cubits by 50 (Genesis 6:15).
const arkLength = 300.0, arkBreadth = 50.0;

final metresPerDegLon = 111320 * math.cos(midLat * math.pi / 180);
const metresPerDegLat = 110574.0;
double lonOf(double x) => midLon + x * cubit / metresPerDegLon;
double latOf(double z) => midLat - z * cubit / metresPerDegLat;
double xOf(double lon) => (lon - midLon) * metresPerDegLon / cubit;
double zOf(double lat) => -(lat - midLat) * metresPerDegLat / cubit;

/// Metres the earth's curve lowers ground [x], [z] cubits from the middle.
double drop(double x, double z) {
  final d2 = (x * x + z * z) * cubit * cubit;
  return d2 / (2 * earth);
}

/// A window of heights at one zoom, sampled bilinearly.
class Dem {
  Dem(
    Heights heights,
    this.zoom,
    double west,
    double north,
    double east,
    double south,
  ) {
    px0 = pixelX(west, zoom).floor() - 4;
    py0 = pixelY(north, zoom).floor() - 4;
    w = pixelX(east, zoom).ceil() + 4 - px0;
    h = pixelY(south, zoom).ceil() + 4 - py0;
    data = heights.grid(px0, py0, w, h, zoom);
  }

  final int zoom;
  late final int px0, py0, w, h;
  late final Float32List data;

  double at(double lat, double lon) {
    final fx = pixelX(lon, zoom) - px0 - .5, fy = pixelY(lat, zoom) - py0 - .5;
    final i = fx.floor().clamp(0, w - 2), j = fy.floor().clamp(0, h - 2);
    final u = (fx - i).clamp(0.0, 1.0), v = (fy - j).clamp(0.0, 1.0);
    final a = data[j * w + i], b = data[j * w + i + 1];
    final c = data[(j + 1) * w + i], d = data[(j + 1) * w + i + 1];
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v;
  }

  /// The highest ground within a box [half] cubits each way about (x, z):
  /// the far land is drawn so, so its peaks keep their height on the
  /// skyline.
  double highest(double x, double z, double half, double pixel) {
    final n = math.max(1, (half * 2 / pixel).ceil());
    var top = -1e9;
    for (var a = 0; a <= n; a++) {
      for (var c = 0; c <= n; c++) {
        final sx = x - half + a * half * 2 / n;
        final sz = z - half + c * half * 2 / n;
        top = math.max(top, at(latOf(sz), lonOf(sx)));
      }
    }
    return top;
  }

  /// The mean over a box [half] cubits each way about (x, z).
  double mean(double x, double z, double half, double pixel) {
    final n = math.max(1, math.min(16, (half * 2 / pixel).ceil()));
    var sum = 0.0;
    for (var a = 0; a < n; a++) {
      for (var c = 0; c < n; c++) {
        final sx = n == 1 ? x : x - half + (a + .5) * half * 2 / n;
        final sz = n == 1 ? z : z - half + (c + .5) * half * 2 / n;
        sum += at(latOf(sz), lonOf(sx));
      }
    }
    return sum / (n * n);
  }
}

/// A course's points in cubits, cut every [every] cubits and smoothed.
List<(double, double)> smooth(List<(double, double)> line, double every) {
  var pts = line;
  // Chaikin's corner cutting, twice, keeping the ends.
  for (var pass = 0; pass < 3; pass++) {
    final out = <(double, double)>[pts.first];
    for (var i = 0; i + 1 < pts.length; i++) {
      final (ax, az) = pts[i];
      final (bx, bz) = pts[i + 1];
      out
        ..add((ax * .75 + bx * .25, az * .75 + bz * .25))
        ..add((ax * .25 + bx * .75, az * .25 + bz * .75));
    }
    out.add(pts.last);
    pts = out;
  }
  // Even steps along it.
  final even = <(double, double)>[pts.first];
  var carry = 0.0;
  for (var i = 0; i + 1 < pts.length; i++) {
    final (ax, az) = pts[i];
    final (bx, bz) = pts[i + 1];
    final len = math.sqrt(math.pow(bx - ax, 2) + math.pow(bz - az, 2));
    var t = every - carry;
    while (t <= len) {
      even.add((ax + (bx - ax) * t / len, az + (bz - az) * t / len));
      t += every;
    }
    carry = len - (t - every);
  }
  if (even.last != pts.last) even.add(pts.last);
  return even;
}

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln(
      'usage: dart run tool/build_aragats_land.dart <tile-cache> '
      '<haqor-core> <out>',
    );
    exit(64);
  }
  final heights = Heights(args[0]);
  final overrides = jsonDecode(
    File('${args[1]}/data/place_overrides.json').readAsStringSync(),
  );

  // The fine tiles at zoom 13 (about 15 m a pixel here), the far at 10.
  const fineFarX = fineOriginX + fineX * fineStep;
  const fineFarZ = fineOriginZ + fineZ * fineStep;
  final fine = Dem(
    heights,
    13,
    lonOf(fineOriginX),
    latOf(fineOriginZ),
    lonOf(fineFarX),
    latOf(fineFarZ),
  );
  const farEndX = farOriginX + farX * farStep;
  const farEndZ = farOriginZ + farZ * farStep;
  final far = Dem(
    heights,
    10,
    lonOf(farOriginX),
    latOf(farOriginZ),
    lonOf(farEndX),
    latOf(farEndZ),
  );
  const finePixel = 15 / cubit, farPixel = 120 / cubit;

  // The fine raster, in metres above the sea, before the rivers.
  final nx = fineX + 1, nz = fineZ + 1;
  final grid = Float64List(nx * nz);
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      grid[j * nx + i] = fine.mean(
        fineOriginX + i * fineStep,
        fineOriginZ + j * fineStep,
        fineStep / 2,
        finePixel,
      );
    }
  }
  double gridAt(double x, double z) {
    final fx = ((x - fineOriginX) / fineStep).clamp(0.0, fineX - 1e-9);
    final fz = ((z - fineOriginZ) / fineStep).clamp(0.0, fineZ - 1e-9);
    final i = fx.floor(), j = fz.floor();
    final u = fx - i, v = fz - j;
    final a = grid[j * nx + i], b = grid[j * nx + i + 1];
    final c = grid[(j + 1) * nx + i], d = grid[(j + 1) * nx + i + 1];
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v;
  }

  bool inFine(double x, double z) =>
      x > fineOriginX + fineStep &&
      x < fineFarX - fineStep &&
      z > fineOriginZ + fineStep &&
      z < fineFarZ - fineStep;

  // The rivers: each course's first stretch (before any '|'), in cubits,
  // smoothed, kept within the fine raster, with its water's height.
  final courses = <String, List<(double, double, double)>>{};
  final records = <String, Map<String, dynamic>>{};
  void collect(dynamic node) {
    if (node is Map<String, dynamic>) {
      final key = node['key'];
      if (key is String && rivers.containsValue(key)) records[key] = node;
      node.values.forEach(collect);
    } else if (node is List) {
      node.forEach(collect);
    }
  }

  collect(overrides);
  for (final MapEntry(key: name, value: key) in rivers.entries) {
    final record = records[key];
    if (record == null) throw StateError('no record $key');
    final shape = (record['locations'] as List)
        .map((l) => l['shape'] as String?)
        .firstWhere((s) => s != null && s.startsWith('line:'))!;
    final first = shape.substring(5).split('|').first;
    final raw = [
      for (final p in first.split(';'))
        (
          xOf(double.parse(p.split(',')[0])),
          zOf(double.parse(p.split(',')[1])),
        ),
    ];
    final pts = smooth(raw, 80);
    final kept = <(double, double)>[];
    for (final p in pts) {
      if (!inFine(p.$1, p.$2)) break;
      kept.add(p);
    }
    // The water runs down from its source, cutting no deeper than [carve].
    var low = double.infinity;
    final course = <(double, double, double)>[];
    for (final (x, z) in kept) {
      final ground = fine.at(latOf(z), lonOf(x));
      low = math.max(math.min(low, ground), ground - carve);
      course.add((x, z, low));
    }
    courses[name] = course;
    var length = 0.0;
    for (var i = 1; i < course.length; i++) {
      length += math.sqrt(
        math.pow(course[i].$1 - course[i - 1].$1, 2) +
            math.pow(course[i].$2 - course[i - 1].$2, 2),
      );
    }
    stdout.writeln(
      '$name: ${course.length} points, ${(length * cubit / 1000).toStringAsFixed(1)} km '
      'in the raster, ${course.first.$3.round()} m to ${course.last.$3.round()} m',
    );
  }

  // Cut the rivers into the raster: crossings within a cell of a course
  // lowered to its water, within two cells eased toward it.
  for (var j = 0; j < nz; j++) {
    for (var i = 0; i < nx; i++) {
      final x = fineOriginX + i * fineStep, z = fineOriginZ + j * fineStep;
      var best = double.infinity, water = 0.0;
      for (final course in courses.values) {
        for (var k = 0; k + 1 < course.length; k++) {
          final (ax, az, ah) = course[k];
          final (bx, bz, bh) = course[k + 1];
          final dx = bx - ax, dz = bz - az;
          final len2 = dx * dx + dz * dz;
          final t = len2 == 0
              ? 0.0
              : (((x - ax) * dx + (z - az) * dz) / len2).clamp(0.0, 1.0);
          final px = ax + dx * t - x, pz = az + dz * t - z;
          final d = math.sqrt(px * px + pz * pz);
          if (d < best) {
            best = d;
            water = ah + (bh - ah) * t;
          }
        }
      }
      if (best >= 2 * fineStep) continue;
      final k = j * nx + i;
      final target = math.min(grid[k], water);
      final t = best <= fineStep ? 1.0 : 2 - best / fineStep;
      grid[k] += (target - grid[k]) * t;
    }
  }

  // The ark: turned to lie most nearly level along its length and breadth.
  final (arkLat, arkLon, _) = places['ark']!;
  final ax = xOf(arkLon), az = zOf(arkLat);
  var bestAngle = 0.0, bestSpread = double.infinity;
  for (var deg = 0; deg < 180; deg += 2) {
    final a = deg * math.pi / 180;
    final ux = math.cos(a), uz = math.sin(a);
    var lo = double.infinity, hi = -double.infinity;
    for (var s = -1.0; s <= 1.0; s += .1) {
      for (var t = -1.0; t <= 1.0; t += .25) {
        final x = ax + ux * s * arkLength / 2 - uz * t * arkBreadth / 2;
        final z = az + uz * s * arkLength / 2 + ux * t * arkBreadth / 2;
        final m = fine.at(latOf(z), lonOf(x));
        lo = math.min(lo, m);
        hi = math.max(hi, m);
      }
    }
    if (hi - lo < bestSpread) {
      bestSpread = hi - lo;
      bestAngle = deg.toDouble();
    }
  }
  stdout.writeln(
    'ark: length turned ${bestAngle.round()}° from east toward south, '
    '${bestSpread.toStringAsFixed(1)} m between its highest and lowest ground',
  );

  // The places.
  final marked = <String, (double, double, double)>{};
  for (final MapEntry(key: name, value: (lat, lon, search)) in places.entries) {
    final dem = inFine(xOf(lon), zOf(lat)) ? fine : far;
    var best = (lat, lon, dem.at(lat, lon));
    if (search > 0) {
      final pace = dem == fine ? 15.0 : 100.0;
      final steps = (search / pace).ceil();
      for (var a = -steps; a <= steps; a++) {
        for (var c = -steps; c <= steps; c++) {
          if (a * a + c * c > steps * steps) continue;
          final la = lat + c * pace / metresPerDegLat;
          final lo = lon + a * pace / metresPerDegLon;
          final v = dem.at(la, lo);
          if (v > best.$3) best = (la, lo, v);
        }
      }
    }
    final x = xOf(best.$2), z = zOf(best.$1);
    marked[name] = (x, z, best.$3);
    stdout.writeln(
      '$name ${best.$1.toStringAsFixed(5)}, ${best.$2.toStringAsFixed(5)}: '
      '${best.$3.round()} m, x ${x.round()} z ${z.round()} cubits',
    );
  }

  String pack(List<double> metres, List<(double, double)> at) {
    final data = ByteData(metres.length * 2);
    for (var k = 0; k < metres.length; k++) {
      final (x, z) = at[k];
      final v = ((metres[k] - drop(x, z) - base) * 10).round();
      if (v.abs() > 32767) throw StateError('height $v out of range');
      data.setInt16(k * 2, v, Endian.little);
    }
    return base64.encode(data.buffer.asUint8List());
  }

  final fineAt = [
    for (var j = 0; j < nz; j++)
      for (var i = 0; i < nx; i++)
        (fineOriginX + i * fineStep, fineOriginZ + j * fineStep),
  ];
  final farAt = <(double, double)>[];
  final farMetres = <double>[];
  for (var j = 0; j <= farZ; j++) {
    for (var i = 0; i <= farX; i++) {
      final x = farOriginX + i * farStep, z = farOriginZ + j * farStep;
      farAt.add((x, z));
      // On the fine raster's edge, the fine raster's own height, so the two
      // meet.
      final onFine =
          x >= fineOriginX &&
          x <= fineFarX &&
          z >= fineOriginZ &&
          z <= fineFarZ;
      farMetres.add(
        onFine ? gridAt(x, z) : far.highest(x, z, farStep / 2, farPixel),
      );
    }
  }

  final out = StringBuffer()
    ..writeln(
      '// Generated by tool/build_aragats_land.dart from the Terrain '
      'Tiles (Terrarium;',
    )
    ..writeln(
      '// SRTM, public domain) and haqor-core\'s '
      'place_overrides.json. Do not edit;',
    )
    ..writeln('// run tool/build-aragats-land.sh.')
    ..writeln('//')
    ..writeln(
      '// The land of Mount Aragats, about $midLat N, $midLon E, in '
      'cubits east (x)',
    )
    ..writeln(
      '// and south (z) of there; heights in decimetres above '
      '${base.round()} m, lowered for',
    )
    ..writeln('// the curve of the earth.')
    ..writeln()
    ..writeln('/// Metres above the sea of a stored height of 0.')
    ..writeln('const aragatsBase = $base;')
    ..writeln()
    ..writeln(
      '/// The fine raster: its first lines west and north, its '
      'spacing, and its',
    )
    ..writeln('/// cells each way.')
    ..writeln(
      'const aragatsFine = (x: ${fineOriginX.round()}.0, '
      'z: ${fineOriginZ.round()}.0, step: ${fineStep.round()}.0, '
      'nx: $fineX, nz: $fineZ);',
    )
    ..writeln()
    ..writeln(
      '/// Heights at each crossing, row by row from the north, as '
      'little-endian',
    )
    ..writeln('/// 16-bit decimetres, in base64.')
    ..writeln('const aragatsFineHeights =')
    ..writeln("    '${pack(grid, fineAt)}';")
    ..writeln()
    ..writeln('/// The far raster, its lines on the fine raster\'s edges.')
    ..writeln(
      'const aragatsFar = (x: ${farOriginX.round()}.0, '
      'z: ${farOriginZ.round()}.0, step: ${farStep.round()}.0, '
      'nx: $farX, nz: $farZ);',
    )
    ..writeln('const aragatsFarHeights =')
    ..writeln("    '${pack(farMetres, farAt)}';")
    ..writeln()
    ..writeln(
      '/// Marked places: x and z in cubits, and metres above the '
      'sea.',
    )
    ..writeln('const aragatsPlaces = <String, (double, double, double)>{');
  for (final MapEntry(key: name, value: (x, z, m)) in marked.entries) {
    out.writeln("  '$name': (${x.round()}, ${z.round()}, ${m.round()}),");
  }
  out
    ..writeln('};')
    ..writeln()
    ..writeln(
      '/// The ark\'s length, turned so many degrees from east toward '
      'south: the way',
    )
    ..writeln('/// its ground is most nearly level.')
    ..writeln('const aragatsArkTurn = $bestAngle;')
    ..writeln()
    ..writeln(
      '/// The one river and the four heads: points every 80 cubits, '
      'x, z and the',
    )
    ..writeln('/// water\'s metres above the sea, from the source down.')
    ..writeln(
      'const aragatsRivers = <String, List<(double, double, double)>>{',
    );
  for (final MapEntry(key: name, value: course) in courses.entries) {
    out.writeln("  '$name': [");
    for (final (x, z, m) in course) {
      out.writeln('    (${x.round()}, ${z.round()}, ${m.toStringAsFixed(1)}),');
    }
    out.writeln('  ],');
  }
  out.writeln('};');
  File(args[2]).writeAsStringSync(out.toString());
}
