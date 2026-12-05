// A cherub's head of four faces, modelled in the round, shared by every
// walkthrough that draws cherubim: the cherubim of Eden, of the kapporet and
// of Solomon's oracle.
//
// Ezekiel saw the living creatures, "and I knew that they were the
// cherubim" (Ezekiel 10:20): "every one had four faces … they four had the
// face of a man, and the face of a lion, on the right side: and they four
// had the face of an ox on the left side; they four also had the face of an
// eagle" (1:6, 10). Exodus and Kings give the cherubim no form, so the
// models take Ezekiel's, and say so.

import 'dart:math' as math;

import 'scene.dart';

/// The colours a head is drawn in.
class CherubColors {
  const CherubColors({
    required this.head,
    required this.skin,
    required this.hair,
    required this.lion,
    required this.mane,
    required this.ox,
    required this.horn,
    required this.eagle,
    required this.eagleHead,
    required this.beak,
    required this.dark,
    required this.lips,
  });

  /// All of gold, a head of beaten gold or of wood overlaid with gold:
  /// [gold] for the faces, a deeper gold for hair, mane, horns and beak so
  /// they read apart, and [deep] for eyes and hollows.
  factory CherubColors.gold(int gold, int deep) {
    int mix(double t) {
      int ch(int s) {
        final a = (gold >> s) & 0xFF, b = (deep >> s) & 0xFF;
        return (a + (b - a) * t).round().clamp(0, 255);
      }

      return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
    }

    final rich = mix(.3), pale = mix(-.15);
    return CherubColors(
      head: gold,
      skin: gold,
      hair: rich,
      lion: gold,
      mane: rich,
      ox: gold,
      horn: pale,
      eagle: rich,
      eagleHead: pale,
      beak: rich,
      dark: deep,
      lips: rich,
    );
  }

  /// Living colours, as the cherubim of Eden are drawn.
  static const living = CherubColors(
    head: 0xFFB98A48,
    skin: 0xFFD8A878,
    hair: 0xFF5A3E26,
    lion: 0xFFD8A040,
    mane: 0xFF9A5A22,
    ox: 0xFF7A5034,
    horn: 0xFFE6D8B8,
    eagle: 0xFF8A6238,
    eagleHead: 0xFFEDE6D6,
    beak: 0xFFE8B030,
    dark: 0xFF1E1610,
    lips: 0xFFA05A44,
  );

  final int head, skin, hair, lion, mane, ox, horn, eagle, eagleHead, beak;
  final int dark, lips;
}

/// A head of four faces about [centre], the man's face looking [facing]
/// radians from +x toward +z, the lion on its right, the ox on its left and
/// the eagle behind (Ezekiel 1:10). [scale] 1 is a head about two cubits
/// high, for a cherub of ten cubits. [centre] and [facing] are in the
/// builder's own frame: within its origin and yaw.
void cherubHead(
  MeshBuilder b,
  V3 centre, {
  double facing = 0,
  double scale = 1,
  CherubColors colors = CherubColors.living,
}) {
  b.scoped(() {
    final c = math.cos(b.yaw), s = math.sin(b.yaw);
    b
      ..origin =
          b.origin +
          V3(centre.x * c - centre.z * s, centre.y, centre.x * s + centre.z * c)
      ..yaw = b.yaw + facing
      ..tex = Tex.solid
      ..doubleSided = false;
    final f = _Face(b, scale, colors);
    b
      ..color = colors.head
      ..sphere(f.at(0, 0, 0), .82 * scale, segments: 12, squash: 1.1);
    for (final (turn, face) in [
      (0, f.man),
      (1, f.lion),
      (3, f.ox),
      (2, f.eagle),
    ]) {
      b.scoped(() {
        b.turns = turn;
        face();
      });
    }
  });
}

/// One face, built looking +x about the head's middle.
class _Face {
  _Face(this.b, this.s, this.c);
  final MeshBuilder b;
  final double s;
  final CherubColors c;

  V3 at(double x, double y, double z) => V3(x, y, z) * s;

  void ball(double x, double y, double z, double r, int seg, [double sq = 1]) =>
      b.sphere(at(x, y, z), r * s, segments: seg, squash: sq);

  void rod(V3 a, V3 d, double r, {double? r2, int seg = 5}) =>
      b.cylinder(a, d, r * s, r2: r2 == null ? null : r2 * s, segments: seg);

  void eyes(double x, double y, double apart, double r) {
    b.color = c.dark;
    for (final k in [-1.0, 1.0]) {
      ball(x, y, k * apart, r, 6);
    }
  }

