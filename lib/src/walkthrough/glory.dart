// The throne of God upon its wheels, seen by two prophets, each with his
// own focus, and drawn as each describes it.
//
// Ezekiel by the river Chebar saw the chariot of the cherubim (1 Chronicles
// 28:18): four living creatures, a wheel by each, the fire going up and down
// among them, the firmament over their heads, the throne upon it and the
// likeness of a man upon the throne, with the brightness round about as the
// bow in the cloud (Ezekiel 1:4–28).
//
// Daniel saw only the throne like the fiery flame, its wheels as burning
// fire, and the Ancient of days upon it, his garment white as snow and the
// hair of his head like the pure wool (Daniel 7:9). In Daniel the throne is
// drawn so and no more: no creatures, no firmament, no eyes, no bow.
//
// Built facing +x about the middle, standing on the ground; in cubits.

import 'dart:math' as math;

import 'cherub.dart' show loft;
import 'eden.dart' show cherub;
import 'fire.dart';
import 'scene.dart';

/// How far from the middle each living creature stands, facing out.
const gloryCreatureAt = 6.0;

/// How far from the middle each wheel stands, between two creatures, and
/// its radius: higher than a man by much, "they were so high that they
/// were dreadful" (Ezekiel 1:18).
const gloryWheelAt = 11.5, gloryWheelRadius = 5.5;

/// The top of the firmament over their heads.
const gloryFirmament = 14.6;

/// How far the firmament reaches from the middle, each way.
const gloryFirmamentHalf = 13.0;

/// Daniel's throne: its wheels' radius, where they stand (forward and
/// aside), and the burning floor the throne stands on, over them.
const danielWheelRadius = 3.6;
const danielWheelX = 3.0, danielWheelZ = 4.7;
const danielThroneBase = 6.6;

/// The size the throne and all about it are built at: a man of so many
/// times a man's size, with living creatures of ten cubits (Eden's
/// cherub); then laid in at [gloryScale], a man's own size.
const gloryManScale = 2.5;

/// What the throne stands on: the firmament in Ezekiel, the burning floor
/// over the wheels in Daniel.
double gloryThroneBase(GloryStyle style) =>
    style == GloryStyle.ezekiel ? gloryFirmament : danielThroneBase;

/// The middle of the man's head, in the throne's frame.
V3 gloryManHead(GloryStyle style) {
  final head = V3(-.35, gloryThroneBase(style) + .4 + 2.47 * gloryManScale, 0);
  return head * gloryScale;
}

/// Whose vision is drawn: Ezekiel's, the man of amber above and fire below
/// on a throne of sapphire over the cherubim; or Daniel's, the Ancient of
/// days in white on a throne like the fiery flame, his wheels as burning
/// fire.
enum GloryStyle { ezekiel, daniel }

/// The part each piece is drawn as; null keeps the builder's own.
class GloryParts {
  const GloryParts({
    this.creatures,
    this.faces,
    this.wings,
    this.fire,
    this.wheels,
    this.eyes,
    this.firmament,
    this.throne,
    this.man,
    this.bow,
  });

  final int? creatures, faces, wings, fire, wheels, eyes, firmament;
  final int? throne, man, bow;
}

/// The middle of Ezekiel's wheel [k] (0 to 3), in the chariot's frame as
/// laid in.
V3 gloryWheelCentre(int k) => _wheelCentre(k) * gloryScale;

/// The same, as built.
V3 _wheelCentre(int k) {
  final a = (k + .5) * math.pi / 2;
  return V3(
    math.cos(a) * gloryWheelAt,
    gloryWheelRadius,
    math.sin(a) * gloryWheelAt,
  );
}

/// The throne upon its wheels, facing +x in [b]'s frame, as [style]'s
/// prophet saw it. Each of Ezekiel's wheels stands in the upright plane
/// along [rollAlong], given in the world, so that a pitch about the
/// east–west line turns it as it rolls; [wheelMotions] are the motions
/// the four wheels are built with.
///
/// It is built about a man of [gloryManScale] and laid in at [gloryScale]:
/// those seen in a vision are of a man's own size, as the Lord Jesus was,
/// and the angels who were taken for men. So the man upon the throne and
/// the Ancient of days are life-size, and Ezekiel's living creatures, who
/// "had the likeness of a man" (Ezekiel 1:5), a little over.
void gloryChariot(
  MeshBuilder b, {
  GloryParts parts = const GloryParts(),
  GloryStyle style = GloryStyle.ezekiel,
  V3 rollAlong = const V3(0, 0, 1),
  List<int> wheelMotions = const [0, 0, 0, 0],
}) {
  final outerYaw = b.yaw;
  scaledInto(b, gloryScale, keepTags: true, (inner) {
    final base = inner.part;
    inner
      ..tex = Tex.solid
      ..maxSegments = 12;
    if (style == GloryStyle.daniel) {
      _danielThrone(inner, parts, base);
    } else {
      _ezekielChariot(inner, parts, base, rollAlong, wheelMotions, outerYaw);
    }
  });
}

