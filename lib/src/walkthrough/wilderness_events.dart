// Events at the tabernacle in the wilderness whose places are not known:
// the seventy elders at Kibroth-hattaavah (Numbers 11), Miriam at Hazeroth
// (12), Korah's company (16) and the twelve rods (17). They are shown on the
// tabernacle model's own sand, each figure drawn only at the stations that
// name it (WalkModel.eventParts).
//
// Numbers 16–17 are cited as the Hebrew text numbers them: English
// 16:36–50 is Hebrew 17:1–15, and English 17:1–13 is Hebrew 17:16–28.

import 'dart:math' as math;

import 'figures.dart';
import 'scene.dart';
import 'walk_model.dart';

const _num = ScripturePassage.numbers;

/// The figures' parts, after the tabernacle's own.
const wildernessEventParts = <WalkPart>[
  WalkPart(
    id: 'elders',
    name: 'The seventy elders',
    hebrew: 'שִׁבְעִים אִישׁ מִזִּקְנֵי יִשְׂרָאֵל',
    transliteration: 'shivim ish mizziqnei yisrael',
    text:
        '"Gather unto me seventy men of the elders of Israel … and bring them '
        'unto the tent of meeting, that they may stand there with thee" '
        '(Numbers 11:16). Moses "gathered the seventy men of the elders of '
        'the people, and set them round about the tent. And Yahweh came down '
        'in a cloud, and spake unto him, and took of the spirit that was upon '
        'him, and gave it unto the seventy elders" (11:24–25). Two, Eldad and '
        'Medad, remained in the camp and prophesied there (11:26).',
    passages: [
      ScripturePassage(_num, 11, 16, 17),
      ScripturePassage(_num, 11, 24, 30),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.exodus, 24, 9, 11)],
    notStated:
        'The place is Kibroth-hattaavah (11:34), which is not known. How '
        'they stood round the tent, and their dress, are the model’s.',
  ),
  WalkPart(
    id: 'miriam',
    name: 'Miriam, Aaron and Moses',
    hebrew: 'מִרְיָם',
    transliteration: 'miryam',
    text:
        '"Come out ye three unto the tent of meeting. And they three came '
        'out. And Yahweh came down in the pillar of the cloud, and stood in '
        'the door of the tent, and called Aaron and Miriam" (Numbers '
        '12:4–5). "My servant Moses is not so, who is faithful in all mine '
        'house" (12:7).',
    passages: [ScripturePassage(_num, 12, 1, 9)],
    seeAlso: [ScripturePassage(ScripturePassage.hebrews, 3, 2, 5)],
    notStated:
        'At Hazeroth (11:35), which is not known. Aaron is drawn in the holy '
        'garments, as he stands at the door; Moses and Miriam in dress of '
        'the model’s choice.',
  ),
  WalkPart(
    id: 'miriamLeprous',
    name: 'Miriam, white as snow',
    hebrew: 'מְצֹרַעַת כַּשָּׁלֶג',
    transliteration: 'metsoraat kashaleg',
    text:
        '"And the cloud departed from off the tent; and, behold, Miriam '
        'became leprous, white as snow" (Numbers 12:10). Moses cried, "Heal '
        'her now, O God" (12:13), and she was shut out of the camp seven '
        'days; "the people journeyed not till Miriam was brought in again" '
        '(12:15).',
    passages: [ScripturePassage(_num, 12, 10, 16)],
    seeAlso: [ScripturePassage(ScripturePassage.deuteronomy, 24, 9)],
  ),
  WalkPart(
    id: 'korah',
    name: 'Korah and his company',
    hebrew: 'עֲדַת קֹרַח',
    transliteration: 'adat qorach',
    text:
        '"And they took every man his censer, and put fire in them, and laid '
        'incense thereon, and stood in the door of the tent of meeting with '
        'Moses and Aaron. And Korah gathered all the congregation against '
        'them unto the door of the tent of meeting: and the glory of Yahweh '
        'appeared unto all the congregation" (Numbers 16:18–19). "And there '
        'came out a fire from Yahweh, and consumed the two hundred and fifty '
        'men that offered incense" (16:35). Their censers were beaten into '
        'plates for a covering of the altar (17:3–4; English 16:38–39).',
    passages: [
      ScripturePassage(_num, 16, 1, 3),
      ScripturePassage(_num, 16, 16, 19),
      ScripturePassage(_num, 16, 35),
      ScripturePassage(_num, 17, 1, 5),
    ],
    seeAlso: [
      ScripturePassage(_num, 26, 9, 11),
      ScripturePassage(ScripturePassage.psalms, 106, 16, 18),
    ],
    notStated:
        'Where in the wilderness is not stated. The 250 are drawn in rows in '
        'the court facing the tent, Korah before them; how they stood is the '
        'model’s.',
  ),
  WalkPart(
    id: 'rods',
    name: 'The twelve rods',
    hebrew: 'מַטּוֹת',
    transliteration: 'mattot',
    text:
        '"Take of every one of them a rod according to the house of their '
        'fathers … twelve rods: write thou every man’s name upon his rod. And '
        'thou shalt write Aaron’s name upon the rod of Levi … And thou shalt '
        'lay them up in the tent of meeting before the testimony" (Numbers '
        '17:17–19; English 17:2–4).',
    passages: [ScripturePassage(_num, 17, 16, 22)],
    notStated:
        'The rods’ length, and how they were laid before the testimony, are '
        'not given; they are drawn lying side by side before the ark.',
  ),
  WalkPart(
    id: 'aaronsRod',
    name: 'Aaron’s rod that budded',
    hebrew: 'מַטֵּה אַהֲרֹן',
    transliteration: 'matteh aharon',
    text:
        '"And it came to pass, that on the morrow Moses went into the tent of '
        'the testimony; and, behold, the rod of Aaron for the house of Levi '
        'was budded, and brought forth buds, and bloomed blossoms, and '
        'yielded almonds" (Numbers 17:23; English 17:8). It was kept "before '
        'the testimony, to be kept for a token" (17:25). The ark held "the '
        'golden pot that had manna, and Aaron’s rod that budded, and the '
        'tables of the covenant" (Hebrews 9:4).',
    passages: [ScripturePassage(_num, 17, 23, 26)],
    seeAlso: [ScripturePassage(ScripturePassage.hebrews, 9, 4)],
    notStated:
        'Buds, blossoms and almonds are drawn together along it, as the text '
        'gives all three; their number is not stated.',
  ),
];

