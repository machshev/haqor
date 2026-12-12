part of 'tabernacle_sites.dart';

// Approximate low points sampled along the SRTM valley (z, x in cubits,
// elevation in metres). Interpolate the grade separately from the bed:
// the raster resolves neither individual bends nor the depth of the water.
const _course = <(double, double, double)>[
  (-37440, -16900, -369),
  (-34840, -17680, -370),
  (-30000, -15600, -372),
  (-24800, -16120, -374),
  (-21840, -16900, -375),
  (-19240, -18500, -377),
  (-16640, -17160, -379),
  (-14040, -17420, -380),
  (-11440, -16380, -381),
  (-8840, -15860, -383),
  (-3640, -15340, -386),
  (0, -15500, -389),
  (4160, -15600, -393),
  (6760, -14560, -397),
  (9360, -14820, -400),
  (10660, -13860, -403),
  (11700, -14040, -405),
  (12480, -13260, -408),
];
V3 _channel(double z) {
  for (var i = 1; i < _course.length; i++) {
    final (end, x1, h1) = _course[i];
    if (z > end && i < _course.length - 1) continue;
    final (start, x0, h0) = _course[i - 1];
    final t = ((z - start) / (end - start)).clamp(0.0, 1.0);
    final bend =
        (110 * math.sin(z / 490) + 38 * math.sin(z / 163)) *
        ((12480 - z) / 1500).clamp(0.0, 1.0);
    return V3(
      x0 + (x1 - x0) * t + bend,
      (h0 + (h1 - h0) * t - moabLand.level) / cubitMetres,
      z,
    );
  }
  throw StateError('Empty Jordan course');
}

SiteLand _moabTerrain() => SiteLand(
  moabLand,
  detail: (x, z, span) {
    final half = span / 2;
    return span > 1040 ||
        (z + half >= 11000 && z - half < 14500 && x - half < 0) ||
        ((x + 33727).abs() < half + 1500 && (z + 10418).abs() < half + 1500) ||
        (z - half < 12500 && (x - _channel(z).x).abs() < span + 900);
  },
  shape: (x, z, y) {
    if (z > 12480) return y;
    final p = _channel(z);
    final weight = ((780 - (x - p.x).abs()) / 260).clamp(0.0, 1.0);
    final depth = 3 - 2.9 * ((z - 11440) / 1040).clamp(0.0, 1.0);
    return y + (p.y - depth - y) * weight;
  },
);

final _rivers = Expando<List<V3>>();
List<V3> _jordan(SiteLand land) => _rivers[land] ??= [
  for (var z = -land.reach; z <= 12480; z += 40) _channel(z),
];

void _river(MeshBuilder b, List<V3> path) {
  // Shared cross sections prevent gaps on the outside of each bend.
  V3 edge(V3 p, double sign) {
    final width =
        13 +
        2 * math.sin(p.z / 130) +
        1.5 * math.sin(p.z / 71) +
        2.2 * math.sin(p.z / 24 + sign * 1.8) +
        18 * ((p.z - 11800) / 680).clamp(0.0, 1.0);
    return p + V3(sign * width, 0, 0);
  }

  final reeds = math.Random(164);
  b.scoped(() {
    for (var i = 1; i < path.length; i++) {
      final a = path[i - 1], c = path[i];
      for (final sign in [-1.0, 1.0]) {
        final u = edge(a, sign), v = edge(c, sign);
        b
          ..color = 0xED507B70
          ..water(a, c, v, 2.8, 2.8, .32)
          ..water(a, v, u, 2.8, .32, .32);
        V3 lip(V3 p) =>
            p +
            V3(
              sign * (5 + 2 * math.sin(p.z / 21)),
              1.3 + .55 * math.sin(p.x / 17),
              0,
            );
        V3 toe(V3 p) => p + V3(sign * 42, -3.5, 0);
        b
          ..tex = Tex.earth
          ..color = 0xFFA99971
          ..quad(u, v, lip(v), lip(u), normal: V3.up)
          ..color = 0xFF788650
          ..quad(lip(u), lip(v), toe(v), toe(u), normal: V3.up);
        // Dense clumps near the low river station, occasional ones upstream.
        if (a.z.abs() < 650 || reeds.nextDouble() < .06) {
          b.scoped(() {
            b
              ..tex = Tex.solid
              ..doubleSided = true;
            final centre = reeds.nextDouble() * .65;
            for (var k = 0; k < 32; k++) {
              final root =
                  u +
                  (v - u) * (centre + reeds.nextDouble() * .35) +
                  V3(sign * reeds.nextDouble() * 2, -.25, 0);
              final tip =
                  root +
                  V3(
                    reeds.nextDouble() - .5,
                    1.2 + reeds.nextDouble() * 2.7,
                    reeds.nextDouble() - .5,
                  );
              b.color = SiteLand.mix(
                0xFF687537,
                0xFFC3AC64,
                reeds.nextDouble(),
              );
              b.tri(root, root + const V3(.16, 0, .25), tip);
            }
          });
        }
      }
    }
  });
}