/// How much smaller the throne and all about it are laid in than built.
const gloryScale = 1 / gloryManScale;

/// The chariot of the cherubim as Ezekiel saw it, built at [gloryManScale].
void _ezekielChariot(
  MeshBuilder b,
  GloryParts parts,
  int base,
  V3 rollAlong,
  List<int> wheelMotions,
  double outerYaw,
) {
  // The four living creatures, a face every way, each going straight
  // forward (Ezekiel 1:9, 12).
  for (var k = 0; k < 4; k++) {
    final a = k * math.pi / 2;
    b.scoped(() {
      b
        ..part = parts.creatures ?? base
        ..origin = V3(
          math.cos(a) * gloryCreatureAt,
          0,
          math.sin(a) * gloryCreatureAt,
        )
        ..yaw = a;
      cherub(b, headPart: parts.faces, wingPart: parts.wings);
    });
  }

  b.part = parts.fire ?? base;
  _fireAmong(b);

  // The wheels, in the world's upright plane along [rollAlong].
  final c = math.cos(-outerYaw), s = math.sin(-outerYaw);
  final along = V3(
    rollAlong.x * c - rollAlong.z * s,
    0,
    rollAlong.x * s + rollAlong.z * c,
  ).unit;
  for (var k = 0; k < 4; k++) {
    b.scoped(() {
      b.motion = wheelMotions[k];
      _wheel(
        b,
        _wheelCentre(k),
        along,
        gloryWheelRadius,
        rim: parts.wheels ?? base,
        eyes: parts.eyes ?? base,
      );
    });
  }

  b.part = parts.firmament ?? base;
  _firmament(b);
  b.part = parts.throne ?? base;
  _throne(b, GloryStyle.ezekiel);
  b.part = parts.man ?? base;
  _man(b, GloryStyle.ezekiel);
  b.part = parts.bow ?? base;
  _bow(b);
}

/// Daniel's throne, like the fiery flame, upon four wheels as burning
/// fire, a burning floor over them, and the Ancient of days upon it.
void _danielThrone(MeshBuilder b, GloryParts parts, int base) {
  b.part = parts.wheels ?? base;
  for (final x in [-danielWheelX, danielWheelX]) {
    for (final z in [-danielWheelZ, danielWheelZ]) {
      _burningWheel(b, V3(x, danielWheelRadius, z), danielWheelRadius);
    }
  }
  b.part = parts.throne ?? base;
  b
    ..emissive = true
    ..color = 0xFFFF8A20
    ..box(
      const V3(-4.6, danielThroneBase - .6, -danielWheelZ + .5),
      const V3(4.6, danielThroneBase, danielWheelZ - .5),
    )
    ..emissive = false;
  for (var i = 0; i < 12; i++) {
    final z = -3.6 + i * (7.2 / 11);
    for (final x in [-4.4, 4.4]) {
      flameTongue(
        b,
        V3(x, danielThroneBase - .3, z),
        height: 1.2 + math.sin(i * 1.3 + x) * .4,
        width: .5,
        phase: i * 1.1 + x,
      );
    }
  }
  _throne(b, GloryStyle.daniel);
  b.part = parts.man ?? base;
  _man(b, GloryStyle.daniel);
}

