// The lie of the land about the temple: the mount of Olives, the Kidron,
// the Tyropoeon and Hinnom valleys and the hills between, drawn from the
// ground as it is today, smoothed; and on it the city's houses and walls.
// The temples of Solomon and of Herod both stand on it, each placing itself
// with a [JerusalemSite].
//
// The land is laid out in metres east (X) and south (Z) of the middle of
// Herod's mount, in metres above the sea. Each hill is a ridge line falling
// away on either side, each valley a bed rising on either side; the land is
// the highest ridge, cut down by the lowest valley.

import 'dart:math' as math;

import 'scene.dart';
import 'walk_model.dart' show cubitMetres;

/// The named parts of the land.
enum Land {
  olives,
  kidron,
  hinnom,
  tyropoeon,
  westernHill,

  /// The ridge south of the mount, down to Siloam.
  cityOfDavid,

  /// The ridge north of the mount, and all beyond.
  north,
}

class _Line {
  const _Line(this.land, this.points, {required this.slope, this.round = 60});
  final Land land;

  /// (X, Z, height), in metres.
  final List<(double, double, double)> points;

  /// How steeply the ground falls from a ridge, or rises from a bed.
  final double slope;

  /// How broad the ridge's top or the bed's floor is, in metres.
  final double round;

  double _shape(double d) => slope * d * d / (d + round);

  /// The height this line makes at ([x], [z]): above or below it as
  /// [ridge] says.
  double at(double x, double z, {required bool ridge}) {
    var best = ridge ? -1e9 : 1e9;
    for (var i = 0; i + 1 < points.length; i++) {
      final (ax, az, ah) = points[i];
      final (bx, bz, bh) = points[i + 1];
      final dx = bx - ax, dz = bz - az;
      final l2 = dx * dx + dz * dz;
      final t = (((x - ax) * dx + (z - az) * dz) / l2).clamp(0.0, 1.0);
      final px = ax + dx * t - x, pz = az + dz * t - z;
      final d = math.sqrt(px * px + pz * pz);
      final h = ah + (bh - ah) * t;
      best = ridge
          ? math.max(best, h - _shape(d))
          : math.min(best, h + _shape(d));
    }
    return best;
  }
}

const _ridges = [
  // Moriah: from the north, over the rock, down the city of David to
  // Siloam.
  _Line(
    Land.north,
    [(-100, -1600, 790), (-80, -900, 770), (-41, -1, 744)],
    slope: .28,
    round: 80,
  ),
  _Line(
    Land.cityOfDavid,
    [
      (-41, -1, 744),
      (40, 280, 718),
      (60, 550, 695),
      (20, 800, 672),
      (-40, 960, 640),
    ],
    slope: .3,
    round: 70,
  ),
  // The mount of Olives, from Scopus south to the mount of corruption.
  _Line(
    Land.olives,
    [
      (900, -2600, 835),
      (1000, -1400, 812),
      (1050, -500, 818),
      (1000, 100, 808),
      (900, 700, 770),
      (750, 1200, 730),
      (600, 1800, 700),
    ],
    slope: .22,
    round: 200,
  ),
  // The western hill, higher than the mount.
  _Line(
    Land.westernHill,
    [(-650, -900, 790), (-750, -100, 778), (-650, 400, 770), (-500, 800, 740)],
    slope: .25,
    round: 150,
  ),
  _Line(
    Land.north,
    [(-650, -900, 790), (-400, -1700, 805)],
    slope: .25,
    round: 150,
  ),
];

const _valleys = [
  _Line(
    Land.kidron,
    [
      (350, -1500, 725),
      (280, -700, 705),
      (255, -200, 685),
      (240, 250, 660),
      (200, 550, 640),
      (120, 1050, 612),
      (250, 1600, 585),
      (500, 2200, 555),
    ],
    slope: .32,
    round: 50,
  ),
  _Line(
    Land.tyropoeon,
    [
      (-420, -1100, 765),
      (-330, -500, 738),
      (-230, -150, 715),
      (-190, 200, 698),
      (-130, 550, 675),
      (-60, 950, 628),
      (120, 1050, 612),
    ],
    slope: .3,
    round: 40,
  ),
  _Line(
    Land.hinnom,
    [
      (-1150, -600, 770),
      (-1080, 0, 745),
      (-950, 550, 715),
      (-700, 950, 680),
      (-350, 1080, 650),
      (-50, 1100, 625),
      (120, 1050, 612),
    ],
    slope: .3,
    round: 50,
  ),
  // The little valley north of the mount, down to the Kidron.
  _Line(
    Land.north,
    [(-250, -620, 745), (50, -500, 725), (280, -540, 703)],
    slope: .3,
    round: 40,
  ),
];