  /// A pyramid from the square about [base] ([halfY] by [halfZ] across x)
  /// to [tip].
  void point(V3 base, double halfY, double halfZ, V3 tip) {
    final q = [
      base + at(0, halfY, -halfZ),
      base + at(0, halfY, halfZ),
      base + at(0, -halfY, halfZ),
      base + at(0, -halfY, -halfZ),
    ];
    for (var i = 0; i < 4; i++) {
      final a = q[i], d = q[(i + 1) % 4];
      b.tri(tip, a, d, normal: (a - tip).cross(d - tip).unit * -1);
    }
  }

  /// The face of a man: brow, eyes, nose, cheeks, lips, chin and hair.
  void man() {
    b.color = c.skin;
    ball(.5, -.05, 0, .55, 10, 1.2);
    ball(.62, -.2, .3, .28, 8);
    ball(.62, -.2, -.3, .28, 8);
    ball(.66, -.58, 0, .24, 8, .8);
    rod(at(.88, .26, -.34), at(.88, .26, .34), .08, seg: 6);
    point(at(.95, -.08, 0), .2, .1, at(1.2, -.22, 0));
    eyes(.9, .12, .2, .07);
    b.color = c.lips;
    rod(at(.98, -.4, -.15), at(.98, -.4, .15), .05);
    b.color = c.hair;
    ball(.35, .5, 0, .5, 10, .55);
  }

  /// The face of a lion: a mane, muzzle, nose, eyes and ears.
  void lion() {
    b.color = c.mane;
    // Broad above and below, narrow at the sides, clear of the faces
    // either side.
    for (var k = 0; k < 14; k++) {
      final a = k / 14 * math.pi * 2;
      final y = math.sin(a), z = math.cos(a);
      rod(at(.5, y * .55, z * .35), at(.12, y * 1.25, z * .62), .3, r2: 0);
    }
    b.color = c.lion;
    ball(.62, .05, 0, .5, 10);
    ball(1.0, -.22, 0, .36, 10, .8);
    ball(.95, -.46, 0, .2, 6, .7);
    b.color = c.dark;
    ball(1.3, -.1, 0, .11, 6);
    eyes(1.0, .18, .2, .07);
    b.color = c.lion;
    for (final k in [-1.0, 1.0]) {
      rod(at(.5, .5, k * .28), at(.45, .82, k * .34), .14, r2: 0);
    }
  }

  /// The face of an ox: brow, broad muzzle, nostrils, eyes, ears, horns.
  void ox() {
    b
      ..color = c.ox
      ..frameBox(
        at(.72, .18, 0),
        at(.2, 0, 0),
        at(0, .34, 0),
        at(0, 0, .36),
        cell: 2,
      )
      ..frameBox(
        at(1.0, -.32, 0),
        at(.24, 0, 0),
        at(0, .26, 0),
        at(0, 0, .3),
        cell: 2,
      );
    b.color = c.dark;
    ball(1.24, -.3, .13, .07, 5);
    ball(1.24, -.3, -.13, .07, 5);
    eyes(.93, .22, .3, .07);
    for (final k in [-1.0, 1.0]) {
      b.color = c.ox;
      rod(at(.55, .32, k * .38), at(.5, .42, k * .62), .12, r2: .03);
      b
        ..color = c.horn
        ..tube(
          [at(.6, .5, k * .3), at(.6, .7, k * .55), at(.68, 1.05, k * .62)],
          .07 * s,
          segments: 5,
        );
    }
  }

  /// The face of an eagle: feathered head, hooked beak and eyes.
  void eagle() {
    b.color = c.eagle;
    ball(.55, .05, 0, .52, 10, 1.05);
    b.color = c.eagleHead;
    ball(.62, .18, 0, .42, 10);
    b.color = c.beak;
    rod(at(.92, .02, 0), at(1.42, -.12, 0), .2, r2: .03, seg: 8);
    rod(at(1.42, -.12, 0), at(1.34, -.34, 0), .05, r2: .01);
    eyes(.9, .24, .22, .07);
    b.color = c.eagle;
    rod(at(.88, .34, -.32), at(.88, .34, .32), .06);
  }
}