/// One of Daniel's wheels, as burning fire (Daniel 7:9), in the upright
/// plane along the throne's +x: a burning rim and spokes, and flame
/// licking out of it all round. Daniel gives it no eyes and no second
/// wheel.
void _burningWheel(MeshBuilder b, V3 c, double r) {
  b.scoped(() {
    b
      ..maxSegments = 8
      ..emissive = true
      ..color = 0xFFFF7A1C;
    const along = V3(1, 0, 0);
    b.tube(
      [
        for (var i = 0; i <= 32; i++)
          c +
              along * (math.cos(i / 32 * math.pi * 2) * (r - .3)) +
              V3.up * (math.sin(i / 32 * math.pi * 2) * (r - .3)),
      ],
      .32,
      segments: 6,
    );
    b.color = 0xFFFFC060;
    b.sphere(c, .5, segments: 8);
    for (var i = 0; i < 4; i++) {
      final a = i / 4 * math.pi;
      final d = along * math.cos(a) + V3.up * math.sin(a);
      b.cylinder(c - d * (r - .4), c + d * (r - .4), .1, segments: 4);
    }
    b.emissive = false;
    for (var i = 0; i < 10; i++) {
      final a = i / 10 * math.pi * 2;
      final out = along * math.cos(a) + V3.up * math.sin(a);
      flameTongue(
        b,
        c + out * r,
        height: 1.2,
        width: .5,
        lean: out * .4,
        phase: i * 1.1,
      );
    }
  });
}

/// [p] in the builder's own frame, turned by its yaw: to move the origin
/// of a shape built within it.
V3 turnedIn(MeshBuilder b, V3 p) {
  final c = math.cos(b.yaw), s = math.sin(b.yaw);
  return V3(p.x * c - p.z * s, p.y, p.x * s + p.z * c);
}

/// Coals of fire burning among the creatures, like lamps, the fire going
/// up and down among them, and lightning going forth out of it toward each
/// (Ezekiel 1:13–14).
void _fireAmong(MeshBuilder b) {
  b.scoped(() {
    b.maxSegments = 8;
    final rnd = math.Random(5);
    b.emissive = true;
    for (var k = 0; k < 22; k++) {
      final a = k * 2.399963, r = 2.6 * math.sqrt((k + .5) / 22);
      b
        ..color = k % 3 == 0 ? 0xFFFFB040 : 0xFFE0481A
        ..sphere(
          V3(math.cos(a) * r, .25, math.sin(a) * r),
          .4 + rnd.nextDouble() * .25,
          segments: 6,
          squash: .55,
        );
    }
    flameTongue(b, const V3(0, .1, 0), height: 8, width: 1.6, sway: .16);
    for (var k = 0; k < 10; k++) {
      final a = k / 10 * math.pi * 2 + rnd.nextDouble() * .4;
      final r = 1.0 + rnd.nextDouble() * 1.2;
      final out = V3(math.cos(a), 0, math.sin(a));
      flameTongue(
        b,
        out * r + const V3(0, .1, 0),
        height: 3 + rnd.nextDouble() * 4,
        width: .6 + rnd.nextDouble() * .4,
        lean: out * .25,
        sway: .18,
        phase: k * 1.9,
      );
    }
    // Lamps, held up among them.
    for (var k = 0; k < 4; k++) {
      final a = (k + .5) * math.pi / 2;
      final at = V3(math.cos(a) * 3.6, 0, math.sin(a) * 3.6);
      b
        ..emissive = false
        ..color = 0xFFC99B4E
        ..cylinder(at, at + const V3(0, 5.5, 0), .12, segments: 6)
        ..cylinder(
          at + const V3(0, 5.5, 0),
          at + const V3(0, 6.0, 0),
          .35,
          r2: .5,
          segments: 8,
        );
      flameTongue(b, at + const V3(0, 6.0, 0), height: 1.4, width: .5);
    }
    // Lightning, out of the fire toward each creature.
    b
      ..emissive = true
      ..color = 0xFFEAF2FF;
    for (var k = 0; k < 4; k++) {
      final a = k * math.pi / 2 + .25;
      final to = V3(
        math.cos(a) * (gloryCreatureAt - .8),
        7.5 + (k % 2) * 1.5,
        math.sin(a) * (gloryCreatureAt - .8),
      );
      final r = math.Random(k + 11);
      var p = const V3(0, 6, 0);
      for (var s = 1; s <= 5; s++) {
        final q =
            lerp3(const V3(0, 6, 0), to, s / 5) +
            (s < 5
                ? V3(
                        r.nextDouble() - .5,
                        r.nextDouble() - .5,
                        r.nextDouble() - .5,
                      ) *
                      1.4
                : V3.zero);
        b.cord(p, q, .14);
        p = q;
      }
    }
  });
}

