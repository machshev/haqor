// Shapes the temples share: flights of steps, walls with real openings, and
// the colours of their stone and metals.

import 'dart:math' as math;

import 'scene.dart';

abstract final class TempleColor {
  static const gold = 0xFFE3B649;
  static const bronze = 0xFFB27A42;
  static const stone = 0xFFEDE4D2;
  static const cedar = 0xFF9A6B3F;
  static const white = 0xFFFFFFFF;
  static const water = 0xFF7FA9D4;
  static const ember = 0xFFFF8A2E;
}

/// A flight of [count] steps of [rise] by [run], [width] across, its foot's
/// middle at [foot], going up toward [dir] (level, unit). Only the faces
/// that can be seen are built: treads, risers and the two sides. With
/// [end], the face under the top step closes the hollow beneath: not for a
/// flight going down into the ground.
void stairs(
  MeshBuilder b,
  V3 foot,
  V3 dir,
  double width,
  int count, {
  double rise = .5,
  double run = 1,
  bool sides = true,
  bool end = true,
  double piece = 12,
}) {
  final across = dir.cross(V3.up).unit * (width / 2);
  // Broad flights are cut across, so each piece sorts against what is
  // near it.
  final pieces = math.max(1, (width / piece).ceil());
  for (var k = 0; k < count; k++) {
    final y0 = k * rise, y1 = (k + 1) * rise;
    final d0 = dir * (k * run), d1 = dir * ((k + 1) * run);
    final p = foot + d0;
    for (var i = 0; i < pieces; i++) {
      final l = -across + across * (2 * i / pieces);
      final r = -across + across * (2 * (i + 1) / pieces);
      // The riser, facing back down the flight, and the tread.
      b.quad(
        p + l + V3(0, y0, 0),
        p + r + V3(0, y0, 0),
        p + r + V3(0, y1, 0),
        p + l + V3(0, y1, 0),
        normal: -dir,
      );
      b.quad(
        p + l + V3(0, y1, 0),
        p + r + V3(0, y1, 0),
        foot + d1 + r + V3(0, y1, 0),
        foot + d1 + l + V3(0, y1, 0),
        normal: V3.up,
      );
    }
    if (!sides) continue;
    for (final s in [-1.0, 1.0]) {
      final e = across * s;
      b.quad(
        foot + d0 + e,
        foot + d1 + e,
        foot + d1 + e + V3(0, y1, 0),
        foot + d0 + e + V3(0, y1, 0),
        normal: across.unit * s,
      );
    }
  }
  // The end under the top step, so the hollow under the flight is not
  // seen through from behind.
  if (end && count > 0) {
    final e = foot + dir * (count * run);
    b.quad(
      e + across,
      e - across,
      e - across + V3(0, count * rise, 0),
      e + across + V3(0, count * rise, 0),
      normal: dir,
    );
  }
}

/// A straight wall from [min] to [max], axis-aligned, its faces cut into
/// cells; [open] leaves out faces as [MeshBuilder.box] does. The bottom is
/// always left out, the wall standing on something.
void wall(
  MeshBuilder b,
  V3 min,
  V3 max, {
  Set<String> open = const {},
  double cell = 3,
}) => b.box(min, max, cell: cell, open: {'bottom', ...open});

/// A thin chain hanging from [a] to [b], sagging [sag] at its middle.
void festoon(MeshBuilder b, V3 a, V3 c, double sag, double r) {
  const steps = 8;
  final points = <V3>[];
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    final drop = sag * math.sin(t * math.pi);
    points.add(lerp3(a, c, t) - V3(0, drop, 0));
  }
  for (var i = 0; i + 1 < points.length; i++) {
    b.cylinder(points[i], points[i + 1], r, segments: 4, caps: false);
  }
}

/// A standing ox [length] long facing [facing] (level, unit), its feet at
/// [at]: the oxen under the sea (1 Kings 7:25).
void ox(MeshBuilder b, V3 at, V3 facing, {double length = 2.4}) {
  final f = facing.unit, s = f.cross(V3.up).unit;
  final l = length, h = l * .55;
  final body = at + V3(0, h * .62, 0);
  b.frameBox(body, f * (l * .38), V3(0, h * .24, 0), s * (l * .17), cell: 9);
  for (final along in [-.3, .3]) {
    for (final side in [-.12, .12]) {
      final top = at + f * (l * along) + s * (l * side) + V3(0, h * .42, 0);
      b.cylinder(top, V3(top.x, at.y, top.z), l * .045, segments: 5);
    }
  }
  final neck = body + f * (l * .38) + V3(0, h * .08, 0);
  final head = neck + f * (l * .14) + V3(0, -h * .05, 0);
  b.cylinder(neck, head, l * .1, r2: l * .08, segments: 6);
  b.frameBox(
    head + f * (l * .06),
    f * (l * .08),
    V3(0, l * .07, 0),
    s * (l * .065),
    cell: 9,
  );
  for (final side in [-1.0, 1.0]) {
    final root = head + s * (side * l * .06) + V3(0, l * .06, 0);
    b.cylinder(
      root,
      root + s * (side * l * .1) + V3(0, l * .08, 0) + f * (l * .03),
      l * .02,
      r2: .005,
      segments: 4,
    );
  }
}

