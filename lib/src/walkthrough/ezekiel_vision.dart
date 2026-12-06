// Ezekiel's vision by the river Chebar (Ezekiel 1): the whirlwind out of
// the north, and in it the chariot of the cherubim (glory.dart), coming
// down to stand before Ezekiel on the far bank, with the throne and the
// likeness of a man upon it, and the bow round about. Each part carries
// what it stands for (ezekiel_vision_parts.dart).
//
// World axes, in cubits: x east, y up, z south. The chariot stands at the
// middle, facing south across the river toward Ezekiel; it comes from the
// north.

import 'dart:math' as math;

import 'ezekiel_vision_parts.dart';
import 'fire.dart';
import 'glory.dart';
import 'scene.dart';
import 'walk_model.dart';

enum EzekielVisionLayer implements WalkLayer {
  ground('Ground'),
  river('The river and the captives'),
  cloud('The cloud and the whirlwind'),
  chariot('The chariot');

  const EzekielVisionLayer(this.label);
  @override
  final String label;
  @override
  bool get menu => true;
  @override
  int get bit => 1 << index;
}

/// What moves: the chariot, and each of its wheels turning as it comes.
enum EzekielVisionMotion {
  chariot,
  wheel0,
  wheel1,
  wheel2,
  wheel3;

  int get number => index + 1;
}

/// The river Chebar's middle and half its width, south of the chariot.
const chebarZ = 44.0, chebarHalf = 6.0;

/// Where Ezekiel stands, on the south bank, looking north.
const ezekielAt = V3(0, 0, 58);

/// The chariot faces south: its own +x is the world's +z.
const chariotYaw = math.pi / 2;

/// Where the chariot comes from, before it stands: far to the north and
/// high, "lifted up from the earth" (Ezekiel 1:19).
const chariotFrom = V3(0, 70, -460);

/// Wheel [k]'s middle in the world, the chariot standing.
V3 wheelAt(int k) {
  final c = gloryWheelCentre(k);
  final cs = math.cos(chariotYaw), sn = math.sin(chariotYaw);
  return V3(c.x * cs - c.z * sn, c.y, c.x * sn + c.z * cs);
}

class EzekielVisionModel extends WalkModel {
  EzekielVisionModel._();

  @override
  String get id => 'ezekielVision';
  @override
  String get title => 'The vision of the glory';
  @override
  String get indexTitle => 'Ezekiel\'s vision of the glory';
  @override
  String get summary =>
      'The whirlwind out of the north, the four living creatures and their '
      'wheels, the firmament, and the likeness of a man upon the throne, '
      'with what each stands for.';
  @override
  List<WalkPart> get parts => ezekielVisionParts;
  @override
  List<WalkLayer> get layers => EzekielVisionLayer.values;
  @override
  double get extent => 700;
  @override
  double get ceiling => 300;