/// One of Ezekiel's wheels upon the earth about [c], [r] in radius, in the
/// upright plane along [along], like beryl, a wheel in the middle of it
/// crosswise so it goes upon its four sides; its rings full of eyes round
/// about (Ezekiel 1:15–18).
void _wheel(
  MeshBuilder b,
  V3 c,
  V3 along,
  double r, {
  required int rim,
  required int eyes,
}) {
  b.scoped(() {
    b.maxSegments = 8;
    final across = V3.up.cross(along).unit;
    List<V3> ring(V3 u, double r) => [
      for (var i = 0; i <= 40; i++)
        c +
            u * (math.cos(i / 40 * math.pi * 2) * r) +
            V3.up * (math.sin(i / 40 * math.pi * 2) * r),
    ];
    b
      ..part = rim
      ..color = 0xFFCDBF5C
      ..tube(ring(along, r - .3), .34, segments: 6)
      ..tube(ring(across, r - .7), .3, segments: 6)
      ..color = 0xFFE0D488
      ..sphere(c, .6, segments: 8);
    // The axle, and the two wheels' spokes.
    for (var i = 0; i < 4; i++) {
      final a = i / 4 * math.pi;
      final d = along * math.cos(a) + V3.up * math.sin(a);
      final e = across * math.cos(a) + V3.up * math.sin(a);
      b
        ..cylinder(c - d * (r - .4), c + d * (r - .4), .1, segments: 4)
        ..cylinder(c - e * (r - .8), c + e * (r - .8), .09, segments: 4);
    }
    // The eyes, on both rings, looking out.
    b.part = eyes;
    for (final (u, rr, n) in [(along, r - .3, 22), (across, r - .7, 20)]) {
      for (var i = 0; i < n; i++) {
        final a = (i + .5) / n * math.pi * 2;
        final out = u * math.cos(a) + V3.up * math.sin(a);
        final side = u.cross(V3.up).unit;
        for (final k in [-1.0, 1.0]) {
          final at = c + out * rr + side * (k * .3);
          b
            ..color = 0xFFF6F2E6
            ..sphere(at, .2, segments: 5)
            ..color = 0xFF1C2430
            ..sphere(at + side * (k * .15), .1, segments: 4);
        }
      }
    }
  });
}

/// Where the throne's foot stands on the firmament: x from, x to, z each
/// way. The firmament is left open beneath it, so nothing lies under the
/// foot to be drawn over it.
const _throneFootX0 = -3.2, _throneFootX1 = 3.4, _throneFootZ = 3.4;

/// The firmament over the heads of the living creatures, as the colour of
/// the terrible crystal, stretched forth over their heads above (Ezekiel
/// 1:22): a slab, its edges catching the light.
void _firmament(MeshBuilder b) {
  b.scoped(() {
    const h = gloryFirmamentHalf, f = gloryFirmament, t = .5;
    const x0 = _throneFootX0, x1 = _throneFootX1, z = _throneFootZ;
    // The top, about the throne's foot.
    b.color = 0xFFDCEEF6;
    void top(double ax, double az, double bx, double bz) => b.panel(
      V3(ax, f, az),
      V3(0, 0, bz - az),
      V3(bx - ax, 0, 0),
      cell: 2.5,
      normal: V3.up,
    );
    top(-h, -h, x0, h);
    top(x1, -h, h, h);
    top(x0, -h, x1, -z);
    top(x0, z, x1, h);
    // Beneath, over the creatures' heads.
    b
      ..color = 0xFFB9D3DE
      ..panel(
        const V3(-h, f - t, -h),
        const V3(h * 2, 0, 0),
        const V3(0, 0, h * 2),
        cell: 2.5,
        normal: const V3(0, -1, 0),
      );
    // The edges.
    b.color = 0xFFF4FBFF;
    for (final (o, u, n) in [
      (const V3(-h, f - t, -h), const V3(h * 2, 0, 0), const V3(0, 0, -1)),
      (const V3(h, f - t, -h), const V3(0, 0, h * 2), const V3(1, 0, 0)),
      (const V3(h, f - t, h), const V3(-h * 2, 0, 0), const V3(0, 0, 1)),
      (const V3(-h, f - t, h), const V3(0, 0, -h * 2), const V3(-1, 0, 0)),
    ]) {
      b.panel(o, u, const V3(0, t, 0), cell: 2.5, normal: n);
    }
  });
}

