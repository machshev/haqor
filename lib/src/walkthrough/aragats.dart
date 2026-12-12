// The land of Mount Aragats, shared by the walkthroughs "The garden of Eden"
// and "The ark on the mountains of Ararat": Haqor places Eden on the mountain
// and the garden on its eastern slope, and the resting place of the ark on
// its southern slope (haqor-core's data/place_overrides.json).
//
// The heights are baked by tool/build_aragats_land.dart into
// aragats_land_data.dart: a fine raster every 200 cubits over the mountain,
// meshed as a quadtree like the land at Sinai (squares as large as the
// ground's roughness and the distance from the model's middle allow, each
// within twice the size of its neighbours and fanned to meet their corners),
// and a far raster every 3,200 cubits about it, reaching south to Masis,
// walled to the fine one so no seam opens between them. The one river of
// Eden and its four heads are cut into the fine raster and drawn on it as
// ribbons of water.
//
// Each model sets the land about its own middle: x east and z south of it
// in cubits, y up from its ground.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'aragats_land_data.dart';
import 'scene.dart';
import 'walk_model.dart';

/// A stretch of ground held level: a rectangle [halfLength] by [halfBreadth]
/// about ([x], [z]) in model cubits, its length turned [turn] radians from
/// east toward south, eased into the land over [blend] beyond.
class LevelPad {
  const LevelPad({
    required this.x,
    required this.z,
    required this.halfLength,
    required this.halfBreadth,
    this.turn = 0,
    this.blend = 300,
    this.y = 0,
  });

  final double x, z, halfLength, halfBreadth, turn, blend, y;

  /// How far the pad holds ([px], [pz]) level, 0 to 1.
  double hold(double px, double pz) {
    final dx = px - x, dz = pz - z;
    final c = math.cos(turn), s = math.sin(turn);
    final along = (dx * c + dz * s).abs() - halfLength;
    final across = (-dx * s + dz * c).abs() - halfBreadth;
    final d = math.max(along, across);
    if (d <= 0) return 1;
    final t = (d / blend).clamp(0.0, 1.0);
    return 1 - t * t * (3 - 2 * t);
  }
}

/// A river as drawn: points in model cubits, from its source down.
typedef RiverCourse = List<(double, double)>;

/// The land about one model's middle.
class AragatsLand {
  /// The land with its middle at the marked place [centre], its ground
  /// there y 0 (or [level] metres above the sea).
  AragatsLand({
    required String centre,
    double? level,
    this.pads = const [],
    this.snow = false,
    this.detail,
  }) : cx = aragatsPlaces[centre]!.$1,
       cz = aragatsPlaces[centre]!.$2,
       level = level ?? aragatsPlaces[centre]!.$3 {
    final f = _fine;
    _h = Float64List((_nx + 1) * (_nz + 1));
    for (var j = 0; j <= _nz; j++) {
      for (var i = 0; i <= _nx; i++) {
        final k = j * (_nx + 1) + i;
        var y = (_fineMetres[k] - this.level) / cubitMetres;
        for (final p in pads) {
          final t = p.hold(_x(i), _z(j));
          if (t > 0) y += (p.y - y) * t;
        }
        _h[k] = y;
      }
    }
    for (final MapEntry(key: name, value: course) in aragatsRivers.entries) {
      rivers[name] = [for (final (x, z, _) in course) (x - cx, z - cz)];
    }
    _riverCells = Uint8List(_nx * _nz);
    for (final course in rivers.values) {
      for (final (x, z) in course) {
        final i = ((x - _x(0)) / f.step).floor();
        final j = ((z - _z(0)) / f.step).floor();
        for (var b = j - 1; b <= j + 1; b++) {
          for (var a = i - 1; a <= i + 1; a++) {
            if (a >= 0 && b >= 0 && a < _nx && b < _nz) {
              _riverCells[b * _nx + a] = 1;
            }
          }
        }
      }
    }
    _tree();
  }

  /// The marked place in raster cubits at the middle, and its metres.
  final double cx, cz, level;
  final List<LevelPad> pads;

  /// Whether the high ground keeps snow (the land after the flood, when
  /// "cold and heat, and summer and winter" began, Genesis 8:22).
  final bool snow;

  /// Whether the ground within [reach] of ([x], [z]) is to be drawn in full
  /// detail, given the land with its rivers: a garden, say.
  final bool Function(AragatsLand land, double x, double z, double reach)?
  detail;

