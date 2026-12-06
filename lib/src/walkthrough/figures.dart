// People at the events the walkthroughs show: a man or a woman of Israel in
// a long robe and a head-cloth, standing, feet at the origin and facing +x
// as MeshBuilder turns it. Their dress is the model's choice; the text
// describes none of it.

import 'dart:math' as math;

import 'scene.dart';

// Heights, in cubits, of a man of about 1.75 m, as the priests are drawn.
const _neck = 2.64, _headY = 2.9, _headR = .16;
const _shoulder = 2.6;

/// Colours for robes and head-cloths: undyed wool and linen, browns and
/// madder, chosen for the model.
abstract final class FigureColor {
  static const robes = [
    0xFF8C6A4A,
    0xFFB59B76,
    0xFF6E5A48,
    0xFFA48E6C,
    0xFF7C4F3A,
    0xFFC2B08E,
    0xFF5F5F55,
    0xFF9A7B5B,
  ];
  static const cloths = [0xFFD9CFBA, 0xFFE6DDC8, 0xFFBFAF92, 0xFFCFC0A4];
  static const skin = 0xFFB98564;
  static const beard = 0xFF3B2B22;
  static const grey = 0xFFA9A29A;

  /// White "as snow" (Numbers 12:10).
  static const snow = 0xFFF4F4F2;
}

/// A standing figure. [robe] and [cloth] are its colours; a woman has no
/// beard and her cloth falls further. With [staff] a rod stands in the right
/// hand; with [censer] a firepan with coals is held before. [skin] colours
/// the face and hands.
void figure(
  MeshBuilder b, {
  required int robe,
  required int cloth,
  bool woman = false,
  int beard = FigureColor.beard,
  bool staff = false,
  bool censer = false,
  int skin = FigureColor.skin,
}) {
  final s = math.min(b.maxSegments, 10);
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = robe;
    b.cylinder(
      const V3(0, .04, 0),
      const V3(0, 2.45, 0),
      woman ? .43 : .4,
      r2: .33,
      segments: s,
      piece: 3,
    );
    b.cylinder(
      const V3(0, 2.45, 0),
      const V3(0, _shoulder + .06, 0),
      .33,
      r2: .27,
      segments: s,
      piece: 3,
    );
    // Arms bent forward to the hands, or hanging.
    final forward = censer || staff;
    for (final z in [-1.0, 1.0]) {
      final hand = forward && (censer || z > 0)
          ? V3(.42, 1.62, z * .2)
          : V3(.2, 1.55, z * .36);
      b.tube(
        [V3(0, _shoulder - .02, z * .34), V3(.06, 2.05, z * .4), hand],
        .085,
        segments: math.min(s, 6),
      );
    }
    // A sash of the cloth's colour.
    b.color = cloth;
    b.cylinder(
      const V3(0, 1.86, 0),
      const V3(0, 1.98, 0),
      woman ? .41 : .38,
      segments: s,
    );
    // Neck, head and hands.
    b.color = skin;
    b.cylinder(
      const V3(0, _neck - .06, 0),
      const V3(0, _headY - .1, 0),
      .075,
      segments: math.min(s, 6),
    );
    b.sphere(const V3(0, _headY, 0), _headR, segments: s);
    for (final z in [-1.0, 1.0]) {
      final hand = forward && (censer || z > 0)
          ? V3(.48, 1.6, z * .2)
          : V3(.24, 1.5, z * .36);
      b.sphere(hand, .065, segments: math.min(s, 5));
    }
    if (!woman) {
      b.color = beard;
      b.sphere(
        const V3(.07, _headY - .1, 0),
        .115,
        segments: math.min(s, 6),
        squash: 1.25,
      );
    }
    // The head-cloth over the head, falling behind to the shoulders, or for
    // a woman to the waist.
    b.color = cloth;
    b.sphere(
      const V3(-.01, _headY + .03, 0),
      _headR + .03,
      segments: s,
      squash: .8,
    );
    b.cylinder(
      const V3(-.09, _headY + .02, 0),
      V3(-.16, woman ? 1.9 : 2.45, 0),
      .17,
      r2: woman ? .3 : .26,
      segments: math.min(s, 8),
      piece: 3,
    );
    if (staff) {
      b.color = 0xFF6B4E33;
      b.cylinder(
        const V3(.5, 0, .22),
        const V3(.52, 3.7, .22),
        .04,
        segments: 5,
      );
    }
    if (censer) {
      // A firepan (מַחְתָּה) with its handle, coals glowing in it.
      b.color = 0xFFB27A42;
      b.cylinder(
        const V3(.62, 1.55, 0),
        const V3(.62, 1.66, 0),
        .17,
        r2: .2,
        segments: math.min(s, 8),
      );
      b.cylinder(
        const V3(.5, 1.62, 0),
        const V3(.3, 1.62, 0),
        .025,
        segments: 4,
      );
      b.scoped(() {
        b
          ..emissive = true
          ..color = 0xFFFF7A2E;
        b.sphere(const V3(.62, 1.67, 0), .12, segments: 5, squash: .5);
      });
    }
  });
}
