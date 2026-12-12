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

void _gateAndPalace(MeshBuilder b, SiteLand land, double x, double z) {
  final y = land.surface(x + 150, z);
  b
    ..motion = 9
    ..tex = Tex.wood
    ..color = 0xFF67472F
    ..box(V3(x + 146, y - 3, z - 9), V3(x + 149, y + 12, z + 9), cell: 6);
  b
    ..tex = Tex.rock
    ..color = 0xFFC4A37D;
  for (final side in [-1, 1]) {
    final mid = z + side * 21;
    b
      ..box(
        V3(x + 135, y - 5, mid - 13),
        V3(x + 157, y + 18, mid + 13),
        cell: 8,
      )
      ..box(
        V3(x + 134, y + 17, mid - 14),
        V3(x + 158, y + 19, mid + 14),
        cell: 8,
      );
  }
  b
    ..motion = 0
    ..color = 0xFFDBC59D;
  // Palace wings enclosing a court on the spring side of the mound.
  final base = land.surface(x + 52, z + 60);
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
    final r = 60 + random.nextDouble() * 75;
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
  return land.over(x + 205 * math.cos(angle), z + 375 * math.sin(angle), 0);
}

List<WalkMotion> _jerichoMotions(SiteLand land) {
  final (x, z, _) = land.place('jericho');
  final (hx, hz) = _rahabAt(x, z, 150, 320);
  final start = land.over(hx + 4, hz, 15);
  WalkMotion collapse(int i) {
    final a = i == 8 ? 0.0 : (i + .5) * math.pi / 4;
    final pivot = land.over(x + 150 * math.cos(a), z + 320 * math.sin(a), 0);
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
        return Pose(
          offset: _route(land, angle) - pivot,
          yaw: math.atan2(205 * math.sin(angle), 375 * math.cos(angle)),
        );
      },
    );
  }

  WalkMotion enter(int i) {
    final pivot = land.over(x + 188 + i * 4, z, 0);
    Pose move(double f) =>
        Pose(offset: land.over(pivot.x - 92 * f, z, 0) - pivot);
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
