// Aaron in the holy garments for glory and for beauty (Exodus 28; 39:1–31),
// and his sons in theirs (28:40–43; 39:27–29), standing figures in cubits.
// Each is built facing east (+x) about its feet; the garments are separate
// parts so each can be tapped. Only what shows is built: the tunic below
// the robe, the robe below the ephod, so no layer lies hidden just behind
// another for the painter's sort to get wrong.

import 'dart:math' as math;

import 'scene.dart';

abstract final class PriestColor {
  static const skin = 0xFFB98458;
  static const greyBeard = 0xFF9C958C;
  static const darkBeard = 0xFF3B2A1F;
  static const linen = 0xFFF4F0E6;
  static const blue = 0xFF2D4C9E;
  static const purple = 0xFF6E3A82;
  static const scarlet = 0xFFB02A2E;
  static const gold = 0xFFE3B649;
  static const onyx = 0xFF2E3B35;
}

/// The twelve stones of the breastplate in their four rows (28:17–20), from
/// the first on the right of the wearer; the colours are the model's
/// choice, since the stones are not all known.
const breastplateStones = <(String, int)>[
  ('אֹדֶם', 0xFFB0302A),
  ('פִּטְדָה', 0xFFC9C25A),
  ('בָּרֶקֶת', 0xFF2E8B57),
  ('נֹפֶךְ', 0xFF3FA7A0),
  ('סַפִּיר', 0xFF2F4FB5),
  ('יַהֲלֹם', 0xFFEDEDED),
  ('לֶשֶׁם', 0xFFD9822B),
  ('שְׁבוֹ', 0xFF9C7B5C),
  ('אַחְלָמָה', 0xFF7D4BA0),
  ('תַּרְשִׁישׁ', 0xFFD4B24C),
  ('שֹׁהַם', PriestColor.onyx),
  ('יָשְׁפֵה', 0xFF8C3B2E),
];

// Heights, in cubits, of a man of about 1.75 m.
const _neck = 2.64, _headY = 2.9, _headR = .16;
const _waist = 1.92, _shoulder = 2.6;

/// Head, neck and hands, with a beard of [beard]'s colour.
void _person(MeshBuilder b, int beard) {
  b.color = PriestColor.skin;
  b.cylinder(const V3(0, _neck - .06, 0), const V3(0, _headY - .1, 0), .075);
  b.sphere(const V3(0, _headY, 0), _headR, segments: 10);
  for (final z in [-1.0, 1.0]) {
    b.sphere(V3(.27, 1.5, z * .33), .065, segments: 6);
  }
  b.color = beard;
  b.sphere(const V3(.07, _headY - .1, 0), .115, segments: 8, squash: 1.25);
}

/// Sleeves of white linen, the arms hanging a little forward.
void _sleeves(MeshBuilder b) {
  b.color = PriestColor.linen;
  for (final z in [-1.0, 1.0]) {
    b.tube(
      [
        V3(0, _shoulder - .02, z * .36),
        V3(.06, 2.05, z * .41),
        V3(.24, 1.58, z * .34),
      ],
      .08,
      segments: 6,
    );
  }
}

/// A sash's two ends, hanging from the waist on the wearer's left front.
void _sashEnds(MeshBuilder b, double r) {
  b
    ..tex = Tex.screen
    ..color = 0xFFFFFFFF;
  for (final z in [-.1, -.2]) {
    final x = math.sqrt(r * r - z * z) + .03;
    b.box(V3(x - .015, 1.1, z - .03), V3(x + .015, _waist, z + .03), cell: 1);
  }
}