/// Blends colour [a] toward [b] by [t].
int _blend(int a, int b, double t) {
  int ch(int s) {
    final x = (a >> s) & 0xFF, y = (b >> s) & 0xFF;
    return (x + (y - x) * t).round().clamp(0, 255);
  }

  return ch(24) << 24 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// A body of horizontal elliptical rings, each (centre, half-depth along
/// x, half-width along z), joined into a smooth shell and closed at both
/// ends: a torso, a thigh, a neck.
void loft(
  MeshBuilder b,
  List<(V3, double, double)> rings, {
  int segments = 12,
}) {
  segments = math.min(segments, b.maxSegments);
  V3 at((V3, double, double) r, int i) {
    final t = i / segments * math.pi * 2;
    return r.$1 + V3(math.cos(t) * r.$2, 0, math.sin(t) * r.$3);
  }

  for (var k = 0; k + 1 < rings.length; k++) {
    final lo = rings[k], hi = rings[k + 1];
    for (var i = 0; i < segments; i++) {
      final a = at(lo, i), c = at(lo, i + 1);
      final d = at(hi, i + 1), e = at(hi, i);
      // Outward: across the ring, and leaning as the shell narrows.
      final mid = (a + c + d + e) * .25;
      final axis = (hi.$1 - lo.$1).unit;
      final out = mid - (lo.$1 + hi.$1) * .5;
      final n = (out - axis * out.dot(axis)).unit;
      final lean =
          ((lo.$2 + lo.$3) - (hi.$2 + hi.$3)) /
          (2 * math.max((hi.$1 - lo.$1).length, 1e-6));
      b.quad(a, e, d, c, normal: (n + axis * lean).unit);
    }
  }
  final first = rings.first, last = rings.last;
  for (var i = 0; i < segments; i++) {
    b
      ..tri(first.$1, at(first, i), at(first, i + 1), normal: -V3.up)
      ..tri(last.$1, at(last, i + 1), at(last, i), normal: V3.up);
  }
}

/// One feather from [base] along [dir], lying in the plane facing
/// [normal]: a quill-thin root, a vane [width] across, a rounded tip,
/// cupped by [curl] toward [normal]. Seen from either side.
void feather(
  MeshBuilder b,
  V3 base,
  V3 dir,
  V3 normal,
  double length,
  double width, {
  double curl = 0,
}) {
  final side = dir.cross(normal).unit;
  // Down the spine: how far along, and the half-width there.
  const spine = [(0.0, .18), (.22, .42), (.6, .5), (.85, .38), (1.0, 0.0)];
  V3 at(double t, double w) =>
      base +
      dir * (t * length) +
      side * (w * width) +
      normal * (curl * length * (math.sin(t * math.pi) * .5 + w * w * 1.2));
  for (var k = 0; k + 1 < spine.length; k++) {
    final (t0, w0) = spine[k];
    final (t1, w1) = spine[k + 1];
    final c0 = at(t0, 0), c1 = at(t1, 0);
    if (w1 == 0) {
      b
        ..tri(c0, at(t0, w0), c1)
        ..tri(c0, c1, at(t0, -w0));
    } else {
      b
        ..quad(c0, at(t0, w0), at(t1, w1), c1)
        ..quad(c0, c1, at(t1, -w1), at(t0, -w0));
    }
  }
}

/// The colours a wing is drawn in: [coverts] over the bone, [flight] for
/// the long feathers at their root and [tips] at their ends.
typedef WingColors = ({int bone, int coverts, int flight, int tips});

/// A bird's wing from [root], reaching [length] along [span] to the tip
/// of its longest feather, its flight feathers trailing toward [trail]:
/// a feathered bone along the leading edge, two rows of coverts over the
/// roots, the secondaries along the forearm and the primaries fanned from
/// the hand. [cup] bends the wing toward the face [span] × [trail] along
/// its length, [wrap] across it, as a wing folded about a body.
void featheredWing(
  MeshBuilder b, {
  required V3 root,
  required V3 span,
  required V3 trail,
  required double length,
  required WingColors colors,
  double cup = 0,
  double wrap = 0,
}) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..doubleSided = true;
    final u = span.unit;
    final v = (trail - u * trail.dot(u)).unit;
    final n = u.cross(v);
    final l = length;
    // A point on the wing, in lengths along and across.
    V3 at(double x, double y) =>
        root +
        u * (x * l) +
        v * (y * l) +
        n * (l * (cup * x * x + wrap * y * y));
    // The plane's facing there, for the feathers' own.
    V3 face(double x, double y) =>
        (n - u * (2 * cup * x) - v * (2 * wrap * y)).unit;
    // The leading edge: shoulder, elbow, wrist, hand.
    const bone = [(0.0, 0.0), (.28, .02), (.52, 0.0), (.66, -.02)];
    V3 edge(double s) {
      // s from 0 at the shoulder to 1 at the hand.
      final f = s * (bone.length - 1);
      final i = math.min(f.floor(), bone.length - 2);
      final t = f - i;
      final (x0, y0) = bone[i];
      final (x1, y1) = bone[i + 1];
      return V3(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 0);
    }

    // The flight feathers, root to tip: tertials by the body, secondaries
    // along the forearm, primaries fanned from the hand.
    final quills = <(double, double, double, double)>[];
    for (var i = 0; i < 4; i++) {
      final s = i / 4 * .3;
      quills.add((s, 2.0 - i * .06, .30 + i * .025, .075));
    }
    for (var i = 0; i < 9; i++) {
      final s = .3 + i / 9 * .37;
      quills.add((s, 1.75 - i * .025, .38, .075));
    }
    for (var i = 0; i < 9; i++) {
      final t = i / 8;
      final s = .67 + t * .33;
      final angle = 1.25 - t * 1.17;
      quills.add((s, angle, .36 + .04 * math.sin(t * 2.6), .06));
    }
    for (var i = 0; i < quills.length; i++) {
      final (s, angle, len, w) = quills[i];
      final p = edge(s);
      final base = at(p.x, p.y + .06);
      final tip2 = V3(
        p.x + math.cos(angle) * len,
        p.y + .06 + math.sin(angle) * len,
        0,
      );
      final dir = (at(tip2.x, tip2.y) - base).unit;
      // Each lies a little over the next one out, as feathers do.
      final up = face(p.x, p.y);
      final t = i / (quills.length - 1);
      b.color = _blend(colors.flight, colors.tips, .25 + .5 * t);
      feather(
        b,
        base + up * (l * .004 * (quills.length - i)),
        dir,
        up,
        len * l,
        w * l * 1.25,
        curl: .04,
      );
      // A lighter end, as the long feathers have.
      b.color = _blend(colors.flight, colors.tips, .7 + .3 * t);
      feather(
        b,
        base +
            dir * (len * l * .55) +
            up * (l * (.004 * (quills.length - i) + .003)),
        dir,
        up,
        len * l * .45,
        w * l * 1.0,
      );
    }
    // Two rows of coverts over the roots of the flight feathers, from the
    // shoulder to the hand.
    for (final (row, reach, rowW, colour) in [
      (0, .17, .07, colors.coverts),
      (1, .09, .06, _blend(colors.coverts, colors.bone, .5)),
    ]) {
      final count = row == 0 ? 14 : 11;
      for (var i = 0; i < count; i++) {
        final s = (i + .5) / count * (row == 0 ? 1.0 : .92);
        final p = edge(s);
        final base = at(p.x, p.y - .01);
        final dir = (at(p.x + .03 + s * .05, p.y + reach) - base).unit;
        final up = face(p.x, p.y);
        b.color = _blend(colour, colors.tips, i.isEven ? .0 : .08);
        for (final k in [1.0, -1.0]) {
          feather(
            b,
            base + up * (k * l * (.012 + row * .012)),
            dir,
            up,
            reach * l * 1.25,
            rowW * l * 1.4,
            curl: .05 * k,
          );
        }
      }
    }
    // The bone along the leading edge, under its small feathers.
    b
      ..doubleSided = false
      ..color = colors.bone;
    final pts = [for (var s = 0.0; s <= 1.001; s += 1 / 6) edge(s)];
    for (var i = 0; i + 1 < pts.length; i++) {
      final r0 = l * (.026 - .016 * i / 6);
      final r1 = l * (.026 - .016 * (i + 1) / 6);
      b.cylinder(
        at(pts[i].x, pts[i].y),
        at(pts[i + 1].x, pts[i + 1].y),
        r0,
        r2: r1,
        segments: 6,
        caps: false,
      );
    }
    b.sphere(at(0, 0), l * .035, segments: 6);
  });
}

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
}) {
  b.scoped(() {
    b
      ..emissive = true
      ..tex = Tex.solid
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
    const rings = 7, segments = 7;
    for (final (h, w, colour) in [
      (height, width, outer),
      (height * .8, width * .7, middle),
      (height * .55, width * .45, core),
    ]) {
      b.color = colour;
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
          if (j + 1 == rings) {
            b.tri(a, c, d, normal: nrm);
          } else {
            b.quad(a, c, d, e, normal: nrm);
          }
        }
      }
    }
  });
}