  @override
  late final List<WalkStation> stations = [
    const WalkStation(
      title: 'By the river Chebar',
      parts: ['chebar', 'ezekiel'],
      eye: V3(16, 3.4, 76),
      target: V3(0, 7, 20),
      intro:
          '"As I was among the captives by the river of Chebar, that the '
          'heavens were opened, and I saw visions of God" (Ezekiel 1:1).',
    ),
    const WalkStation(
      title: 'A whirlwind out of the north',
      parts: ['cloud'],
      eye: V3(9, 4.5, 64),
      target: V3(0, 22, -60),
      intro:
          '"And I looked, and, behold, a whirlwind came out of the north, a '
          'great cloud, and a fire infolding itself, and a brightness was '
          'about it" (Ezekiel 1:4).',
    ),
    const WalkStation(
      title: 'Four living creatures',
      parts: ['creatures'],
      eye: V3(24, 9, 30),
      target: V3(0, 7, 0),
      intro:
          '"Also out of the midst thereof came the likeness of four living '
          'creatures. And this was their appearance; they had the likeness '
          'of a man" (Ezekiel 1:5).',
    ),
    const WalkStation(
      title: 'Four faces',
      parts: ['faces'],
      eye: V3(1.6, 9.4, 12.2),
      target: V3(0, 8.8, 6),
      intro:
          '"They four had the face of a man, and the face of a lion, on the '
          'right side: and they four had the face of an ox on the left side; '
          'they four also had the face of an eagle" (Ezekiel 1:10).',
    ),
    const WalkStation(
      title: 'Their wings joined one to another',
      parts: ['wings'],
      eye: V3(-17, 15, 17),
      target: V3(0, 11, 0),
      intro:
          '"Their wings were stretched upward; two wings of every one were '
          'joined one to another, and two covered their bodies" (Ezekiel '
          '1:11).',
    ),
    const WalkStation(
      title: 'Coals of fire, and lightning',
      parts: ['fire'],
      eye: V3(0, 12.5, 3.4),
      target: V3(0, 2.5, 0),
      intro:
          '"Their appearance was like burning coals of fire, and like the '
          'appearance of lamps: it went up and down among the living '
          'creatures; and the fire was bright, and out of the fire went '
          'forth lightning" (Ezekiel 1:13).',
    ),
    WalkStation(
      title: 'A wheel upon the earth',
      parts: const ['wheels'],
      eye: wheelAt(0) + const V3(-13, 1.5, 14),
      target: wheelAt(0),
      intro:
          '"Behold one wheel upon the earth by the living creatures … and '
          'their appearance and their work was as it were a wheel in the '
          'middle of a wheel" (Ezekiel 1:15–16).',
    ),
    WalkStation(
      title: 'Their rings full of eyes',
      parts: const ['eyes'],
      eye: wheelAt(0) + const V3(-5, -1, 6),
      target: wheelAt(0) + const V3(0, -1, 0),
      intro:
          '"As for their rings, they were so high that they were dreadful; '
          'and their rings were full of eyes round about them four" (Ezekiel '
          '1:18).',
    ),
    const WalkStation(
      title: 'The firmament',
      parts: ['firmament'],
      eye: V3(24, 11, 28),
      target: V3(0, 14, 0),
      intro:
          '"And the likeness of the firmament upon the heads of the living '
          'creature was as the colour of the terrible crystal, stretched '
          'forth over their heads above" (Ezekiel 1:22).',
    ),
    const WalkStation(
      title: 'The likeness of a throne',
      parts: ['throne'],
      eye: V3(9, 24, 22),
      target: V3(0, 18, 0),
      intro:
          '"And above the firmament that was over their heads was the '
          'likeness of a throne, as the appearance of a sapphire stone" '
          '(Ezekiel 1:26).',
    ),
    const WalkStation(
      title: 'The appearance of a man',
      parts: ['man'],
      eye: V3(3, 22, 12),
      target: V3(0, 19.5, 0),
      intro:
          '"And upon the likeness of the throne was the likeness as the '
          'appearance of a man above upon it … as the colour of amber … and '
          'from the appearance of his loins even downward, I saw as it were '
          'the appearance of fire" (Ezekiel 1:26–27).',
    ),
    const WalkStation(
      title: 'As the bow in the cloud',
      parts: ['bow'],
      eye: V3(0, 6, 54),
      target: V3(0, 18, 0),
      intro:
          '"As the appearance of the bow that is in the cloud in the day of '
          'rain, so was the appearance of the brightness round about. This '
          'was the appearance of the likeness of the glory of Yahweh" '
          '(Ezekiel 1:28).',
    ),
    const WalkStation(
      title: 'I fell upon my face',
      parts: ['man', 'bow'],
      eye: V3(.5, .9, 56.5),
      target: V3(0, 17, 0),
      intro:
          '"And when I saw it, I fell upon my face, and I heard a voice of '
          'one that spake" (Ezekiel 1:28).',
    ),
  ];

