// The mishkan and the camp of Israel pitched in the wilderness of Sinai
// before the mount, on the land about Jabal al-Lawz in the north-west of
// Arabia (old Midian), as those who take that range for the mount of God
// place them: on the plain east of Jabal Maqla, its blackened peak.
//
// The tabernacle and the camp are the tabernacle model's own; only the
// ground is changed. The land is the satellite heights baked by
// tool/build_sinai_land.dart into sinai_land_data.dart, a raster every 100
// cubits, held level under the camp and eased into the land beyond it. It is
// meshed as a quadtree: cells of the raster gathered into squares as large
// as the ground's roughness and the distance from the camp allow, each
// square kept within twice the size of its neighbours and fanned to meet
// their corners, so no seam opens between them.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'scene.dart';
import 'sinai_land_data.dart';
import 'tabernacle_model.dart';

/// The land about the camp, in the tabernacle model's cubits.
class SinaiLand {
  SinaiLand._() {
    final data = ByteData.sublistView(base64.decode(sinaiHeights));
    _h = Float64List(sinaiCount * sinaiCount);
    for (var j = 0; j < sinaiCount; j++) {
      for (var i = 0; i < sinaiCount; i++) {
        final k = j * sinaiCount + i;
        final raw = data.getInt16(k * 2, Endian.little) / 10 / cubitMetres;
        _h[k] = raw * (1 - hold(_x(i), _x(j)));
      }
    }
    _tree();
  }

  static final instance = SinaiLand._();

  /// Heights above the camp in cubits at each raster crossing, row by row
  /// from the north, held level about the camp.
  late final Float64List _h;

  /// Raster cells each way.
  static const _n = sinaiCount - 1;

  /// The squares of the quadtree: column, row and size in cells, three to a
  /// square; and for every cell, the square it lies in.
  final _squares = <int>[];
  final _cellSquare = Int32List(_n * _n);

  /// The square about the court laid with fine sand, kept level.
  static const sand = 400.0;

  /// Beyond the sand the ground is eased from level into the land over so
  /// many cubits.
  static const blend = 600.0;

  /// The blackened peak and the range's highest summit: x, z in cubits and
  /// metres above the sea.
  static final maqla = sinaiPlaces['maqla']!;
  static final lawz = sinaiPlaces['lawz']!;
  static final altar = sinaiPlaces['altar']!;

  static double _x(int i) => sinaiOrigin + i * sinaiStep;

  /// How far the camp holds the ground level at ([x], [z]), 0 to 1.
  static double hold(double x, double z) {
    final d = math.max(x.abs(), z.abs()) - sand;
    if (d <= 0) return 1;
    final t = (d / blend).clamp(0.0, 1.0);
    return 1 - t * t * (3 - 2 * t);
  }

  double _at(int i, int j) => _h[j * sinaiCount + i];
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

  static const _sandLo = (-sand - sinaiOrigin) ~/ sinaiStep;
  static const _sandHi = (sand - sinaiOrigin) ~/ sinaiStep;

  static bool _inSand(int i, int j, int s) =>
      i >= _sandLo && i + s <= _sandHi && j >= _sandLo && j + s <= _sandHi;
  static bool _meetsSand(int i, int j, int s) =>
      i < _sandHi && i + s > _sandLo && j < _sandHi && j + s > _sandLo;

  /// Whether the square should be cut in four: rougher than the distance
  /// from the camp allows, too large for its nearness, or half on the sand.
  bool _split(int i, int j, int s) {
    if (s == 1) return false;
    if (_meetsSand(i, j, s) && !_inSand(i, j, s)) return true;
    final x0 = _x(i), x1 = _x(i + s), z0 = _x(j), z1 = _x(j + s);
    final dx = math.max(0.0, math.max(x0, -x1));
    final dz = math.max(0.0, math.max(z0, -z1));
    final d = math.sqrt(dx * dx + dz * dz);
    if (s * sinaiStep > 300 + d * .3) return true;
    return _error(i, j, s) > math.max(2.0, d * .0038);
  }