/// The ids of the event parts, drawn only at their stations.
final wildernessEventIds = {for (final p in wildernessEventParts) p.id};

/// The way through the events.
const wildernessEventTour = WalkTour(
  'In the wilderness',
  [
    'The seventy elders round the tent',
    'Miriam, Aaron and Moses at the door',
    'Miriam white as snow',
    'Korah’s company with their censers',
    'The twelve rods before the testimony',
    'Aaron’s rod that budded',
  ],
  summary:
      'At places not known: the elders, Miriam, Korah’s company and the rods '
      '(Numbers 11–17).',
);

/// The stations of [wildernessEventTour]. [presence] is the layer of the
/// cloud and the fire.
List<WalkStation> wildernessEventStations(WalkLayer presence) => [
  WalkStation(
    title: 'The seventy elders round the tent',
    parts: ['elders'],
    eye: const V3(34, 20, 32),
    target: const V3(-14, 2, 0),
    night: false,
    shown: {presence},
    intro:
        '"And he gathered the seventy men of the elders of the people, and '
        'set them round about the tent" (Numbers 11:24). At Kibroth-hattaavah, '
        'its place not known.',
  ),
  WalkStation(
    title: 'Miriam, Aaron and Moses at the door',
    parts: ['miriam'],
    eye: const V3(14, 4, 9),
    target: const V3(6.5, 2.5, 0),
    night: false,
    shown: {presence},
    intro:
        '"And Yahweh came down in the pillar of the cloud, and stood in the '
        'door of the tent, and called Aaron and Miriam" (Numbers 12:5). At '
        'Hazeroth, its place not known.',
  ),
  WalkStation(
    title: 'Miriam white as snow',
    parts: ['miriamLeprous'],
    eye: const V3(4.2, 3.4, 5.2),
    target: const V3(8, 2.5, 1.6),
    night: false,
    intro:
        '"And the cloud departed from off the tent; and, behold, Miriam '
        'became leprous, white as snow: and Aaron looked upon Miriam" '
        '(Numbers 12:10).',
  ),
  WalkStation(
    title: 'Korah’s company with their censers',
    parts: ['korah'],
    eye: const V3(62, 16, 34),
    target: const V3(22, 2, 0),
    night: false,
    shown: {presence},
    intro:
        '"And they took every man his censer … and stood in the door of the '
        'tent of meeting with Moses and Aaron … and the glory of Yahweh '
        'appeared unto all the congregation" (Numbers 16:18–19).',
  ),
  WalkStation(
    title: 'The twelve rods before the testimony',
    parts: ['rods', 'aaronsRod'],
    eye: const V3(-20.6, 3.6, 2.6),
    target: const V3(-23, .3, 0),
    intro:
        '"And Moses laid up the rods before Yahweh in the tent of witness" '
        '(Numbers 17:22; English 17:7).',
  ),
  WalkStation(
    title: 'Aaron’s rod that budded',
    parts: ['aaronsRod', 'rods'],
    eye: const V3(-21.3, 1.5, -.9),
    target: const V3(-22.4, .15, .2),
    intro:
        '"Behold, the rod of Aaron for the house of Levi was budded, and '
        'brought forth buds, and bloomed blossoms, and yielded almonds" '
        '(Numbers 17:23; English 17:8).',
  ),
];

