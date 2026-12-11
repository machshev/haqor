// Fire, drawn alike wherever it burns: on the altars, and about the
// cherubim of Eden.

import 'dart:math' as math;

import 'scene.dart';

/// One tongue of flame rising [height] from [base], [width] across at its
/// fullest, its tip licking toward [lean] and swaying side to side by
/// [sway]: a glowing body of [outer] about a bright core. Light of its
/// own, so it shows by night.
void flameTongue(
  MeshBuilder b,
  V3 base, {
  required double height,
  required double width,
  V3 lean = V3.zero,
  double sway = .15,
  double phase = 0,
  int outer = 0xA8FF5A16,
  int middle = 0xC8FFA22E,
  int core = 0xFFFFF0B0,
  int detail = 7,
}) {
  b.scoped(() {
    b
      ..emissive = true
      ..tex = Tex.flame
      ..doubleSided = false;
    final across =
        (lean.length < 1e-6 ? const V3(0, 0, 1) : V3.up.cross(lean)).unit;
    V3 spine(double t, double h) =>
        base +
        V3.up * (t * h) +
        lean * (h * t * t) +
        across * (math.sin(t * math.pi * 1.6 + phase) * sway * h * t);
    // Broad at the root, fullest a quarter of the way up, drawn out to a
    // fine point.
    double radius(double t, double w) => t < .25
        ? w * (.7 + .3 * math.sin(t / .25 * math.pi / 2))
        : w * math.pow(math.cos((t - .25) / .75 * math.pi / 2), 1.2);
    final rings = detail, segments = detail;
    for (final (h, w, colour) in [
      (height, width, outer),
      (height * .8, width * .7, middle),
      (height * .55, width * .45, core),
    ]) {
      b.color = colour;
      // For the GPU renderer ([Tex.flame]): how tall the tongue is, and
      // how far up it each ring.
      final tall = (h / flameMost).clamp(.01, 1.0);
      (double, double) up(int j) => (tall, j / rings);
      V3 at(int j, int i) {
        final t = j / rings;
        final c = spine(t, h);
        final a = i / segments * math.pi * 2;
        final d =
            (spine(math.min(1, t + .05), h) - spine(math.max(0, t - .05), h))
                .unit;
        final p = d.perpendicular, q = d.cross(p);
        return c + (p * math.cos(a) + q * math.sin(a)) * radius(t, w);
      }

      for (var j = 0; j < rings; j++) {
        for (var i = 0; i < segments; i++) {
          final a = at(j, i), c = at(j, i + 1);
          final d = at(j + 1, i + 1), e = at(j + 1, i);
          final mid = spine((j + .5) / rings, h);
          final nrm = ((a + c + d + e) * .25 - mid).unit;
          final lo = up(j), hi = up(j + 1);
          b.tri(a, c, d, normal: nrm, ua: lo, ub: lo, uc: hi);
          if (j + 1 < rings) {
            b.tri(a, d, e, normal: nrm, ua: lo, ub: hi, uc: hi);
          }
        }
      }
    }
  });
}

/// Fire burning on a hearth about [centre], [halfX] by [halfZ] across:
/// glowing coals, and tongues of flame out of them, the tallest toward
/// the middle. [detail] is how finely each is cut: fewer for a fire seen
/// from far off. [size] 1 is tongues of one to two cubits, for the
/// tabernacle's altar of five cubits square; [count] tongues in all.
void hearthFire(
  MeshBuilder b,
  V3 centre, {
  required double halfX,
  required double halfZ,
  double size = 1,
  int count = 9,
  int seed = 3,
  int detail = 7,
}) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..doubleSided = false
      ..maxSegments = 7;
    final rnd = math.Random(seed);
    // The coals, low and glowing, over the whole hearth.
    b.emissive = true;
    final coals = count * 2;
    for (var k = 0; k < coals; k++) {
      final a = k * 2.399963, r = math.sqrt((k + .5) / coals);
      b
        ..color = k % 3 == 0 ? 0xFFFFA83A : 0xFFD8401A
        ..sphere(
          centre +
              V3(math.cos(a) * r * halfX * .9, 0, math.sin(a) * r * halfZ * .9),
          (.22 + rnd.nextDouble() * .14) * size,
          segments: detail < 7 ? 5 : 6,
          squash: .5,
        );
    }
    // The flames, on a spiral out from the middle so they fill the
    // hearth evenly, lower toward its edges.
    for (var k = 0; k < count; k++) {
      final a = k * 2.399963 + rnd.nextDouble() * .5;
      final r = math.sqrt((k + .3) / count) * .8;
      final out = V3(math.cos(a) * r * halfX, 0, math.sin(a) * r * halfZ);
      flameTongue(
        b,
        centre + out - V3(0, .1 * size, 0),
        height: (2.1 - r * 1.1 + rnd.nextDouble() * .5) * size,
        width: (.52 + rnd.nextDouble() * .16) * size,
        lean: out.length < 1e-6 ? V3.zero : out.unit * .12,
        sway: .16,
        phase: k * 1.9,
        detail: detail,
      );
    }
  });
}