// Clip each bed triangle at the waterline, retaining the exact shoreline
// even where the terrain quadtree changes resolution. Depth is optical.
void Function(V3, V3, V3) _saltSea(MeshBuilder b, int part) {
  final level = _channel(12480).y;
  return (a, c, d) {
    if (a.y >= level && c.y >= level && d.y >= level) return;
    final wet = <V3>[];
    var prev = d;
    for (final p in [a, c, d]) {
      if ((prev.y < level) != (p.y < level)) {
        wet.add(prev + (p - prev) * ((level - prev.y) / (p.y - prev.y)));
      }
      if (p.y < level) wet.add(p);
      prev = p;
    }
    V3 top(V3 p) => V3(p.x, level, p.z);
    b.scoped(() {
      b
        ..terrain = false
        ..part = part
        ..color = 0xFA286D83;
      for (var i = 2; i < wet.length; i++) {
        final u = wet.first, v = wet[i - 1], w = wet[i];
        b.water(top(u), top(v), top(w), level - u.y, level - v.y, level - w.y);
      }
    });
  };
}

// Local cubits, east and south. Interpretive MB II envelope, starting
// south of the spring gate and returning along the east side. Nigro
// (2020), pp. 196–198, describes the lower town extending south and
// east beyond the mound. These are model coordinates, not survey points.
const _wall = <(double, double)>[
  (200, 160),
  (200, 194),
  (180, 230),
  (147, 264),
  (110, 282),
  (63, 303),
  (10, 308),
  (-46, 309),
  (-88, 297),
  (-116, 268),
  (-135, 219),
  (-140, 176),
  (-157, 117),
  (-168, 66),
  (-164, 10),
  (-151, -49),
  (-146, -118),
  (-130, -184),
  (-108, -241),
  (-72, -285),
  (-32, -312),
  (12, -319),
  (49, -304),
  (82, -270),
  (104, -216),
  (111, -158),
  (129, -112),
  (153, -66),
  (180, -30),
  (200, 16),
  (200, 75),
  (200, 140),
];
const _gate = V3(200, 0, 150);
V3 _corner(int i, [double offset = 0]) {
  final (x, z) = _wall[i % _wall.length];
  final p = V3(x, 0, z);
  V3 normal(int edge) {
    final (ax, az) = _wall[edge % _wall.length];
    final (bx, bz) = _wall[(edge + 1) % _wall.length];
    return V3(bz - az, 0, ax - bx).unit;
  }

  final n = normal(i);
  final bisector = (n + normal(i - 1)).unit;
  return p + bisector * (offset / bisector.dot(n));
}

// Keep dwellings behind the wall, with a lane around the rampart.
final _residentialRim = [
  for (var i = 0; i < _wall.length; i++) _corner(i, -17),
];
bool _insideTown(double x, double z) {
  var inside = false;
  for (var i = 0; i < _wall.length; i++) {
    final a = _residentialRim[i], b = _residentialRim[(i + 1) % _wall.length];
    if ((a.z > z) != (b.z > z) &&
        x < a.x + (z - a.z) * (b.x - a.x) / (b.z - a.z)) {
      inside = !inside;
    }
  }
  return inside;
}

// Walk at constant speed along a parallel path outside the rampart.
final _track = [for (var i = 0; i < _wall.length; i++) _corner(i, 53)];
final _lengths = [
  for (var i = 0; i < _track.length; i++)
    (_track[(i + 1) % _track.length] - _track[i]).length,
];
final _circuitLength = _lengths.reduce((a, b) => a + b);
V3 _along(double angle) {
  var left = (angle / (2 * math.pi) % 1) * _circuitLength;
  for (var i = 0; i < _track.length; i++) {
    if (left <= _lengths[i]) {
      final p = _track[i];
      return p + (_track[(i + 1) % _track.length] - p) * (left / _lengths[i]);
    }
    left -= _lengths[i];
  }
  return _track.first;
}

