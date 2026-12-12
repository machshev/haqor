// Real ground under a walkthrough: the satellite heights about a place,
// baked by tool/build_site_land.dart into a raster (LandData), held level
// under the work set on it and eased into the land beyond. It is meshed as a
// quadtree: cells of the raster gathered into squares as large as the
// ground's roughness and the distance from the middle allow, each square kept
// within twice the size of its neighbours and fanned to meet their corners,
// so no seam opens between them.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'ground_textures.dart';
import 'scene.dart';
import 'walk_model.dart';

/// A raster of heights about a place, as tool/build_site_land.dart bakes it.
class LandData {
  const LandData({
    required this.level,
    required this.origin,
    required this.step,
    required this.count,
    this.sand = 400,
    this.sandZ = 400,
    required this.heights,
    required this.places,
  });

  /// The held ground's height, in metres above the sea.
  final double level;

  /// The raster's first line west and north of the middle, and its spacing,
  /// in cubits; and its lines each way.
  final double origin, step;
  final int count;

  /// Half the held rectangle's length east and west and its width north
  /// and south, in cubits, on the raster's lines.
  final double sand, sandZ;

  /// Heights at each line crossing, row by row from the north, as
  /// little-endian 16-bit decimetres above [level], in base64.
  final String heights;

  /// Marked places: x and z in cubits, and metres above the sea.
  final Map<String, (double, double, double)> places;
}

/// How a site colours and names a triangle of its land: its colour and its
/// part, from its middle [c], how steep it is (0 level, 1 sheer) and its
/// height in metres above the sea.
typedef LandFace = (int color, int part) Function(V3 c, double steep, double m);

/// The land about a site, in the walkthrough's cubits.
class SiteLand {
  SiteLand(
    this.data, {
    this.blend = 600,
    this.detail,
    double Function(double x, double z, double y)? shape,
  }) {
    final bytes = ByteData.sublistView(base64.decode(data.heights));
    _h = Float64List(data.count * data.count);
    for (var j = 0; j < data.count; j++) {
      for (var i = 0; i < data.count; i++) {
        final k = j * data.count + i;
        final raw = bytes.getInt16(k * 2, Endian.little) / 10 / cubitMetres;
        _h[k] =
            (shape?.call(_x(i), _x(j), raw) ?? raw) * (1 - hold(_x(i), _x(j)));
      }
    }
    _sandLo = ((-sand - data.origin) / data.step).round();
    _sandHi = ((sand - data.origin) / data.step).round();
    _sandLoZ = ((-sandZ - data.origin) / data.step).round();
    _sandHiZ = ((sandZ - data.origin) / data.step).round();
    _tree();
  }

  final LandData data;
  final bool Function(double x, double z, double span)? detail;

  /// The rectangle about the middle held level and laid with [build]'s
  /// ground: half its length and width in cubits.
  double get sand => data.sand;
  double get sandZ => data.sandZ;

  /// Beyond the square the ground is eased from level into the land over so
  /// many cubits.
  final double blend;

  late final Float64List _h;
  late final int _sandLo, _sandHi, _sandLoZ, _sandHiZ;

  int get _n => data.count - 1;

  /// The squares of the quadtree: column, row and size in cells, three to a
  /// square; and for every cell, the square it lies in.
  final _squares = <int>[];
  late final _cellSquare = Int32List(_n * _n);

  /// How far the raster reaches from the middle, in cubits.
  double get reach => math.min(-data.origin, data.origin + data.step * _n);

  /// A marked place.
  (double, double, double) place(String name) => data.places[name]!;

  double _x(int i) => data.origin + i * data.step;

  /// How far the site holds the ground level at ([x], [z]), 0 to 1.
  double hold(double x, double z) {
    final d = math.max(x.abs() - sand, z.abs() - sandZ);
    if (d <= 0) return 1;
    final t = (d / blend).clamp(0.0, 1.0);
    return 1 - t * t * (3 - 2 * t);
  }

