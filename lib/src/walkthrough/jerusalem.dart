// The lie of the land about the temple: the mount of Olives, the Kidron,
// the Tyropoeon and Hinnom valleys and the hills between, drawn from the
// ground as it is today, smoothed; and on it the city's houses and walls.
// The temples of Solomon and of Herod both stand on it, each placing itself
// with a [JerusalemSite].
//
// The land is laid out in metres east (X) and south (Z) of the middle of
// Herod's mount, along the drawn mount's sides ([mountMetres] gives a place
// on the map in them), in metres above the sea. South of the mount its
// lines are set by the map: Gihon, the pools at Siloam, the Sultan's pool.
// Each hill is a ridge line falling away on either side, each valley a bed
// rising on either side; the land is the highest ridge, cut down by the
// lowest valley.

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
    // Its crest some hundred metres west of Gihon, its point over the
    // tunnel's mouth.
    [
      (-41, -1, 744),
      (-15, 285, 718),
      (-55, 480, 700),
      (-95, 640, 682),
      (-140, 760, 660),
      (-150, 800, 648),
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
      // Past the tombs, then south-west below Gihon and round the point
      // of the ridge, to where the valleys meet below Siloam.
      (248, 128, 668),
      (215, 300, 655),
      (130, 470, 646),
      (88, 543, 640),
      (20, 700, 628),
      (-55, 850, 618),
      (-110, 960, 612),
      (160, 1600, 585),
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
      // Under the mount's west wall and on south, as the stepped street
      // and its drain run, to the pools.
      (-172, 200, 698),
      (-160, 400, 684),
      (-162, 600, 662),
      (-190, 790, 636),
      (-165, 870, 626),
      (-110, 960, 612),
    ],
    slope: .3,
    round: 40,
  ),
  _Line(
    Land.hinnom,
    [
      (-1150, -600, 770),
      (-1080, 0, 745),
      // By the Sultan's pool.
      (-983, 569, 715),
      (-700, 950, 680),
      (-350, 1060, 650),
      (-200, 1010, 628),
      (-110, 960, 612),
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

  bool contains(double x, double z) => x > x0 && x < x1 && z > z0 && z < z1;

  List<(double, double)> get outline => [
    (x0, z0),
    (x1, z0),
    (x1, z1),
    (x0, z1),
  ];

  double distance(double x, double z) {
    final dx = math.max(0.0, math.max(x0 - x, x - x1));
    final dz = math.max(0.0, math.max(z0 - z, z - z1));
    return math.sqrt(dx * dx + dz * dz);
  }
}

/// A way the ground is shaped to, as a street's bed: along [line]
/// (metres), level across for [margin] cubits either side of it, then
/// eased into the land over [blend]; along it the ground follows the
/// land's own lie, smoothed over [smooth] cubits.
class Way {
  const Way(this.line, {this.margin = 36, this.blend = 60, this.smooth = 60});
  final List<(double, double)> line;
  final double margin, blend, smooth;
}

class _WayProfile {
  _WayProfile(JerusalemSite site, this.way) {
    for (final (mx, mz) in way.line) {
      final (x, z) = site.model(mx, mz);
      _pts.add((x, z));
    }
    _ends.add(0);
    for (var i = 0; i + 1 < _pts.length; i++) {
      final dx = _pts[i + 1].$1 - _pts[i].$1, dz = _pts[i + 1].$2 - _pts[i].$2;
      _ends.add(_ends.last + math.sqrt(dx * dx + dz * dz));
    }
    final total = _ends.last, n = (total / _step).ceil();
    final raw = [
      for (var k = 0; k <= n; k++)
        () {
          final (x, z) = _at(math.min(total, k * _step));
          return site.natural(x, z);
        }(),
    ];
    final r = (way.smooth / _step).round();
    for (var k = 0; k <= n; k++) {
      var sum = 0.0;
      for (var m = k - r; m <= k + r; m++) {
        sum += raw[m.clamp(0, n)];
      }
      _ys.add(sum / (2 * r + 1));
    }
  }

  static const _step = 10.0;
  final Way way;
  final _pts = <(double, double)>[];
  final _ends = <double>[];
  final _ys = <double>[];

  (double, double) _at(double s) {
    var i = 0;
    while (i < _pts.length - 2 && s > _ends[i + 1]) {
      i++;
    }
    final t = (s - _ends[i]) / (_ends[i + 1] - _ends[i]);
    return (
      _pts[i].$1 + (_pts[i + 1].$1 - _pts[i].$1) * t,
      _pts[i].$2 + (_pts[i + 1].$2 - _pts[i].$2) * t,
    );
  }

  /// How far the way holds the ground at ([x], [z]), 0 to 1, and the
  /// height it holds it to.
  (double, double) hold(double x, double z) {
    var best = 1e18, at = 0.0;
    for (var i = 0; i + 1 < _pts.length; i++) {
      final (ax, az) = _pts[i];
      final (bx, bz) = _pts[i + 1];
      final dx = bx - ax, dz = bz - az;
      final t = (((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)).clamp(
        0.0,
        1.0,
      );
      final px = ax + dx * t - x, pz = az + dz * t - z;
      final d2 = px * px + pz * pz;
      if (d2 < best) {
        best = d2;
        at = _ends[i] + (_ends[i + 1] - _ends[i]) * t;
      }
    }
    final d = math.sqrt(best);
    final t = ((d - way.margin) / way.blend).clamp(0.0, 1.0);
    final w = 1 - t * t * (3 - 2 * t);
    if (w <= 0) return (0, 0);
    final f = at / _step, k = f.floor().clamp(0, _ys.length - 2);
    return (w, _ys[k] + (_ys[k + 1] - _ys[k]) * (f - k));
  }
}

/// A street as [JerusalemSite.road] laid it.
class Paved {
  Paved._(this._pts, this._ends, this._levels);
  final List<V3> _pts;
  final List<double> _ends;
  final List<(double, double)> _levels;

  /// Its length along its middle, in cubits.
  double get length => _ends.last;

  int _segment(double s) {
    var i = 0;
    while (i < _pts.length - 2 && s > _ends[i + 1]) {
      i++;
    }
    return i;
  }

  /// The way it runs at [s] cubits along it.
  V3 dir(double s) {
    final i = _segment(s);
    return (_pts[i + 1] - _pts[i]).unit;
  }

  /// The middle of its paving at [s] cubits along it.
  V3 at(double s) {
    final i = _segment(s);
    final p = _pts[i] + dir(s) * (s - _ends[i]);
    var y = _levels.first.$2;
    for (final (from, level) in _levels) {
      if (from > s) break;
      y = level;
    }
    return V3(p.x, y, p.z);
  }

  /// The paving's level where it passes nearest ([x], [z]).
  double levelNear(double x, double z) {
    var best = 1e18, s = 0.0;
    for (var i = 0; i + 1 < _pts.length; i++) {
      final a = _pts[i], d = _pts[i + 1] - a;
      final t = (((x - a.x) * d.x + (z - a.z) * d.z) / (d.x * d.x + d.z * d.z))
          .clamp(0.0, 1.0);
      final px = a.x + d.x * t - x, pz = a.z + d.z * t - z;
      if (px * px + pz * pz < best) {
        best = px * px + pz * pz;
        s = _ends[i] + (_ends[i + 1] - _ends[i]) * t;
      }
    }
    return at(s).y;
  }
}

/// The mount as it stands is turned west of north, and the models draw it
/// square: its walls run along x and z. So the land is laid out along the
/// drawn mount's sides, and a place taken from the map is turned with the
/// mount about its middle, by the angle that best lays the four corners of
/// the Haram (from OpenStreetMap) on the drawn mount's: they fall within
/// nine metres of them.
const mountTurn = 7.678 * math.pi / 180;

/// Where the middle of the drawn mount falls on the map, and how far the
/// turned corners' middle lies from it, in metres.
const mountLat = 31.77801, mountLon = 35.23576;
const _turnX = .70, _turnZ = 5.34;
final _turnCos = math.cos(mountTurn), _turnSin = math.sin(mountTurn);

/// Metres east and south of the mount's middle by the map's north, at a
/// latitude and longitude.
(double, double) mapMetres(double lat, double lon) => (
  (lon - mountLon) * 111320 * math.cos(mountLat * math.pi / 180),
  (mountLat - lat) * 110900,
);

/// Metres along the drawn mount's east and south from its middle, from
/// metres east and south by the map's north.
(double, double) toMount(double mx, double mz) => (
  mx * _turnCos - mz * _turnSin + _turnX,
  mx * _turnSin + mz * _turnCos + _turnZ,
);

/// Metres along the drawn mount's east and south from its middle, at a
/// latitude and longitude: where a place on the map falls in the models.
(double, double) mountMetres(double lat, double lon) {
  final (mx, mz) = mapMetres(lat, lon);
  return toMount(mx, mz);
}

/// A house: its middle at the foot, its half-sizes, and its colour.
class House {
  const House(
    this.foot,
    this.halfX,
    this.halfZ,
    this.height,
    this.color, {
    this.court = 0,
    this.upper = -1,
    this.lit = false,
    this.rise = 0,
    this.seed = 0,
  });
  final V3 foot;
  final double halfX, halfZ, height;
  final int color;

  /// The open court in its middle, as a part of the house's breadth each
  /// way; 0 for none.
  final double court;

  /// The corner (0 to 3) with a room built on the roof, or -1.
  final int upper;

  /// Whether a lamp burns in a window by night.
  final bool lit;

  /// How far the ground rises across it: its floor is on the higher side.
  final double rise;
  final int seed;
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
    this.ways = const [],
    this.fine,
    this.holes = const [],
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

  /// The ways the ground is shaped to.
  final List<Way> ways;

  /// Where the land is laid in finer cells, [fineDiv] to a cell each way:
  /// from x0, z0 to x1, z1 in the model's cubits, widened to whole cells.
  /// Within it the ground can follow a street or lie level about a pool.
  final (double, double, double, double)? fine;
  static const fineDiv = 4;

  /// Where the land is cut away, for what is dug into it: each a convex
  /// outline in the model's cubits. The ground about one is to be kept
  /// level by a [Flat], so that its edge is the rim.
  final List<List<(double, double)>> holes;

  late final List<_WayProfile> _ways = [
    for (final w in ways) _WayProfile(this, w),
  ];

  /// Metres east and south of the middle of Herod's mount, along the
  /// drawn mount's sides, from the model's x and z.
  (double, double) metres(double x, double z) =>
      ((x + dx) * cubitMetres, (z + dz) * cubitMetres);

  /// The model's x and z at [mx], [mz] metres.
  (double, double) model(double mx, double mz) =>
      (mx / cubitMetres - dx, mz / cubitMetres - dz);

  /// The model's x and z at a latitude and longitude ([mountMetres]).
  (double, double) at(double lat, double lon) {
    final (mx, mz) = mountMetres(lat, lon);
    return model(mx, mz);
  }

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

  /// The ground's height at ([x], [z]), as the model's y: the land's own,
  /// shaped to the [ways], then to the [flats].
  double height(double x, double z) {
    var n = natural(x, z);
    for (final w in _ways) {
      final (t, wy) = w.hold(x, z);
      if (t > 0) n += (wy - n) * t;
    }
    // Where a flat holds the ground wholly, at its height (the first to,
    // where two do); between flats, toward each the more the nearer its
    // hold is to whole, so the ground eases from one to another.
    var sum = 0.0, level = 0.0, most = 0.0;
    for (final f in flats) {
      final t = ((f.distance(x, z) - f.margin) / f.blend).clamp(0.0, 1.0);
      if (t <= 0) return f.y!;
      if (t >= 1) continue;
      final hold = 1 - t * t * (3 - 2 * t);
      final weight = hold / (1 - hold);
      sum += weight;
      level += weight * f.y!;
      most = math.max(most, hold);
    }
    return sum == 0 ? n : n + (level / sum - n) * most;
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

  /// The cells laid finer, from i0, j0 up to (not with) i1, j1.
  late final (int, int, int, int)? _zone = () {
    final f = fine;
    if (f == null) return null;
    int lo(double v, double g) => ((v - g + landReach) / landCell).floor();
    int hi(double v, double g) => ((v - g + landReach) / landCell).ceil();
    return (
      lo(f.$1, gridX).clamp(0, _cornersN),
      lo(f.$2, gridZ).clamp(0, _cornersN),
      hi(f.$3, gridX).clamp(0, _cornersN),
      hi(f.$4, gridZ).clamp(0, _cornersN),
    );
  }();

  bool _inZone(int i, int j) {
    final z = _zone;
    return z != null && i >= z.$1 && i < z.$3 && j >= z.$2 && j < z.$4;
  }

  /// The ground's [height] at the corners of the finer cells; along the
  /// zone's edge, as the coarse cells beside it have it, so the two meet.
  late final List<double> _fineCorners = () {
    final (i0, j0, i1, j1) = _zone!;
    const div = fineDiv, cell = landCell / fineDiv;
    final ni = (i1 - i0) * div, nj = (j1 - j0) * div;
    final x0 = gridX - landReach + i0 * landCell;
    final z0 = gridZ - landReach + j0 * landCell;
    double coarse(int i, int j) => _corners[i * (_cornersN + 1) + j];
    return [
      for (var i = 0; i <= ni; i++)
        for (var j = 0; j <= nj; j++)
          if (i == 0 || i == ni)
            () {
              final ci = i0 + i ~/ div, cj = j0 + j ~/ div, t = j % div / div;
              return t == 0
                  ? coarse(ci, cj)
                  : coarse(ci, cj) + (coarse(ci, cj + 1) - coarse(ci, cj)) * t;
            }()
          else if (j == 0 || j == nj)
            () {
              final ci = i0 + i ~/ div, cj = j0 + j ~/ div, t = i % div / div;
              return t == 0
                  ? coarse(ci, cj)
                  : coarse(ci, cj) + (coarse(ci + 1, cj) - coarse(ci, cj)) * t;
            }()
          else
            height(x0 + i * cell, z0 + j * cell),
    ];
  }();

  double _fineAt(int i, int j) {
    final (_, j0, _, j1) = _zone!;
    return _fineCorners[i * ((j1 - j0) * fineDiv + 1) + j];
  }

  /// The ground's height at ([x], [z]) as it is drawn, between the corners
  /// of the land's cells: what anything set on the ground stands on.
  double surface(double x, double z) {
    const reach = landReach, cell = landCell;
    final fx = (x - gridX + reach) / cell, fz = (z - gridZ + reach) / cell;
    final i = fx.floor(), j = fz.floor();
    var u = fx - i, v = fz - j;
    double at(int di, int dj) {
      final ci = i + di, cj = j + dj;
      if (ci < 0 || cj < 0 || ci > _cornersN || cj > _cornersN) {
        return height(gridX - reach + ci * cell, gridZ - reach + cj * cell);
      }
      return _corners[ci * (_cornersN + 1) + cj];
    }

    var a = 0.0, bb = 0.0, c = 0.0, d = 0.0;
    if (_inZone(i, j)) {
      final (i0, j0, _, _) = _zone!;
      final gx = (fx - i0) * fineDiv, gz = (fz - j0) * fineDiv;
      final fi = gx.floor(), fj = gz.floor();
      u = gx - fi;
      v = gz - fj;
      a = _fineAt(fi, fj);
      bb = _fineAt(fi + 1, fj);
      c = _fineAt(fi + 1, fj + 1);
      d = _fineAt(fi, fj + 1);
    } else {
      a = at(0, 0);
      bb = at(1, 0);
      c = at(1, 1);
      d = at(0, 1);
    }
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
  /// of [landCell] (finer within [fine]), each triangle named as [partOf]
  /// its part of the land says, and cut away over the [holes]. [b]'s layer
  /// and part are used for what [partOf] leaves unnamed. Where [trodden]
  /// says, the ground is bare trodden earth, as between a city's houses.
  void land(
    MeshBuilder b,
    int? Function(Land) partOf, {
    bool Function(double x, double z)? trodden,
    List<List<(double, double)>>? openings,
  }) {
    const reach = landReach, cell = landCell;
    final n = _cornersN;
    double h(int i, int j) => _corners[i * (n + 1) + j];
    V3 at(int i, int j) =>
        V3(gridX - reach + i * cell, h(i, j), gridZ - reach + j * cell);
    final cuts = openings ?? holes;
    final bounds = [
      for (final hole in cuts)
        (
          hole.map((p) => p.$1).reduce(math.min),
          hole.map((p) => p.$2).reduce(math.min),
          hole.map((p) => p.$1).reduce(math.max),
          hole.map((p) => p.$2).reduce(math.max),
        ),
    ];
    b.scoped(() {
      final fallback = b.part;
      b
        ..terrain = true
        ..tex = Tex.rock;
      // A triangle of the cell from ([ox], [oz]), [size] across, whose
      // picture lies once over the cell.
      void face(
        V3 p,
        V3 q,
        V3 r,
        int i,
        int j,
        double ox,
        double oz,
        double size,
      ) {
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
        final worn = trodden != null && trodden(c.x, c.z);
        final held = worn ? 1.0 : _held(c.x, c.z).$1;
        color = _mix(color, 0xFFF0E8D8, held * .8);
        // The hill country's red earth and stones on the level, bare
        // limestone where it is steep, and trodden earth about the courts.
        b.tex = nrm.y < (worn ? .8 : .95)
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
        // The picture turned and flipped cell by cell, so that no pattern
        // shows over many cells.
        final turn = (_hash(i, j, 23) * 8).floor();
        (double, double) uv(V3 a) {
          var u = (a.x - ox) / size, v = (a.z - oz) / size;
          if (turn & 1 != 0) u = 1 - u;
          if (turn & 2 != 0) v = 1 - v;
          return turn & 4 != 0 ? (v, u) : (u, v);
        }

        void emit(V3 p, V3 q, V3 r) {
          // Wound as seen from above, whichever way it came.
          if ((q - p).cross(r - p).y < 0) {
            final t = q;
            q = r;
            r = t;
          }
          b.tri(p, q, r, normal: nrm, ua: uv(p), ub: uv(q), uc: uv(r));
        }

        final lox = math.min(p.x, math.min(q.x, r.x));
        final hix = math.max(p.x, math.max(q.x, r.x));
        final loz = math.min(p.z, math.min(q.z, r.z));
        final hiz = math.max(p.z, math.max(q.z, r.z));
        var pieces = [
          [p, q, r],
        ];
        for (final (k, hole) in cuts.indexed) {
          final (x0, z0, x1, z1) = bounds[k];
          if (hix <= x0 || lox >= x1 || hiz <= z0 || loz >= z1) continue;
          pieces = [for (final piece in pieces) ..._without(piece, hole)];
        }
        for (final piece in pieces) {
          for (var k = 1; k + 1 < piece.length; k++) {
            emit(piece[0], piece[k], piece[k + 1]);
          }
        }
      }

      // A cell of corners [a], [bb], [c], [d] going round, split along
      // the shorter diagonal in height, to follow ridges.
      void square(V3 a, V3 bb, V3 c, V3 d, int i, int j, double size) {
        if ((a.y - c.y).abs() <= (bb.y - d.y).abs()) {
          face(a, c, bb, i, j, a.x, a.z, size);
          face(a, d, c, i, j, a.x, a.z, size);
        } else {
          face(a, d, bb, i, j, a.x, a.z, size);
          face(bb, d, c, i, j, a.x, a.z, size);
        }
      }

      for (var i = 0; i < n; i++) {
        for (var j = 0; j < n; j++) {
          if (_inZone(i, j)) {
            final (i0, j0, _, _) = _zone!;
            const div = fineDiv, fc = cell / div;
            final fi0 = (i - i0) * div, fj0 = (j - j0) * div;
            final x0 = gridX - reach + i * cell, z0 = gridZ - reach + j * cell;
            V3 f(int di, int dj) =>
                V3(x0 + di * fc, _fineAt(fi0 + di, fj0 + dj), z0 + dj * fc);
            for (var di = 0; di < div; di++) {
              for (var dj = 0; dj < div; dj++) {
                square(
                  f(di, dj),
                  f(di + 1, dj),
                  f(di + 1, dj + 1),
                  f(di, dj + 1),
                  fi0 + di,
                  fj0 + dj,
                  fc,
                );
              }
            }
            continue;
          }
          final a = at(i, j), bb = at(i + 1, j);
          final c = at(i + 1, j + 1), d = at(i, j + 1);
          final beside = [
            _inZone(i, j - 1),
            _inZone(i + 1, j),
            _inZone(i, j + 1),
            _inZone(i - 1, j),
          ];
          if (!beside.contains(true)) {
            square(a, bb, c, d, i, j, cell);
            continue;
          }
          // Beside the finer cells: a fan about the middle, which lies on
          // the diagonal the cell would be cut along, so the ground is as
          // [surface] has it, with a corner wherever a finer cell has one.
          final split = (a.y - c.y).abs() <= (bb.y - d.y).abs();
          final mid = V3(
            (a.x + c.x) / 2,
            split ? (a.y + c.y) / 2 : (bb.y + d.y) / 2,
            (a.z + c.z) / 2,
          );
          final round = [a, bb, c, d];
          final rim = <V3>[];
          for (var s = 0; s < 4; s++) {
            final p = round[s], q = round[(s + 1) % 4];
            final cuts = beside[s] ? fineDiv : 1;
            for (var k = 0; k < cuts; k++) {
              rim.add(p + (q - p) * (k / cuts));
            }
          }
          for (var k = 0; k < rim.length; k++) {
            face(mid, rim[k], rim[(k + 1) % rim.length], i, j, a.x, a.z, cell);
          }
        }
      }
    });
  }

  /// Walls round [outline] (the model's cubits, going round) between the
  /// level [y] and the ground as it is drawn: what a platform built at [y]
  /// over a [holes] outline stands on where the land is lower, and what
  /// holds the land back where it is higher. Each faces the open side.
  void skirt(MeshBuilder b, List<(double, double)> outline, double y) {
    for (var k = 0; k < outline.length; k++) {
      final (ax, az) = outline[k];
      final (bx, bz) = outline[(k + 1) % outline.length];
      final a = V3(ax, 0, az), along = V3(bx - ax, 0, bz - az);
      final steps = math.max(1, (along.length / 6).ceil());
      // Outward for an outline going round as [holes] are given,
      // north-west, north-east, south-east, south-west.
      final out = V3(along.z, 0, -along.x).unit;
      for (var i = 0; i < steps; i++) {
        final p = a + along * (i / steps), q = a + along * ((i + 1) / steps);
        final gp = surface(p.x, p.z), gq = surface(q.x, q.z);
        if ((gp - y).abs() < .02 && (gq - y).abs() < .02) continue;
        // Below the platform a foundation, a little into the ground;
        // above it a wall holding the land.
        final lower = math.min(gp, gq) < y;
        final lo = lower ? math.min(gp, gq) - 1 : y;
        final hi = lower ? y : math.max(gp, gq);
        b.quad(
          V3(p.x, lo, p.z),
          V3(q.x, lo, q.z),
          V3(q.x, hi, q.z),
          V3(p.x, hi, p.z),
          normal: lower ? out : -out,
        );
        if (!lower || math.max(gp, gq) <= y) continue;
        b.quad(
          V3(p.x, y, p.z),
          V3(q.x, y, q.z),
          V3(q.x, math.max(gp, gq), q.z),
          V3(p.x, math.max(gp, gq), p.z),
          normal: -out,
        );
      }
    }
  }

  /// What is left of the level-sided [piece] (going round) outside the
  /// convex [hole], in pieces each convex.
  static List<List<V3>> _without(List<V3> piece, List<(double, double)> hole) {
    // Which way round the hole goes.
    var area = 0.0;
    for (var k = 0; k < hole.length; k++) {
      final (ax, az) = hole[k];
      final (bx, bz) = hole[(k + 1) % hole.length];
      area += ax * bz - bx * az;
    }
    final sign = area > 0 ? 1.0 : -1.0;
    final out = <List<V3>>[];
    var rest = piece;
    for (var k = 0; k < hole.length && rest.length >= 3; k++) {
      final (ax, az) = hole[k];
      final (bx, bz) = hole[(k + 1) % hole.length];
      // Positive within the hole's side.
      double side(V3 p) =>
          sign * ((bx - ax) * (p.z - az) - (bz - az) * (p.x - ax));
      List<V3> keep(bool inside) {
        final kept = <V3>[];
        for (var m = 0; m < rest.length; m++) {
          final p = rest[m], q = rest[(m + 1) % rest.length];
          final sp = side(p), sq = side(q);
          final pin = inside ? sp >= 0 : sp <= 0;
          final qin = inside ? sq >= 0 : sq <= 0;
          if (pin) kept.add(p);
          if (pin != qin && sp != sq) kept.add(p + (q - p) * (sp / (sp - sq)));
        }
        return kept;
      }

      final outside = keep(false);
      if (_area(outside) > 1e-6) out.add(outside);
      rest = keep(true);
    }
    // What is left lies within every side: in the hole.
    return out;
  }

  static double _area(List<V3> p) {
    var a = 0.0;
    for (var k = 0; k < p.length; k++) {
      final q = p[(k + 1) % p.length];
      a += p[k].x * q.z - q.x * p[k].z;
    }
    return a.abs() / 2;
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
    bool roofed = true,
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
    if (!roofed) return;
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

  /// Houses built close in rows inside [outline] (metres), as a city's are:
  /// each row a street's breadth ([lane]) from the next, its houses wall
  /// to wall with an alley here and there, about [size] cubits each way.
  /// Those of thirty cubits and more are of two storeys, and [courts] of
  /// them (0 to 1) are built round an open court; the smaller are of one
  /// storey or two. None stands where the ground rises more than [steep]
  /// across it, or where [skip] says.
  List<House> blocks(
    List<(double, double)> outline, {
    double size = 24,
    double lane = 5,
    int seed = 1,
    double courts = 0,
    double steep = 9,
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
    final big = size >= 30;
    var z = minZ;
    for (var j = 0; z < maxZ; j++) {
      final depth = size * (.85 + _hash(j, 0, seed) * .3);
      final z0 = z, z1 = z + depth;
      z = z1 + lane;
      var x = minX - _hash(j, 1, seed) * size;
      for (var i = 0; x < maxX; i++) {
        double h(int k) => _hash(i, j, seed + k);
        final x0 = x, x1 = x + size * (.75 + h(1) * .5);
        x = x1 + (h(2) < .3 ? lane * .8 : 0);
        // Here and there an open yard.
        if (h(3) < .06) continue;
        final cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
        final at = [(x0, z0), (x1, z0), (x1, z1), (x0, z1), (cx, cz)];
        if (at.any(
          (p) =>
              !inside(p.$1, p.$2, outline) ||
              (skip != null && skip(p.$1, p.$2)),
        )) {
          continue;
        }
        final ys = [for (final p in at) surface(p.$1, p.$2)];
        final lo = ys.reduce(math.min), hi = ys.reduce(math.max);
        if (hi - lo > steep) continue;
        final walls = big || h(4) > .45 ? 12 + h(5) * 3 : 7.5 + h(5) * 1.5;
        out.add(
          House(
            V3(cx, lo - 1, cz),
            (x1 - x0) / 2,
            (z1 - z0) / 2,
            hi - lo + 1 + walls,
            colors[(h(6) * colors.length).floor()],
            court: big && h(7) < courts ? .3 + h(8) * .08 : 0,
            upper: h(9) < .4 ? (h(10) * 4).floor() : -1,
            lit: h(11) < .55,
            rise: hi - lo,
            seed: (h(12) * 0xFFFF).floor(),
          ),
        );
      }
    }
    return out;
  }

  /// A house about ([x], [z]) of the half-sizes given, its walls [walls]
  /// cubits high above the terrace it stands on, set on the ground as
  /// [blocks] sets its houses.
  House houseAt(
    double x,
    double z,
    double halfX,
    double halfZ,
    double walls, {
    int color = 0xFFEDE6D6,
    double court = 0,
    int upper = -1,
    bool lit = false,
    int seed = 0,
  }) {
    final ys = [
      for (final (dx, dz) in [(-1, -1), (1, -1), (1, 1), (-1, 1), (0, 0)])
        surface(x + dx * halfX, z + dz * halfZ),
    ];
    final lo = ys.reduce(math.min), hi = ys.reduce(math.max);
    return House(
      V3(x, lo - 1, z),
      halfX,
      halfZ,
      hi - lo + 1 + walls,
      color,
      court: court,
      upper: upper,
      lit: lit,
      rise: hi - lo,
      seed: seed,
    );
  }

  /// How high a house's wall stands above its roof, as a battlement for
  /// the roof (Deuteronomy 22:8).
  static const parapet = 1.2;

  /// Builds [house] as a house of the city: its walls of coursed limestone
  /// with small windows high up, rising from the ground as it is drawn;
  /// its roof flat and plastered, within a parapet; its court, if it has
  /// one, open to the sky; and a room on the roof at one corner, if it has
  /// one. Where it is lit, a lamp's glow is laid in a window or two on
  /// [lampLayer], for a model to show by night.
  void house(MeshBuilder b, House house, {int? lampLayer}) {
    const cell = 12.0;
    final top = house.foot.y + house.height, roof = top - parapet;
    final m = V3(house.foot.x, 0, house.foot.z);
    final ax = V3(house.halfX, 0, 0), az = V3(0, 0, house.halfZ);
    V3 at(V3 p, double y) => V3(p.x, y, p.z);
    b.scoped(() {
      final round = [m - ax - az, m + ax - az, m + ax + az, m - ax + az];
      // It stands on a terrace, built up level with the ground on its
      // higher side: a retaining wall of plain stone from the ground as
      // it is drawn, so that no window is cut off by the slope.
      final floor = house.foot.y + 1 + house.rise;
      b
        ..color = _mix(house.color, 0xFF8A7C66, .22)
        ..tex = Tex.houseStone;
      groundedBox(b, m, ax, az, floor, roofed: false);
      // The walls above it, the picture laid from the top down, so the
      // window is as high in each.
      b
        ..color = house.color
        ..tex = Tex.houseWall;
      for (var s = 0; s < 4; s++) {
        final p = round[s], q = round[(s + 1) % 4];
        final out = ((p + q) * .5 - m).unit;
        final steps = math.max(1, ((q - p).length / cell).ceil());
        for (var i = 0; i < steps; i++) {
          final l = p + (q - p) * (i / steps);
          final r = p + (q - p) * ((i + 1) / steps);
          for (var hi = top; hi > floor; hi -= cell) {
            final lo = math.max(hi - cell, floor), v = (hi - lo) / cell;
            b.tri(
              at(l, lo),
              at(r, lo),
              at(r, hi),
              normal: out,
              ua: (0, v),
              ub: (1, v),
              uc: (1, 0),
            );
            b.tri(
              at(l, lo),
              at(r, hi),
              at(l, hi),
              normal: out,
              ua: (0, v),
              ub: (1, 0),
              uc: (0, 0),
            );
          }
        }
      }
      // The parapet's inner face.
      for (var s = 0; s < 4; s++) {
        final p = round[s], q = round[(s + 1) % 4];
        b.tex = Tex.plaster;
        b.quad(
          at(q, top),
          at(p, top),
          at(p, roof),
          at(q, roof),
          normal: (m - (p + q) * .5).unit,
        );
      }
      if (house.court == 0) {
        b.quad(
          at(round[3], roof),
          at(round[2], roof),
          at(round[1], roof),
          at(round[0], roof),
          normal: V3.up,
        );
      } else {
        // The roof round the court, the court's walls and its paved floor.
        final inner = [for (final p in round) m + (p - m) * house.court];
        for (var s = 0; s < 4; s++) {
          final p = round[s], q = round[(s + 1) % 4];
          final pi = inner[s], qi = inner[(s + 1) % 4];
          b.tex = Tex.plaster;
          b.quad(
            at(p, roof),
            at(pi, roof),
            at(qi, roof),
            at(q, roof),
            normal: V3.up,
          );
          b.tex = Tex.houseWall;
          b.quad(
            at(qi, roof),
            at(pi, roof),
            at(pi, floor),
            at(qi, floor),
            normal: ((pi + qi) * .5 - m).unit * -1,
          );
        }
        b.tex = Tex.paving;
        b.quad(
          at(inner[3], floor),
          at(inner[2], floor),
          at(inner[1], floor),
          at(inner[0], floor),
          normal: V3.up,
        );
      }
      if (house.upper >= 0) {
        // The room on the roof, in one corner.
        final c = round[house.upper];
        final toward = m - c;
        final lo = V3(
          math.min(c.x, c.x + toward.x * .8),
          roof,
          math.min(c.z, c.z + toward.z * .8),
        );
        final hi = V3(
          math.max(c.x, c.x + toward.x * .8),
          top + 4.5,
          math.max(c.z, c.z + toward.z * .8),
        );
        b.tex = Tex.houseStone;
        b.box(lo, hi, cell: 6, open: const {'bottom'});
      }
      if (!house.lit || lampLayer == null) return;
      // The lamp's glow, in the window of the texture: the middle cell of
      // one wall or two.
      b
        ..layer = lampLayer
        ..tex = Tex.lamplight
        ..color = 0xFFFFB866
        ..emissive = true;
      for (final s in {house.seed % 4, (house.seed >> 2) % 4}) {
        final p = round[s], q = round[(s + 1) % 4];
        final out = ((p + q) * .5 - m).unit;
        final steps = math.max(1, ((q - p).length / cell).ceil());
        final i = steps ~/ 2;
        V3 along(double u) => p + (q - p) * ((i + u) / steps) + out * .08;
        const u0 = .453, u1 = .547, v0 = .30, v1 = .45;
        final sill = top - v1 * cell;
        if (sill < surface(along(.5).x, along(.5).z) + 2) continue;
        b.quad(
          at(along(u0), top - v0 * cell),
          at(along(u1), top - v0 * cell),
          at(along(u1), sill),
          at(along(u0), sill),
          normal: out,
        );
        // And its glow on the wall about the window, which the GPU
        // renderer lays over the wall as light (the Dart renderer leaves
        // out what is marked so, double-sided).
        final mid = along(.5) + out * .2;
        final side = (q - p).unit * math.min(3.2, (q - p).length * .4);
        final y = top - (v0 + v1) / 2 * cell;
        b.doubleSided = true;
        b.quad(
          at(mid - side, y + 3.2),
          at(mid + side, y + 3.2),
          at(mid + side, y - 3.2),
          at(mid - side, y - 3.2),
          normal: out,
        );
        b.doubleSided = false;
      }
    });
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
  /// [landing]). It begins at the level [from] and ends at [to], where
  /// those are given, to meet the paving it leaves and comes to. Gives back
  /// where it was laid, for what stands along it.
  Paved road(
    MeshBuilder b,
    List<(double, double)> line, {
    double width = 15,
    double tread = .9,
    double rise = .35,
    double landing = 2,
    double kerb = 5,
    double? from,
    double? to,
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
      for (final e in [p - half, p - half * .5, p + half * .5, p + half]) {
        y = math.max(y, surface(e.x, e.z));
      }
      return y + .5;
    }

    // A level stretch from [s0] to [s1], cut at the bends.
    final levels = <(double, double)>[];
    void flat(double s0, double s1, double y) {
      levels.add((s0, y));
      var a = s0;
      while (a < s1 - 1e-6) {
        final i = segment(a + 1e-6);
        final c = math.min(s1, ends[i + 1]);
        final half = dirOf(i).cross(V3.up).unit * (width / 2);
        final p0 = at(a) + V3(0, y, 0);
        // Run a little past a bend, so the turn has no gap.
        final p1 = at(c) + dirOf(i) * (c < s1 ? width / 2 : 0) + V3(0, y, 0);
        b.quad(p0 - half, p0 + half, p1 + half, p1 - half, normal: V3.up);
        // Its edges go down into the ground, so it nowhere hangs over a
        // slope.
        final down = V3(0, -kerb, 0);
        final out = half.unit;
        b
          ..quad(
            p0 + half + down,
            p1 + half + down,
            p1 + half,
            p0 + half,
            normal: out,
          )
          ..quad(
            p1 - half + down,
            p0 - half + down,
            p0 - half,
            p1 - half,
            normal: -out,
          );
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

    var y = from ?? ground(0), s = 0.0, begun = 0.0, since = landing;
    const ds = .5;
    // The steps that bring it to [to] at its end.
    double last() =>
        to == null ? 0 : ((to - y).abs() / (2 * rise)).ceil() * tread;
    while (s + 2 * tread < total - last()) {
      final lag = ground(s + tread) - y;
      // Steeper ground shortens the landings, but never below one cubit.
      final need = lag.abs() > 6 * rise ? 1.0 : landing;
      // Up as soon as the ground ahead comes above the paving, so that it
      // never lies under the ground; down once the ground has fallen two
      // steps below.
      // Level for a landing's length from the paving it leaves.
      final leaving = from != null && s < landing;
      if (!leaving &&
          ((since >= need && (lag > 0 || lag <= -2 * rise)) ||
              lag > rise ||
              lag < -4 * rise)) {
        flat(begun, s, y);
        // Where the ground climbs fast, a stair of steps twice as high.
        final d = lag > 0
            ? (lag > 2 * rise ? 2 * rise : rise)
            : (lag < -6 * rise ? -2 * rise : -rise);
        for (var k = 0; k < 2; k++) {
          riser(s, y, y + d);
          y += d;
          flat(s, s + tread, y);
          s += tread;
        }
        begun = s;
        since = 0;
      } else {
        s += ds;
        since += ds;
      }
    }
    if (to != null && (to - y).abs() > .01) {
      final n = ((to - y).abs() / (2 * rise)).ceil();
      final d = (to - y) / n;
      s = total - n * tread;
      flat(begun, s, y);
      for (var k = 0; k < n; k++) {
        riser(s, y, y + d);
        y += d;
        if (k < n - 1) flat(s, s + tread, y);
        s += tread;
      }
      begun = total - tread;
    }
    flat(begun, total, y);
    return Paved._(pts, ends, levels);
  }

  /// A number from 0 to 1 fixed by [i], [j] and [seed], for scattering.
  static double chance(int i, int j, int seed) => _hash(i, j, seed);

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
    bool cut = false,
  }) {
    // Below the land, unless that is [cut] away for it
    // ([JerusalemSite.holes]).
    final sunk = b.sunk;
    b.sunk = !cut;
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
    b.pool(water, () {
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
  /// down in [flights] groups of steps of [tread] by [rise],
  /// with a [landing] at the head of each flight after the first; the other
  /// sides stand as walls. Water fills the floor.
  static void flightPool(
    MeshBuilder b,
    List<V3> corners,
    double y, {
    Set<int> stepped = const {0, 1, 3},
    List<int> flights = const [5, 5, 5],
    int spans = 1,
    double tread = 1,
    double rise = .5,
    double landing = 4,
    int water = 0xFF7FA9D4,
    bool cut = false,
    int? dryBed,
  }) {
    // Below the land, unless that is [cut] away for it.
    final sunk = b.sunk;
    b.sunk = !cut;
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
    // Shorter spans keep the plaster texture and depth sorting local at
    // eye level. Interpolate both edges as a tread can be trapezoidal.
    void strip(V3 a, V3 c, V3 e, V3 g, {required V3 normal}) {
      for (var k = 0; k < spans; k++) {
        final lo = k / spans, hi = (k + 1) / spans;
        b.quad(
          lerp3(a, c, lo),
          lerp3(a, c, hi),
          lerp3(g, e, hi),
          lerp3(g, e, lo),
          normal: normal,
        );
      }
    }

    var d = 0.0, h = y;
    for (var f = 0; f < flights.length; f++) {
      for (var k = 0; k < flights[f]; k++) {
        final w = k == 0 && f > 0 ? landing : tread;
        final d1 = d + w;
        for (final i in stepped) {
          final j = (i + 1) % 4;
          strip(
            at(corner(i, d), h),
            at(corner(j, d), h),
            at(corner(j, d1), h),
            at(corner(i, d1), h),
            normal: V3.up,
          );
          strip(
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
      strip(
        at(corner(i, d), h),
        at(corner(j, d), h),
        at(corner(j, d), y),
        at(corner(i, d), y),
        normal: inward(i),
      );
    }
    void floor() {
      // In small pieces, so that the Dart renderer, which leaves out or
      // keeps a whole triangle, hides what the bank before it hides.
      const n = 6;
      final rows = stepped.contains(3) ? math.max(spans, n) : n;
      final c0 = corner(0, d), c1 = corner(1, d);
      final c2 = corner(2, d), c3 = corner(3, d);
      V3 p(int i, int j) {
        final north = c0 + (c1 - c0) * (i / n),
            south = c3 + (c2 - c3) * (i / n);
        return at(north + (south - north) * (j / rows), h);
      }

      for (var i = 0; i < n; i++) {
        for (var j = 0; j < rows; j++) {
          b.quad(
            p(i, j),
            p(i + 1, j),
            p(i + 1, j + 1),
            p(i, j + 1),
            normal: V3.up,
          );
        }
      }
    }

    if (dryBed == null) {
      b.pool(water, floor);
    } else {
      b.scoped(() {
        b.tex = Tex.solid;
        b.color = dryBed;
        floor();
      });
    }
    b.sunk = sunk;
  }
}
