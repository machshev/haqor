// The land under Ezekiel's temple (ezekiel_land_data.dart, built by
// tool/build_ezekiel_land.dart): Jerusalem and the cleft mount of Olives in
// fine detail, the land from the Great Sea to the salt sea beyond, and the
// two rivers that go out from the house. The house's ground is held level;
// all else is as the data has it.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'ezekiel_land_data.dart';
import 'scene.dart';
import 'walk_model.dart' show cubitMetres;

/// The land, its y 0 at [level] metres above the sea.
class EzekielLand {
  EzekielLand({required this.level, required this.held, required this.blend})
    : fine = _decode(ezekielFineHeights, _fn),
      far = _decode(ezekielFarHeights, _gn) {
    for (var k = 0; k < fine.length; k++) {
      final i = k % (ezekielFine.nx + 1), j = k ~/ (ezekielFine.nx + 1);
      final x = ezekielFine.x + i * ezekielFine.step;
      final z = ezekielFine.z + j * ezekielFine.step;
      var y = _y(fine[k]);
      final t = hold(x, z);
      if (t > 0) y += (0 - y) * t;
      fine[k] = y;
    }
    for (var k = 0; k < far.length; k++) {
      far[k] = _y(far[k]);
    }
    for (final MapEntry(key: name, value: c) in ezekielRivers.entries) {
      rivers[name] = [for (final (x, z, _) in c) (x, z)];
    }
  }

  /// Metres above the sea at y 0.
  final double level;

  /// The half-size of the square about the middle held level at y 0, and
  /// how far beyond it the hold eases into the land.
  final double held, blend;

  /// Heights as model y.
  final Float64List fine, far;

  /// The rivers' courses from the house's wall, in cubits.
  final rivers = <String, List<(double, double)>>{};

  static const _f = ezekielFine, _g = ezekielFar;
  static final _fn = (_f.nx + 1) * (_f.nz + 1);
  static final _gn = (_g.nx + 1) * (_g.nz + 1);

  static Float64List _decode(String b64, int count) {
    final bytes = base64.decode(b64);
    final data = ByteData.sublistView(bytes);
    return Float64List.fromList([
      for (var k = 0; k < count; k++)
        data.getInt16(k * 2, Endian.little) / 10 + ezekielLandBase,
    ]);
  }

  double _y(double metres) => (metres - level) / cubitMetres;

  /// Metres above the sea of model [y] at ([x], [z]), the earth's curve
  /// put back.
  double metres(double y, double x, double z) =>
      level + y * cubitMetres + drop(x, z);

  /// Metres the earth's curve lowers ground [x], [z] cubits from the middle.
  static double drop(double x, double z) =>
      (x * x + z * z) * cubitMetres * cubitMetres / (2 * 6371000.0 * 7 / 6);