/// The ground's height in metres above the sea at ([x], [z]), metres east
/// and south of the middle of Herod's mount, and the part of the land it is.
(double, Land) landAt(double x, double z) {
  var top = 520.0;
  var land = Land.north;
  for (final r in _ridges) {
    final h = r.at(x, z, ridge: true);
    if (h > top) {
      top = h;
      land = r.land;
    }
  }
  var bed = 1e9;
  var valley = Land.north;
  for (final v in _valleys) {
    final h = v.at(x, z, ridge: false);
    if (h < bed) {
      bed = h;
      valley = v.land;
    }
  }
  return bed < top ? (bed, valley) : (top, land);
}

/// Ground a model keeps level, from [x0], [z0] to [x1], [z1] in its cubits,
/// at its height [y] (or, when null, the land's at the middle): kept for
/// [margin] cubits round, then eased into the land over [blend].
class Flat {
  const Flat(
    this.x0,
    this.z0,
    this.x1,
    this.z1, {
    this.y,
    this.margin = 90,
    this.blend = 260,
  });
  final double x0, z0, x1, z1;
  final double? y;
  final double margin, blend;

  double distance(double x, double z) {
    final dx = math.max(0.0, math.max(x0 - x, x - x1));
    final dz = math.max(0.0, math.max(z0 - z, z - z1));
    return math.sqrt(dx * dx + dz * dz);
  }
}

/// A house: its middle at the foot, its half-sizes, and its colour.
class House {
  const House(this.foot, this.halfX, this.halfZ, this.height, this.color);
  final V3 foot;
  final double halfX, halfZ, height;
  final int color;
}

/// Added to the x and z of Solomon's model, and of David's, Hezekiah's and
/// Nehemiah's placed as it is, to give cubits east and south of the middle
/// of Herod's mount: their x −50, z 0, the oracle's middle, falls over the
/// rock under the Dome of the Rock.
const solomonDx = -28.0, solomonDz = -2.0;

/// Where the land's cells are laid for those models, in their cubits: from
/// x −75, z −100 of Herod's mount, where the corners meet the ground they
/// keep level.
const solomonGridX = -75 - solomonDx, solomonGridZ = -100 - solomonDz;

/// Where a model stands in the land.
class JerusalemSite {
  JerusalemSite({
    required this.dx,
    required this.dz,
    required this.level,
    required List<Flat> flats,
    this.gridX = 0,
    this.gridZ = 0,
  }) {
    this.flats = [
      for (final f in flats)
        f.y != null
            ? f
            : Flat(
                f.x0,
                f.z0,
                f.x1,
                f.z1,
                y: natural((f.x0 + f.x1) / 2, (f.z0 + f.z1) / 2),
                margin: f.margin,
                blend: f.blend,
              ),
    ];
  }

  /// Added to a model's x and z to give cubits east and south of the
  /// middle of Herod's mount.
  final double dx, dz;

  /// Where the land's cells are laid from, about the model's middle.
  final double gridX, gridZ;

  /// Metres above the sea at the model's y = 0.
  final double level;
  late final List<Flat> flats;

  /// Metres east and south of the middle of Herod's mount, from the
  /// model's x and z.
  (double, double) metres(double x, double z) =>
      ((x + dx) * cubitMetres, (z + dz) * cubitMetres);

  /// The model's x and z at [mx], [mz] metres.
  (double, double) model(double mx, double mz) =>
      (mx / cubitMetres - dx, mz / cubitMetres - dz);

  /// The land's own height, as the model's y.
  double natural(double x, double z) {
    final (mx, mz) = metres(x, z);
    return (landAt(mx, mz).$1 - level) / cubitMetres;
  }

  /// Which part of the land ([x], [z]) is.
  Land landOf(double x, double z) {
    final (mx, mz) = metres(x, z);
    return landAt(mx, mz).$2;
  }