/// A solid axis-aligned block from [min] to [max], built face by face so
/// each side starts where it can first be seen: [from] gives a side's
/// lowest point ('+x', '-x', '+z', '-z'), when something stands against
/// its foot. [holes] cut a side: a way through is given on both sides
/// and lined from the + side; with [back], each is a recess instead. [open] leaves sides
/// (or 'top') out. The bottom is never built.
void block(
  MeshBuilder b,
  V3 min,
  V3 max, {
  Map<String, double> from = const {},
  Set<String> open = const {},
  Map<String, List<(V3, V3)>> holes = const {},
  double cell = 6,
  void Function(V3 corner, V3 du, V3 dv)? back,
}) {
  void side(String name, V3 n, V3 lo, V3 hi, double thickness) {
    if (open.contains(name)) return;
    final y0 = from[name] ?? min.y;
    if (y0 >= max.y) return;
    final cuts = holes[name] ?? const [];
    b.rect(
      n,
      V3(lo.x, y0, lo.z),
      V3(hi.x, max.y, hi.z),
      cell: cell,
      holes: cuts,
      // A way through is lined once, from the + side.
      depth: back != null
          ? .5
          : name.startsWith('+')
          ? thickness
          : 0,
      through: back == null,
      back: back,
    );
  }

  side(
    '+x',
    const V3(1, 0, 0),
    V3(max.x, 0, min.z),
    V3(max.x, 0, max.z),
    max.x - min.x,
  );
  side(
    '-x',
    const V3(-1, 0, 0),
    V3(min.x, 0, min.z),
    V3(min.x, 0, max.z),
    max.x - min.x,
  );
  side(
    '+z',
    const V3(0, 0, 1),
    V3(min.x, 0, max.z),
    V3(max.x, 0, max.z),
    max.z - min.z,
  );
  side(
    '-z',
    const V3(0, 0, -1),
    V3(min.x, 0, min.z),
    V3(max.x, 0, min.z),
    max.z - min.z,
  );
  if (!open.contains('top')) {
    b.rect(V3.up, V3(min.x, max.y, min.z), V3(max.x, max.y, max.z), cell: cell);
  }
}

/// A ewer standing at [at], to pour water from: a round body, a neck
/// flaring to the lip, a spout toward [spout] (level, unit) and a handle
/// opposite. About two thirds of a cubit high. Drawn in the current colour.
void ewer(MeshBuilder b, V3 at, {V3 spout = const V3(1, 0, 0)}) {
  final s = spout.unit;
  V3 p(double along, double up) => at + s * along + V3(0, up, 0);
  b.cylinder(at, p(0, .08), .12, r2: .16, segments: 12);
  b.sphere(p(0, .26), .2, segments: 12, squash: 1.05);
  b.cylinder(p(0, .42), p(0, .6), .08, r2: .11, segments: 10, caps: false);
  b.annulus(p(0, .6), .085, .11, segments: 10);
  b.tube([p(.16, .34), p(.3, .48)], .025);
  b.tube([p(-.07, .56), p(-.22, .54), p(-.24, .38), p(-.17, .26)], .022);
}

/// A low, broad dish on the ground at [c], to stand at and catch what runs
/// off when water is poured over hands and feet: [radius] at the rim,
/// [foot] at the floor, [height] high, with a little water in it.
void washDish(
  MeshBuilder b,
  V3 c, {
  double radius = 1.9,
  double foot = 1.75,
  double height = .3,
  double wall = .06,
  double water = .11,
  int segments = 24,
}) {
  final up = V3(0, height, 0), floor = V3(0, wall, 0);
  b.cylinder(c, c + up, foot, r2: radius, segments: segments, caps: false);
  b.annulus(c, 0, foot, segments: segments, down: true);
  b.annulus(c + up, radius - wall, radius, segments: segments);
  b.cylinder(
    c + floor,
    c + up,
    foot - wall,
    r2: radius - wall,
    segments: segments,
    caps: false,
    inward: true,
  );
  // No inner floor: the water covers it, and a floor under it sorts badly.
  b.scoped(() {
    b.color = TempleColor.water;
    final r = foot - wall + (radius - foot) * (water - wall) / (height - wall);
    b.annulus(c + V3(0, water, 0), 0, r, segments: segments);
  });
}