  /// The metres above the sea of [y] cubits above the held ground.
  double metres(double y) => data.level + y * cubitMetres;

  double _at(int i, int j) => _h[j * data.count + i];
  V3 _v(int i, int j) => V3(_x(i), _at(i, j), _x(j));

  /// Whether the square from ([i], [j]) of [s] cells, drawn as two
  /// triangles, splits from its north-west corner to its south-east: along
  /// the shorter diagonal in height, to follow ridges.
  bool _splitsDown(int i, int j, int s) =>
      (_at(i, j) - _at(i + s, j + s)).abs() <=
      (_at(i + s, j) - _at(i, j + s)).abs();

  /// The height of the two triangles over the square at fractions [u], [v]
  /// across it.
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

  /// How far the two triangles over the square stray from the raster.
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

  bool _inSand(int i, int j, int s) =>
      i >= _sandLo && i + s <= _sandHi && j >= _sandLoZ && j + s <= _sandHiZ;
  bool _meetsSand(int i, int j, int s) =>
      i < _sandHi && i + s > _sandLo && j < _sandHiZ && j + s > _sandLoZ;

  /// Whether the square should be cut in four: rougher than the distance
  /// from the middle allows, too large for its nearness, or half on the
  /// held square.
  bool _split(int i, int j, int s) {
    if (s == 1) return false;
    if (_meetsSand(i, j, s) && !_inSand(i, j, s)) return true;
    final x0 = _x(i), x1 = _x(i + s), z0 = _x(j), z1 = _x(j + s);
    if (detail?.call((x0 + x1) / 2, (z0 + z1) / 2, x1 - x0) ?? false) {
      return true;
    }
    final dx = math.max(0.0, math.max(x0, -x1));
    final dz = math.max(0.0, math.max(z0, -z1));
    final d = math.sqrt(dx * dx + dz * dz);
    if (s * data.step > 300 + d * .3) return true;
    return _error(i, j, s) > math.max(2.0, d * .0038);
  }