  bool _detailed(int i, int j, int s) {
    final d = detail;
    if (d == null) return false;
    final h = s * _fine.step / 2;
    return d(this, _x(i) + h, _z(j) + h, h * 1.42);
  }

  /// The rivers in model cubits, by name: 'river', then 'pishon', 'gihon',
  /// 'hiddekel' and 'euphrates'.
  final rivers = <String, RiverCourse>{};

  static const _fine = aragatsFine, _far = aragatsFar;
  static final int _nx = aragatsFine.nx, _nz = aragatsFine.nz;

  static Float64List _decode(String b64, int count) {
    final data = ByteData.sublistView(base64.decode(b64));
    final out = Float64List(count);
    for (var k = 0; k < count; k++) {
      out[k] = aragatsBase + data.getInt16(k * 2, Endian.little) / 10;
    }
    return out;
  }

  /// Metres above the sea at each fine crossing, row by row from the north.
  static final _fineMetres = _decode(aragatsFineHeights, (_nx + 1) * (_nz + 1));
  static final _farMetres = _decode(
    aragatsFarHeights,
    (_far.nx + 1) * (_far.nz + 1),
  );

  /// A marked place in model cubits, on the ground, raised [up].
  V3 place(String name, [double up = 0]) {
    final (x, z, _) = aragatsPlaces[name]!;
    return over(x - cx, z - cz, up);
  }

  /// The ground as drawn at ([x], [z]), raised [up].
  V3 over(double x, double z, [double up = 0]) => V3(x, surface(x, z) + up, z);

  /// Metres above the sea of [y].
  double metres(double y) => level + y * cubitMetres;

  /// Heights above the middle in cubits at each fine crossing.
  late final Float64List _h;
  late final Uint8List _riverCells;

  final _squares = <int>[];
  final _cellSquare = Int32List(_nx * _nz);

  double _x(int i) => _fine.x + i * _fine.step - cx;
  double _z(int j) => _fine.z + j * _fine.step - cz;
  double _at(int i, int j) => _h[j * (_nx + 1) + i];
  V3 _v(int i, int j) => V3(_x(i), _at(i, j), _z(j));

  bool _splitsDown(int i, int j, int s) =>
      (_at(i, j) - _at(i + s, j + s)).abs() <=
      (_at(i + s, j) - _at(i, j + s)).abs();

  double _flat(int i, int j, int s, double u, double v) {
    final a = _at(i, j), b = _at(i + s, j);
    final c = _at(i + s, j + s), d = _at(i, j + s);
    if (_splitsDown(i, j, s)) {
      return u >= v
          ? a + (b - a) * u + (c - b) * v
          : a + (c - d) * u + (d - a) * v;
    }
    return u + v <= 1
        ? a + (b - a) * u + (d - a) * v
        : c + (d - c) * (1 - u) + (b - c) * (1 - v);
  }

  double _error(int i, int j, int s) {
    var most = 0.0;
    for (var b = 0; b <= s; b++) {
      for (var a = 0; a <= s; a++) {
        final e = (_at(i + a, j + b) - _flat(i, j, s, a / s, b / s)).abs();
        if (e > most) most = e;
      }
    }
    return most;
  }

  bool _nearRiver(int i, int j, int s) {
    for (var b = j; b < j + s; b++) {
      for (var a = i; a < i + s; a++) {
        if (_riverCells[b * _nx + a] != 0) return true;
      }
    }
    return false;
  }

  bool _onPad(int i, int j, int s) {
    for (final p in pads) {
      final x0 = _x(i), x1 = _x(i + s), z0 = _z(j), z1 = _z(j + s);
      final r = math.max(p.halfLength, p.halfBreadth) + p.blend;
      if (x1 > p.x - r && x0 < p.x + r && z1 > p.z - r && z0 < p.z + r) {
        return true;
      }
    }
    return false;
  }

  /// Whether the square should be cut in four: rougher than the distance
  /// from the middle allows, too large for its nearness, or on a river or a
  /// level pad.
  bool _split(int i, int j, int s) {
    if (s == 1) return false;
    if (_onPad(i, j, s)) return true;
    if (_detailed(i, j, s)) return true;
    if (s > 2 && _nearRiver(i, j, s)) return true;
    final x0 = _x(i), x1 = _x(i + s), z0 = _z(j), z1 = _z(j + s);
    final dx = math.max(0.0, math.max(x0, -x1));
    final dz = math.max(0.0, math.max(z0, -z1));
    final d = math.sqrt(dx * dx + dz * dz);
    if (s * _fine.step > 600 + d * .25) return true;
    return _error(i, j, s) > math.max(3.0, d * .004);
  }