  /// The chariot comes down out of the north and stands, its wheels
  /// turning as it comes and still when it stands: "when those went,
  /// these went; and when those stood, these stood" (Ezekiel 1:21).
  @override
  List<WalkMotion> get motions => [
    const WalkMotion(
      plays: {'A whirlwind out of the north': 1},
      pivot: V3.zero,
      pose: _coming,
    ),
    for (var k = 0; k < 4; k++)
      WalkMotion(
        plays: const {'A whirlwind out of the north': 1},
        pivot: wheelAt(k),
        pose: _rolling,
      ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);

    // The ground first, then the river on it.
    b.scoped(() {
      b
        ..ground = true
        ..layer = EzekielVisionLayer.ground.index
        ..tex = Tex.sand
        ..color = 0xFFD6C595;
      for (var x = -700.0; x < 700; x += 100) {
        for (var z = -700.0; z < 700; z += 100) {
          final near = x.abs() < 200 && z.abs() < 200;
          b.grid(
            V3(x, 0, z),
            const V3(0, 0, 100),
            const V3(100, 0, 0),
            near ? 8 : 3,
            near ? 8 : 3,
            normal: V3.up,
          );
        }
      }
    });
    b.scoped(() {
      b
        ..layer = EzekielVisionLayer.river.index
        ..part = p('chebar');
      _chebar(b);
    });
    b.scoped(() {
      b
        ..layer = EzekielVisionLayer.river.index
        ..part = p('ezekiel');
      _captives(b);
    });

    // The chariot, built standing; it moves as a whole, and its wheels
    // turn as they go.
    b.scoped(() {
      b
        ..layer = EzekielVisionLayer.cloud.index
        ..part = p('cloud')
        ..motion = EzekielVisionMotion.chariot.number;
      _cloud(b);
    });
    b.scoped(() {
      b
        ..layer = EzekielVisionLayer.chariot.index
        ..motion = EzekielVisionMotion.chariot.number
        ..yaw = chariotYaw;
      gloryChariot(
        b,
        parts: GloryParts(
          creatures: p('creatures'),
          faces: p('faces'),
          wings: p('wings'),
          fire: p('fire'),
          wheels: p('wheels'),
          eyes: p('eyes'),
          firmament: p('firmament'),
          throne: p('throne'),
          man: p('man'),
          bow: p('bow'),
        ),
        wheelMotions: [
          EzekielVisionMotion.wheel0.number,
          EzekielVisionMotion.wheel1.number,
          EzekielVisionMotion.wheel2.number,
          EzekielVisionMotion.wheel3.number,
        ],
      );
    });
    return b.build();
  }

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) => RenderOptions(
    hiddenLayers: hidden,
    highlightPart: highlightPart,
    dark: night,
    glow: night && hidden & EzekielVisionLayer.chariot.bit == 0
        ? const V3(0, 18, 0)
        : null,
    fogStart: 300,
    fogRange: 2500,
    fogMost: .4,
  );

  @override
  List<String> itemParts(String part) => switch (part) {
    'creatures' || 'faces' || 'wings' => ['creatures', 'faces', 'wings'],
    'wheels' || 'eyes' => ['wheels', 'eyes'],
    'throne' || 'man' || 'bow' => ['throne', 'man', 'bow'],
    _ => [part],
  };

  @override
  String get about =>
      'The vision Ezekiel saw by the river Chebar in the land of the '
      'Chaldeans, in the fifth year of Jehoiachin\'s captivity (Ezekiel '
      '1), drawn as he describes it, with what each part stands for.\n\n'
      'The readings taken:\n'
      '• In Ezekiel\'s day the glory of Yahweh comes out of the north, the '
      'way Babylon came, to judge Jerusalem; it leaves the temple and the '
      'city before they fall (10:18–19; 11:22–23).\n'
      '• In the age to come, as John Thomas read it, the vision is "the '
      'Messiah upon his throne, surrounded by his saints": the living '
      'creatures and their wheels the saints glorified, the chariot of the '
      'cherubim; the four faces the standards of the four camps of Israel; '
      'the eyes the multitude of the saints; the man upon the throne the '
      'Lord Jesus; the bow the covenant.\n\n'
      'Daniel saw the same throne upon its wheels with another focus, '
      'its throne like the fiery flame and its wheels as burning fire '
      '(Daniel 7:9); each is drawn as its prophet describes it.\n\n'
      'Sizes the text does not give are chosen to be seen: the living '
      'creatures are ten cubits high, as the cherubim of Solomon\'s oracle, '
      'and the wheels eleven cubits across. Royal cubits of about 52.5 cm '
      'give the scale.\n\n'
      'After John Thomas, Elpis Israel ch. 5 and Eureka vol. 2 ch. 4.\n\n'
      'Tap a part to see what the text says, what it stands for, and what '
      'the text leaves open.';
}

