// Build lib/src/walkthrough/ezekiel_land_data.dart: the land under the
// walkthrough "The temple of Ezekiel's vision", from the Great Sea to the
// east side of the salt sea, with the house on the temple hill, its most
// holy place over the rock.
//
// Two rasters, both in cubits east (x) and south (z) of the model's middle
// (the altar), heights in decimetres above [base]:
//
// * the fine raster, a height every 100 cubits over Jerusalem and the
//   mount of Olives;
// * the far raster, a height every 1,600 cubits, its lines on the fine
//   raster's edges, west to the coast past Joppa and east past the salt
//   sea, south past En-gedi.
//
// The heights are the Terrain Tiles' (Terrarium; SRTM, public domain),
// averaged over each cell and lowered for the curve of the earth (an earth
// 7/6 as large, for the bending of light). The sea is held at 0 m and the
// salt sea at its surface.
//
// Two things are then done to the land, as the walkthrough reads the text:
//
// * The mount of Olives cleaves in the midst toward the east and toward the
//   west, a very great valley, half the mountain removing toward the north
//   and half toward the south (Zechariah 14:4): the land east of the
//   Kidron is parted along the house's axis, each half moved [gap] cubits
//   away, the valley floor between falling east.
// * Living waters go out from Jerusalem, half toward the former sea and
//   half toward the hinder sea (Zechariah 14:8; Ezekiel 47:1–12). Each
//   river leaves the house's wall, the eastern down the cleft, and runs on
//   by the way water would find to its sea (a flood from the sea over the
//   land, each cell reached from the lowest way). Its water never rises:
//   where today's ground stands higher (the western branch crosses the
//   watershed) the ground is cut down to the water.
//
//   tool/build-ezekiel-land.sh
//
// Usage: dart run tool/build_ezekiel_land.dart <tile-cache> <out>
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'build_trails.dart' show Heights, pixelX, pixelY;

/// A royal cubit in metres, as the walkthroughs draw.
const cubit = .525;

/// The rock under the dome on the temple hill.
const rockLat = 31.77806, rockLon = 35.23528;

/// The most holy place's middle is 124 cubits west of the altar.
const holiestX = -124.0;

const metresPerDegLat = 110574.0;
final metresPerDegLon = 111320 * math.cos(rockLat * math.pi / 180);
final midLat = rockLat, midLon = rockLon - holiestX * cubit / metresPerDegLon;
double lonOf(double x) => midLon + x * cubit / metresPerDegLon;
double latOf(double z) => midLat - z * cubit / metresPerDegLat;
double xOf(double lon) => (lon - midLon) * metresPerDegLon / cubit;
double zOf(double lat) => -(lat - midLat) * metresPerDegLat / cubit;

/// The fine raster.
const fineStep = 100.0, fineX0 = -4800.0, fineZ0 = -4800.0;
const fineNX = 128, fineNZ = 96;
const fineX1 = fineX0 + fineNX * fineStep, fineZ1 = fineZ0 + fineNZ * fineStep;

/// The far raster, on the fine raster's lines.
const farStep = 1600.0, farX0 = -99200.0, farZ0 = -60800.0;
const farNX = 105, farNZ = 85;

/// The grid the rivers find their way over.
const routeStep = 200.0;

/// Heights are kept in decimetres above this.
const base = -450.0;

/// The salt sea's surface.
const saltSea = -412.0;

/// The earth's radius for the curve, 7/6 of 6,371 km.
const earth = 6371000.0 * 7 / 6;

double drop(double x, double z) =>
    (x * x + z * z) * cubit * cubit / (2 * earth);

/// The cleft of Olives: from [splitFrom] to [splitTo] east, ramped over
/// [splitRamp] at each end; each half moved [gap] away near the axis,
/// less beyond [holdTo] until none at [easeTo].
const splitFrom = 380.0, splitTo = 5200.0, splitRamp = 800.0;
const gap = 600.0, holdTo = 1600.0, easeTo = 3800.0;

/// How steep the cleft's sides are: cubits of slope.
const cleftWall = 140.0;

/// Where the waters leave the house's wall (cubits), and the cleft's east
/// end, where the eastern river is set to find its own way.
const eastStart = (262.0, 14.0), westStart = (-262.0, 53.0);
const cleftEnd = (splitTo - 200, 0.0);

/// The western river is set going west through the city and over the
/// watershed to the head of the valley of Rephaim (Joshua 15:8), from where
/// it finds its own way down to the sea.
final westWay = [(-1500.0, 600.0), (xOf(35.2150), zOf(31.7600))];