  void _tree() {
    final size = Int32List(_nx * _nz);
    void place(int i, int j, int s) {
      for (var b = j; b < j + s; b++) {
        for (var a = i; a < i + s; a++) {
          size[b * _nx + a] = s;
        }
      }
    }

    void grow(int i, int j, int s) {
      if (_split(i, j, s)) {
        final h = s ~/ 2;
        grow(i, j, h);
        grow(i + h, j, h);
        grow(i, j + h, h);
        grow(i + h, j + h, h);
      } else {
        place(i, j, s);
      }
    }

    const root = 32;
    for (var j = 0; j < _nz; j += root) {
      for (var i = 0; i < _nx; i += root) {
        grow(i, j, root);
      }
    }

    bool unbalanced(int i, int j, int s) {
      for (var k = 0; k < s; k++) {
        for (final (a, b) in [
          (i + k, j - 1),
          (i + k, j + s),
          (i - 1, j + k),
          (i + s, j + k),
        ]) {
          if (a < 0 || b < 0 || a >= _nx || b >= _nz) continue;
          if (size[b * _nx + a] * 2 < s) return true;
        }
      }
      return false;
    }

    for (var changed = true; changed;) {
      changed = false;
      for (var j = 0; j < _nz; j++) {
        for (var i = 0; i < _nx; i++) {
          final s = size[j * _nx + i];
          if (s < 2 || i % s != 0 || j % s != 0) continue;
          if (unbalanced(i, j, s)) {
            final h = s ~/ 2;
            place(i, j, h);
            place(i + h, j, h);
            place(i, j + h, h);
            place(i + h, j + h, h);
            changed = true;
          }
        }
      }
    }

    for (var j = 0; j < _nz; j++) {
      for (var i = 0; i < _nx; i++) {
        final s = size[j * _nx + i];
        if (i % s != 0 || j % s != 0) continue;
        final index = _squares.length ~/ 3;
        _squares.addAll([i, j, s]);
        for (var b = j; b < j + s; b++) {
          for (var a = i; a < i + s; a++) {
            _cellSquare[b * _nx + a] = index;
          }
        }
      }
    }
  }

  /// The triangles of the square [q], as raster crossings, three to a
  /// triangle: two, or a fan from its middle to its corners and to the
  /// middles of the sides its smaller neighbours share.
  List<(int, int)> _triangles(int q) {
    final i = _squares[q * 3], j = _squares[q * 3 + 1], s = _squares[q * 3 + 2];
    bool finer(int a, int b) =>
        a >= 0 &&
        b >= 0 &&
        a < _nx &&
        b < _nz &&
        _squares[_cellSquare[b * _nx + a] * 3 + 2] < s;
    final h = s ~/ 2;
    final mids = s > 1
        ? [finer(i, j - 1), finer(i + s, j), finer(i, j + s), finer(i - 1, j)]
        : const [false, false, false, false];
    if (!mids.contains(true)) {
      return _splitsDown(i, j, s)
          ? [
              (i, j),
              (i, j + s),
              (i + s, j + s),
              (i, j),
              (i + s, j + s),
              (i + s, j),
            ]
          : [
              (i, j),
              (i, j + s),
              (i + s, j),
              (i + s, j),
              (i, j + s),
              (i + s, j + s),
            ];
    }
    final ring = <(int, int)>[
      (i, j),
      if (mids[3]) (i, j + h),
      (i, j + s),
      if (mids[2]) (i + h, j + s),
      (i + s, j + s),
      if (mids[1]) (i + s, j + h),
      (i + s, j),
      if (mids[0]) (i + h, j),
    ];
    final m = (i + h, j + h);
    return [
      for (var k = 0; k < ring.length; k++) ...[
        m,
        ring[k],
        ring[(k + 1) % ring.length],
      ],
    ];
  }

  /// The far raster's crossing ([i], [j]) in model cubits.
  V3 _farV(int i, int j) => V3(
    _far.x + i * _far.step - cx,
    (_farMetres[j * (_far.nx + 1) + i] - level) / cubitMetres,
    _far.z + j * _far.step - cz,
  );

