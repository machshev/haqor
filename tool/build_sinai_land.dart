// Build lib/src/walkthrough/sinai_land_data.dart: the lie of the land about
// Jabal al-Lawz and Jabal Maqla in the north-west of Arabia, on which the
// walkthrough "The tabernacle at Sinai" pitches the mishkan and the camp, as
// those who take this range for the mount of God (Galatians 4:25, "mount
// Sinai in Arabia") place them: on the plain east of the mountain.
//
// The heights are the Terrain Tiles' (Terrarium; SRTM, public domain), read
// at zoom 13 (about 17 m a pixel) and averaged over each cell of a raster
// every 100 cubits (52.5 m), laid in cubits east (x) and south (z) of the
// camp's middle and kept in decimetres above the camp's ground. The
// walkthrough meshes it finely where the ground is rough or near, coarsely
// where it is level or far.
//
//   tool/build-sinai-land.sh
//
// Usage: dart run tool/build_sinai_land.dart <tile-cache-dir> <out.dart>
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'build_trails.dart' show Heights, pixelX, pixelY;

/// The camp's middle: beside the rock some call Aaron's altar (Exodus 32:5),
/// on the plain east of Jabal Maqla; the flattest ground within half a
/// kilometre of it, some 250 m south-west of it, the rock at the camp's
/// north-east edge.
const campLat = 28.58038, campLon = 35.39392;

/// A royal cubit in metres, as the walkthroughs draw.
const cubit = .525;

/// Places to mark, each looked for as the highest ground within [search]
/// metres of the coordinates given, or (search 0) taken as given.
const places = <String, (double, double, double)>{
  // The blackened peak (Arabic "burnt mountain"), its cap dark hornfels.
  'maqla': (28.5967, 35.3355, 700),
  // The range's highest summit.
  'lawz': (28.6542, 35.3045, 900),
  // The rock with cattle carved on it that proponents take for the altar of
  // the calf.
  'altar': (28.581465, 35.396110, 0),
};

/// The raster: [count] by [count] heights every [step] cubits, from [origin]
/// west and north of the camp's middle, so its lines fall on the camp's
/// middle and on the edges of the sand square the walkthrough lays about the
/// court (400 cubits each way).
const origin = -19200.0, step = 100.0, count = 289;

/// The square about the camp whose mean height is the camp's ground.
const sand = 400.0;

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'usage: dart run tool/build_sinai_land.dart <tile-cache> <out>',
    );
    exit(64);
  }
  final heights = Heights(args[0]);
  const zoom = 13;
  final metresPerDegLon = 111320 * math.cos(campLat * math.pi / 180);
  const metresPerDegLat = 110574.0;
  const far = origin + step * (count - 1);

  // The tiles over the whole raster, at once.
  double lonOf(double x) => campLon + x * cubit / metresPerDegLon;
  double latOf(double z) => campLat - z * cubit / metresPerDegLat;
  final px0 = pixelX(lonOf(origin), zoom).floor() - 4;
  final px1 = pixelX(lonOf(far), zoom).ceil() + 4;
  final py0 = pixelY(latOf(origin), zoom).floor() - 4;
  final py1 = pixelY(latOf(far), zoom).ceil() + 4;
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

  // The mean over a box [half] cubits each way about (x, z), so each
  // height carries the ground about it and not one pixel's.
  double mean(double x, double z, double half) {
    const pixel = 17 / cubit;
    final n = math.max(1, math.min(24, (half * 2 / pixel).ceil()));
    var sum = 0.0;
    for (var a = 0; a < n; a++) {
      for (var c = 0; c < n; c++) {
        final sx = n == 1 ? x : x - half + (a + .5) * half * 2 / n;
        final sz = n == 1 ? z : z - half + (c + .5) * half * 2 / n;
        sum += sample(latOf(sz), lonOf(sx));
      }
    }
    return sum / (n * n);
  }

  // The camp's ground: the mean over the sand square.
  final level = mean(0, 0, sand);
  final data = ByteData(count * count * 2);
  var top = -1e9;
  for (var j = 0; j < count; j++) {
    for (var i = 0; i < count; i++) {
      final m = mean(origin + i * step, origin + j * step, step / 2);
      top = math.max(top, m);
      data.setInt16(
        (j * count + i) * 2,
        ((m - level) * 10).round(),
        Endian.little,
      );
    }
  }

  // The places, at their highest ground nearby.
  final marked = <String, (double, double, double)>{};
  for (final MapEntry(key: name, value: (lat, lon, search)) in places.entries) {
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
    final x = (best.$2 - campLon) * metresPerDegLon / cubit;
    final z = -(best.$1 - campLat) * metresPerDegLat / cubit;
    marked[name] = (x, z, best.$3);
    stdout.writeln(
      '$name ${best.$1.toStringAsFixed(5)}, ${best.$2.toStringAsFixed(5)}: '
      '${best.$3.round()} m, x ${x.round()} z ${z.round()} cubits',
    );
  }

  final out = StringBuffer()
    ..writeln(
      '// Generated by tool/build_sinai_land.dart from the Terrain '
      'Tiles (Terrarium;',
    )
    ..writeln(
      '// SRTM, public domain). Do not edit; run '
      'tool/build-sinai-land.sh.',
    )
    ..writeln('//')
    ..writeln(
      '// The land about Jabal al-Lawz, about the camp\'s middle at '
      '$campLat N, $campLon E.',
    )
    ..writeln()
    ..writeln('/// The camp\'s ground, in metres above the sea.')
    ..writeln('const sinaiLevel = ${level.toStringAsFixed(1)};')
    ..writeln()
    ..writeln(
      '/// The raster\'s first line west and north of the camp, its '
      'spacing, in',
    )
    ..writeln('/// cubits, and its lines each way.')
    ..writeln(
      'const sinaiOrigin = ${origin.round()}.0, sinaiStep = '
      '${step.round()}.0, sinaiCount = $count;',
    )
    ..writeln()
    ..writeln(
      '/// Heights at each line crossing, row by row from the north, '
      'as',
    )
    ..writeln('/// little-endian 16-bit decimetres above the camp, in base64.')
    ..writeln('const sinaiHeights =')
    ..writeln("    '${base64.encode(data.buffer.asUint8List())}';")
    ..writeln()
    ..writeln(
      '/// Marked places: x and z in cubits, and metres above the '
      'sea.',
    )
    ..writeln('const sinaiPlaces = <String, (double, double, double)>{');
  for (final MapEntry(key: name, value: (x, z, m)) in marked.entries) {
    out.writeln("  '$name': (${x.round()}, ${z.round()}, ${m.round()}),");
  }
  out.writeln('};');
  File(args[1]).writeAsStringSync(out.toString());
  stdout.writeln(
    'raster $count x $count every $step cubits; camp '
    '${level.toStringAsFixed(1)} m, top ${top.round()} m',
  );
}