  /// How far the nearest [Flat] holds the ground at ([x], [z]), 0 to 1,
  /// and its height.
  (double, double) _held(double x, double z) {
    var hold = 0.0, y = 0.0;
    for (final f in flats) {
      final t = ((f.distance(x, z) - f.margin) / f.blend).clamp(0.0, 1.0);
      final w = 1 - t * t * (3 - 2 * t);
      if (w > hold) {
        hold = w;
        y = f.y!;
      }
    }
    return (hold, y);
  }

  /// The ground's height at ([x], [z]), as the model's y.
  double height(double x, double z) {
    final (hold, y) = _held(x, z);
    if (hold >= 1) return y;
    final n = natural(x, z);
    return n + (y - n) * hold;
  }

  /// Whether ([x], [z]) is on ground a model keeps level.
  bool held(double x, double z) => _held(x, z).$1 > .9;

  static double _hash(int i, int j, int seed) {
    var h = i * 374761393 + j * 668265263 + seed * 2246822519;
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

  /// How far from the model's middle the land is laid, in cubits, and the
  /// size of its cells.
  static const landReach = 3400.0, landCell = 90.0;

  static final _cornersN = (landReach * 2 / landCell).ceil();

  /// The ground's [height] at the corners of the land's cells.
  late final List<double> _corners = [
    for (var i = 0; i <= _cornersN; i++)
      for (var j = 0; j <= _cornersN; j++)
        height(
          gridX - landReach + i * landCell,
          gridZ - landReach + j * landCell,
        ),
  ];

  /// The ground's height at ([x], [z]) as it is drawn, between the corners
  /// of the land's cells: what anything set on the ground stands on.
  double surface(double x, double z) {
    const reach = landReach, cell = landCell;
    final fx = (x - gridX + reach) / cell, fz = (z - gridZ + reach) / cell;
    final i = fx.floor(), j = fz.floor();
    final u = fx - i, v = fz - j;
    double at(int di, int dj) {
      final ci = i + di, cj = j + dj;
      if (ci < 0 || cj < 0 || ci > _cornersN || cj > _cornersN) {
        return height(gridX - reach + ci * cell, gridZ - reach + cj * cell);
      }
      return _corners[ci * (_cornersN + 1) + cj];
    }

    final a = at(0, 0), bb = at(1, 0), c = at(1, 1), d = at(0, 1);
    // The same diagonal as [land] cuts.
    if ((a - c).abs() <= (bb - d).abs()) {
      return u >= v
          ? a + (bb - a) * u + (c - bb) * v
          : a + (c - d) * u + (d - a) * v;
    }
    return u + v <= 1
        ? a + (bb - a) * u + (d - a) * v
        : c + (d - c) * (1 - u) + (bb - c) * (1 - v);
  }

  /// Lays the land within [landReach] cubits of the model's middle in cells
  /// of [landCell], each triangle named as [partOf] its part of the land says.
  /// [b]'s layer and part are used for what [partOf] leaves unnamed.
  void land(MeshBuilder b, int? Function(Land) partOf) {
    const reach = landReach, cell = landCell;
    final n = (reach * 2 / cell).ceil();
    final heights = [
      for (var i = 0; i <= n; i++)
        [
          for (var j = 0; j <= n; j++)
            height(gridX - reach + i * cell, gridZ - reach + j * cell),
        ],
    ];
    V3 at(int i, int j) =>
        V3(gridX - reach + i * cell, heights[i][j], gridZ - reach + j * cell);
    b.scoped(() {
      final fallback = b.part;
      b
        ..terrain = true
        ..tex = Tex.rock;
      void face(V3 p, V3 q, V3 r, int i, int j) {
        var nrm = (q - p).cross(r - p).unit;
        if (nrm.y < 0) nrm = -nrm;
        final c = (p + q + r) * (1 / 3);
        final land = landOf(c.x, c.z);
        var color = 0xFFD6CAB4;
        if (land == Land.olives) color = _mix(color, 0xFF9AA070, .55);
        if (land == Land.kidron || land == Land.hinnom) {
          color = _mix(color, 0xFFB0AC80, .4);
        }
        // Steep ground shows its grey rock.
        color = _mix(color, 0xFFCAC6BC, ((.95 - nrm.y) * 4).clamp(0.0, .6));
        // Level ground about the courts is paler, worn bare.
        final held = _held(c.x, c.z).$1;
        color = _mix(color, 0xFFF0E8D8, held * .8);
        // The hill country's red earth and stones on the level, bare
        // limestone where it is steep, and trodden earth about the courts.
        b.tex = nrm.y < .95
            ? Tex.rock
            : held > .5
            ? Tex.earth
            : Tex.stony;
        final shade = .97 + _hash(i, j, 7) * .06;
        color = _mix(
          color,
          shade > 1 ? 0xFFFFFFFF : 0xFF000000,
          (shade - 1).abs(),
        );
        b
          ..color = color
          ..part = partOf(land) ?? fallback;
        b.tri(p, q, r, normal: nrm, ua: (0, 0), ub: (1, 0), uc: (1, 1));
      }

      for (var i = 0; i < n; i++) {
        for (var j = 0; j < n; j++) {
          final a = at(i, j), bb = at(i + 1, j);
          final c = at(i + 1, j + 1), d = at(i, j + 1);
          // Split along the shorter diagonal in height, to follow ridges.
          if ((a.y - c.y).abs() <= (bb.y - d.y).abs()) {
            face(a, c, bb, i, j);
            face(a, d, c, i, j);
          } else {
            face(a, d, bb, i, j);
            face(bb, d, c, i, j);
          }
        }
      }
    });
  }

  /// Whether ([x], [z]), in the model's cubits, is inside [outline], given
  /// in metres.
  bool inside(double x, double z, List<(double, double)> outline) {
    final (px, pz) = metres(x, z);
    var odd = false;
    for (var i = 0, j = outline.length - 1; i < outline.length; j = i++) {
      final (xi, zi) = outline[i];
      final (xj, zj) = outline[j];
      if ((zi > pz) != (zj > pz) &&
          px < (xj - xi) * (pz - zi) / (zj - zi) + xi) {
        odd = !odd;
      }
    }
    return odd;
  }

  /// Houses scattered inside [outline] (metres), about [spacing] cubits
  /// apart, off level-held ground and wherever [skip] says.
  List<House> houses(
    List<(double, double)> outline, {
    double spacing = 34,
    int seed = 1,
    bool Function(double x, double z)? skip,
  }) {
    var minX = 1e9, maxX = -1e9, minZ = 1e9, maxZ = -1e9;
    for (final (mx, mz) in outline) {
      final (x, z) = model(mx, mz);
      minX = math.min(minX, x);
      maxX = math.max(maxX, x);
      minZ = math.min(minZ, z);
      maxZ = math.max(maxZ, z);
    }
    const colors = [0xFFE9DFC9, 0xFFE2D5BA, 0xFFD9CBAE, 0xFFEDE6D6];
    final out = <House>[];
    final ni = ((maxX - minX) / spacing).ceil();
    final nj = ((maxZ - minZ) / spacing).ceil();
    for (var i = 0; i <= ni; i++) {
      for (var j = 0; j <= nj; j++) {
        if (_hash(i, j, seed) < .22) continue;
        final x = minX + (i + _hash(i, j, seed + 1) * .5) * spacing;
        final z = minZ + (j + _hash(i, j, seed + 2) * .5) * spacing;
        if (!inside(x, z, outline) || held(x, z)) continue;
        if (skip != null && skip(x, z)) continue;
        final hx = spacing * (.22 + _hash(i, j, seed + 3) * .16);
        final hz = spacing * (.22 + _hash(i, j, seed + 4) * .16);
        // Not on a cliff.
        final ys = [
          surface(x - hx, z - hz),
          surface(x + hx, z - hz),
          surface(x - hx, z + hz),
          surface(x + hx, z + hz),
        ];
        final lo = ys.reduce(math.min), hi = ys.reduce(math.max);
        if (hi - lo > 9) continue;
        out.add(
          House(
            V3(x, lo - 1, z),
            hx,
            hz,
            (hi - lo) + 1 + 6 + _hash(i, j, seed + 5) * 6,
            colors[(_hash(i, j, seed + 6) * colors.length).floor()],
          ),
        );
      }
    }
    return out;
  }

  /// Builds [house], flat-roofed, its walls rising from the ground as it is
  /// drawn rather than from below it: nothing set into the slope, which a
  /// renderer hiding what the land hides ([RenderOptions.landHides]) would
  /// otherwise take as half hidden.
  /// Its walls are of small coursed limestone, its roof plastered.
  void groundedHouse(MeshBuilder b, House house) {
    final tex = b.tex;
    b
      ..color = house.color
      ..tex = Tex.houseStone;
    groundedBox(
      b,
      house.foot,
      V3(house.halfX, 0, 0),
      V3(0, 0, house.halfZ),
      house.foot.y + house.height,
      roof: Tex.plaster,
    );
    b.tex = tex;
  }

  /// A flat-topped block about [mid] (its y ignored), [halfA] and [halfB]
  /// across (level), up to [top]: its sides rise from the ground as it is
  /// drawn, so nothing is set into the slope below the land, which the
  /// land would not hide. The sides are cut in squares of [cell], the
  /// texture shown once in each, so that stone keeps its size however
  /// high the box; [roof] is the top's texture, if not the sides'.
  void groundedBox(
    MeshBuilder b,
    V3 mid,
    V3 halfA,
    V3 halfB,
    double top, {
    double cell = 6,
    Tex? roof,
  }) {
    final m = V3(mid.x, 0, mid.z);
    final corners = [
      m - halfA - halfB,
      m + halfA - halfB,
      m + halfA + halfB,
      m - halfA + halfB,
    ];
    for (var s = 0; s < 4; s++) {
      final a = corners[s], c = corners[(s + 1) % 4];
      final side = (a + c) * .5 - m;
      final out = V3(side.x, 0, side.z).unit;
      final steps = math.max(1, ((c - a).length / cell).ceil());
      V3 foot(int i) {
        final p = a + (c - a) * (i / steps);
        return V3(p.x, math.min(surface(p.x, p.z), top), p.z);
      }

      for (var i = 0; i < steps; i++) {
        final p = foot(i), q = foot(i + 1);
        // Rows down from the top, the lowest cut off by the ground.
        for (var hi = top; hi > math.min(p.y, q.y); hi -= cell) {
          final lo = hi - cell;
          final pl = math.min(hi, math.max(lo, p.y));
          final ql = math.min(hi, math.max(lo, q.y));
          final pa = V3(p.x, pl, p.z), qa = V3(q.x, ql, q.z);
          final qt = V3(q.x, hi, q.z), pt = V3(p.x, hi, p.z);
          // The atlas's v runs down the picture.
          final pv = (hi - pl) / cell, qv = (hi - ql) / cell;
          if (ql < hi) {
            b.tri(
              pa,
              qa,
              qt,
              normal: out,
              ua: (0, pv),
              ub: (1, qv),
              uc: (1, 0),
            );
          }
          if (pl < hi) {
            b.tri(pa, qt, pt, normal: out, ua: (0, pv), ub: (1, 0), uc: (0, 0));
          }
        }
      }
    }
    final tex = b.tex;
    if (roof != null) b.tex = roof;
    b.quad(
      V3(corners[3].x, top, corners[3].z),
      V3(corners[2].x, top, corners[2].z),
      V3(corners[1].x, top, corners[1].z),
      V3(corners[0].x, top, corners[0].z),
      normal: V3.up,
    );
    b.tex = tex;
  }

  /// A city wall along [line] (metres), [height] cubits above the ground
  /// and [thickness] thick, with a tower at each bend.
  void wall(
    MeshBuilder b,
    List<(double, double)> line, {
    double height = 22,
    double thickness = 8,
    bool towers = true,
    Set<int> noTower = const {},
  }) {
    final points = [
      for (final (mx, mz) in line)
        () {
          final (x, z) = model(mx, mz);
          return V3(x, 0, z);
        }(),
    ];
    for (var i = 0; i + 1 < points.length; i++) {
      final a = points[i], c = points[i + 1];
      final along = c - a;
      final pieces = math.max(1, (along.length / 40).ceil());
      final step = along * (1 / pieces);
      final across = along.cross(V3.up).unit * (thickness / 2);
      for (var k = 0; k < pieces; k++) {
        final p0 = a + step * k.toDouble(), p1 = p0 + step;
        final y0 = surface(p0.x, p0.z), y1 = surface(p1.x, p1.z);
        groundedBox(
          b,
          (p0 + p1) * .5,
          step * .5,
          across,
          math.max(y0, y1) + height,
        );
      }
    }
    if (!towers) return;
    for (final (i, p) in points.indexed) {
      if (noTower.contains(i)) continue;
      groundedBox(
        b,
        p,
        const V3(11, 0, 0),
        const V3(0, 0, 11),
        surface(p.x, p.z) + height + 10,
      );
    }
  }

  /// An olive tree at ([x], [z]), [size] cubits high.
  void olive(MeshBuilder b, double x, double z, {double size = 11}) {
    final y = surface(x, z);
    b
      ..tex = Tex.solid
      ..color = 0xFF6E5A44;
    // Few faces: seen mostly from afar, and many of them.
    b.cylinder(
      V3(x, y - .5, z),
      V3(x, y + size * .45, z),
      size * .08,
      segments: 3,
      caps: false,
    );
    b.color = 0xFF7D8A5E;
    final c = V3(x, y + size * .62, z);
    final r = size * .4,
        top = c + V3(0, r * .7, 0),
        foot = c - V3(0, r * .5, 0);
    const sides = [V3(1, 0, 0), V3(0, 0, 1), V3(-1, 0, 0), V3(0, 0, -1)];
    for (var i = 0; i < 4; i++) {
      final a = c + sides[i] * r, d = c + sides[(i + 1) % 4] * r;
      // Each face's own normal, outward: seen from under the crown, the
      // near faces of its underside are not taken for its far side.
      final up = (d - top).cross(a - top).unit;
      final down = (a - foot).cross(d - foot).unit;
      b.tri(top, d, a, normal: up.y > 0 ? up : -up);
      b.tri(foot, a, d, normal: down.y < 0 ? down : -down);
    }
  }

  /// Olive trees scattered over the part [where] of the land within
  /// [within] (metres X0, Z0, X1, Z1), about [spacing] metres apart.
  void olives(
    MeshBuilder b,
    (double, double, double, double) within, {
    double spacing = 60,
    double keep = .45,
    int seed = 11,
    bool Function(Land)? where,
  }) {
    final (x0, z0, x1, z1) = within;
    final ni = ((x1 - x0) / spacing).ceil(), nj = ((z1 - z0) / spacing).ceil();
    for (var i = 0; i <= ni; i++) {
      for (var j = 0; j <= nj; j++) {
        if (_hash(i, j, seed) > keep) continue;
        final mx = x0 + (i + _hash(i, j, seed + 1) - .5) * spacing;
        final mz = z0 + (j + _hash(i, j, seed + 2) - .5) * spacing;
        final (x, z) = model(mx, mz);
        if (held(x, z)) continue;
        if (where != null && !where(landOf(x, z))) continue;
        olive(b, x, z, size: 9 + _hash(i, j, seed + 3) * 5);
      }
    }
  }

  /// Whether ([x], [z]) is within [within] cubits of [line], given in
  /// metres.
  bool near(double x, double z, List<(double, double)> line, double within) {
    for (var i = 0; i + 1 < line.length; i++) {
      final (ax, az) = model(line[i].$1, line[i].$2);
      final (bx, bz) = model(line[i + 1].$1, line[i + 1].$2);
      final dx = bx - ax, dz = bz - az;
      final t = (((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)).clamp(
        0.0,
        1.0,
      );
      final px = ax + dx * t - x, pz = az + dz * t - z;
      if (px * px + pz * pz < within * within) return true;
    }
    return false;
  }

  /// A paved street [width] cubits broad along [line] (metres), laid as the
  /// Second Temple streets were: two steps of [tread] by [rise], then a
  /// landing, whose length follows the climb of the ground (never less than
  /// [landing]).
  void road(
    MeshBuilder b,
    List<(double, double)> line, {
    double width = 15,
    double tread = .9,
    double rise = .35,
    double landing = 2,
  }) {
    final pts = [
      for (final (mx, mz) in line)
        () {
          final (x, z) = model(mx, mz);
          return V3(x, 0, z);
        }(),
    ];
    final ends = <double>[0];
    for (var i = 0; i + 1 < pts.length; i++) {
      ends.add(ends.last + (pts[i + 1] - pts[i]).length);
    }
    final total = ends.last;
    int segment(double s) {
      var i = 0;
      while (i < pts.length - 2 && s > ends[i + 1]) {
        i++;
      }
      return i;
    }

    V3 dirOf(int i) => (pts[i + 1] - pts[i]).unit;
    V3 at(double s) {
      final i = segment(s);
      return pts[i] + dirOf(i) * (s - ends[i]);
    }

    // The highest ground across the way, so neither edge is laid under
    // the land where it slopes across.
    double ground(double s) {
      final c = s.clamp(0.0, total);
      final p = at(c);
      final half = dirOf(segment(c)).cross(V3.up).unit * (width / 2);
      var y = surface(p.x, p.z);
      for (final e in [p - half, p + half]) {
        y = math.max(y, surface(e.x, e.z));
      }
      return y + .3;
    }

    // A level stretch from [s0] to [s1], cut at the bends.
    void flat(double s0, double s1, double y) {
      var a = s0;
      while (a < s1 - 1e-6) {
        final i = segment(a + 1e-6);
        final c = math.min(s1, ends[i + 1]);
        final half = dirOf(i).cross(V3.up).unit * (width / 2);
        final p0 = at(a) + V3(0, y, 0);
        // Run a little past a bend, so the turn has no gap.
        final p1 = at(c) + dirOf(i) * (c < s1 ? width / 2 : 0) + V3(0, y, 0);
        b.quad(p0 - half, p0 + half, p1 + half, p1 - half, normal: V3.up);
        a = c;
      }
    }

    void riser(double s, double y0, double y1) {
      final i = segment(s), dir = dirOf(i);
      final half = dir.cross(V3.up).unit * (width / 2);
      final p = at(s);
      final lo = math.min(y0, y1), hi = math.max(y0, y1);
      b.quad(
        p - half + V3(0, lo, 0),
        p + half + V3(0, lo, 0),
        p + half + V3(0, hi, 0),
        p - half + V3(0, hi, 0),
        // Facing whoever comes up the steps.
        normal: y1 > y0 ? -dir : dir,
      );
    }

    var y = ground(0), s = 0.0, from = 0.0, since = landing;
    const ds = .5;
    while (s + 2 * tread < total) {
      final lag = ground(s + tread) - y;
      // Steeper ground shortens the landings, but never below one cubit.
      final need = lag.abs() > 6 * rise ? 1.0 : landing;
      if (since >= need && lag.abs() >= 2 * rise) {
        flat(from, s, y);
        final d = lag > 0 ? rise : -rise;
        for (var k = 0; k < 2; k++) {
          riser(s, y, y + d);
          y += d;
          flat(s, s + tread, y);
          s += tread;
        }
        from = s;
        since = 0;
      } else {
        s += ds;
        since += ds;
      }
    }
    flat(from, total, y);
  }

  /// A pool from [x0], [z0] to [x1], [z1] (the model's cubits) whose rim
  /// is at [y], with [steps] steps of [run] by [rise] down every side to
  /// the water.
  static void steppedPool(
    MeshBuilder b,
    double x0,
    double z0,
    double x1,
    double z1,
    double y, {
    int steps = 6,
    double run = 3,
    double rise = .8,
    int water = 0xFF7FA9D4,
  }) {
    // Below the land, which is not cut away for it.
    final sunk = b.sunk;
    b.sunk = true;
    for (var k = 0; k < steps; k++) {
      final o = k * run, i = (k + 1) * run, h = y - k * rise;
      // The tread round, as four strips.
      b
        ..rect(V3.up, V3(x0 + o, h, z0 + o), V3(x1 - o, h, z0 + i), cell: 40)
        ..rect(V3.up, V3(x0 + o, h, z1 - i), V3(x1 - o, h, z1 - o), cell: 40)
        ..rect(V3.up, V3(x0 + o, h, z0 + i), V3(x0 + i, h, z1 - i), cell: 40)
        ..rect(V3.up, V3(x1 - i, h, z0 + i), V3(x1 - o, h, z1 - i), cell: 40);
      // And the riser down from its inner edge, facing in.
      final lo = h - rise;
      b
        ..rect(
          const V3(0, 0, 1),
          V3(x0 + i, lo, z0 + i),
          V3(x1 - i, h, z0 + i),
          cell: 40,
        )
        ..rect(
          const V3(0, 0, -1),
          V3(x0 + i, lo, z1 - i),
          V3(x1 - i, h, z1 - i),
          cell: 40,
        )
        ..rect(
          const V3(1, 0, 0),
          V3(x0 + i, lo, z0 + i),
          V3(x0 + i, h, z1 - i),
          cell: 40,
        )
        ..rect(
          const V3(-1, 0, 0),
          V3(x1 - i, lo, z0 + i),
          V3(x1 - i, h, z1 - i),
          cell: 40,
        );
    }
    // The water fills the floor within the lowest step.
    final inset = steps * run, level = y - steps * rise;
    b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = water;
      b.rect(
        V3.up,
        V3(x0 + inset, level, z0 + inset),
        V3(x1 - inset, level, z1 - inset),
        cell: 60,
      );
    });
    b.sunk = sunk;
  }