  /// Whether the far cell ([i], [j]) lies under the fine raster.
  static bool _farUnderFine(int i, int j) {
    final x = _far.x + i * _far.step, z = _far.z + j * _far.step;
    return x >= _fine.x &&
        x + _far.step <= _fine.x + _nx * _fine.step &&
        z >= _fine.z &&
        z + _far.step <= _fine.z + _nz * _fine.step;
  }

  /// The ground as drawn at ([x], [z]): what the eye walks on.
  double surface(double x, double z) {
    final fx = (x + cx - _fine.x) / _fine.step;
    final fz = (z + cz - _fine.z) / _fine.step;
    if (fx >= 0 && fz >= 0 && fx <= _nx && fz <= _nz) {
      return _fineSurface(fx.clamp(0.0, _nx - 1e-9), fz.clamp(0.0, _nz - 1e-9));
    }
    final gx = ((x + cx - _far.x) / _far.step).clamp(0.0, _far.nx - 1e-9);
    final gz = ((z + cz - _far.z) / _far.step).clamp(0.0, _far.nz - 1e-9);
    final i = gx.floor(), j = gz.floor();
    final u = gx - i, v = gz - j;
    final a = _farV(i, j).y, b = _farV(i + 1, j).y;
    final c = _farV(i + 1, j + 1).y, d = _farV(i, j + 1).y;
    // Split from the north-west corner to the south-east, as drawn.
    return u >= v
        ? a + (b - a) * u + (c - b) * v
        : a + (c - d) * u + (d - a) * v;
  }

  double _fineSurface(double fx, double fz) {
    final q = _cellSquare[fz.floor() * _nx + fx.floor()];
    final t = _triangles(q);
    var best = 0.0, bestOut = -1e9;
    for (var k = 0; k < t.length; k += 3) {
      final (ai, aj) = t[k];
      final (bi, bj) = t[k + 1];
      final (ci, cj) = t[k + 2];
      final d = ((bj - cj) * (ai - ci) + (ci - bi) * (aj - cj)).toDouble();
      final l1 = ((bj - cj) * (fx - ci) + (ci - bi) * (fz - cj)) / d;
      final l2 = ((cj - aj) * (fx - ci) + (ai - ci) * (fz - cj)) / d;
      final l3 = 1 - l1 - l2;
      final inside = math.min(l1, math.min(l2, l3));
      if (inside > bestOut) {
        bestOut = inside;
        best = l1 * _at(ai, aj) + l2 * _at(bi, bj) + l3 * _at(ci, cj);
      }
      if (inside >= 0) break;
    }
    return best;
  }

  /// The highest ground within [radius] of ([x], [z]), sampled.
  double highest(double x, double z, double radius) {
    var top = -1e9;
    for (var a = -4; a <= 4; a++) {
      for (var b = -4; b <= 4; b++) {
        top = math.max(top, surface(x + a * radius / 4, z + b * radius / 4));
      }
    }
    return top;
  }

  static double hash(int i, int j) {
    var h = i * 374761393 + j * 668265263 + 977;
    h = (h ^ (h >> 13)) * 1274126177;
    h ^= h >> 16;
    return (h & 0xFFFFFF) / 0x1000000;
  }