void _gateAndPalace(MeshBuilder b, SiteLand land, double x, double z) {
  final gate = land.over(x + _gate.x, z + _gate.z, 0);
  b
    ..motion = 9
    ..tex = Tex.wood
    ..color = 0xFF67472F
    ..box(gate + const V3(-4, -4, -10), gate + const V3(0, 12, 10), cell: 5);
  // A1 on a stone foundation with a court to its west, the East Tower
  // below Spring Hill. Their dimensions and upper storeys are inferred.
  for (final (index, motion) in [(4, 2), (30, 8)]) {
    final p = _corner(index);
    final base = land.over(x + p.x, z + p.z, 0);
    b
      ..motion = motion
      ..tex = Tex.rock
      ..color = 0xFF9B896D
      ..box(base + const V3(-17, -5, -15), base + const V3(13, 5, 15), cell: 6)
      ..color = 0xFFC4A37D
      ..box(base + const V3(-16, 5, -14), base + const V3(12, 22, 14), cell: 6);
  }
  b.motion = 0;
  _upperTown(b, land, x, z);
  // Palace wings enclosing a court on the spring side of the mound.
  final base = _summit(land, x, z);
  for (final (west, north, east, south, h)
      in <(double, double, double, double, double)>[
        (20, 29, 36, 91, 14),
        (36, 29, 82, 43, 11),
        (36, 76, 82, 91, 10),
        (69, 43, 82, 54, 9),
        (69, 65, 82, 76, 9),
      ]) {
    b
      ..tex = Tex.rock
      ..color = 0xFFD8BD93
      ..box(
        V3(x + west, base - 8, z + north),
        V3(x + east, base + h, z + south),
        cell: 7,
      )
      ..tex = Tex.earth
      ..color = 0xFFEAD4AA
      ..box(
        V3(x + west - .5, base + h, z + north - .5),
        V3(x + east + .5, base + h + 1, z + south + .5),
        cell: 8,
      );
  }
  final random = math.Random(82);
  for (var i = 0; i < 52; i++) {
    final a = random.nextDouble() * math.pi * 2;
    if (math.cos(a) > .9) continue;
    final r = 120 + random.nextDouble() * 75;
    _palm(
      b,
      land,
      x + (175 + r) * math.cos(a),
      z + (345 + r) * math.sin(a),
      random,
    );
  }
}

const _circuits = 'Around Jericho', _fall = 'The wall falls';
const _ranks = 12;
V3 _route(SiteLand land, double angle) {
  final (x, z, _) = land.place('jericho');
  final p = _along(angle);
  return land.over(x + p.x, z + p.z, 0);
}

List<WalkMotion> _jerichoMotions(SiteLand land) {
  final (x, z, _) = land.place('jericho');
  final (hx, hz) = _rahabAt(x, z);
  final start = land.over(hx + 4, hz, 15);
  WalkMotion collapse(int i) {
    final p = i == 8 ? _gate : _corner(4 * i + 2);
    final a = math.atan2(p.z, p.x);
    final pivot = land.over(x + p.x, z + p.z, 0);
    Pose fall(double t) => Pose(
      offset: V3(0, -(i == 8 ? 20.0 : 11.0) * t, 0),
      axis: V3(math.sin(a), 0, -math.cos(a)),
      angle: .09 * t,
    );
    final end = fall(1);
    return WalkMotion(
      plays: {_fall: 1 + (i % 3) * .13},
      pivot: pivot,
      holds: true,
      pose: (t) => t >= 1 ? end : fall(t * t),
    );
  }

  WalkMotion spy(int i) {
    final out = land.over(hx + 55, hz - i * 8, 0);
    final end = Pose(offset: out - start);
    return WalkMotion(
      plays: {'The house upon the wall': i * 4.0},
      pivot: start,
      holds: true,
      pose: (t) {
        if (i == 1 && t == 0) return Pose.gone;
        if (t >= 10) return end;
        if (t < 4) return Pose(offset: V3(0, -11 * t / 4, 0));
        final f = (t - 4) / 6;
        return Pose(
          offset:
              land.over(
                hx + 4 + 51 * f,
                hz - i * 8 * f,
                4 * math.max(0.0, 1 - 3 * f),
              ) -
              start,
        );
      },
    );
  }

  WalkMotion rank(int i) {
    final a = -i * .026;
    final pivot = _route(land, a);

    return WalkMotion(
      plays: const {_circuits: 0},
      pivot: pivot,
      holds: true,
      pose: (t) {
        if (t >= 39) return Pose.rest;
        final day = (t / 3).floor();
        final phase = (t % 3) / (day < 6 ? 2.55 : 3);
        final angle = a + 2 * math.pi * phase.clamp(0.0, 1.0);
        final tangent = _along(angle + .015) - _along(angle - .015);
        return Pose(
          offset: _route(land, angle) - pivot,
          yaw: math.atan2(-tangent.x, tangent.z),
        );
      },
    );
  }

  WalkMotion enter(int i) {
    final pivot = land.over(x + _gate.x + 38 + i * 4, z + _gate.z, 0);
    Pose move(double f) =>
        Pose(offset: land.over(pivot.x - 92 * f, pivot.z, 0) - pivot);
    final end = move(1);
    return WalkMotion(
      plays: {_fall: 2.4 + i * .14},
      pivot: pivot,
      holds: true,
      pose: (t) => t >= 8 ? end : move(t / 8),
    );
  }

  return [
    for (var i = 0; i < 9; i++) collapse(i),
    for (var i = 0; i < 2; i++) spy(i),
    for (var i = 0; i < _ranks; i++) rank(i),
    for (var i = 0; i < _ranks; i++) enter(i),
  ];
}