final ezekielVisionModel = EzekielVisionModel._();

/// How far along the chariot's coming is, [t] seconds on, 0 to 1: swift
/// at first, slowing as it comes down to stand.
const _comeFor = 9.0;
double _come(double t) {
  final u = (t / _comeFor).clamp(0.0, 1.0);
  return 1 - (1 - u) * (1 - u) * (1 - u);
}

Pose _coming(double t) {
  if (t >= _comeFor) return Pose.rest;
  return Pose(offset: chariotFrom * (1 - _come(t)));
}

/// A wheel goes with the chariot and turns as it rolls on toward the
/// south: by the ground it covers over its radius.
Pose _rolling(double t) {
  if (t >= _comeFor) return Pose.rest;
  final left = 1 - _come(t);
  return Pose(
    offset: chariotFrom * left,
    pitch: -chariotFrom.z.abs() * left / gloryWheelRadius,
  );
}

/// The river Chebar, a canal across the plain, its banks green, with reeds.
void _chebar(MeshBuilder b) {
  b.scoped(() {
    b
      ..ground = true
      ..tex = Tex.solid;
    for (var x = -700.0; x < 700; x += 50) {
      final z0 = chebarZ + math.sin(x / 160) * 4;
      final z1 = chebarZ + math.sin((x + 50) / 160) * 4;
      b
        ..color = 0xFF8FA36A
        ..quad(
          V3(x, 0, z0 - chebarHalf - 5),
          V3(x, 0, z0 + chebarHalf + 5),
          V3(x + 50, 0, z1 + chebarHalf + 5),
          V3(x + 50, 0, z1 - chebarHalf - 5),
          normal: V3.up,
        )
        ..color = 0xFF4A7A8C
        ..quad(
          V3(x, 0, z0 - chebarHalf),
          V3(x, 0, z0 + chebarHalf),
          V3(x + 50, 0, z1 + chebarHalf),
          V3(x + 50, 0, z1 - chebarHalf),
          normal: V3.up,
        );
    }
    b
      ..ground = false
      ..maxSegments = 4
      ..color = 0xFF6E8A42;
    final r = math.Random(7);
    for (var k = 0; k < 160; k++) {
      final x = -120 + r.nextDouble() * 240;
      // None in the way of Ezekiel's sight across the river.
      if (x.abs() < 7) continue;
      final side = r.nextBool() ? 1.0 : -1.0;
      final z =
          chebarZ +
          math.sin(x / 160) * 4 +
          side * (chebarHalf + .5 + r.nextDouble() * 3);
      final h = 1.5 + r.nextDouble() * 2;
      b.cylinder(
        V3(x, 0, z),
        V3(x + (r.nextDouble() - .5) * .6, h, z),
        .06,
        r2: .02,
        segments: 3,
      );
    }
  });
}