/// The likeness of a throne, as the appearance of a sapphire stone
/// (Ezekiel 1:26); or like the fiery flame (Daniel 7:9).
void _throne(MeshBuilder b, GloryStyle style) {
  b.scoped(() {
    final fire = style == GloryStyle.daniel;
    final f = gloryThroneBase(style);
    b
      ..emissive = fire
      ..color = fire ? 0xFFFF9A2E : 0xFF27479E;
    b
      ..box(
        V3(_throneFootX0, f, -_throneFootZ),
        V3(_throneFootX1, f + .4, _throneFootZ),
        open: const {'bottom'},
      )
      ..color = fire ? 0xFFFF8A20 : 0xFF2F55B8
      ..box(V3(-1.3, f + .4, -1.9), V3(1.7, f + 2.9, 1.9))
      ..color = fire ? 0xFFFFB648 : 0xFF3A62C8
      ..box(V3(-2.1, f + .4, -2.2), V3(-1.3, f + 9, 2.2));
    b.color = fire ? 0xFFFF8A20 : 0xFF2A4CAE;
    for (final z in [-2.5, 2.5]) {
      b.box(V3(-2.1, f + .4, z - .35), V3(1.7, f + 4.2, z + .35));
    }
    b.emissive = false;
    if (fire) {
      for (var i = 0; i < 10; i++) {
        flameTongue(
          b,
          V3(-1.7, f + 8.8, -2 + i * .45),
          height: 1.8 + math.sin(i * 1.7) * .6,
          width: .55,
          lean: const V3(-.1, 0, 0),
          phase: i * 1.3,
        );
      }
      for (final z in [-2.5, 2.5]) {
        for (var i = 0; i < 3; i++) {
          flameTongue(
            b,
            V3(-1.5 + i * 1.3, f + 4.1, z),
            height: 1.4,
            width: .5,
            phase: i + z,
          );
        }
      }
    }
  });
}

/// The likeness as the appearance of a man upon the throne: as the colour
/// of amber from his loins upward, as the appearance of fire from his
/// loins downward (Ezekiel 1:26–27); or the Ancient of days, his garment
/// white as snow and the hair of his head like the pure wool, his face as
/// light (Daniel 7:9).
void _man(MeshBuilder b, GloryStyle style) {
  b.scoped(() {
    final at = V3(-.35, gloryThroneBase(style) + .4, 0);
    b.origin = b.origin + turnedIn(b, at);
    const k = gloryManScale;
    if (style == GloryStyle.daniel) {
      scaledInto(b, k, (inner) {
        robedFigure(
          inner,
          robe: 0xFFFFFFFF,
          hair: 0xFFFFFFFF,
          skin: 0xFFF4EBDD,
          seated: true,
          lit: true,
        );
      });
      return;
    }
    scaledInto(b, k, glow: true, (inner) {
      robedFigure(
        inner,
        robe: 0xFFF6C858,
        hair: 0xFFFFE08A,
        skin: 0xFFFFE6A0,
        legs: 0xFFFF6A1A,
        seated: true,
        lit: true,
        beard: false,
      );
    });
    // Fire from the loins down, about the lap and the legs.
    for (var i = 0; i < 12; i++) {
      final z = (i % 4 - 1.5) * .3 * k;
      final x = (-.1 + (i ~/ 4) * .35) * k;
      flameTongue(
        b,
        V3(x, .1, z),
        height: (1.3 + math.sin(i * 1.9) * .3) * k,
        width: .3 * k,
        lean: const V3(.1, 0, 0),
        phase: i * 1.7,
      );
    }
  });
}

/// The brightness round about him, as the appearance of the bow that is
/// in the cloud in the day of rain (Ezekiel 1:28): a ring of the bow's
/// colours behind the throne, facing the way the chariot faces.
void _bow(MeshBuilder b) {
  b.scoped(() {
    b
      ..emissive = true
      ..doubleSided = true;
    // Its foot clear of the firmament and the throne's foot.
    const centre = V3(-2.6, gloryFirmament + 9, 0);
    const bands = [
      0xFFE0442E,
      0xFFF08A2A,
      0xFFF4D23C,
      0xFF5CBF4E,
      0xFF3E86D8,
      0xFF4E4AB0,
      0xFF8A4AB8,
    ];
    const outer = 8.4, width = .42, n = 56;
    for (final (j, colour) in bands.indexed) {
      final r0 = outer - j * width, r1 = r0 - width;
      b.color = colour;
      for (var i = 0; i < n; i++) {
        final a0 = i / n * math.pi * 2, a1 = (i + 1) / n * math.pi * 2;
        V3 p(double a, double r) =>
            centre + V3(0, math.sin(a) * r, math.cos(a) * r);
        b.quad(
          p(a0, r0),
          p(a1, r0),
          p(a1, r1),
          p(a0, r1),
          normal: const V3(1, 0, 0),
        );
      }
    }
  });
}