  void _tree() {
    final size = Int32List(_n * _n);
    void place(int i, int j, int s) {
      for (var b = j; b < j + s; b++) {
        for (var a = i; a < i + s; a++) {
          size[b * _n + a] = s;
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
    for (var j = 0; j < _n; j += root) {
      for (var i = 0; i < _n; i += root) {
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
          if (a < 0 || b < 0 || a >= _n || b >= _n) continue;
          if (size[b * _n + a] * 2 < s) return true;
        }
      }
      return false;
    }

    for (var changed = true; changed;) {
      changed = false;
      for (var j = 0; j < _n; j++) {
        for (var i = 0; i < _n; i++) {
          final s = size[j * _n + i];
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

    for (var j = 0; j < _n; j++) {
      for (var i = 0; i < _n; i++) {
        final s = size[j * _n + i];
        if (i % s != 0 || j % s != 0) continue;
        final index = _squares.length ~/ 3;
        _squares.addAll([i, j, s]);
        for (var b = j; b < j + s; b++) {
          for (var a = i; a < i + s; a++) {
            _cellSquare[b * _n + a] = index;
          }
        }
      }
    }
  }

  /// The triangles of the square [q], as raster crossings (column, row),
  /// three to a triangle: two, or a fan from its middle to its corners and
  /// to the middles of the sides its smaller neighbours share.
  List<(int, int)> _triangles(int q) {
    final i = _squares[q * 3], j = _squares[q * 3 + 1], s = _squares[q * 3 + 2];
    bool finer(int a, int b) =>
        a >= 0 &&
        b >= 0 &&
        a < _n &&
        b < _n &&
        _squares[_cellSquare[b * _n + a] * 3 + 2] < s;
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
    if (math.max(x.abs(), z.abs()) <= sand) return 0;
    final fx = ((x - sinaiOrigin) / sinaiStep).clamp(0.0, _n - 1e-9);
    final fz = ((z - sinaiOrigin) / sinaiStep).clamp(0.0, _n - 1e-9);
    final q = _cellSquare[fz.floor() * _n + fx.floor()];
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

  static double _hash(int i, int j) {
    var h = i * 374761393 + j * 668265263 + 977;
    h = (h ^ (h >> 13)) * 1274126177;
    h ^= h >> 16;
    return (h & 0xFFFFFF) / 0x1000000;
  }

  static int _mix(int c, int to, double t) {
    int ch(int s) {
      final a = (c >> s) & 0xFF, b = (to >> s) & 0xFF;
      return (a + (b - a) * t).round().clamp(0, 255);
    }

    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  /// [c] as a texture of plain [ground] would show it: what a square drawn
  /// without the texture is coloured, to match those drawn with it.
  static int _times(int c, int ground) {
    int ch(int s) => ((c >> s) & 0xFF) * ((ground >> s) & 0xFF) ~/ 255;
    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  /// Whether ([x], [z]) at [y] cubits above the camp is on the mount: Jabal
  /// Maqla's mass, above the foot of its slopes.
  static bool onMount(double x, double z, double y) {
    final dx = x - maqla.$1, dz = z - maqla.$2;
    return dx * dx + dz * dz < 4200 * 4200 && y > 380;
  }

  /// The metres above the sea of [y] cubits above the camp.
  static double metres(double y) => sinaiLevel + y * cubitMetres;

  /// The rock some call the altar of the calf: a heap of granite boulders
  /// at its place, in no measured form.
  void rock(MeshBuilder b) {
    final rnd = math.Random(5);
    final (ax, az, _) = altar;
    b
      ..tex = Tex.rock
      ..color = 0xFFC08E6C;
    for (var k = 0; k < 14; k++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final d = k < 4 ? rnd.nextDouble() * 3 : 3 + rnd.nextDouble() * 7;
      final x = ax + math.cos(a) * d, z = az + math.sin(a) * d;
      final r = k < 4 ? 4 + rnd.nextDouble() * 2 : 2 + rnd.nextDouble() * 2.5;
      // The first few heaped on top of the rest.
      final y = surface(x, z) + (k < 4 ? r * 1.1 : r * .45);
      b.sphere(V3(x, y, z), r, segments: 7, squash: .7);
    }
  }

  /// Triangles the land is drawn with, the sand apart.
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

  /// Lays the land: the fine sand about the court, then the quadtree's
  /// squares beyond it, each triangle the part [mount], [range] or [plain]
  /// as it lies.
  void build(
    MeshBuilder b, {
    required int layer,
    required int mount,
    required int range,
    required int plain,
  }) {
    b.scoped(() {
      b
        ..terrain = true
        ..layer = layer
        ..part = plain
        ..tex = Tex.sand
        ..color = 0xFFF2E6D0;
      // The sand, as the plain model lays it: finer near the court.
      for (var i = 0; i < 10; i++) {
        for (var j = 0; j < 10; j++) {
          final x0 = -sand + i * 80, z0 = -sand + j * 80;
          final n = (i - 4.5).abs() < 2 && (j - 4.5).abs() < 2 ? 16 : 6;
          b.grid(
            V3(x0, 0, z0),
            const V3(0, 0, 80),
            const V3(80, 0, 0),
            n,
            n,
            normal: V3.up,
          );
        }
      }

      void face(V3 p, V3 q, V3 r, int salt, int size) {
        var nrm = (q - p).cross(r - p).unit;
        if (nrm.y < 0) nrm = -nrm;
        final c = (p + q + r) * (1 / 3);
        final steep = 1 - nrm.y;
        // The plain's gravel and sand, the granite of the slopes, reddish,
        // darker where steep, and Maqla's cap of dark hornfels.
        var color = 0xFFD5BB91;
        color = _mix(color, 0xFFB98563, (steep * 6).clamp(0.0, 1.0));
        color = _mix(color, 0xFF8E5F45, ((steep - .25) * 3).clamp(0.0, .8));
        final m = metres(c.y);
        final dx = c.x - maqla.$1, dz = c.z - maqla.$2;
        if (dx * dx + dz * dz < 3000 * 3000) {
          color = _mix(color, 0xFF3E3632, ((m - 2140) / 120).clamp(0.0, .9));
        }
        // The higher summits of the range weathered darker too.
        color = _mix(color, 0xFF6B5446, ((m - 2250) / 300).clamp(0.0, .5));
        color = _mix(color, 0xFFF2E6D0, hold(c.x, c.z));
        final shade = .96 + _hash(salt, 7) * .08;
        color = _mix(
          color,
          shade > 1 ? 0xFFFFFFFF : 0xFF000000,
          (shade - 1).abs(),
        );
        // Sand on the level, and wherever the camp's ground is eased into the
        // land, so the sand square has no edge.
        final flat = (steep < .02 && c.y < 200) || hold(c.x, c.z) > .2;
        b
          ..color = size > 2 ? _times(color, 0xFFCDB894) : color
          // Large squares lie far off, where a texture's grains would show
          // as specks.
          ..tex = size > 2
              ? Tex.solid
              : flat
              ? Tex.sand
              : Tex.rock
          ..part = onMount(c.x, c.z, c.y)
              ? mount
              : (c.y > 250 || steep > .12)
              ? range
              : plain;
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
        // About the camp, each triangle cut in its own plane into smaller
        // ones, so the sand's grain is the size the sand square's is and
        // shows no edge between them; the ground is the same.
        final x = _x(_squares[q * 3]), z = _x(_squares[q * 3 + 1]);
        final cut = s <= 2 && math.max(x.abs(), z.abs()) < sand + blend
            ? 4 * s
            : 1;
        for (var k = 0; k < t.length; k += 3) {
          final a = _v(t[k].$1, t[k].$2);
          final ab = _v(t[k + 1].$1, t[k + 1].$2) - a;
          final ac = _v(t[k + 2].$1, t[k + 2].$2) - a;
          V3 at(int u, int v) => a + ab * (u / cut) + ac * (v / cut);
          for (var u = 0; u < cut; u++) {
            for (var v = 0; u + v < cut; v++) {
              face(at(u, v), at(u + 1, v), at(u, v + 1), q * 8 + k, s);
              if (u + v + 1 < cut) {
                face(
                  at(u + 1, v),
                  at(u + 1, v + 1),
                  at(u, v + 1),
                  q * 8 + k,
                  s,
                );
              }
            }
          }
        }
      }
    });
  }
}

const _ex = ScripturePassage.exodus, _num = ScripturePassage.numbers;
const _deut = ScripturePassage.deuteronomy;

/// The land's parts, after the tabernacle's own.
const sinaiParts = <WalkPart>[
  WalkPart(
    id: 'sinai',
    name: 'The mount',
    hebrew: 'הַר סִינַי',
    transliteration: 'har sinai',
    text:
        'In the third month Israel came into the wilderness of Sinai, '
        '"and there Israel camped before the mount" (Exodus 19:1–2). Bounds '
        'were set round about it (19:12), and the people stood at its '
        'nether part (19:17). "Mount Sinai was altogether on smoke, because '
        'Yahweh descended upon it in fire … and the whole mount quaked '
        'greatly" (19:18). It "burned with fire unto the heart of heaven" '
        '(Deuteronomy 4:11). Moses built an altar under the mount, and '
        'twelve pillars for the twelve tribes (Exodus 24:4). Paul writes, '
        '"this Hagar is mount Sinai in Arabia" (Galatians 4:25).',
    passages: [
      ScripturePassage(_ex, 19, 1, 2),
      ScripturePassage(_ex, 19, 12),
      ScripturePassage(_ex, 19, 16, 20),
      ScripturePassage(_ex, 24, 4),
      ScripturePassage(_deut, 4, 11),
      ScripturePassage(ScripturePassage.galatians, 4, 25),
    ],
    seeAlso: [
      ScripturePassage(_ex, 24, 15, 18),
      ScripturePassage(_ex, 34, 2, 4),
    ],
    notStated:
        'Scripture gives no place on a map. The model follows those who take '
        'Jabal Maqla, the dark-capped peak of the Jabal al-Lawz range in '
        'north-west Arabia (old Midian, Exodus 2:15; 3:1), for the mount. '
        'Its cap is dark hornfels over lighter granite; whether that is '
        'the mark of the fire is not stated. The ground is drawn from '
        'satellite heights, smoothed: the summit about 2,390 m, some 6 km '
        'west of the camp and 870 m above it.',
    sources: [
      'SRTM heights, through the Terrain Tiles (public domain)',
      'Jabal Maqla’s geology: the cap dark hornfels from volcanic rock, '
          'the slopes granite',
    ],
  ),
  WalkPart(
    id: 'horeb',
    name: 'Horeb, the range',
    hebrew: 'חֹרֵב',
    transliteration: 'ḥorev',
    text:
        'Moses led Jethro’s flock "to the back of the wilderness, and came to '
        'the mountain of God, to Horeb" (Exodus 3:1). Israel stripped '
        'themselves of their ornaments "by the mount Horeb" (33:6). '
        '"Yahweh our God made a covenant with us in Horeb" (Deuteronomy '
        '5:2). Elijah went forty days and forty nights "unto Horeb the '
        'mount of God" (1 Kings 19:8).',
    passages: [
      ScripturePassage(_ex, 3, 1),
      ScripturePassage(_ex, 33, 6),
      ScripturePassage(_deut, 5, 2),
      ScripturePassage(ScripturePassage.kings1, 19, 8),
    ],
    seeAlso: [ScripturePassage(_ex, 17, 6), ScripturePassage(_deut, 1, 2)],
    notStated:
        'Whether Horeb names the whole range and Sinai one peak of it, or '
        'both the one mount, is not stated. Here the range is Horeb. Jabal '
        'al-Lawz, its highest summit, about 2,530 m, stands some 12 km '
        'north-west of the camp. Drawn from satellite heights, smoothed.',
    sources: ['SRTM heights, through the Terrain Tiles (public domain)'],
  ),
  WalkPart(
    id: 'wilderness',
    name: 'The wilderness of Sinai',
    hebrew: 'מִדְבַּר סִינַי',
    transliteration: 'midbar sinai',
    text:
        'Israel camped "in the wilderness" before the mount (Exodus 19:2). '
        'There the tent was reared, the first day of the first month of '
        'the second year (40:17). There Yahweh spoke to Moses "in the '
        'wilderness of Sinai, in the tent of meeting", and the tribes were '
        'numbered and set about the tent (Numbers 1:1; 2:2). They set forth '
        'when the cloud was lifted, in the second month of the second year '
        '(Numbers 10:11–12). The dust of the calf was cast "into the brook '
        'that descended out of the mount" (Deuteronomy 9:21).',
    passages: [
      ScripturePassage(_ex, 19, 2),
      ScripturePassage(_ex, 40, 17),
      ScripturePassage(_num, 1, 1),
      ScripturePassage(_num, 10, 11, 12),
      ScripturePassage(_deut, 9, 21),
    ],
    seeAlso: [ScripturePassage(_ex, 32, 5), ScripturePassage(_num, 9, 1)],
    notStated:
        'Where on the plain the camp stood is not stated. It is set about '
        'the rock that proponents take for the altar of the calf, on the '
        'flattest ground within half a kilometre of it, about 1,520 m above '
        'the sea, the rock at the camp’s north-east edge. The '
        'ground is held level under the camp and eased into the land '
        'beyond. The camp is drawn at the tabernacle model’s scale, a tent '
        'for every 500 men, not the ground the whole host would cover.',
    sources: ['SRTM heights, through the Terrain Tiles (public domain)'],
  ),
  WalkPart(
    id: 'calfRock',
    name: 'The rock some call the altar of the calf',
    hebrew: 'מִזְבֵּחַ',
    transliteration: 'mizbeaḥ',
    text:
        'While Moses was in the mount, Aaron made a molten calf, "and when '
        'Aaron saw it, he built an altar before it" (Exodus 32:4–5); the '
        'people offered burnt offerings, sat down to eat and to drink, and '
        'rose up to play (32:6). Moses came down, cast the tables out of his '
        'hands "and brake them beneath the mount", burnt the calf, ground it '
        'to powder and strawed it upon the water (32:19–20).',
    passages: [
      ScripturePassage(_ex, 32, 4, 6),
      ScripturePassage(_ex, 32, 19, 20),
    ],
    seeAlso: [ScripturePassage(_deut, 9, 21)],
    notStated:
        'Whether this rock is that altar is not stated. It is a heap of '
        'boulders on the plain, about 1,530 m above the sea, with cattle '
        'carved on it, which proponents of Jabal al-Lawz take for Aaron’s '
        'altar. It is drawn as a heap of boulders at its place; its size '
        'and form are not measured here, and the carvings are not drawn.',
    sources: ['Its place, 28.58147 N 35.39611 E, as proponents give it'],
  ),
];

/// Cubits above the camp of the drawn ground at ([x], [z]), plus [up].
V3 _over(double x, double z, double up) =>
    V3(x, SinaiLand.instance.surface(x, z) + up, z);

/// The guided way: the mount and the range, then the tabernacle's own.
final sinaiStations = <WalkStation>[
  WalkStation(
    title: 'Before the mount',
    parts: ['sinai', 'wilderness'],
    eye: const V3(700, 400, 200),
    target: _over(SinaiLand.maqla.$1, SinaiLand.maqla.$2, -300),
    intro:
        '"And there Israel camped before the mount" (Exodus 19:2). The land '
        'is drawn from satellite heights about Jabal al-Lawz in north-west '
        'Arabia, the mishkan pitched on the plain east of Jabal Maqla.',
  ),
  WalkStation(
    title: 'The mount from the gate',
    parts: ['sinai'],
    eye: const V3(70, eyeHeight, 6),
    target: _over(SinaiLand.maqla.$1, SinaiLand.maqla.$2, -200),
    intro:
        '"Take heed to yourselves, that ye go not up into the mount, or '
        'touch the border of it" (Exodus 19:12).',
  ),
  WalkStation(
    title: 'From the top of the mount',
    parts: ['sinai', 'wilderness'],
    eye: _over(SinaiLand.maqla.$1 + 150, SinaiLand.maqla.$2, 160),
    target: const V3(0, 0, 0),
    intro:
        '"The sight of the glory of Yahweh was like devouring fire on the '
        'top of the mount in the eyes of the children of Israel" (Exodus '
        '24:17).',
  ),
  WalkStation(
    title: 'Horeb, the range',
    parts: ['horeb'],
    eye: const V3(600, 900, 1400),
    target: _over(SinaiLand.lawz.$1, SinaiLand.lawz.$2, -400),
    intro:
        '"Yahweh our God made a covenant with us in Horeb" (Deuteronomy '
        '5:2). Jabal al-Lawz, the range’s highest summit, to the north-west.',
  ),
  WalkStation(
    title: 'The rock by the camp',
    parts: ['calfRock'],
    eye: _over(SinaiLand.altar.$1 + 60, SinaiLand.altar.$2 - 70, 30),
    target: V3(0, 0, 0),
    intro:
        '"And when Aaron saw it, he built an altar before it" (Exodus '
        '32:5). The rock some take for that altar, at the camp’s north-east '
        'edge.',
  ),
  ...tabernacleStations,
];

/// The tabernacle model pitched before the mount.
final sinaiModel = SinaiTabernacleModel._();

class SinaiTabernacleModel extends WalkModel {
  SinaiTabernacleModel._();

  @override
  String get id => 'tabernacle-sinai';
  @override
  String get title => 'The mishkan at Sinai';
  @override
  String get indexTitle => 'The tabernacle at Sinai';
  @override
  String get summary =>
      'The mishkan and the camp pitched before the mount, on the land about '
      'Jabal al-Lawz in Arabia, drawn from satellite heights.';
  @override
  late final List<WalkPart> parts = [...tabernacleParts, ...sinaiParts];
  @override
  List<WalkStation> get stations => sinaiStations;
  @override
  late final List<WalkTour> tours = [
    WalkTour('At Sinai', [
      for (final s in sinaiStations.take(
        sinaiStations.length - tabernacleStations.length,
      ))
        s.title,
    ], summary: 'The mount, the range and the rock by the camp.'),
    ...tabernacleTours,
  ];
  @override
  List<WalkModel> get sites => tabernacleModel.sites;
  @override
  String get siteName => 'At Sinai (Jabal al-Lawz)';
  @override
  List<String> itemParts(String part) => tabernacleItemParts(part);
  @override
  List<WalkLayer> get layers => TabernacleLayer.values;
  @override
  int get defaultHidden => tabernacleModel.defaultHidden;
  @override
  double get extent => 18000;
  @override
  double get ceiling => 2800;
  @override
  double floorAt(double x, double z) => SinaiLand.instance.surface(x, z);

  @override
  Mesh buildMesh() => buildTabernacleMesh(
    ground: (b) {
      SinaiLand.instance.build(
        b,
        layer: TabernacleLayer.ground.index,
        mount: partIndex('sinai'),
        range: partIndex('horeb'),
        plain: partIndex('wilderness'),
      );
      b.scoped(() {
        b
          ..part = partIndex('calfRock')
          ..layer = TabernacleLayer.ground.index;
        SinaiLand.instance.rock(b);
      });
    },
  );

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) => tabernacleView(
    eye,
    hidden,
    highlightPart: highlightPart,
    night: night,
    fogStart: 400,
    fogRange: 32000,
    fogMost: .55,
  );

  @override
  String get about =>
      '${tabernacleModel.about}\n\n'
      'The land: Scripture names the mount and the wilderness but gives no '
      'place on a map; Paul sets "mount Sinai in Arabia" (Galatians 4:25). '
      'This model follows those who take the Jabal al-Lawz range in '
      'north-west Arabia, old Midian (Exodus 3:1), for Horeb, and its '
      'blackened peak Jabal Maqla for the mount. The ground is drawn from '
      'SRTM satellite heights (public domain), averaged to a point every '
      '52 m and meshed more coarsely where the ground is level or far. The '
      'camp is set beside the rock proponents take for the altar of the calf, '
      'on the flattest ground near it, and held level.';
}