void _actors(MeshBuilder b, TabernacleSite m) {
  for (var i = 9; i < m.motions.length; i++) {
    final spy = i < 11, entry = i >= 11 + _ranks;
    final pivot = m.motions[i].pivot;
    if (i == 11 + _ranks ~/ 2) {
      b.scoped(() {
        b
          ..motion = i + 1
          ..part = m.partIndex('procession')
          ..origin = pivot
          ..yaw = math.pi / 2
          ..tex = Tex.solid;
        // Local +x turns south. Cancel the vessel builder's x offset before rotation.
        b.origin = pivot + const V3(-25, 0, 25);
        HolyVessels.ark(b, const V3(0, 2.2, 0));
        HolyVessels.kapporet(b, const V3(0, 2.2, 0));
        for (final dx in [-1.2, 1.2]) {
          for (final dz in [-2.7, 2.7]) {
            b.origin = pivot + V3(dx, 0, dz);
            figure(b, robe: FigureColor.snow, cloth: FigureColor.cloths.first);
          }
        }
      });
      continue;
    }
    for (var j = spy ? 0 : -1; j <= (spy ? 0 : 1); j++) {
      b.scoped(() {
        b
          ..part = m.partIndex(
            spy
                ? 'spies'
                : entry
                ? 'entry'
                : 'procession',
          )
          ..motion = i + 1
          ..origin = pivot + (entry ? V3(0, 0, j * 3.0) : V3(j * 3.0, 0, 0))
          ..yaw = spy
              ? 0
              : entry
              ? math.pi
              : math.pi / 2;
        figure(
          b,
          robe: FigureColor.robes[(i + j) % 8],
          cloth: FigureColor.cloths[i % 4],
        );
      });
    }
  }
}

// The 136 m DEM cannot resolve the two summits or the saddle between them.
double _summit(SiteLand land, double x, double z) =>
    land.surface(x + 52, z + 60) + 15;

void _upperTown(MeshBuilder b, SiteLand land, double x, double z) {
  final high = _summit(land, x, z);
  // Retained terraces below the palace and the southern sanctuary.
  void terrace(List<(double, double)> rim, double y) {
    final centre = V3(x + rim.first.$1, y, z + rim.first.$2);
    for (var i = 0; i < rim.length; i++) {
      final (ax, az) = rim[i];
      final (bx, bz) = rim[(i + 1) % rim.length];
      final a = V3(x + ax, y, z + az), c = V3(x + bx, y, z + bz);
      b
        ..tex = Tex.rock
        ..color = 0xFFB39B77
        ..doubleSided = true
        ..quad(land.over(a.x, a.z, -1), land.over(c.x, c.z, -1), c, a);
      if (i > 0 && i < rim.length - 1) {
        b
          ..tex = Tex.earth
          ..color = 0xFFD8C39B
          ..tri(centre, a, c, normal: V3.up);
      }
    }
  }

  b.scoped(() {
    terrace([
      (1, -44),
      (59, -35),
      (93, 6),
      (95, 86),
      (69, 105),
      (3, 99),
      (-9, 48),
    ], high);
    final lower = high - 5;
    terrace([
      (-93, 11),
      (-37, -12),
      (-25, 49),
      (-30, 88),
      (-52, 110),
      (-83, 104),
      (-96, 73),
    ], lower);
    // Illustrative temple hall on the second summit and a projecting buttress.
    b
      ..tex = Tex.rock
      ..color = 0xFFE1C89C
      ..box(V3(x - 80, lower, z + 29), V3(x - 48, lower + 14, z + 75), cell: 7)
      ..color = 0xFFAC9473
      ..box(
        V3(x - 63, lower - 14, z + 100),
        V3(x - 51, lower + 1, z + 114),
        cell: 5,
      );
    // Palms around the spring on the east side of the lower town.
    final pool = land.over(x + 139, z + 43, 1.1);
    b.pool(0xEA417F77, () {
      b.quad(
        pool + const V3(-9, 0, -12),
        pool + const V3(-7, 0, 10),
        pool + const V3(8, 0, 12),
        pool + const V3(6, 0, -9),
        normal: V3.up,
      );
    });
    final random = math.Random(25);
    for (var i = 0; i < 13; i++) {
      _palm(
        b,
        land,
        x + (i.isEven ? 113 : 151) + random.nextDouble() * 10,
        z + 12 + random.nextDouble() * 74,
        random,
      );
    }
  });
}