/// A robed figure at a man's size, facing +x, standing or seated, in
/// [robe], with [hair] and [skin]; [legs], when given, for the robe below
/// the loins; [lit] gives the face light of its own in place of features.
void robedFigure(
  MeshBuilder b, {
  required int robe,
  required int hair,
  required int skin,
  int? legs,
  bool seated = false,
  bool lit = false,
  bool beard = true,
}) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 10;
    final shoulders = seated ? 2.05 : 2.75;
    b.color = legs ?? robe;
    if (seated) {
      // Shins down to the feet, the lap forward to the knees, then the
      // body up from the seat.
      for (final z in [-.17, .17]) {
        b.cylinder(V3(.62, 1.0, z), V3(.66, .06, z), .17, r2: .22, segments: 8);
        b.cylinder(V3(.02, 1.05, z), V3(.64, 1.02, z), .22, segments: 8);
      }
      b.color = robe;
      loft(b, [
        (const V3(-.02, .95, 0), .3, .42),
        (const V3(0, 1.5, 0), .26, .36),
        (V3(0, shoulders - .1, 0), .26, .42),
        (V3(0, shoulders + .15, 0), .1, .14),
      ], segments: 10);
    } else {
      loft(b, [
        (const V3(0, 0, 0), .4, .48),
        (const V3(0, 1.2, 0), .3, .38),
      ], segments: 10);
      b.color = robe;
      loft(b, [
        (const V3(0, 1.2, 0), .3, .38),
        (const V3(0, 2.3, 0), .24, .36),
        (V3(0, shoulders - .1, 0), .26, .42),
        (V3(0, shoulders + .15, 0), .1, .14),
      ], segments: 10);
    }
    // Sleeves, the hands before the body.
    for (final z in [-1.0, 1.0]) {
      final shoulder = V3(0, shoulders - .1, z * .4);
      final hand = seated
          ? V3(.55, 1.18, z * .3)
          : V3(.22, shoulders - .9, z * .4);
      b
        ..color = robe
        ..cylinder(shoulder, hand, .1, r2: .13, segments: 6)
        ..color = lit ? 0xFFFFF6DC : skin
        ..sphere(hand + const V3(.04, -.02, 0), .07, segments: 6);
    }
    final head = V3(.02, shoulders + .42, 0);
    b.emissive = lit;
    b
      ..color = lit ? 0xFFFFF4D6 : skin
      ..sphere(head, .2, segments: 10, squash: 1.15);
    b.emissive = false;
    b
      ..color = hair
      ..sphere(head + const V3(-.06, .06, 0), .21, segments: 10, squash: 1.1);
    if (beard) {
      b.cylinder(
        head + const V3(.1, -.1, 0),
        head + const V3(.12, -.42, 0),
        .13,
        r2: .03,
        segments: 6,
      );
    }
  });
}

/// Runs [build], which draws into the builder it is given at a man's size,
/// and lays what it drew into [b] at [k] times the size, with [b]'s part,
/// layer, motion, origin and turn; [glow] gives it all light of its own.
/// With [keepTags] the parts and motions [build] gives its triangles are
/// kept, starting from [b]'s.
void scaledInto(
  MeshBuilder b,
  double k,
  void Function(MeshBuilder) build, {
  bool glow = false,
  bool keepTags = false,
}) {
  final scratch = MeshBuilder();
  if (keepTags) {
    scratch
      ..part = b.part
      ..layer = b.layer
      ..motion = b.motion;
  }
  build(scratch);
  final m = scratch.build();
  b.scoped(() {
    for (var t = 0; t < m.length; t++) {
      final o = t * 9;
      V3 at(int i) =>
          V3(
            m.positions[o + i * 3],
            m.positions[o + i * 3 + 1],
            m.positions[o + i * 3 + 2],
          ) *
          k;
      final f = m.flags[t];
      b
        ..color = m.colors[t]
        ..emissive = glow || f & TriFlag.emissive != 0
        ..doubleSided = f & TriFlag.doubleSided != 0
        ..part = keepTags ? m.parts[t] : b.part
        ..motion = keepTags ? m.motions[t] : b.motion
        ..tri(
          at(0),
          at(1),
          at(2),
          normal: V3(
            m.normals[t * 3],
            m.normals[t * 3 + 1],
            m.normals[t * 3 + 2],
          ),
        );
    }
  });
}