  /// A four-sided pool with its rim at [y]: [corners] going round (north-
  /// west, north-east, south-east, south-west, in the model's cubits; y is
  /// ignored). The [stepped] sides (0 north, 1 east, 2 south, 3 west) go
  /// down in [flights] flights of [perFlight] steps of [tread] by [rise],
  /// with a [landing] at the head of each flight after the first; the other
  /// sides stand as walls. Water fills the floor.
  static void flightPool(
    MeshBuilder b,
    List<V3> corners,
    double y, {
    Set<int> stepped = const {0, 1, 3},
    int flights = 3,
    int perFlight = 5,
    double tread = 1,
    double rise = .5,
    double landing = 4,
    int water = 0xFF7FA9D4,
  }) {
    final sunk = b.sunk;
    b.sunk = true;
    V3 inward(int i) {
      final d = corners[(i + 1) % 4] - corners[i];
      return V3(-d.z, 0, d.x).unit;
    }

    // Corner [i], between side i−1 and side i, with the stepped sides set
    // in by [d].
    V3 corner(int i, double d) {
      final a = (i + 3) % 4;
      final da = stepped.contains(a) ? d : 0.0;
      final di = stepped.contains(i) ? d : 0.0;
      final p = corners[a] + inward(a) * da, u = corners[i] - corners[a];
      final q = corners[i] + inward(i) * di;
      final v = corners[(i + 1) % 4] - corners[i];
      // p + t·u meets q + s·v.
      final den = u.x * v.z - u.z * v.x;
      final t = ((q.x - p.x) * v.z - (q.z - p.z) * v.x) / den;
      return V3(p.x + u.x * t, 0, p.z + u.z * t);
    }

    V3 at(V3 p, double h) => V3(p.x, h, p.z);
    var d = 0.0, h = y;
    for (var f = 0; f < flights; f++) {
      for (var k = 0; k < perFlight; k++) {
        final w = k == 0 && f > 0 ? landing : tread;
        final d1 = d + w;
        for (final i in stepped) {
          final j = (i + 1) % 4;
          b.quad(
            at(corner(i, d), h),
            at(corner(j, d), h),
            at(corner(j, d1), h),
            at(corner(i, d1), h),
            normal: V3.up,
          );
          b.quad(
            at(corner(i, d1), h - rise),
            at(corner(j, d1), h - rise),
            at(corner(j, d1), h),
            at(corner(i, d1), h),
            normal: inward(i),
          );
        }
        // Where a walled side meets the steps, its face above them.
        for (var i = 0; i < 4; i++) {
          if (stepped.contains(i)) continue;
          final j = (i + 1) % 4;
          for (final (c, end) in [(i, true), (j, false)]) {
            final a = corner(c, d), e = corner(c, d1);
            if ((a - e).length < 1e-6) continue;
            b.quad(
              at(end ? a : e, h - rise),
              at(end ? e : a, h - rise),
              at(end ? e : a, y),
              at(end ? a : e, y),
              normal: inward(i),
            );
          }
        }
        d = d1;
        h -= rise;
      }
    }
    // The walled sides' faces from the floor up, and the water.
    for (var i = 0; i < 4; i++) {
      if (stepped.contains(i)) continue;
      final j = (i + 1) % 4;
      b.quad(
        at(corner(i, d), h),
        at(corner(j, d), h),
        at(corner(j, d), y),
        at(corner(i, d), y),
        normal: inward(i),
      );
    }
    b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = water;
      b.quad(
        at(corner(0, d), h),
        at(corner(1, d), h),
        at(corner(2, d), h),
        at(corner(3, d), h),
        normal: V3.up,
      );
    });
    b.sunk = sunk;
  }
}