  static int mix(int c, int to, double t) {
    int ch(int s) {
      final a = (c >> s) & 0xFF, b = (to >> s) & 0xFF;
      return (a + (b - a) * t).round().clamp(0, 255);
    }

    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  /// The colour of ground at [m] metres above the sea, [steep] (1 less the
  /// upward part of its normal): the steppe of the plain, the meadows of the
  /// slopes, the dark basalt and tuff of the heights, snow where it lies.
  int groundColor(double m, double steep, int salt) {
    var c = 0xFFB2A577;
    c = mix(c, 0xFF8A9A58, ((m - 1500) / 600).clamp(0.0, 1.0));
    c = mix(c, 0xFF77884C, ((m - 2300) / 500).clamp(0.0, 1.0));
    c = mix(c, 0xFF7B7266, ((m - 3000) / 400).clamp(0.0, 1.0));
    c = mix(c, 0xFF5E5650, ((steep - .12) * 3).clamp(0.0, .85));
    if (snow && steep < .45) {
      final lie = ((m - 3600) / 250).clamp(0.0, 1.0) * (1 - steep * 1.6);
      if (hash(salt, 3) < lie) c = mix(c, 0xFFF1F3F6, .85);
    }
    final shade = .95 + hash(salt, 7) * .1;
    return mix(c, shade > 1 ? 0xFFFFFFFF : 0xFF000000, (shade - 1).abs());
  }

  /// Triangles the land is drawn with.
  int triangleCount = 0;

  /// Lays the land in [layer]. Each triangle is the part [partAt] gives
  /// for its middle and metres, coloured [groundColor] unless [tint] gives
  /// another. Near the middle, within [fineRadius], each triangle is cut
  /// into smaller ones of the same plane, for the grain of the ground. The
  /// far land is [farPart].
  void build(
    MeshBuilder b, {
    required int layer,
    required int Function(V3 at, double metres) partAt,
    required int farPart,
    int? Function(V3 at, double metres, double steep, int salt)? tint,
    double fineRadius = 1500,
  }) {
    final start = b.length;
    b.scoped(() {
      b
        ..terrain = true
        ..layer = layer
        ..tex = Tex.solid;

      void face(V3 p, V3 q, V3 r, int salt) {
        var nrm = (q - p).cross(r - p).unit;
        if (nrm.y < 0) nrm = -nrm;
        final c = (p + q + r) * (1 / 3);
        final steep = 1 - nrm.y;
        final m = metres(c.y);
        b
          ..color = tint?.call(c, m, steep, salt) ?? groundColor(m, steep, salt)
          ..part = partAt(c, m);
        b.tri(p, q, r, normal: nrm);
      }

      for (var q = 0; q < _squares.length ~/ 3; q++) {
        final t = _triangles(q);
        final s = _squares[q * 3 + 2];
        final x = _x(_squares[q * 3]), z = _z(_squares[q * 3 + 1]);
        final cut =
            s == 1 &&
                (math.max(x.abs(), z.abs()) < fineRadius ||
                    _detailed(_squares[q * 3], _squares[q * 3 + 1], 1))
            ? 4
            : 1;
        for (var k = 0; k < t.length; k += 3) {
          final a = _v(t[k].$1, t[k].$2);
          final ab = _v(t[k + 1].$1, t[k + 1].$2) - a;
          final ac = _v(t[k + 2].$1, t[k + 2].$2) - a;
          V3 at(int u, int v) => a + ab * (u / cut) + ac * (v / cut);
          for (var u = 0; u < cut; u++) {
            for (var v = 0; u + v < cut; v++) {
              final salt = (q * 8 + k) * 64 + u * 8 + v;
              face(at(u, v), at(u + 1, v), at(u, v + 1), salt);
              if (u + v + 1 < cut) {
                face(at(u + 1, v), at(u + 1, v + 1), at(u, v + 1), salt + 32);
              }
            }
          }
        }
      }

      // The far land, and the wall that joins it to the fine raster's edge.
      b.part = farPart;
      for (var j = 0; j < _far.nz; j++) {
        for (var i = 0; i < _far.nx; i++) {
          if (_farUnderFine(i, j)) continue;
          final p00 = _farV(i, j), p10 = _farV(i + 1, j);
          final p11 = _farV(i + 1, j + 1), p01 = _farV(i, j + 1);
          for (final (p, q, r) in [(p00, p01, p11), (p00, p11, p10)]) {
            var nrm = (q - p).cross(r - p).unit;
            if (nrm.y < 0) nrm = -nrm;
            final c = (p + q + r) * (1 / 3);
            final m = metres(c.y);
            var color = groundColor(m, 1 - nrm.y, i * 977 + j);
            if (snow) {
              color = mix(color, 0xFFEEF1F5, ((m - 4000) / 400).clamp(0.0, .9));
            }
            b
              ..color = color
              ..tri(p, q, r, normal: nrm);
          }
        }
      }
      b
        ..doubleSided = true
        ..color = 0xFF6F6A5E;
      // Along each edge of the fine raster: its own heights, and the far
      // raster's straight edge between its crossings.
      final per = (_far.step / _fine.step).round();
      void wall(int count, (int, int) Function(int) fine, bool alongX) {
        for (var k = 0; k < count; k++) {
          final (i0, j0) = fine(k);
          final (i1, j1) = fine(k + 1);
          final a = _v(i0, j0), c = _v(i1, j1);
          double farY(int i, int j) {
            final along = alongX ? i : j;
            final f0 = along ~/ per * per, t = (along - f0) / per;
            V3 at(int g) => alongX ? _v(g, j) : _v(i, g);
            final g1 = math.min(f0 + per, alongX ? _nx : _nz);
            return at(f0).y + (at(g1).y - at(f0).y) * t;
          }

          final fa = farY(i0, j0), fc = farY(i1, j1);
          if ((fa - a.y).abs() < .5 && (fc - c.y).abs() < .5) continue;
          final aa = V3(a.x, fa, a.z), cc = V3(c.x, fc, c.z);
          b.quad(a, c, cc, aa, normal: V3.up);
        }
      }

      wall(_nx, (k) => (k, 0), true);
      wall(_nx, (k) => (k, _nz), true);
      wall(_nz, (k) => (0, k), false);
      wall(_nz, (k) => (_nx, k), false);
    });
    triangleCount = b.length - start;
  }

  /// Lays [course] as a ribbon of water [width] cubits broad on the ground,
  /// in pieces from the [from]th point to the [to]th, the part [part].
  void river(
    MeshBuilder b,
    RiverCourse course, {
    required double width,
    double? sourceWidth,
    required int part,
    required int layer,
    int from = 0,
    int? to,
    int color = 0xFF5D8DB4,
  }) {
    final end = math.min(to ?? course.length - 1, course.length - 1);
    if (end - from < 1) return;
    b.scoped(() {
      b
        ..overlay = true
        ..layer = layer
        ..part = part
        ..tex = Tex.solid
        ..color = color;
      (V3, V3) edge(int k) {
        final p = course[math.max(0, k - 1)], n = course[math.min(end, k + 1)];
        var dx = n.$1 - p.$1, dz = n.$2 - p.$2;
        final l = math.sqrt(dx * dx + dz * dz);
        dx /= l;
        dz /= l;
        final (x, z) = course[k];
        final w = sourceWidth == null
            ? width
            : sourceWidth + (width - sourceWidth) * math.min(1.0, k / 40);
        final ox = -dz * w / 2, oz = dx * w / 2;
        return (over(x - ox, z - oz, 1.5), over(x + ox, z + oz, 1.5));
      }

      var (l0, r0) = edge(from);
      for (var k = from + 1; k <= end; k++) {
        final (l1, r1) = edge(k);
        b.quad(l0, l1, r1, r0, normal: V3.up);
        l0 = l1;
        r0 = r1;
      }
    });
  }

  /// The length of [course] to its [k]th point, in cubits.
  static double along(RiverCourse course, int k) {
    var length = 0.0;
    for (var i = 1; i <= k && i < course.length; i++) {
      final dx = course[i].$1 - course[i - 1].$1;
      final dz = course[i].$2 - course[i - 1].$2;
      length += math.sqrt(dx * dx + dz * dz);
    }
    return length;
  }

  /// The distance from ([x], [z]) to [course] between its [from]th and
  /// [to]th points.
  static double distanceTo(
    RiverCourse course,
    double x,
    double z, {
    int from = 0,
    int? to,
  }) {
    var best = double.infinity;
    final end = math.min(to ?? course.length - 1, course.length - 1);
    for (var k = from; k < end; k++) {
      final (ax, az) = course[k];
      final (bx, bz) = course[k + 1];
      final dx = bx - ax, dz = bz - az;
      final len2 = dx * dx + dz * dz;
      final t = len2 == 0
          ? 0.0
          : (((x - ax) * dx + (z - az) * dz) / len2).clamp(0.0, 1.0);
      final px = ax + dx * t - x, pz = az + dz * t - z;
      final d = px * px + pz * pz;
      if (d < best) best = d;
    }
    return math.sqrt(best);
  }

  /// A low tree at [at]: a trunk and a crown of eight faces, [height]
  /// cubits tall, laid with the land.
  static void tree(MeshBuilder b, V3 at, double height, int crown) {
    final r = height * .32;
    final top = at + V3(0, height, 0);
    final mid = at + V3(0, height - r * 1.15, 0);
    b
      ..color = 0xFF5B4632
      ..cylinder(at, mid, height * .05, segments: 3, caps: false, piece: 1e9);
    const axes = [V3(1, 0, 0), V3(0, 0, 1), V3(-1, 0, 0), V3(0, 0, -1)];
    final bottom = mid - V3(0, r * 1.1, 0);
    b.color = crown;
    for (var i = 0; i < 4; i++) {
      final a = mid + axes[i] * r, d = mid + axes[(i + 1) % 4] * r;
      final out = (axes[i] + axes[(i + 1) % 4]).unit;
      b
        ..tri(top, d, a, normal: (out + V3.up).unit)
        ..tri(bottom, a, d, normal: (out - V3.up).unit);
    }
  }
}