  /// How far the house's level holds the ground at ([x], [z]), 0 to 1.
  double hold(double x, double z) {
    final dx = math.max(0.0, x.abs() - held),
        dz = math.max(0.0, z.abs() - held);
    final d = math.sqrt(dx * dx + dz * dz);
    final t = (1 - d / blend).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  V3 fineV(int i, int j) =>
      V3(_f.x + i * _f.step, fine[j * (_f.nx + 1) + i], _f.z + j * _f.step);

  V3 farV(int i, int j) =>
      V3(_g.x + i * _g.step, far[j * (_g.nx + 1) + i], _g.z + j * _g.step);

  static bool inFine(double x, double z) =>
      x >= _f.x &&
      x <= _f.x + _f.nx * _f.step &&
      z >= _f.z &&
      z <= _f.z + _f.nz * _f.step;

  static bool _farUnderFine(int i, int j) {
    final x = _g.x + i * _g.step, z = _g.z + j * _g.step;
    return inFine(x, z) && inFine(x + _g.step, z + _g.step);
  }

  /// The ground as drawn at ([x], [z]).
  double surface(double x, double z) {
    final fine = inFine(x, z);
    final o = fine ? (_f.x, _f.z, _f.step, _f.nx, _f.nz) : null;
    final (ox, oz, step, nx, nz) = o ?? (_g.x, _g.z, _g.step, _g.nx, _g.nz);
    final gx = ((x - ox) / step).clamp(0.0, nx - 1e-9);
    final gz = ((z - oz) / step).clamp(0.0, nz - 1e-9);
    final i = gx.floor(), j = gz.floor();
    final u = gx - i, v = gz - j;
    double at(int a, int c) => fine ? fineV(a, c).y : farV(a, c).y;
    final a = at(i, j), b = at(i + 1, j), c = at(i + 1, j + 1);
    final d = at(i, j + 1);
    // Split from the north-west corner to the south-east, as drawn.
    return u >= v
        ? a + (b - a) * u + (c - b) * v
        : a + (c - d) * u + (d - a) * v;
  }

  /// A marked place on the ground, [up] cubits above it.
  V3 place(String name, [double up = 0]) {
    final (x, z) = ezekielPlaces[name]!;
    return V3(x, surface(x, z) + up, z);
  }

  /// The point [distance] cubits down river [name], [side] cubits to its
  /// right, [up] above the ground.
  V3 alongRiver(
    String name,
    double distance, {
    double side = 0,
    double up = 0,
  }) {
    final c = rivers[name]!;
    var left = distance;
    for (var k = 1; k < c.length; k++) {
      final (ax, az) = c[k - 1];
      final (bx, bz) = c[k];
      final l = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
      if (left <= l || k == c.length - 1) {
        final t = (left / l).clamp(0.0, 1.0);
        final x = ax + (bx - ax) * t, z = az + (bz - az) * t;
        // Right of the way down: the way turned a quarter clockwise.
        final rx = -(bz - az) / l, rz = (bx - ax) / l;
        final px = x + rx * side, pz = z + rz * side;
        return V3(px, surface(px, pz) + up, pz);
      }
      left -= l;
    }
    throw StateError('unreachable');
  }

  /// The river's breadth [d] cubits down it: Ezekiel's waters, to the
  /// ankles at a thousand, the knees at two, the loins at three, waters to
  /// swim in at four (47:3–5), drawn as breadths, then widening on.
  static double width(double d) {
    const points = [
      (0.0, 1.5),
      (1000.0, 4.0),
      (2000.0, 8.0),
      (3000.0, 16.0),
      (4000.0, 40.0),
      (12000.0, 120.0),
      (40000.0, 260.0),
      (200000.0, 400.0),
    ];
    for (var k = 0; k + 1 < points.length; k++) {
      final (d0, w0) = points[k];
      final (d1, w1) = points[k + 1];
      if (d <= d1) return w0 + (w1 - w0) * (d - d0) / (d1 - d0);
    }
    return points.last.$2;
  }

  /// How far ([x], [z]) is from either river, roughly, and that river's
  /// breadth there.
  (double, double) nearestRiver(double x, double z) {
    _index ??= _buildIndex();
    final ci = (x / _cell).floor(), cj = (z / _cell).floor();
    var best = double.infinity, w = 0.0;
    for (var a = ci - 1; a <= ci + 1; a++) {
      for (var c = cj - 1; c <= cj + 1; c++) {
        for (final (px, pz, pw)
            in _index![(a, c)] ?? const <(double, double, double)>[]) {
          final d = math.sqrt((px - x) * (px - x) + (pz - z) * (pz - z));
          if (d < best) {
            best = d;
            w = pw;
          }
        }
      }
    }
    return (best, w);
  }

  static const _cell = 1600.0;
  Map<(int, int), List<(double, double, double)>>? _index;
  Map<(int, int), List<(double, double, double)>> _buildIndex() {
    final out = <(int, int), List<(double, double, double)>>{};
    for (final c in rivers.values) {
      var d = 0.0;
      for (var k = 0; k < c.length; k++) {
        if (k > 0) {
          d += math.sqrt(
            math.pow(c[k].$1 - c[k - 1].$1, 2) +
                math.pow(c[k].$2 - c[k - 1].$2, 2),
          );
        }
        final (x, z) = c[k];
        out
            .putIfAbsent(((x / _cell).floor(), (z / _cell).floor()), () => [])
            .add((x, z, width(d)));
      }
    }
    return out;
  }

  static int mix(int c, int to, double t) {
    int ch(int s) {
      final a = (c >> s) & 0xFF, b = (to >> s) & 0xFF;
      return (a + (b - a) * t).round().clamp(0, 255);
    }

    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  static double _hash(int i, int j) {
    var h = i * 374761393 + j * 668265263;
    h = (h ^ (h >> 13)) * 1274126177;
    h ^= h >> 16;
    return (h & 0xFFFFFF) / 0x1000000;
  }

  /// The colour of ground [m] metres above the sea, [steep] 0 (level) to 1,
  /// [green] how near the waters (1 at the bank).
  int groundColor(double m, double steep, double green, int salt) {
    var c = 0xFFC9B68C;
    // The plain toward the sea greener, the deep valley paler and drier.
    if (m < 300) c = mix(c, 0xFFB7B27E, ((300 - m) / 300).clamp(0.0, .6));
    if (m < 0) c = mix(c, 0xFFD8C49A, (-m / 300).clamp(0.0, .7));
    c = mix(c, 0xFFB09A76, ((steep - .05) * 4).clamp(0.0, .6));
    c = mix(c, 0xFF7E9D58, green);
    final shade = .97 + _hash(salt, salt * 7) * .06;
    return mix(c, shade > 1 ? 0xFFFFFFFF : 0xFF000000, (shade - 1).abs());
  }

  /// Lays the land: the far raster where the fine is not, the fine, and
  /// walls where they meet. Water is the part [seaPart] (the great sea) or
  /// [saltPart] (the salt sea).
  void build(
    MeshBuilder b, {
    required int seaPart,
    required int saltPart,
    required int cleftPart,
  }) {
    // How far the cleft is open at [x]: 0 to 1.
    double open(double x) {
      const c = ezekielCleft;
      if (x <= c.from || x >= c.to) return 0;
      double s(double t) {
        final u = t.clamp(0.0, 1.0);
        return u * u * (3 - 2 * u);
      }

      return math.min(s((x - c.from) / c.ramp), s((c.to - x) / c.ramp));
    }

    b.scoped(() {
      final fallback = b.part;
      b
        ..terrain = true
        ..tex = Tex.solid;
      void face(V3 p, V3 q, V3 r, int salt) {
        var n = (q - p).cross(r - p);
        if (n.y < 0) {
          final t = q;
          q = r;
          r = t;
          n = -n;
        }
        n = n.unit;
        final c = (p + q + r) * (1 / 3);
        double m(V3 v) => metres(v.y, v.x, v.z);
        final ms = [m(p), m(q), m(r)];
        final high = ms.reduce(math.max), low = ms.reduce(math.min);
        b.part = fallback;
        if (c.x < -50000 && high <= .6) {
          b
            ..part = seaPart
            ..color = 0xFF3D6F9F;
        } else if (c.x > 20000 && high <= ezekielSaltSea + .6) {
          // The salt sea, healed (47:8–9).
          b
            ..part = saltPart
            ..color = 0xFF4A92A8;
        } else if (c.x > 20000 &&
            low <= ezekielSaltSea + .6 &&
            high <= ezekielSaltSea + 6) {
          // Its edges, the marshes given to salt (47:11).
          b
            ..part = saltPart
            ..color = 0xFFEDEADF;
        } else if (c.x < -50000 && low <= .6 && high <= 12) {
          b.color = 0xFFE3D5AE;
        } else {
          if (inFine(c.x, c.z) &&
              c.z.abs() < ezekielCleftGap * open(c.x) + 60 &&
              open(c.x) > .05) {
            b.part = cleftPart;
          }
          final (d, w) = nearestRiver(c.x, c.z);
          final reach = inFine(c.x, c.z) ? 260.0 : 2600.0;
          final green = ((1 - (d - w / 2) / reach).clamp(0.0, 1.0)) * .75;
          b.color = groundColor(
            (ms[0] + ms[1] + ms[2]) / 3,
            1 - n.y,
            green,
            salt,
          );
        }
        b.tri(p, q, r, normal: n);
      }

      for (var j = 0; j < _g.nz; j++) {
        for (var i = 0; i < _g.nx; i++) {
          if (_farUnderFine(i, j)) continue;
          final a = farV(i, j), bb = farV(i + 1, j);
          final c = farV(i + 1, j + 1), d = farV(i, j + 1);
          // Cells the rivers cross are cut finer, in the same planes, so
          // the water laid on them sorts against pieces of its own size.
          final mid = (a + c) * .5;
          final (rd, rw) = nearestRiver(mid.x, mid.z);
          final n = rd < _g.step * .9 + rw / 2 ? 4 : 1;
          void cut(V3 p, V3 q, V3 r) {
            if (n == 1) return face(p, q, r, i * 131 + j);
            V3 at(int u, int v) => p + (q - p) * (u / n) + (r - p) * (v / n);
            for (var u = 0; u < n; u++) {
              for (var v = 0; u + v < n; v++) {
                face(at(u, v), at(u + 1, v), at(u, v + 1), i * 131 + j);
                if (u + v + 1 < n) {
                  face(
                    at(u + 1, v),
                    at(u + 1, v + 1),
                    at(u, v + 1),
                    i * 131 + j,
                  );
                }
              }
            }
          }

          cut(a, c, bb);
          cut(a, d, c);
        }
      }
      // The great sea on beyond the land's west edge, at the sea's level
      // as the curve lowers it.
      b.scoped(() {
        b
          ..part = seaPart
          ..color = 0xFF3D6F9F;
        const reach = 64000.0, rows = 8;
        V3 sea(double x, double z) => V3(x, _y(-drop(x, z)), z);
        for (var r = 0; r < _g.nz; r += rows) {
          final z0 = _g.z + r * _g.step;
          final z1 = _g.z + math.min(_g.nz, r + rows) * _g.step;
          for (final (xa, xb) in [
            (_g.x - reach, _g.x - reach / 2),
            (_g.x - reach / 2, _g.x),
          ]) {
            b.quad(
              sea(xa, z1),
              sea(xb, z1),
              sea(xb, z0),
              sea(xa, z0),
              normal: V3.up,
            );
          }
        }
      });
      for (var j = 0; j < _f.nz; j++) {
        for (var i = 0; i < _f.nx; i++) {
          final a = fineV(i, j), bb = fineV(i + 1, j);
          final c = fineV(i + 1, j + 1), d = fineV(i, j + 1);
          face(a, c, bb, i * 977 + j);
          face(a, d, c, i * 977 + j);
        }
      }
      // Where the two meet: the fine raster's edge down (or up) to the far
      // raster's straight edge between its crossings.
      b
        ..doubleSided = true
        ..part = fallback
        ..color = 0xFF9C8A68;
      final per = (_g.step / _f.step).round();
      void wall(int count, (int, int) Function(int) at, bool alongX) {
        for (var k = 0; k < count; k++) {
          final (i0, j0) = at(k);
          final (i1, j1) = at(k + 1);
          final a = fineV(i0, j0), c = fineV(i1, j1);
          double farY(int i, int j) {
            final along = alongX ? i : j;
            final f0 = along ~/ per * per, t = (along - f0) / per;
            final g1 = math.min(f0 + per, alongX ? _f.nx : _f.nz);
            V3 v(int g) => alongX ? fineV(g, j) : fineV(i, g);
            return v(f0).y + (v(g1).y - v(f0).y) * t;
          }

          final fa = farY(i0, j0), fc = farY(i1, j1);
          if ((fa - a.y).abs() < .5 && (fc - c.y).abs() < .5) continue;
          b.quad(a, c, V3(c.x, fc, c.z), V3(a.x, fa, a.z), normal: V3.up);
        }
      }

      wall(_f.nx, (k) => (k, 0), true);
      wall(_f.nx, (k) => (k, _f.nz), true);
      wall(_f.nz, (k) => (0, k), false);
      wall(_f.nz, (k) => (_f.nx, k), false);
    });
  }

  /// Lays river [name] as a ribbon of water on the land, from [from]
  /// cubits down it.
  void river(MeshBuilder b, String name, {double from = 0}) {
    final c = rivers[name]!;
    b.scoped(() {
      b
        ..overlay = true
        ..tex = Tex.solid
        ..color = 0xFF5F98C6;
      (V3, V3)? last;
      var d = 0.0;
      for (var k = 0; k < c.length; k++) {
        if (k > 0) {
          d += math.sqrt(
            math.pow(c[k].$1 - c[k - 1].$1, 2) +
                math.pow(c[k].$2 - c[k - 1].$2, 2),
          );
        }
        if (d < from) continue;
        // Where it has reached its sea, the sea's own water.
        if (ezekielRivers[name]![k].$3 <=
            (name == 'east' ? ezekielSaltSea + 1 : 1)) {
          break;
        }
        final p = c[math.max(0, k - 1)], n = c[math.min(c.length - 1, k + 1)];
        var dx = n.$1 - p.$1, dz = n.$2 - p.$2;
        final l = math.sqrt(dx * dx + dz * dz);
        dx /= l;
        dz /= l;
        final w = width(d) / 2;
        final (x, z) = c[k];
        V3 at(double px, double pz) => V3(px, surface(px, pz) + .6, pz);
        final edge = (at(x + dz * w, z - dx * w), at(x - dz * w, z + dx * w));
        if (last != null) {
          b.quad(last.$1, edge.$1, edge.$2, last.$2, normal: V3.up);
        }
        last = edge;
      }
    });
  }
}