double smoothstep(double t) {
  final c = t.clamp(0.0, 1.0);
  return c * c * (3 - 2 * c);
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

  /// The mean over a box [half] cubits each way about (x, z).
  double mean(double x, double z, double half, double pixel) {
    final n = math.max(1, math.min(12, (half * 2 / pixel).ceil()));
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

/// A course's points cut every [every] cubits and smoothed.
List<(double, double)> smooth(List<(double, double)> line, double every) {
  var pts = line;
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

/// A binary heap of (key, index), least first.
class Heap {
  final _k = <double>[], _v = <int>[];
  bool get isEmpty => _k.isEmpty;
  void push(double k, int v) {
    _k.add(k);
    _v.add(v);
    var i = _k.length - 1;
    while (i > 0) {
      final p = (i - 1) >> 1;
      if (_k[p] <= _k[i]) break;
      _swap(i, p);
      i = p;
    }
  }

  (double, int) pop() {
    final top = (_k[0], _v[0]);
    final lk = _k.removeLast(), lv = _v.removeLast();
    if (_k.isNotEmpty) {
      _k[0] = lk;
      _v[0] = lv;
      var i = 0;
      while (true) {
        final l = 2 * i + 1, r = l + 1;
        var m = i;
        if (l < _k.length && _k[l] < _k[m]) m = l;
        if (r < _k.length && _k[r] < _k[m]) m = r;
        if (m == i) break;
        _swap(i, m);
        i = m;
      }
    }
    return top;
  }

  void _swap(int a, int b) {
    final k = _k[a], v = _v[a];
    _k[a] = _k[b];
    _v[a] = _v[b];
    _k[b] = k;
    _v[b] = v;
  }
}

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'usage: dart run tool/build_ezekiel_land.dart <cache> <out>',
    );
    exit(64);
  }
  final heights = Heights(args[0]);
  const farX1 = farX0 + farNX * farStep, farZ1 = farZ0 + farNZ * farStep;
  final fine = Dem(
    heights,
    14,
    lonOf(fineX0 - 400),
    latOf(fineZ0 - 400),
    lonOf(fineX1 + 400),
    latOf(fineZ1 + 400),
  );
  final far = Dem(
    heights,
    11,
    lonOf(farX0 - 2000),
    latOf(farZ0 - 2000),
    lonOf(farX1 + 2000),
    latOf(farZ1 + 2000),
  );
  const finePixel = 9 / cubit, farPixel = 65 / cubit;
  bool inFine(double x, double z) =>
      x >= fineX0 && x <= fineX1 && z >= fineZ0 && z <= fineZ1;

  // Today's ground, the sea held level.
  double natural(double x, double z, double half) {
    final dem = inFine(x, z) ? fine : far;
    var m = dem.mean(x, z, half, dem == fine ? finePixel : farPixel);
    if (x < -60000 && m < 0) m = 0;
    if (x > 25000 && m < saltSea) m = saltSea;
    return m;
  }

  // --- The cleft of Olives -------------------------------------------------
  double along(double x) {
    if (x <= splitFrom || x >= splitTo) return 0;
    return math.min(
      smoothstep((x - splitFrom) / splitRamp),
      smoothstep((splitTo - x) / splitRamp),
    );
  }

  double moved(double x, double az) {
    final t = az <= holdTo
        ? 1.0
        : 1 - smoothstep((az - holdTo) / (easeTo - holdTo));
    return gap * along(x) * t;
  }

  final floorWest = natural(splitFrom, 0, fineStep / 2);
  final floorEast = math.min(floorWest - 40, natural(splitTo, 0, fineStep / 2));
  stdout.writeln(
    'cleft floor ${floorWest.round()} m falling to ${floorEast.round()} m',
  );
  double floor(double x) =>
      floorWest +
      (floorEast - floorWest) *
          ((x - splitFrom) / (splitTo - splitFrom)).clamp(0.0, 1.0);

  // The ground after the cleaving: each half moved away from the axis, the
  // valley between.
  double cleft(double x, double z, double half) {
    final s0 = moved(x, 0);
    if (s0 < 1) return natural(x, z, half);
    final az = z.abs(), sign = z < 0 ? -1.0 : 1.0;
    if (az < s0) {
      // In the valley: its floor, rising up the cut faces at its sides.
      final edge = natural(x, 0, half);
      final t = smoothstep((az - (s0 - cleftWall)) / cleftWall);
      final f = floor(x) * along(x) + natural(x, 0, half) * (1 - along(x));
      return f + (math.max(f, edge) - f) * t;
    }
    // Where this ground came from: |z'| + moved(|z'|) = |z|.
    var lo = 0.0, hi = az;
    for (var k = 0; k < 30; k++) {
      final mid = (lo + hi) / 2;
      if (mid + moved(x, mid) < az) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return natural(x, sign * (lo + hi) / 2, half);
  }

  // --- The rasters --------------------------------------------------------
  stdout.writeln('fine raster…');
  final fineM = Float64List((fineNX + 1) * (fineNZ + 1));
  for (var j = 0; j <= fineNZ; j++) {
    for (var i = 0; i <= fineNX; i++) {
      fineM[j * (fineNX + 1) + i] = cleft(
        fineX0 + i * fineStep,
        fineZ0 + j * fineStep,
        fineStep / 2,
      );
    }
  }
  double fineAt(double x, double z) {
    final fx = ((x - fineX0) / fineStep).clamp(0.0, fineNX - 1e-9);
    final fz = ((z - fineZ0) / fineStep).clamp(0.0, fineNZ - 1e-9);
    final i = fx.floor(), j = fz.floor();
    final u = fx - i, v = fz - j;
    double g(int a, int b) => fineM[(j + b) * (fineNX + 1) + i + a];
    return (g(0, 0) * (1 - u) + g(1, 0) * u) * (1 - v) +
        (g(0, 1) * (1 - u) + g(1, 1) * u) * v;
  }

  stdout.writeln('far raster…');
  final farM = Float64List((farNX + 1) * (farNZ + 1));
  for (var j = 0; j <= farNZ; j++) {
    for (var i = 0; i <= farNX; i++) {
      final x = farX0 + i * farStep, z = farZ0 + j * farStep;
      farM[j * (farNX + 1) + i] = inFine(x, z)
          ? fineAt(x, z)
          : natural(x, z, farStep / 2);
    }
  }

  // --- The rivers ---------------------------------------------------------
  stdout.writeln('route grid…');
  final rnx = ((farX1 - farX0) / routeStep).round() + 1;
  final rnz = ((farZ1 - farZ0) / routeStep).round() + 1;
  final route = Float64List(rnx * rnz);
  for (var j = 0; j < rnz; j++) {
    for (var i = 0; i < rnx; i++) {
      final x = farX0 + i * routeStep, z = farZ0 + j * routeStep;
      route[j * rnx + i] = inFine(x, z)
          ? fineAt(x, z)
          : natural(x, z, routeStep / 2);
    }
  }
  (double, double) routeXZ(int k) =>
      (farX0 + (k % rnx) * routeStep, farZ0 + (k ~/ rnx) * routeStep);
  int routeCell(double x, double z) =>
      ((z - farZ0) / routeStep).round() * rnx +
      ((x - farX0) / routeStep).round();

  // A flood from the cells [outlet] over the land: each cell's way down,
  // the way it was reached.
  Int32List flood(bool Function(double x, double z, double m) outlet) {
    final parent = Int32List(rnx * rnz)..fillRange(0, rnx * rnz, -2);
    final level = Float64List(rnx * rnz);
    final heap = Heap();
    for (var k = 0; k < rnx * rnz; k++) {
      final (x, z) = routeXZ(k);
      if (outlet(x, z, route[k])) {
        parent[k] = -1;
        level[k] = route[k];
        heap.push(route[k], k);
      }
    }
    var order = 0;
    while (!heap.isEmpty) {
      final (l, k) = heap.pop();
      order++;
      final i = k % rnx, j = k ~/ rnx;
      for (var dj = -1; dj <= 1; dj++) {
        for (var di = -1; di <= 1; di++) {
          if (di == 0 && dj == 0) continue;
          final a = i + di, c = j + dj;
          if (a < 0 || c < 0 || a >= rnx || c >= rnz) continue;
          final n = c * rnx + a;
          if (parent[n] != -2) continue;
          parent[n] = k;
          // A tie broken toward the nearer way, so flats run straight.
          final lv = math.max(route[n], l) + order * 1e-9;
          level[n] = lv;
          heap.push(lv, n);
        }
      }
    }
    return parent;
  }

  List<(double, double)> trace(Int32List parent, (double, double) from) {
    final out = <(double, double)>[];
    var k = routeCell(from.$1, from.$2);
    while (k >= 0) {
      out.add(routeXZ(k));
      k = parent[k];
    }
    return out;
  }

  stdout.writeln('flooding from the salt sea and the great sea…');
  final eastParent = flood((x, z, m) => x > 25000 && m <= saltSea + .5);
  final westParent = flood((x, z, m) => x < -60000 && m <= .5);

  // The eastern river down the cleft, then its own way; the western its own
  // way from the wall.
  final eastLine = [
    eastStart,
    (600.0, 6.0),
    (1500.0, 0.0),
    cleftEnd,
    ...trace(eastParent, cleftEnd).skip(1),
  ];
  final westLine = [
    westStart,
    ...westWay,
    ...trace(westParent, westWay.last).skip(1),
  ];

  // Each course smoothed, its water never rising.
  List<(double, double, double)> course(List<(double, double)> line) {
    final rough = smooth(line, 120);
    // The grid's steps evened out: a running mean over a reach that grows
    // from nothing at the wall to a dozen points beyond the cleft.
    final pts = <(double, double)>[];
    for (var k = 0; k < rough.length; k++) {
      final n = math.min(12, k ~/ 4);
      var sx = 0.0, sz = 0.0, c = 0;
      for (var i = k - n; i <= k + n; i++) {
        if (i < 0 || i >= rough.length) continue;
        sx += rough[i].$1;
        sz += rough[i].$2;
        c++;
      }
      pts.add(k == rough.length - 1 ? rough[k] : (sx / c, sz / c));
    }
    final out = <(double, double, double)>[];
    var water = double.infinity;
    for (final (x, z) in pts) {
      final g = inFine(x, z) ? fineAt(x, z) : natural(x, z, farStep / 4);
      water = math.min(water, g);
      out.add((x, z, water));
    }
    return out;
  }

  final rivers = {'east': course(eastLine), 'west': course(westLine)};
  for (final MapEntry(key: name, value: c) in rivers.entries) {
    var length = 0.0, cut = 0.0;
    for (var k = 1; k < c.length; k++) {
      length += math.sqrt(
        math.pow(c[k].$1 - c[k - 1].$1, 2) + math.pow(c[k].$2 - c[k - 1].$2, 2),
      );
      final (x, z, w) = c[k];
      final g = inFine(x, z) ? fineAt(x, z) : natural(x, z, farStep / 4);
      cut = math.max(cut, g - w);
    }
    stdout.writeln(
      '$name river: ${(length * cubit / 1000).toStringAsFixed(1)} km, '
      'from ${c.first.$3.round()} m to ${c.last.$3.round()} m, '
      'cut at most ${cut.round()} m',
    );
  }

  // Cut each river's bed into both rasters: the ground within reach of a
  // course no higher than its water, rising from it as a bank.
  void carve(Float64List m, int nx, int nz, double x0, double z0, double step) {
    for (final c in rivers.values) {
      for (var k = 0; k < c.length; k++) {
        final (x, z, w) = c[k];
        final reach = step * 1.5;
        final i0 = ((x - reach - x0) / step).floor();
        final i1 = ((x + reach - x0) / step).ceil();
        final j0 = ((z - reach - z0) / step).floor();
        final j1 = ((z + reach - z0) / step).ceil();
        for (var j = math.max(0, j0); j <= math.min(nz, j1); j++) {
          for (var i = math.max(0, i0); i <= math.min(nx, i1); i++) {
            final dx = x0 + i * step - x, dz = z0 + j * step - z;
            final d = math.sqrt(dx * dx + dz * dz);
            final allowed = w + math.max(0.0, d - step * .75) * .25;
            final idx = j * (nx + 1) + i;
            if (m[idx] > allowed) m[idx] = allowed;
          }
        }
      }
    }
  }

  carve(fineM, fineNX, fineNZ, fineX0, fineZ0, fineStep);
  carve(farM, farNX, farNZ, farX0, farZ0, farStep);
  // Where the far raster meets the fine, the fine raster's heights again.
  for (var j = 0; j <= farNZ; j++) {
    for (var i = 0; i <= farNX; i++) {
      final x = farX0 + i * farStep, z = farZ0 + j * farStep;
      if (inFine(x, z)) farM[j * (farNX + 1) + i] = fineAt(x, z);
    }
  }

  // --- Places -------------------------------------------------------------
  final places = <String, (double, double)>{
    'olivesNorth': (1450, -gap - 250),
    'olivesSouth': (1500, gap + 350),
    'bethany': (xOf(35.2622), zOf(31.7714)),
    'engedi': (xOf(35.3880), zOf(31.4614)),
    'eneglaim': (xOf(35.4583), zOf(31.7159)),
    'joppa': (xOf(34.7520), zOf(32.0545)),
    'eastMouth': (rivers['east']!.last.$1, rivers['east']!.last.$2),
    'westMouth': (rivers['west']!.last.$1, rivers['west']!.last.$2),
  };

  String pack(Float64List m, int nx, int nz, double x0, double z0, double s) {
    final data = ByteData(m.length * 2);
    for (var j = 0; j <= nz; j++) {
      for (var i = 0; i <= nx; i++) {
        final k = j * (nx + 1) + i;
        final v = ((m[k] - drop(x0 + i * s, z0 + j * s) - base) * 10).round();
        if (v.abs() > 32767) throw StateError('height $v out of range');
        data.setInt16(k * 2, v, Endian.little);
      }
    }
    return base64.encode(data.buffer.asUint8List());
  }

  final out = StringBuffer()
    ..writeln(
      '// Generated by tool/build_ezekiel_land.dart from the Terrain Tiles '
      '(Terrarium;',
    )
    ..writeln(
      '// SRTM, public domain). Do not edit; run '
      'tool/build-ezekiel-land.sh.',
    )
    ..writeln('//')
    ..writeln(
      '// The land from the Great Sea to beyond the salt sea, in cubits east '
      '(x) and',
    )
    ..writeln(
      '// south (z) of Ezekiel\'s altar (${midLat.toStringAsFixed(5)} N, '
      '${midLon.toStringAsFixed(5)} E), the most holy',
    )
    ..writeln(
      '// place over the rock; heights in decimetres above ${base.round()} m, '
      'lowered for the',
    )
    ..writeln(
      '// curve of the earth. The mount of Olives is cleft and the rivers\' '
      'beds cut.',
    )
    ..writeln()
    ..writeln('/// Metres above the sea of a stored height of 0.')
    ..writeln('const ezekielLandBase = $base;')
    ..writeln()
    ..writeln('/// The salt sea\'s surface, in metres.')
    ..writeln('const ezekielSaltSea = $saltSea;')
    ..writeln()
    ..writeln('/// How far each half of Olives is moved from the axis.')
    ..writeln('const ezekielCleftGap = $gap;')
    ..writeln(
      'const ezekielCleft = (from: $splitFrom, to: $splitTo, '
      'ramp: $splitRamp);',
    )
    ..writeln()
    ..writeln(
      '/// The fine raster: its first lines west and north, its spacing, '
      'and its cells',
    )
    ..writeln('/// each way.')
    ..writeln(
      'const ezekielFine = (x: $fineX0, z: $fineZ0, step: $fineStep, '
      'nx: $fineNX, nz: $fineNZ);',
    )
    ..writeln()
    ..writeln(
      '/// Heights at each crossing, row by row from the north, as '
      'little-endian 16-bit',
    )
    ..writeln('/// decimetres, in base64.')
    ..writeln('const ezekielFineHeights =')
    ..writeln("    '${pack(fineM, fineNX, fineNZ, fineX0, fineZ0, fineStep)}';")
    ..writeln()
    ..writeln('/// The far raster, its lines on the fine raster\'s edges.')
    ..writeln(
      'const ezekielFar = (x: $farX0, z: $farZ0, step: $farStep, '
      'nx: $farNX, nz: $farNZ);',
    )
    ..writeln('const ezekielFarHeights =')
    ..writeln("    '${pack(farM, farNX, farNZ, farX0, farZ0, farStep)}';")
    ..writeln()
    ..writeln('/// Marked places: x and z in cubits.')
    ..writeln('const ezekielPlaces = <String, (double, double)>{');
  for (final MapEntry(key: name, value: (x, z)) in places.entries) {
    out.writeln("  '$name': (${x.round()}, ${z.round()}),");
  }
  out
    ..writeln('};')
    ..writeln()
    ..writeln(
      '/// The two rivers, points every 120 cubits from the house\'s wall: '
      'x, z and',
    )
    ..writeln('/// the water\'s metres above the sea.')
    ..writeln(
      'const ezekielRivers = <String, List<(double, double, double)>>{',
    );
  for (final MapEntry(key: name, value: c) in rivers.entries) {
    out.writeln("  '$name': [");
    for (final (x, z, m) in c) {
      out.writeln('    (${x.round()}, ${z.round()}, ${m.toStringAsFixed(1)}),');
    }
    out.writeln('  ],');
  }
  out.writeln('};');
  File(args[1]).writeAsStringSync(out.toString());
  stdout.writeln('wrote ${args[1]}');
}
