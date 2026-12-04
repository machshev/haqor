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
/// that can be seen are built: treads, risers and the two sides.
void stairs(
  MeshBuilder b,
  V3 foot,
  V3 dir,
  double width,
  int count, {
  double rise = .5,
  double run = 1,
  bool sides = true,
}) {
  final across = dir.cross(V3.up).unit * (width / 2);
  for (var k = 0; k < count; k++) {
    final y0 = k * rise, y1 = (k + 1) * rise;
    final d0 = dir * (k * run), d1 = dir * ((k + 1) * run);
    final p = foot + d0;
    // The riser, facing back down the flight.
    b.quad(
      p - across + V3(0, y0, 0),
      p + across + V3(0, y0, 0),
      p + across + V3(0, y1, 0),
      p - across + V3(0, y1, 0),
      normal: -dir,
    );
    // The tread.
    b.quad(
      p - across + V3(0, y1, 0),
      p + across + V3(0, y1, 0),
      foot + d1 + across + V3(0, y1, 0),
      foot + d1 - across + V3(0, y1, 0),
      normal: V3.up,
    );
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