/// Ezekiel on the south bank, looking north, and a few of the captives
/// behind him by their tents.
void _captives(MeshBuilder b) {
  b.scoped(() {
    b
      ..origin = ezekielAt
      ..yaw = -math.pi / 2;
    robedFigure(b, robe: 0xFFE8DCC0, hair: 0xFF3A2A1E, skin: 0xFFC08E68);
  });
  final r = math.Random(9);
  for (final (x, z) in [
    (-14.0, 74.0),
    (-9.0, 80.0),
    (8.0, 77.0),
    (15.0, 84.0),
    (-20.0, 88.0),
    (22.0, 72.0),
  ]) {
    b.scoped(() {
      b
        ..origin = V3(x, 0, z)
        ..yaw = -math.pi / 2 + (r.nextDouble() - .5) * 1.2;
      robedFigure(
        b,
        robe: [0xFF9A7A58, 0xFF7A6A5A, 0xFFB09070][r.nextInt(3)],
        hair: 0xFF2E2218,
        skin: 0xFFB8865E,
      );
    });
  }
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..doubleSided = true;
    for (final (x, z) in [
      (-30.0, 96.0),
      (-12.0, 102.0),
      (6.0, 98.0),
      (24.0, 104.0),
      (40.0, 94.0),
    ]) {
      final c = V3(x, 0, z);
      b.color = 0xFF5A4636;
      const w = 4.0, d = 3.0, h = 3.2;
      b
        ..tri(
          c + const V3(-w, 0, -d),
          c + const V3(0, h, -d),
          c + const V3(w, 0, -d),
        )
        ..tri(
          c + const V3(-w, 0, d),
          c + const V3(w, 0, d),
          c + const V3(0, h, d),
        )
        ..color = 0xFF4A382A
        ..quad(
          c + const V3(-w, 0, -d),
          c + const V3(-w, 0, d),
          c + const V3(0, h, d),
          c + const V3(0, h, -d),
        )
        ..quad(
          c + const V3(w, 0, -d),
          c + const V3(0, h, -d),
          c + const V3(0, h, d),
          c + const V3(w, 0, d),
        );
    }
  });
}

/// The great cloud about the chariot, behind it and to either side, open
/// toward Ezekiel; fire folding in and out of it; and the whirlwind
/// sweeping about it (Ezekiel 1:4).
void _cloud(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 8;
    final r = math.Random(13);
    // Every way but the south, toward the river.
    double around() => math.pi * (.85 + r.nextDouble() * 1.3);
    for (var k = 0; k < 70; k++) {
      final a = around();
      final d = 36 + r.nextDouble() * 12;
      final at = V3(math.cos(a) * d, 2 + r.nextDouble() * 30, math.sin(a) * d);
      final grey = 0xFF000000 | (0xD0 + r.nextInt(0x20)) * 0x010101;
      b
        ..color = grey
        ..sphere(at, 2.5 + r.nextDouble() * 3, segments: 7, squash: .7);
    }
    for (var k = 0; k < 26; k++) {
      final a = around();
      final d = 33 + r.nextDouble() * 8;
      final at = V3(math.cos(a) * d, 1 + r.nextDouble() * 26, math.sin(a) * d);
      final inward = V3(-math.cos(a), 0, -math.sin(a));
      flameTongue(
        b,
        at,
        height: 3 + r.nextDouble() * 3,
        width: 1.2,
        lean: inward * .5 + const V3(0, .2, 0),
        phase: k * 1.3,
      );
    }
    // The whirlwind: bands of wind sweeping about it behind, rising.
    b.color = 0xFFE6EAF0;
    for (var w = 0; w < 4; w++) {
      b.tube(
        [
          for (var i = 0; i <= 40; i++)
            V3(
              math.cos(math.pi * (.9 + i / 40 * 1.2)) * (50 - w * 2),
              3 + w * 8 + i * .25,
              math.sin(math.pi * (.9 + i / 40 * 1.2)) * (50 - w * 2),
            ),
        ],
        .45,
        segments: 5,
      );
    }
  });
}