/// Aaron, his feet at the origin, facing +x. [part] sets the part each
/// garment is drawn as: tunic, robe, ephod, breastplate, turban, sash and
/// (the man himself) aaron.
void highPriest(MeshBuilder b, void Function(String id, void Function()) part) {
  // The robe's hem and the ephod's skirts.
  const hem = .62, ephodFoot = 1.38;
  part('tunic', () {
    // Below the robe: the tunic of checker work (28:39), to the feet.
    b.color = PriestColor.linen;
    b.cylinder(
      const V3(0, .04, 0),
      const V3(0, hem + .06, 0),
      .34,
      r2: .35,
      segments: 14,
      piece: .3,
    );
    _sleeves(b);
  });
  part('robe', () {
    // All of blue (28:31), seen below the ephod and at the neck.
    b.color = PriestColor.blue;
    b.cylinder(
      const V3(0, hem, 0),
      const V3(0, ephodFoot + .06, 0),
      .45,
      r2: .375,
      segments: 16,
      caps: false,
      piece: .3,
    );
    b.annulus(const V3(0, hem, 0), .35, .45, segments: 16, down: true);
    // The hole for the head, bound round so it is not torn (28:32).
    b.cylinder(
      const V3(0, _shoulder + .04, 0),
      const V3(0, _neck + .04, 0),
      .13,
      segments: 10,
    );
    // A golden bell and a pomegranate, round about the hem (28:33–34).
    const n = 16;
    const colours = [PriestColor.blue, PriestColor.purple, PriestColor.scarlet];
    for (var i = 0; i < 2 * n; i++) {
      final t = i / (2 * n) * math.pi * 2;
      final at = V3(math.cos(t) * .47, hem - .03, math.sin(t) * .47);
      if (i.isEven) {
        b.color = colours[(i ~/ 2) % 3];
        b.bead(at, .045);
      } else {
        b.color = PriestColor.gold;
        b.cylinder(
          at + const V3(0, .03, 0),
          at - const V3(0, .06, 0),
          .012,
          r2: .04,
          segments: 6,
        );
      }
    }
  });
  part('ephod', () {
    // Gold, blue, purple, scarlet and fine twined linen (28:6), from the
    // skirts to the shoulders.
    b
      ..tex = Tex.screen
      ..color = 0xFFFFFFFF;
    b.cylinder(
      const V3(0, ephodFoot, 0),
      const V3(0, 2.5, 0),
      .405,
      r2: .385,
      segments: 16,
      caps: false,
      piece: .3,
    );
    b.cylinder(
      const V3(0, 2.5, 0),
      const V3(0, _shoulder + .06, 0),
      .385,
      r2: .3,
      segments: 16,
      piece: .3,
    );
    // The skilfully woven band (28:8).
    b.cylinder(
      const V3(0, _waist - .06, 0),
      const V3(0, _waist + .06, 0),
      .415,
      segments: 16,
      piece: .3,
    );
    // The two shoulder pieces, joined at its two edges (28:7), and on them
    // the two onyx stones with the names, in settings of gold (28:9–12).
    for (final z in [-1.0, 1.0]) {
      b.box(
        V3(-.13, _shoulder, z * .36 - .07),
        V3(.13, _shoulder + .1, z * .36 + .07),
        cell: 1,
      );
      b.scoped(() {
        b
          ..tex = Tex.solid
          ..color = PriestColor.gold;
        b.box(
          V3(-.08, _shoulder + .1, z * .36 - .055),
          V3(.08, _shoulder + .13, z * .36 + .055),
          cell: 1,
        );
        b.color = PriestColor.onyx;
        b.box(
          V3(-.06, _shoulder + .13, z * .36 - .04),
          V3(.06, _shoulder + .16, z * .36 + .04),
          cell: 1,
        );
      });
    }
  });
  part('breastplate', () {
    // Foursquare, doubled, a span each way (28:16), its gold settings
    // holding four rows of three stones (28:17–21).
    const front = .44, top = 2.52, span = .5;
    b.color = PriestColor.gold;
    b.box(
      const V3(front - .05, top - span, -span / 2),
      const V3(front, top, span / 2),
      cell: 1,
    );
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 3; col++) {
        b.color = breastplateStones[row * 3 + col].$2;
        final y = top - .07 - row * .12, z = (col - 1) * .15;
        b.box(
          V3(front, y - .045, z - .05),
          V3(front + .03, y + .045, z + .05),
          cell: 1,
        );
      }
    }
    // Chains of gold to the shoulder settings (28:22–25), and a lace of
    // blue from its lower rings to the band (28:26–28).
    b.color = PriestColor.gold;
    for (final z in [-1.0, 1.0]) {
      b.cord(
        V3(front - .02, top, z * .22),
        V3(.04, _shoulder + .12, z * .36),
        .025,
      );
    }
    b.color = PriestColor.blue;
    for (final z in [-1.0, 1.0]) {
      b.cord(
        V3(front - .02, top - span, z * .22),
        V3(.43, _waist + .06, z * .2),
        .025,
      );
    }
  });
  part('sash', () => _sashEnds(b, .41));
  part('turban', () {
    // Fine linen (28:39), and on its forefront the plate of pure gold,
    // "Holiness to Yahweh", on a lace of blue (28:36–38).
    b.color = PriestColor.linen;
    b.cylinder(
      const V3(0, _headY - .02, 0),
      const V3(0, _headY + .26, 0),
      .185,
      r2: .2,
      segments: 12,
    );
    b.color = PriestColor.blue;
    b.cylinder(
      const V3(0, _headY + .06, 0),
      const V3(0, _headY + .09, 0),
      .207,
      segments: 12,
      caps: false,
    );
    b.color = PriestColor.gold;
    b.box(
      const V3(.19, _headY + .03, -.08),
      const V3(.215, _headY + .12, .08),
      cell: 1,
    );
  });
  part('aaron', () => _person(b, PriestColor.greyBeard));
}

/// One of Aaron's sons, his feet at the origin, facing +x: the tunic, the
/// sash and the cap (28:40), all drawn as one part.
void priestSon(MeshBuilder b) {
  b.color = PriestColor.linen;
  b.cylinder(
    const V3(0, .04, 0),
    const V3(0, 2.5, 0),
    .41,
    r2: .34,
    segments: 14,
    piece: .3,
  );
  b.cylinder(
    const V3(0, 2.5, 0),
    const V3(0, _shoulder + .06, 0),
    .34,
    r2: .28,
    segments: 14,
    piece: .3,
  );
  _sleeves(b);
  b.scoped(() {
    b
      ..tex = Tex.screen
      ..color = 0xFFFFFFFF;
    b.cylinder(
      const V3(0, _waist - .06, 0),
      const V3(0, _waist + .06, 0),
      .39,
      segments: 14,
      piece: .3,
    );
    _sashEnds(b, .385);
  });
  _person(b, PriestColor.darkBeard);
  // The cap (מִגְבָּעָה), drawn as a round linen cap.
  b.color = PriestColor.linen;
  b.cylinder(
    const V3(0, _headY + .02, 0),
    const V3(0, _headY + .12, 0),
    .17,
    segments: 12,
    caps: false,
  );
  b.sphere(const V3(0, _headY + .12, 0), .17, segments: 12, squash: .5);
}
