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