  void _tree() {
    final n = _n;
    final size = Int32List(n * n);
    void place(int i, int j, int s) {
      for (var b = j; b < j + s; b++) {
        for (var a = i; a < i + s; a++) {
          size[b * n + a] = s;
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

    // The raster's cells each way are a multiple of the root square.
    const root = 32;
    assert(n % root == 0, 'raster cells must be a multiple of $root');
    for (var j = 0; j < n; j += root) {
      for (var i = 0; i < n; i += root) {
        grow(i, j, root);
      }
    }

    // Keep each square within twice the size of every neighbour, cutting
    // the larger until none is more.
    bool unbalanced(int i, int j, int s) {
      for (var k = 0; k < s; k++) {
        for (final (a, b) in [
          (i + k, j - 1),
          (i + k, j + s),
          (i - 1, j + k),
          (i + s, j + k),
        ]) {
          if (a < 0 || b < 0 || a >= n || b >= n) continue;
          if (size[b * n + a] * 2 < s) return true;
        }
      }
      return false;
    }

    for (var changed = true; changed;) {
      changed = false;
      for (var j = 0; j < n; j++) {
        for (var i = 0; i < n; i++) {
          final s = size[j * n + i];
          // Only at a square's north-west corner.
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

    for (var j = 0; j < n; j++) {
      for (var i = 0; i < n; i++) {
        final s = size[j * n + i];
        if (i % s != 0 || j % s != 0) continue;
        final index = _squares.length ~/ 3;
        _squares.addAll([i, j, s]);
        for (var b = j; b < j + s; b++) {
          for (var a = i; a < i + s; a++) {
            _cellSquare[b * n + a] = index;
          }
        }
      }
    }
  }

  /// The triangles of the square [q], as raster crossings (column, row),
  /// three to a triangle: two, or a fan from its middle to its corners and
  /// to the middles of the sides its smaller neighbours share.
  List<(int, int)> _triangles(int q) {
    final n = _n;
    final i = _squares[q * 3], j = _squares[q * 3 + 1], s = _squares[q * 3 + 2];
    bool finer(int a, int b) =>
        a >= 0 &&
        b >= 0 &&
        a < n &&
        b < n &&
        _squares[_cellSquare[b * n + a] * 3 + 2] < s;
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
    // Round the square, north-west first, going west to east along the
    // north side: the order that faces up.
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

  /// The ground as drawn at ([x], [z]): what the eye walks on.
  double surface(double x, double z) {
    if (x.abs() <= sand && z.abs() <= sandZ) return 0;
    final n = _n;
    final fx = ((x - data.origin) / data.step).clamp(0.0, n - 1e-9);
    final fz = ((z - data.origin) / data.step).clamp(0.0, n - 1e-9);
    final q = _cellSquare[fz.floor() * n + fx.floor()];
    final t = _triangles(q);
    var best = 0.0, bestOut = -1e9;
    for (var k = 0; k < t.length; k += 3) {
      final (ai, aj) = t[k];
      final (bi, bj) = t[k + 1];
      final (ci, cj) = t[k + 2];
      final d = (bj - cj) * (ai - ci) + (ci - bi) * (aj - cj);
      final l1 = ((bj - cj) * (fx - ci) + (ci - bi) * (fz - cj)) / d.toDouble();
      final l2 = ((cj - aj) * (fx - ci) + (ai - ci) * (fz - cj)) / d.toDouble();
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

  /// A point [up] cubits over the ground at ([x], [z]).
  V3 over(double x, double z, double up) => V3(x, surface(x, z) + up, z);

  static double hash(int i, int j) {
    var h = i * 374761393 + j * 668265263 + 977;
    h = (h ^ (h >> 13)) * 1274126177;
    h ^= h >> 16;
    return (h & 0xFFFFFF) / 0x1000000;
  }

  /// [c] moved toward [to] by [t].
  static int mix(int c, int to, double t) {
    int ch(int s) {
      final a = (c >> s) & 0xFF, b = (to >> s) & 0xFF;
      return (a + (b - a) * t).round().clamp(0, 255);
    }

    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  /// [c] as a texture of plain [ground] would show it: what a square drawn
  /// without the texture is coloured, to match those drawn with it.
  static int times(int c, int ground) {
    int ch(int s) => ((c >> s) & 0xFF) * ((ground >> s) & 0xFF) ~/ 255;
    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  /// Triangles the land is drawn with, the held square apart.
  int get triangleCount {
    var n = 0;
    for (var q = 0; q < _squares.length ~/ 3; q++) {
      if (_inSand(_squares[q * 3], _squares[q * 3 + 1], _squares[q * 3 + 2])) {
        continue;
      }
      n += _triangles(q).length ~/ 3;
    }
    return n;
  }

  /// Lays the land: the held square, of [ground] in [groundTex] as the
  /// part [plain], then the quadtree's squares beyond it, each triangle
  /// coloured and named by [face]. A triangle is drawn in [groundTex] where
  /// it is level or [flat] says so, else in rock. Where [water] says the
  /// height in metres is under water it is drawn plain.
  void build(
    MeshBuilder b, {
    required int layer,
    required int plain,
    required LandFace face,
    int ground = 0xFFF2E6D0,
    Tex groundTex = Tex.earth,
    bool Function(V3 c, double steep)? flat,
    bool Function(double m)? water,
    void Function(V3, V3, V3)? surfaceLayer,
  }) {
    b.scoped(() {
      b
        ..terrain = true
        ..layer = layer
        ..part = plain
        ..tex = groundTex
        ..color = ground;
      // The held square, finer near the middle.
      final cells = math.max(1, (sand * 2 / 80).round());
      final cellsZ = math.max(1, (sandZ * 2 / 80).round());
      final cell = sand * 2 / cells, cellZ = sandZ * 2 / cellsZ;
      for (var i = 0; i < cells; i++) {
        for (var j = 0; j < cellsZ; j++) {
          final x0 = -sand + i * cell, z0 = -sandZ + j * cellZ;
          final mid = (cells - 1) / 2, midZ = (cellsZ - 1) / 2;
          final n = (i - mid).abs() < 2 && (j - midZ).abs() < 2 ? 16 : 6;
          b.grid(
            V3(x0, 0, z0),
            V3(0, 0, cellZ),
            V3(cell, 0, 0),
            n,
            n,
            normal: V3.up,
          );
        }
      }

      void tri(V3 p, V3 q, V3 r, int salt, int size) {
        surfaceLayer?.call(p, q, r);
        var nrm = (q - p).cross(r - p).unit;
        if (nrm.y < 0) nrm = -nrm;
        final c = (p + q + r) * (1 / 3);
        final steep = 1 - nrm.y;
        var (color, part) = face(c, steep, metres(c.y));
        if (water?.call(metres(c.y)) ?? false) {
          // Open water: its own colour, untextured, near or far.
          b
            ..color = color
            ..tex = Tex.solid
            ..part = part
            ..tri(p, q, r, normal: nrm);
          return;
        }
        final held = hold(c.x, c.z);
        color = mix(color, ground, held);
        final shade = .96 + hash(salt, 7) * .08;
        color = mix(
          color,
          shade > 1 ? 0xFFFFFFFF : 0xFF000000,
          (shade - 1).abs(),
        );
        // The ground's texture on the level, and wherever the held ground is
        // eased into the land, so the square has no edge.
        final level =
            (flat?.call(c, steep) ?? (steep < .02 && c.y < 200)) || held > .2;
        b
          ..color = size > 2
              ? times(color, groundMean(level ? groundTex : Tex.rock))
              : color
          // Large squares lie far off, where a texture's grains would show
          // as specks.
          ..tex = size > 2
              ? Tex.solid
              : level
              ? groundTex
              : Tex.rock
          ..part = part;
        // Inset from the tile's edge, so its neighbours in the atlas do not
        // bleed in at a glancing angle.
        b.tri(
          p,
          q,
          r,
          normal: nrm,
          ua: (.04, .04),
          ub: (.96, .04),
          uc: (.96, .96),
        );
      }

      for (var q = 0; q < _squares.length ~/ 3; q++) {
        if (_inSand(
          _squares[q * 3],
          _squares[q * 3 + 1],
          _squares[q * 3 + 2],
        )) {
          continue;
        }
        final t = _triangles(q);
        final s = _squares[q * 3 + 2];
        // About the middle, each triangle cut in its own plane into smaller
        // ones, so the ground's grain is the size the held square's is and
        // shows no edge between them; the ground is the same.
        final x = _x(_squares[q * 3]), z = _x(_squares[q * 3 + 1]);
        final cut =
            s * data.step <= 200 &&
                math.max(x.abs() - sand, z.abs() - sandZ) < blend
            ? (4 * s * data.step / 100).round().clamp(1, 16)
            : 1;
        for (var k = 0; k < t.length; k += 3) {
          final a = _v(t[k].$1, t[k].$2);
          final ab = _v(t[k + 1].$1, t[k + 1].$2) - a;
          final ac = _v(t[k + 2].$1, t[k + 2].$2) - a;
          V3 at(int u, int v) => a + ab * (u / cut) + ac * (v / cut);
          for (var u = 0; u < cut; u++) {
            for (var v = 0; u + v < cut; v++) {
              tri(at(u, v), at(u + 1, v), at(u, v + 1), q * 8 + k, s);
              if (u + v + 1 < cut) {
                tri(at(u + 1, v), at(u + 1, v + 1), at(u, v + 1), q * 8 + k, s);
              }
            }
          }
        }
      }
    });
  }
}