/// Lays the figures, each as its part. [part] sets the part and layer.
void buildWildernessEvents(
  MeshBuilder b,
  void Function(String id, void Function() build) part,
) {
  final rnd = math.Random(17);
  int robe() => FigureColor.robes[rnd.nextInt(FigureColor.robes.length)];
  int cloth() => FigureColor.cloths[rnd.nextInt(FigureColor.cloths.length)];

  /// A figure at ([x], [z]) facing toward ([tx], [tz]).
  void at(
    double x,
    double z, {
    double? face,
    double tx = 0,
    double tz = 0,
    bool woman = false,
    bool staff = false,
    bool censer = false,
    int? robeColor,
    int? clothColor,
    int beard = FigureColor.beard,
    int skin = FigureColor.skin,
  }) {
    b.scoped(() {
      b
        ..origin = V3(x, 0, z)
        ..yaw = face ?? math.atan2(tz - z, tx - x);
      figure(
        b,
        robe: robeColor ?? robe(),
        cloth: clothColor ?? cloth(),
        woman: woman,
        staff: staff,
        censer: censer,
        beard: beard,
        skin: skin,
      );
    });
  }

  // Moses before the door, his rod in hand, facing the people or [face].
  void moses(double x, double z, {double face = 0}) => at(
    x,
    z,
    face: face,
    staff: true,
    robeColor: 0xFF6E5A48,
    clothColor: 0xFFE6DDC8,
    beard: FigureColor.grey,
  );

  part('elders', () {
    b.maxSegments = 7;
    // Round the tent, outside its cords: a rectangle about it.
    const x0 = -37.0, x1 = 9.0, z0 = -10.5, z1 = 10.5;
    const perimeter = 2 * ((x1 - x0) + (z1 - z0));
    for (var i = 0; i < 70; i++) {
      var d = (i + .5) / 70 * perimeter;
      double x, z;
      if (d < x1 - x0) {
        (x, z) = (x0 + d, z0);
      } else if ((d -= x1 - x0) < z1 - z0) {
        (x, z) = (x1, z0 + d);
      } else if ((d -= z1 - z0) < x1 - x0) {
        (x, z) = (x1 - d, z1);
      } else {
        d -= x1 - x0;
        (x, z) = (x0, z1 - d);
      }
      // The laver stands before the door: none in its place.
      if ((x - 12).abs() < 2.5 && z.abs() < 2.5) x -= 2.5;
      at(
        x,
        z,
        tx: x.clamp(-30.0, 0.0),
        tz: 0,
        beard: rnd.nextBool() ? FigureColor.grey : FigureColor.beard,
      );
    }
    moses(7.6, -2.6);
  });

  part('miriam', () {
    moses(8, -1.6, face: math.pi);
    at(
      8,
      1.6,
      face: math.pi,
      woman: true,
      robeColor: 0xFF7C4F3A,
      clothColor: 0xFFCFC0A4,
    );
  });

  part('miriamLeprous', () {
    moses(8, -1.6, face: math.pi);
    at(
      8,
      1.6,
      face: math.pi,
      woman: true,
      robeColor: 0xFF7C4F3A,
      clothColor: 0xFFCFC0A4,
      skin: FigureColor.snow,
    );
  });

  part('korah', () {
    b.maxSegments = 6;
    // The 250 in rows across the court's eastern half, facing the door.
    var n = 0;
    for (var row = 0; row < 11 && n < 250; row++) {
      final x = 31.0 + row * 1.6;
      for (var k = 0; k < 24 && n < 250; k++) {
        final z = -21.9 + k * 1.9 + (row.isOdd ? .5 : 0);
        at(x, z, face: math.pi, censer: true);
        n++;
      }
    }
    // Korah before them, near the altar.
    at(
      28.6,
      -7,
      face: math.pi,
      censer: true,
      robeColor: 0xFF5F5F55,
      clothColor: 0xFFE6DDC8,
    );
    moses(8.4, -2.4);
  });

  // The rods lie side by side before the ark, Aaron's in the middle.
  const length = 2.6, x0 = -20.8;
  const zs = [
    -2.2, -1.8, -1.4, -1.0, -.6, -.2, .2, .6, 1.0, 1.4, 1.8, 2.2, //
  ];
  const aaron = 6;
  part('rods', () {
    b
      ..tex = Tex.solid
      ..color = 0xFF7A5A3C;
    for (var i = 0; i < zs.length; i++) {
      if (i == aaron) continue;
      b.cylinder(
        V3(x0, .05, zs[i]),
        V3(x0 - length, .05, zs[i]),
        .045,
        segments: 6,
      );
    }
  });
  part('aaronsRod', () {
    final z = zs[aaron];
    b
      ..tex = Tex.solid
      ..color = 0xFF7A5A3C;
    b.cylinder(V3(x0, .05, z), V3(x0 - length, .05, z), .045, segments: 6);
    final r = math.Random(23);
    for (var k = 0; k < 22; k++) {
      final t = .08 + k / 22 * .88;
      final x = x0 - t * length;
      final side = r.nextDouble() * math.pi;
      final p = V3(x, .05 + math.sin(side) * .07, z + math.cos(side) * .07);
      switch (k % 3) {
        case 0: // a bud
          b.color = 0xFF7FA04A;
          b.sphere(p, .035, segments: 5);
        case 1: // a blossom, white flushed with pink
          b.color = 0xFFF5E6EA;
          b.sphere(p, .06, segments: 6, squash: .5);
        default: // an almond in its green hull
          b.color = 0xFF9CB06A;
          b.sphere(p, .05, segments: 6, squash: 1.6);
      }
    }
  });
}
