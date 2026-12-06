// The visions of Daniel, set out on one plain to be walked among: the great
// image of Nebuchadnezzar's dream with the stone and the mountain (Daniel
// 2); the four beasts coming up from the great sea, the thrones, the
// Ancient of days and one like the son of man (Daniel 7); the ram and the
// he-goat by the river Ulai (Daniel 8); and the seventy sevens laid out as a
// road of years (Daniel 9). Each part carries what it stands for as
// John Thomas read it (daniel_parts.dart).
//
// World axes, in cubits: x east, y up, z south. The image stands at the
// middle facing east; the great sea lies to the west, with the beasts on its
// shore and the throne between them and the image; the Ulai runs east and
// west to the south; and the road of years runs west to east to the north.

import 'dart:math' as math;

import 'cherub.dart';
import 'daniel_parts.dart';
import 'fire.dart';
import 'scene.dart';
import 'walk_model.dart';

enum DanielLayer implements WalkLayer {
  ground('Ground'),
  image('The great image'),
  stone('The stone and its mountain'),
  chaff('The image broken'),
  mountain('The great mountain'),
  sea('The great sea and the winds'),
  beasts('The four beasts'),
  judgment('The judgment'),
  ramGoat('The ram and the he-goat'),
  weeks('The seventy sevens');

  const DanielLayer(this.label);
  @override
  final String label;
  @override
  bool get menu => true;
  @override
  int get bit => 1 << index;
}

/// What moves, in the order of [DanielModel.motions].
enum DanielMotion {
  stone,
  lion,
  bear,
  leopard,
  fourth;

  /// Its number in the mesh ([MeshBuilder.motion]).
  int get number => index + 1;
}

// --- where things are -----------------------------------------------------------

/// The image's height, as the image of Daniel 3:1.
const imageHeight = 60.0;

/// The image is built ten units high and scaled to [imageHeight].
const _imageScale = imageHeight / 10;

/// The shore of the great sea: water west of it.
const shoreX = -720.0;

/// Where each beast stands, coming up from the sea, facing east.
const lionAt = V3(-640, 0, -300);
const bearAt = V3(-640, 0, -100);
const leopardAt = V3(-640, 0, 100);
const fourthAt = V3(-650, 0, 320);

/// The throne of the Ancient of days, facing west toward the beasts.
const throneAt = V3(-400, 0, 0);

/// Where the son of man is brought near, on the clouds.
const sonOfManAt = V3(-470, 16, 46);

/// The river Ulai's middle line and half-width.
const ulaiZ = 600.0, ulaiHalf = 12.0;
const ramAt = V3(170, 0, 572);
const goatAt = V3(105, 5, 570);
const greatGoatAt = V3(420, 0, 660);

/// The road of years: three cubits to a year, from the commandment in the
/// west to the end of the seventy sevens in the east.
const roadZ = -650.0, roadHalf = 7.0, cubitsPerYear = 3.0;
const roadStart = -690.0;
const yearsPerSeven = 7, sevens = 70;

/// The road at [year] after the commandment.
double roadX(num year) => roadStart + year * cubitsPerYear;

/// Messiah the Prince proclaimed: after seven and sixty-two sevens.
const messiahYear = (7 + 62) * yearsPerSeven;

/// Cut off at the end of the last seven, its latter half his ministry.
const cutOffYear = sevens * yearsPerSeven + 0.0;

/// The end of the seventy.
const endYear = sevens * yearsPerSeven;

/// The commandment in the twentieth of Artaxerxes, by John Thomas's
/// reckoning.
const decreeBC = 456;

/// AD 70, counted from [decreeBC] with no year nought.
const desolationYear = decreeBC + 70 - 1;

/// The quarry the stone was cut from.
const quarryAt = V3(110, 0, -170);

/// The stone, striking the feet.
const stoneAt = V3(9, 3.6, 2);

// --- the model --------------------------------------------------------------------

class DanielModel extends WalkModel {
  DanielModel._();

  @override
  String get id => 'daniel';
  @override
  String get title => 'The visions of Daniel';
  @override
  String get indexTitle => 'The visions of Daniel';
  @override
  String get summary =>
      'The great image and the stone, the four beasts and the Ancient of '
      'days, the ram and the he-goat, and the seventy sevens as a road of '
      'years, with what each stands for.';
  @override
  List<WalkPart> get parts => danielParts;
  @override
  List<WalkLayer> get layers => DanielLayer.values;
  @override
  int get defaultHidden => DanielLayer.chaff.bit | DanielLayer.mountain.bit;
  @override
  double get extent => 1250;
  @override
  double get ceiling => 900;

  @override
  late final List<WalkStation> stations = _stations();

  List<WalkStation> _stations() {
    const s = _imageScale;
    return [
      const WalkStation(
        title: 'The great image',
        parts: ['head', 'silver', 'brass', 'iron', 'feet'],
        eye: V3(92, 36, 52),
        target: V3(0, 30, 0),
        intro:
            '"Thou, O king, sawest, and behold a great image … This image\'s '
            'head was of fine gold, his breast and his arms of silver, his '
            'belly and his thighs of brass, his legs of iron, his feet part of '
            'iron and part of clay" (Daniel 2:31–33). Four kingdoms, from '
            'Babylon to the return of Christ.',
      ),
      const WalkStation(
        title: 'The head of gold',
        parts: ['head'],
        eye: V3(30, 56, 14),
        target: V3(0, 8.7 * s, 0),
        intro: '"Thou art this head of gold" (Daniel 2:38): Babylon.',
      ),
      const WalkStation(
        title: 'The breast and arms of silver',
        parts: ['silver'],
        eye: V3(42, 46, 26),
        target: V3(0, 6.6 * s, 0),
        intro:
            '"After thee shall arise another kingdom inferior to thee" '
            '(Daniel 2:39): Media and Persia, the two arms.',
      ),
      const WalkStation(
        title: 'The belly and thighs of brass',
        parts: ['brass'],
        eye: V3(44, 30, 24),
        target: V3(0, 4.6 * s, 0),
        intro:
            '"Another third kingdom of brass, which shall bear rule over all '
            'the earth" (Daniel 2:39): Greece.',
      ),
      const WalkStation(
        title: 'The legs of iron',
        parts: ['iron'],
        eye: V3(42, 14, 28),
        target: V3(0, 1.8 * s, 0),
        intro:
            '"The fourth kingdom shall be strong as iron" (Daniel 2:40): '
            'Rome, east and west.',
      ),
      const WalkStation(
        title: 'Feet of iron and clay',
        parts: ['feet'],
        eye: V3(26, 7, 20),
        target: V3(2, 1.2, 0),
        intro:
            '"As the toes of the feet were part of iron, and part of clay, so '
            'the kingdom shall be partly strong, and partly broken" (Daniel '
            '2:42).',
      ),
      const WalkStation(
        title: 'The stone cut out without hands',
        parts: ['stone', 'feet'],
        eye: V3(70, 22, 62),
        target: V3(20, 6, -30),
        intro:
            '"A stone was cut out without hands, which smote the image upon '
            'his feet that were of iron and clay" (Daniel 2:34). The mountain '
            'it was cut from stands to the north.',
      ),
      const WalkStation(
        title: 'Broken to pieces together',
        parts: ['chaff', 'stone'],
        eye: V3(95, 38, 80),
        target: V3(0, 4, 0),
        hidden: {DanielLayer.image},
        shown: {DanielLayer.chaff},
        intro:
            '"Then was the iron, the clay, the brass, the silver, and the '
            'gold, broken to pieces together, and became like the chaff of '
            'the summer threshingfloors" (Daniel 2:35).',
      ),
      const WalkStation(
        title: 'A great mountain that filled the earth',
        parts: ['mountain'],
        eye: V3(1180, 330, 760),
        target: V3(0, 160, 0),
        hidden: {
          DanielLayer.image,
          DanielLayer.stone,
          DanielLayer.beasts,
          DanielLayer.judgment,
          DanielLayer.ramGoat,
          DanielLayer.weeks,
        },
        shown: {DanielLayer.mountain},
        intro:
            '"The stone that smote the image became a great mountain, and '
            'filled the whole earth" (Daniel 2:35): the kingdom of God, which '
            'shall stand for ever.',
      ),
      const WalkStation(
        title: 'The four winds upon the great sea',
        parts: ['sea'],
        eye: V3(-560, 140, -470),
        target: V3(-930, 20, 0),
        intro:
            '"I saw in my vision by night, and, behold, the four winds of the '
            'heaven strove upon the great sea. And four great beasts came up '
            'from the sea, diverse one from another" (Daniel 7:2–3).',
      ),
      WalkStation(
        title: 'Like a lion, with eagle\'s wings',
        parts: const ['lion'],
        eye: lionAt + const V3(52, 18, 38),
        target: lionAt + const V3(0, 11, 0),
        intro:
            '"The first was like a lion, and had eagle\'s wings" (Daniel 7:4): '
            'Babylon.',
      ),
      WalkStation(
        title: 'Like a bear, raised up on one side',
        parts: const ['bear'],
        eye: bearAt + const V3(50, 16, 36),
        target: bearAt + const V3(0, 9, 0),
        intro:
            '"Like to a bear, and it raised up itself on one side, and it had '
            'three ribs in the mouth of it" (Daniel 7:5): Media and Persia.',
      ),
      WalkStation(
        title: 'Like a leopard, with four heads',
        parts: const ['leopard'],
        eye: leopardAt + const V3(50, 22, 36),
        target: leopardAt + const V3(0, 10, 0),
        intro:
            '"Like a leopard, which had upon the back of it four wings of a '
            'fowl; the beast had also four heads" (Daniel 7:6): Greece.',
      ),
      WalkStation(
        title: 'The fourth beast',
        parts: const ['fourth', 'tenHorns'],
        eye: fourthAt + const V3(62, 22, 52),
        target: fourthAt + const V3(0, 12, 0),
        intro:
            '"A fourth beast, dreadful and terrible, and strong exceedingly; '
            'and it had great iron teeth … and it had ten horns" (Daniel '
            '7:7): Rome.',
      ),
      WalkStation(
        title: 'The little horn',
        parts: const ['littleHorn', 'tenHorns'],
        eye: fourthAt + const V3(42, 30, -6),
        target: fourthAt + const V3(22, 25, 0),
        intro:
            '"There came up among them another little horn, before whom there '
            'were three of the first horns plucked up by the roots: and, '
            'behold, in this horn were eyes like the eyes of man, and a mouth '
            'speaking great things" (Daniel 7:8).',
      ),
      WalkStation(
        title: 'The thrones were cast down',
        parts: const ['thrones', 'ministers', 'ancientOfDays'],
        eye: throneAt + const V3(-78, 38, -62),
        target: throneAt + const V3(-20, 6, 0),
        intro:
            '"I beheld till the thrones were cast down, and the Ancient of '
            'days did sit … thousand thousands ministered unto him … the '
            'judgment was set, and the books were opened" (Daniel 7:9–10).',
      ),
      WalkStation(
        title: 'The Ancient of days',
        parts: const ['ancientOfDays', 'ministers'],
        eye: throneAt + const V3(-52, 14, 0),
        target: throneAt + const V3(0, 10, 0),
        intro:
            '"Whose garment was white as snow, and the hair of his head like '
            'the pure wool: his throne was like the fiery flame, and his '
            'wheels as burning fire" (Daniel 7:9).',
      ),
      WalkStation(
        title: 'The fiery stream',
        parts: const ['fieryStream', 'fourth'],
        eye: throneAt + const V3(-60, 60, 240),
        target: throneAt + const V3(-180, 0, 200),
        intro:
            '"A fiery stream issued and came forth from before him … I beheld '
            'even till the beast was slain, and his body destroyed, and given '
            'to the burning flame" (Daniel 7:10–11).',
      ),
      WalkStation(
        title: 'One like the son of man',
        parts: const ['sonOfMan', 'ancientOfDays'],
        eye: sonOfManAt + const V3(8, 6, 62),
        target: sonOfManAt + const V3(24, 2, -16),
        intro:
            '"Behold, one like the Son of man came with the clouds of heaven, '
            'and came to the Ancient of days, and they brought him near before '
            'him. And there was given him dominion, and glory, and a kingdom" '
            '(Daniel 7:13–14).',
      ),
      WalkStation(
        title: 'The ram by the river',
        parts: const ['ram', 'ulai'],
        eye: ramAt + const V3(-32, 14, -40),
        target: ramAt + const V3(0, 8, 0),
        intro:
            '"Behold, there stood before the river a ram which had two horns: '
            'and the two horns were high; but one was higher than the other, '
            'and the higher came up last" (Daniel 8:3): Media and Persia.',
      ),
      WalkStation(
        title: 'The he-goat from the west',
        parts: const ['goat', 'ram'],
        eye: goatAt + const V3(32, 16, -70),
        target: goatAt + const V3(32, 6, 0),
        intro:
            '"Behold, an he goat came from the west on the face of the whole '
            'earth, and touched not the ground: and the goat had a notable '
            'horn between his eyes" (Daniel 8:5): Greece, and Alexander.',
      ),
      WalkStation(
        title: 'Four horns, and a little horn',
        parts: const ['fourHorns', 'goatHorn'],
        eye: greatGoatAt + const V3(-28, 17, 24),
        target: greatGoatAt + const V3(-6, 13, 3),
        intro:
            '"For it came up four notable ones toward the four winds of '
            'heaven. And out of one of them came forth a little horn, which '
            'waxed exceeding great" (Daniel 8:8–9).',
      ),
      WalkStation(
        title: 'Seventy sevens',
        parts: const ['decree', 'sevenSevens', 'sixtyTwo', 'lastSeven'],
        eye: V3(roadX(16), 80, roadZ + 110),
        target: V3(roadX(200), 0, roadZ),
        intro:
            '"Seventy weeks are determined upon thy people and upon thy holy '
            'city" (Daniel 9:24): 490 years, a road of seventy stretches, '
            'three cubits to a year.',
      ),
      WalkStation(
        title: 'The going forth of the commandment',
        parts: const ['decree', 'sevenSevens'],
        eye: V3(roadX(-12), 14, roadZ + 30),
        target: V3(roadX(30), 2, roadZ - 6),
        intro:
            '"From the going forth of the commandment to restore and to build '
            'Jerusalem … seven weeks: the street shall be built again, and '
            'the wall, even in troublous times" (Daniel 9:25).',
      ),
      WalkStation(
        title: 'Unto Messiah the Prince',
        parts: const ['messiah', 'sixtyTwo'],
        eye: V3(roadX(messiahYear - 26), 12, roadZ + 26),
        target: V3(roadX(messiahYear), 6, roadZ - 10),
        intro:
            '"Unto the Messiah the Prince shall be seven weeks, and threescore '
            'and two weeks" (Daniel 9:25): 483 years, to John\'s proclamation '
            'of the Messiah.',
      ),
      WalkStation(
        title: 'Cut off at the end of the seventy',
        parts: const ['cutOff', 'lastSeven'],
        eye: V3(roadX(cutOffYear - 12), 9, roadZ + 22),
        target: V3(roadX(cutOffYear + 2), 5, roadZ - 12),
        intro:
            '"After threescore and two weeks shall Messiah be cut off, but not '
            'for himself … and in the midst of the week he shall cause the '
            'sacrifice and the oblation to cease" (Daniel 9:26–27).',
      ),
      WalkStation(
        title: 'The city and the sanctuary destroyed',
        parts: const ['desolation'],
        eye: V3(roadX(desolationYear - 28), 22, roadZ + 40),
        target: V3(roadX(desolationYear), 3, roadZ - 6),
        intro:
            '"The people of the prince that shall come shall destroy the city '
            'and the sanctuary; and the end thereof shall be with a flood" '
            '(Daniel 9:26): Rome, in AD 70.',
      ),
    ];
  }

  /// The stone flies from the hollow in the hill and smites the feet,
  /// over again while the eye stays; each beast comes up out of the sea
  /// and on to the shore, at its own station and one after another over
  /// the sea.
  @override
  List<WalkMotion> get motions => [
    WalkMotion(
      plays: const {'The stone cut out without hands': 0},
      pivot: stoneAt,
      period: 6,
      pose: _stoneFlight,
    ),
    for (final (beast, at, delay) in [
      ('Like a lion, with eagle\'s wings', lionAt, 0.0),
      ('Like a bear, raised up on one side', bearAt, 1.5),
      ('Like a leopard, with four heads', leopardAt, 3.0),
      ('The fourth beast', fourthAt, 4.5),
    ])
      WalkMotion(
        plays: {beast: 0, 'The four winds upon the great sea': delay},
        pivot: at,
        pose: _comingUp,
      ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);

    // The ground first, and all that lies flat on it, in the order drawn.
    b.scoped(() {
      b
        ..ground = true
        ..layer = DanielLayer.ground.index
        ..tex = Tex.sand
        ..color = 0xFFE6D7B4;
      for (var x = shoreX; x < 1300; x += 100) {
        for (var z = -1300.0; z < 1300; z += 100) {
          final w = math.min(100.0, 1300 - x);
          final near = x.abs() < 300 && z.abs() < 300;
          b.grid(
            V3(x, 0, z),
            const V3(0, 0, 100),
            V3(w, 0, 0),
            near ? 8 : 3,
            near ? 8 : 3,
            normal: V3.up,
          );
        }
      }
    });
    _sea(b, p('sea'));
    _river(b, p('ulai'));
    _road(b, p);
    _fieryStream(b, p('fieryStream'));

    // Daniel 2.
    b.scoped(() {
      b.layer = DanielLayer.image.index;
      greatImage(b, {
        'head': p('head'),
        'silver': p('silver'),
        'brass': p('brass'),
        'iron': p('iron'),
        'feet': p('feet'),
      });
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.stone.index
        ..part = p('stone');
      _stone(b);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.chaff.index
        ..part = p('chaff');
      _chaff(b);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.mountain.index
        ..part = p('mountain');
      _greatMountain(b);
    });

    // Daniel 7.
    b.scoped(() {
      b
        ..layer = DanielLayer.sea.index
        ..part = p('sea');
      _winds(b);
    });
    b.scoped(() {
      b.layer = DanielLayer.beasts.index;
      _placed(b, lionAt, 0, () {
        b
          ..part = p('lion')
          ..motion = DanielMotion.lion.number;
        lion(b);
      });
      _placed(b, bearAt, 0, () {
        b
          ..part = p('bear')
          ..motion = DanielMotion.bear.number;
        bear(b);
      });
      _placed(b, leopardAt, 0, () {
        b
          ..part = p('leopard')
          ..motion = DanielMotion.leopard.number;
        leopard(b);
      });
      _placed(b, fourthAt, 0, () {
        b.motion = DanielMotion.fourth.number;
        fourthBeast(
          b,
          body: p('fourth'),
          horns: p('tenHorns'),
          little: p('littleHorn'),
        );
      });
    });
    b.scoped(() {
      b.layer = DanielLayer.judgment.index;
      _placed(b, throneAt, math.pi, () {
        b.part = p('ancientOfDays');
        throneOfFlame(b);
        b.part = p('ministers');
        _ministers(b);
        b.part = p('thrones');
        _thrones(b);
      });
      _placed(b, sonOfManAt, 0, () {
        b.part = p('sonOfMan');
        _sonOfMan(b);
      });
    });

    // Daniel 8.
    b.scoped(() {
      b.layer = DanielLayer.ramGoat.index;
      _placed(b, ramAt, math.pi, () {
        b.part = p('ram');
        ram(b);
      });
      _placed(b, goatAt, 0, () {
        b.part = p('goat');
        heGoat(b, notable: true);
      });
      _placed(b, greatGoatAt, math.pi * .85, () {
        b.part = p('fourHorns');
        heGoat(b, notable: false, scale: 9);
        greatGoatHorns(b, four: p('fourHorns'), little: p('goatHorn'));
      });
    });

    // Daniel 9.
    b.scoped(() {
      b.layer = DanielLayer.weeks.index;
      _roadMarkers(b, p);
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
    glow: night && hidden & DanielLayer.judgment.bit == 0
        ? throneAt + const V3(0, 14, 0)
        : null,
    fogStart: 500,
    fogRange: 4000,
    fogMost: .45,
  );

  @override
  List<String> itemParts(String part) => switch (part) {
    'fourth' ||
    'tenHorns' ||
    'littleHorn' => ['fourth', 'tenHorns', 'littleHorn'],
    'fourHorns' || 'goatHorn' => ['fourHorns', 'goatHorn'],
    _ => [part],
  };

  @override
  String get about =>
      'The visions of Daniel 2, 7, 8 and 9, drawn as Daniel describes them '
      'and set out together on one plain, with what each stands for as '
      'John Thomas read them.\n\n'
      'The readings taken:\n'
      '• The image and the four beasts are the same four kingdoms: Babylon, '
      'Media and Persia, Greece and Rome. The angel names the second and '
      'third in Daniel 8:20–21.\n'
      '• The feet and toes and the ten horns are the kingdoms of Rome\'s '
      'lands in the latter days: the iron the west, the clay the Russian '
      'power. The image stands whole again under Gog when the stone, '
      'Christ at his return, strikes it; the mountain is the kingdom of God '
      'filling the earth.\n'
      '• The little horn of Daniel 7 is twofold: the horn the Holy Roman '
      'emperor, its eyes and mouth the Papacy. Its time, times and the '
      'dividing of time are 1,260 years, a day for a year, from AD 604–608 '
      'to 1864–1870.\n'
      '• The judgment of Daniel 7:9–14 is at Christ\'s return: the thrones '
      'of the kingdoms cast down, the Ancient of days the Father manifest '
      'in his Son, and the one like a son of man Christ with his saints, '
      'the clouds, receiving the kingdom.\n'
      '• The little horn of the goat (Daniel 8) is Rome, grown in the '
      'northern horn, which crucified the Prince of the host and cast down '
      'the sanctuary in AD 70; in the latter time the Russian power holds '
      'the same lands and is broken without hand.\n'
      '• The seventy sevens are 490 years from Artaxerxes\' commandment to '
      'Nehemiah in his twentieth year: 483 years to John\'s proclamation of '
      'Messiah the Prince, Christ\'s ministry the latter half of the last '
      'seven, and the cross at its end. The city and sanctuary fell after, '
      'in AD 70.\n\n'
      'Sizes the text does not give are chosen to be seen: the image is '
      'sixty cubits high, as the image of Daniel 3:1, and the beasts some '
      'six times a beast\'s size. Royal cubits of about 52.5 cm give the '
      'scale.\n\n'
      'After John Thomas: Elpis Israel, Exposition of Daniel and Eureka.\n\n'
      'Tap a part to see what the text says, what it stands for, and what '
      'the text leaves open.';
}

/// Where the stone flew from: the hollow in the side of the hill.
V3 get stoneFrom {
  final toward = (stoneAt - quarryAt).unit;
  return quarryAt + toward * 40 + const V3(0, 26, 0);
}

/// The stone [t] seconds on: still in its hollow, then thrown in an arc,
/// gathering speed and turning over, to strike the feet and lie there.
Pose _stoneFlight(double t) {
  const wait = .6, flight = 1.8;
  if (t >= wait + flight) return Pose.rest;
  final u = ((t - wait) / flight).clamp(0.0, 1.0);
  final s = u * u;
  return Pose(
    offset:
        (stoneFrom - stoneAt) * (1 - s) + V3(0, math.sin(s * math.pi) * 18, 0),
    pitch: (1 - s) * math.pi * 5,
  );
}

/// A beast [t] seconds on: rising out of the sea to the west of the
/// shore, then going up on to the land to where it stands.
Pose _comingUp(double t) {
  const rise = 2.6, walk = 2.4, out = 150.0, edge = 80.0, depth = 50.0;
  if (t >= rise + walk) return Pose.rest;
  if (t < rise) {
    final x = t / rise, u = 1 - (1 - x) * (1 - x);
    return Pose(
      offset: V3(-out + (out - edge) * u, -depth * (1 - u), 0),
      sunkBelow: 0,
    );
  }
  final x = (t - rise) / walk, u = x * x * (3 - 2 * x);
  return Pose(
    offset: V3(-edge * (1 - u), (math.sin(u * math.pi * 6)).abs() * .8, 0),
  );
}

final danielModel = DanielModel._();

/// Runs [build] with the builder moved to [at] and turned [yaw].
void _placed(MeshBuilder b, V3 at, double yaw, void Function() build) {
  b.scoped(() {
    b
      ..origin = at
      ..yaw = yaw
      ..tex = Tex.solid;
    build();
  });
}

// --- shapes --------------------------------------------------------------------------

/// A body swept along its rings, each (centre, half-height, half-width),
/// the rings standing across the way the body runs and turned so their
/// width lies along [side]: a beast's trunk, a neck, a tail.
void sweep(
  MeshBuilder b,
  List<(V3, double, double)> rings, {
  int segments = 10,
  V3 side = const V3(0, 0, 1),
  bool caps = true,
}) {
  segments = math.min(segments, b.maxSegments);
  final n = rings.length;
  final frames = <(V3, V3, V3)>[];
  for (var k = 0; k < n; k++) {
    final a = rings[math.max(0, k - 1)].$1,
        c = rings[math.min(n - 1, k + 1)].$1;
    final d = (c - a).unit;
    var up = side.cross(d);
    if (up.length < 1e-6) up = d.perpendicular;
    up = up.unit;
    frames.add((d, up, d.cross(up).unit));
  }
  V3 at(int k, int i) {
    final t = i / segments * math.pi * 2;
    final (_, up, sd) = frames[k];
    final r = rings[k];
    return r.$1 + up * (math.cos(t) * r.$2) + sd * (math.sin(t) * r.$3);
  }

  V3 out(int k, double t) {
    final (_, up, sd) = frames[k];
    final r = rings[k];
    return (up * (math.cos(t) / math.max(r.$2, 1e-6)) +
            sd * (math.sin(t) / math.max(r.$3, 1e-6)))
        .unit;
  }

  for (var k = 0; k + 1 < n; k++) {
    for (var i = 0; i < segments; i++) {
      final t = (i + .5) / segments * math.pi * 2;
      b.quad(
        at(k, i),
        at(k, i + 1),
        at(k + 1, i + 1),
        at(k + 1, i),
        normal: (out(k, t) + out(k + 1, t)).unit,
      );
    }
  }
  if (!caps) return;
  final first = rings.first.$1, last = rings.last.$1;
  for (var i = 0; i < segments; i++) {
    b
      ..tri(first, at(0, i + 1), at(0, i), normal: -frames.first.$1)
      ..tri(last, at(n - 1, i), at(n - 1, i + 1), normal: frames.last.$1);
  }
}

/// Points, radii and rings at a scale, turned about the x axis by [roll]
/// (toward +z rising): a beast built at its natural size and drawn great.
class _Sc {
  _Sc(this.b, this.s, {this.roll = 0});
  final MeshBuilder b;
  final double s, roll;

  V3 v(V3 p) {
    final q = p * s;
    if (roll == 0) return q;
    final c = math.cos(roll), sn = math.sin(roll);
    return V3(q.x, q.y * c + q.z * sn, -q.y * sn + q.z * c);
  }

  V3 dir(V3 d) {
    if (roll == 0) return d;
    final c = math.cos(roll), sn = math.sin(roll);
    return V3(d.x, d.y * c + d.z * sn, -d.y * sn + d.z * c);
  }

  void ball(V3 c, double r, {int seg = 10, double squash = 1}) =>
      b.sphere(v(c), r * s, segments: seg, squash: squash);

  void rod(V3 a, V3 c, double r, {double? r2, int seg = 8, bool caps = true}) =>
      b.cylinder(
        v(a),
        v(c),
        r * s,
        r2: r2 == null ? null : r2 * s,
        segments: seg,
        caps: caps,
        piece: 2.5 * s,
      );

  void body(
    List<(V3, double, double)> rings, {
    int seg = 12,
    V3 side = const V3(0, 0, 1),
    bool caps = true,
  }) => sweep(
    b,
    [for (final r in rings) (v(r.$1), r.$2 * s, r.$3 * s)],
    segments: seg,
    side: dir(side),
    caps: caps,
  );

  void upright(List<(V3, double, double)> rings, {int seg = 12}) => loft(b, [
    for (final r in rings) (v(r.$1), r.$2 * s, r.$3 * s),
  ], segments: seg);

  /// A horn from [root] along [points], tapering from [r] to a point.
  void horn(List<V3> points, double r, {int seg = 6}) {
    for (var i = 0; i + 1 < points.length; i++) {
      final t0 = i / (points.length - 1), t1 = (i + 1) / (points.length - 1);
      b.cylinder(
        v(points[i]),
        v(points[i + 1]),
        r * s * (1 - t0 * .92),
        r2: r * s * (1 - t1 * .92),
        segments: seg,
        caps: i == 0,
        piece: 2.5 * s,
      );
    }
  }

  void wing(
    V3 root,
    V3 span,
    V3 trail,
    double length,
    WingColors colors, {
    double cup = 0,
    double wrap = 0,
  }) => featheredWing(
    b,
    root: v(root),
    span: dir(span),
    trail: dir(trail),
    length: length * s,
    colors: colors,
    cup: cup,
    wrap: wrap,
  );
}

/// A leg from [hip] through [knee] to the ground at [foot], [r] thick at
/// the hip, with a paw or hoof of [paw] colour.
void _leg(
  _Sc s,
  V3 hip,
  V3 knee,
  V3 foot,
  double r, {
  int? paw,
  double pawR = 1.15,
  bool hoof = false,
}) {
  s
    ..ball(hip, r, seg: 8)
    ..rod(hip, knee, r, r2: r * .7, seg: 8, caps: false)
    ..ball(knee, r * .7, seg: 6)
    ..rod(
      knee,
      foot + const V3(0, .05, 0),
      r * .7,
      r2: r * .55,
      seg: 8,
      caps: false,
    );
  final c = s.b.color;
  if (paw != null) s.b.color = paw;
  if (hoof) {
    s.rod(foot + const V3(0, .14, 0), foot, r * .6, r2: r * .66, seg: 6);
  } else {
    s.ball(foot + V3(r * .35, r * .3, 0), r * .55 * pawR, seg: 8, squash: .6);
  }
  s.b.color = c;
}

/// Two dark eyes either side of [at], [apart] across.
void _eyes(_Sc s, V3 at, double apart, double r, {int color = 0xFF16120E}) {
  final c = s.b.color;
  s.b.color = color;
  for (final k in [-1.0, 1.0]) {
    s.ball(at + V3(0, 0, k * apart), r, seg: 6);
  }
  s.b.color = c;
}

// --- Daniel 2: the image ----------------------------------------------------------

abstract final class _M {
  static const gold = 0xFFE5B84A;
  static const goldDeep = 0xFFAF8126;
  static const silver = 0xFFD2D6DB;
  static const silverDeep = 0xFF9DA3AA;
  static const brass = 0xFFC08A3E;
  static const brassDeep = 0xFF8C6128;
  static const iron = 0xFF5D636A;
  static const clay = 0xFF9C5F3C;
}

/// Nebuchadnezzar's image, facing east, its feet on the ground at the
/// origin: the head of gold, breast and arms of silver, belly and thighs of
/// brass, legs of iron, and feet and toes of iron and clay (Daniel
/// 2:32–33). [parts] gives each metal's part.
void greatImage(MeshBuilder b, Map<String, int> parts) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 16;
    final s = _Sc(b, _imageScale);

    // The feet, of iron and clay, and the ten toes, iron and clay by turns.
    b.part = parts['feet']!;
    for (final z in [-.55, .55]) {
      b.color = _M.iron;
      s
        ..body([
          (V3(-.36, .24, z), .2, .2),
          (V3(-.1, .26, z), .24, .25),
          (V3(.3, .2, z), .18, .28),
          (V3(.62, .12, z), .1, .3),
        ], seg: 10)
        ..ball(V3(-.05, .42, z), .2, seg: 10);
      b.color = _M.clay;
      for (final (x, y, dz) in [
        (-.2, .36, .16),
        (.18, .3, -.18),
        (.38, .22, .14),
        (-.3, .2, -.2),
      ]) {
        s.ball(V3(x, y, z + dz), .11, seg: 8, squash: .6);
      }
      for (var t = 0; t < 5; t++) {
        final dz = (t - 2) * .12 * (z > 0 ? 1 : -1);
        b.color = t.isEven ? _M.iron : _M.clay;
        s.body([
          (V3(.6, .08, z + dz), .06, .055),
          (V3(.82, .07, z + dz * 1.1), .06, .055),
          (V3(.9, .06, z + dz * 1.12), .04, .04),
        ], seg: 6);
      }
    }

    // The legs, of iron, to the knee.
    b
      ..part = parts['iron']!
      ..color = _M.iron;
    for (final z in [-.55, .55]) {
      s.upright([
        (V3(-.05, .42, z), .19, .19),
        (V3(-.06, 1.1, z), .24, .24),
        (V3(-.08, 1.7, z), .28, .27),
        (V3(-.04, 2.4, z), .24, .24),
        (V3(0, 2.85, z), .27, .27),
      ]);
    }

    // The thighs and the belly, of brass.
    b
      ..part = parts['brass']!
      ..color = _M.brass;
    for (final z in [-.55, .55]) {
      s.upright([
        (V3(0, 2.8, z), .27, .27),
        (V3(.02, 3.4, z * .97), .33, .32),
        (V3(.03, 4.2, z * .9), .41, .39),
        (V3(0, 4.9, z * .8), .45, .44),
      ]);
    }
    s.upright([
      (const V3(0, 4.7, 0), .5, .95),
      (const V3(.02, 5.3, 0), .56, .9),
      (const V3(.04, 6.0, 0), .58, .94),
    ]);
    b.color = _M.brassDeep;
    s.upright([
      (const V3(.02, 5.0, 0), .55, .96),
      (const V3(.02, 5.12, 0), .56, .97),
    ]);

    // The breast and the arms, of silver.
    b
      ..part = parts['silver']!
      ..color = _M.silver;
    s.upright([
      (const V3(.04, 6.0, 0), .58, .94),
      (const V3(.06, 6.7, 0), .63, 1.06),
      (const V3(.02, 7.25, 0), .56, 1.15),
      (const V3(0, 7.55, 0), .42, .9),
      (const V3(0, 7.7, 0), .3, .4),
    ]);
    for (final k in [-1.0, 1.0]) {
      final shoulder = V3(0, 7.25, k * 1.15);
      final elbow = V3(-.05, 6.0, k * 1.32);
      final wrist = V3(.2, 4.95, k * 1.24);
      b.color = _M.silver;
      s
        ..ball(shoulder, .34, seg: 10)
        ..rod(shoulder, elbow, .28, r2: .21, seg: 10, caps: false)
        ..ball(elbow, .21, seg: 8)
        ..rod(elbow, wrist, .21, r2: .15, seg: 10, caps: false)
        ..ball(wrist + const V3(.04, -.16, 0), .17, seg: 8, squash: 1.3);
      b.color = _M.silverDeep;
      s.ball(V3(.04, 6.75, k * .45), .16, seg: 8, squash: .5);
    }

    // The head, of fine gold: neck, face, beard and crown.
    b
      ..part = parts['head']!
      ..color = _M.gold;
    s
      ..rod(const V3(0, 7.55, 0), const V3(0, 8.2, 0), .27, seg: 12)
      ..ball(const V3(0, 8.7, 0), .52, seg: 14, squash: 1.18)
      ..ball(const V3(.38, 8.62, 0), .2, seg: 8, squash: 1.2);
    // The nose.
    s.rod(const V3(.48, 8.78, 0), const V3(.62, 8.55, 0), .07, r2: .05, seg: 6);
    _eyes(s, const V3(.5, 8.86, 0), .18, .075, color: 0xFF5E400E);
    // The brow, and the mouth above the beard.
    s
      ..rod(const V3(.47, 8.98, -.3), const V3(.47, 8.98, .3), .05, seg: 6)
      ..rod(const V3(.5, 8.44, -.13), const V3(.5, 8.44, .13), .035, seg: 5);
    // The beard, long and squared, as Babylon's kings wore it.
    b.color = _M.goldDeep;
    s.upright([
      (const V3(.26, 7.6, 0), .16, .28),
      (const V3(.3, 7.95, 0), .2, .34),
      (const V3(.28, 8.3, 0), .18, .36),
      (const V3(.2, 8.42, 0), .1, .3),
    ]);
    // The hair behind, and the crown.
    s.ball(const V3(-.22, 8.78, 0), .44, seg: 12, squash: 1.1);
    b.color = _M.gold;
    s.rod(const V3(0, 9.08, 0), const V3(0, 9.5, 0), .46, r2: .5, seg: 16);
    b.color = _M.goldDeep;
    for (var k = 0; k < 8; k++) {
      final a = k / 8 * math.pi * 2;
      final at = V3(math.cos(a) * .46, 9.5, math.sin(a) * .46);
      s.rod(at, at + const V3(0, .3, 0), .08, r2: 0, seg: 4);
    }
  });
}

/// The stone, striking the feet, and the rocky hill it was cut from with
/// the hollow it left.
void _stone(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.rock
      ..maxSegments = 10;
    b
      ..color = 0xFFB5AA98
      ..motion = DanielMotion.stone.number
      ..origin = stoneAt
      ..sphere(V3.zero, 4.2, segments: 9, squash: .86)
      ..sphere(const V3(1.6, .8, 1), 2.8, segments: 7, squash: .8)
      ..sphere(const V3(-1.4, -.4, -1.2), 2.6, segments: 7, squash: .8);
    b
      ..motion = 0
      ..origin = quarryAt
      ..color = 0xFF9E927E;
    loft(b, [
      (const V3(0, 0, 0), 80, 70),
      (const V3(4, 18, -4), 60, 54),
      (const V3(8, 36, -8), 38, 34),
      (const V3(10, 52, -10), 16, 14),
      (const V3(10, 58, -10), 2, 2),
    ], segments: 14);
    // The hollow the stone was cut from, on the side toward the image.
    final toward = (stoneAt - quarryAt).unit;
    final side = V3.up.cross(toward).unit;
    final face = toward * 40 + const V3(0, 26, 0);
    b
      ..color = 0xFFD2C6B0
      ..doubleSided = true;
    for (var k = 0; k < 8; k++) {
      final a0 = k / 8 * math.pi * 2, a1 = (k + 1) / 8 * math.pi * 2;
      V3 rim(double a) =>
          face + side * (math.cos(a) * 9) + V3(0, math.sin(a) * 8, 0);
      b.tri(face - toward * 6, rim(a0), rim(a1), normal: toward);
    }
  });
}

/// The pieces of the image like chaff on a threshing floor, and some
/// carried off on the wind.
void _chaff(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 5;
    final r = math.Random(7);
    const metals = [_M.gold, _M.silver, _M.brass, _M.iron, _M.clay];
    for (var k = 0; k < 220; k++) {
      final aloft = k % 4 == 0;
      final a = r.nextDouble() * math.pi * 2;
      final d = math.sqrt(r.nextDouble()) * (aloft ? 60 : 34);
      final at = aloft
          ? V3(
              30 + r.nextDouble() * 120,
              6 + r.nextDouble() * 30,
              math.sin(a) * d * .5,
            )
          : V3(math.cos(a) * d, .3, math.sin(a) * d);
      b
        ..color = metals[k % metals.length]
        ..sphere(at, .5 + r.nextDouble() * 1.4, segments: 5, squash: .35);
    }
  });
}

/// The mountain the stone became, rising where the image stood and
/// spreading over the plain (Daniel 2:35): green slopes, lesser heights
/// about it, and a high summit.
void _greatMountain(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.rock
      ..maxSegments = 32;
    void mount(V3 at, double r, double h, {int green = 0xFF6A8C4E}) {
      b.color = green;
      loft(b, [
        (at, r, r * .94),
        (at + V3(0, h * .18, 0), r * .8, r * .76),
        (at + V3(-r * .03, h * .45, r * .02), r * .52, r * .5),
        (at + V3(-r * .05, h * .7, r * .03), r * .3, r * .28),
      ], segments: 32);
      b.color = 0xFF9C927A;
      loft(b, [
        (at + V3(-r * .05, h * .7, r * .03), r * .3, r * .28),
        (at + V3(-r * .06, h * .9, r * .04), r * .12, r * .11),
        (at + V3(-r * .06, h, r * .04), r * .02, r * .02),
      ], segments: 20);
    }

    mount(V3.zero, 820, 430);
    mount(const V3(420, 0, -380), 380, 230, green: 0xFF739452);
    mount(const V3(-380, 0, 420), 420, 250, green: 0xFF648849);
    mount(const V3(460, 0, 360), 300, 170, green: 0xFF77985A);
  });
}

// --- Daniel 7: the sea and the winds ----------------------------------------------

/// The great sea, west of the shore, and a strand of beach.
void _sea(MeshBuilder b, int part) {
  b.scoped(() {
    b
      ..ground = true
      ..part = part
      ..layer = DanielLayer.sea.index
      ..tex = Tex.solid;
    b.color = 0xFF2C5D7C;
    for (var z = -1300.0; z < 1300; z += 200) {
      b.grid(
        V3(-1300, 0, z),
        const V3(0, 0, 200),
        const V3(1300 + shoreX - 30, 0, 0),
        3,
        3,
        normal: V3.up,
      );
    }
    b.color = 0xFF4E7E95;
    for (var z = -1300.0; z < 1300; z += 200) {
      b.grid(
        V3(shoreX - 30, 0, z),
        const V3(0, 0, 200),
        const V3(30, 0, 0),
        1,
        3,
        normal: V3.up,
      );
    }
  });
}

/// The four winds of the heaven striving upon the sea (Daniel 7:2): a
/// whirl coming in from each quarter, and the sea broken into white water
/// where they meet.
void _winds(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 6;
    const centre = V3(-1010, 0, 0);
    for (var w = 0; w < 4; w++) {
      final from = w * math.pi / 2 + .3;
      for (var strand = 0; strand < 3; strand++) {
        final pts = <V3>[];
        for (var i = 0; i <= 40; i++) {
          final t = i / 40;
          final reach = 260 * (1 - t) + 20;
          final a = from + t * 2.2 + strand * .12;
          final h = 70 * (1 - t) + 8 + math.sin(t * 9 + strand) * 5;
          pts.add(centre + V3(math.cos(a) * reach, h, math.sin(a) * reach));
        }
        b
          ..color = strand == 0 ? 0xFFE6ECF1 : 0xFFC8D4DD
          ..tube(pts, 2.2 - strand * .5, segments: 5);
      }
    }
    final r = math.Random(11);
    b.color = 0xFFF2F6F8;
    for (var k = 0; k < 90; k++) {
      final a = r.nextDouble() * math.pi * 2;
      final d = 30 + math.sqrt(r.nextDouble()) * 260;
      b.sphere(
        centre + V3(math.cos(a) * d, .6, math.sin(a) * d),
        3 + r.nextDouble() * 5,
        segments: 6,
        squash: .25,
      );
    }
  });
}

// --- Daniel 7: the beasts -----------------------------------------------------------

/// A cat's head about [c], facing +x: skull, muzzle, nose, eyes and ears.
void _catHead(_Sc s, V3 c, double r, int fur, {int? muzzle}) {
  final b = s.b;
  b.color = fur;
  s
    ..ball(c, r, seg: 10, squash: .92)
    ..ball(c + V3(r * .78, -r * .3, 0), r * .55, seg: 8, squash: .8);
  b.color = muzzle ?? fur;
  s.ball(c + V3(r * .95, -r * .55, 0), r * .32, seg: 6, squash: .7);
  b.color = 0xFF2A1C14;
  s.ball(c + V3(r * 1.28, -r * .2, 0), r * .14, seg: 6);
  _eyes(s, c + V3(r * .78, r * .2, 0), r * .38, r * .1);
  b.color = fur;
  for (final k in [-1.0, 1.0]) {
    s.rod(
      c + V3(-r * .1, r * .7, k * r * .5),
      c + V3(-r * .15, r * 1.1, k * r * .62),
      r * .2,
      r2: 0,
      seg: 5,
    );
  }
}

/// A lion with an eagle's wings, as it first came up (Daniel 7:4), at six
/// times a lion's size, facing east.
void lion(MeshBuilder b) {
  const fur = 0xFFC99A4E, mane = 0xFF8C5526, paw = 0xFFB98A44;
  final s = _Sc(b, 6);
  b.color = fur;
  s.body([
    (const V3(-1.85, 1.5, 0), .3, .26),
    (const V3(-1.4, 1.56, 0), .52, .42),
    (const V3(-.4, 1.6, 0), .55, .46),
    (const V3(.6, 1.72, 0), .66, .52),
    (const V3(1.25, 1.82, 0), .6, .5),
    (const V3(1.5, 1.84, 0), .3, .3),
  ]);
  for (final z in [-.3, .3]) {
    _leg(
      s,
      V3(1.05, 1.5, z),
      V3(1.15, .8, z * 1.05),
      V3(1.12, 0, z * 1.05),
      .2,
      paw: paw,
    );
    _leg(
      s,
      V3(-1.35, 1.5, z),
      V3(-1.55, .85, z * 1.05),
      V3(-1.4, 0, z * 1.05),
      .22,
      paw: paw,
    );
  }
  // The tail, and its tuft.
  s.rod(const V3(-1.85, 1.55, 0), const V3(-2.5, .9, 0), .07, seg: 5);
  s.rod(const V3(-2.5, .9, 0), const V3(-2.85, 1.15, 0), .06, seg: 5);
  b.color = mane;
  s.ball(const V3(-2.9, 1.2, 0), .13, seg: 6);
  // The mane about the neck and head.
  const head = V3(2.0, 2.25, 0);
  for (var k = 0; k < 16; k++) {
    final a = k / 16 * math.pi * 2;
    final y = math.sin(a), z = math.cos(a);
    s.rod(
      head + V3(-.15, y * .2, z * .2),
      head + V3(-.55, y * .78, z * .72),
      .26,
      r2: 0,
      seg: 5,
    );
  }
  s.body([
    (const V3(1.3, 1.9, 0), .55, .5),
    (const V3(1.7, 2.15, 0), .6, .56),
    (const V3(1.95, 2.25, 0), .5, .5),
  ]);
  _catHead(s, head, .42, fur, muzzle: 0xFFE2C48C);
  // The eagle's wings, raised from the shoulders.
  const plumage = (
    bone: 0xFF7A5A34,
    coverts: 0xFF6E4E2C,
    flight: 0xFF5A3F22,
    tips: 0xFFD8C8A8,
  );
  for (final k in [-1.0, 1.0]) {
    s.wing(
      V3(.8, 2.25, k * .35),
      V3(-.35, .75, k * .8),
      V3(-1, -.2, k * .1),
      3.3,
      plumage,
      cup: .05 * k,
    );
  }
}

/// A bear raised up on one side, three ribs in its mouth between its teeth
/// (Daniel 7:5), at six times a bear's size, facing east.
void bear(MeshBuilder b) {
  const fur = 0xFF5E4330, dark = 0xFF3E2C20, bone = 0xFFEDE4CF;
  // Raised on its right (south) side.
  final s = _Sc(b, 6, roll: -.16);
  b.color = fur;
  s.body([
    (const V3(-1.5, 1.15, 0), .42, .4),
    (const V3(-1.1, 1.3, 0), .72, .62),
    (const V3(-.2, 1.42, 0), .78, .66),
    (const V3(.7, 1.55, 0), .8, .66),
    (const V3(1.2, 1.5, 0), .6, .52),
    (const V3(1.45, 1.42, 0), .3, .3),
  ]);
  for (final z in [-.42, .42]) {
    // The right foreleg lifted, as one rising.
    final raised = z > 0;
    _leg(
      s,
      V3(1.0, 1.2, z),
      raised ? V3(1.5, .95, z * 1.05) : V3(1.05, .6, z * 1.05),
      raised ? V3(1.7, .55, z * 1.05) : V3(1.08, 0, z * 1.05),
      .3,
      paw: dark,
    );
    _leg(s, V3(-1.15, 1.1, z), V3(-1.3, .6, z), V3(-1.2, 0, z), .32, paw: dark);
  }
  // The head, low, with round ears and a long muzzle.
  const head = V3(1.75, 1.45, 0);
  b.color = fur;
  s
    ..body([
      (const V3(1.2, 1.5, 0), .5, .45),
      (const V3(1.6, 1.48, 0), .42, .4),
    ])
    ..ball(head, .38, seg: 10)
    ..body([
      (head + const V3(.2, -.06, 0), .24, .24),
      (head + const V3(.5, -.12, 0), .17, .17),
      (head + const V3(.62, -.14, 0), .1, .1),
    ], seg: 8);
  b.color = dark;
  s.ball(head + const V3(.64, -.1, 0), .08, seg: 6);
  _eyes(s, head + const V3(.26, .14, 0), .16, .045);
  for (final k in [-1.0, 1.0]) {
    b.color = fur;
    s.ball(head + V3(-.08, .32, k * .26), .12, seg: 6, squash: .7);
  }
  // The open jaw, its teeth, and three ribs across it.
  b.color = dark;
  s.body([
    (head + const V3(.15, -.25, 0), .08, .2),
    (head + const V3(.5, -.27, 0), .06, .13),
  ], seg: 6);
  b.color = bone;
  for (var k = 0; k < 3; k++) {
    final x = .32 + k * .1;
    final pts = [
      for (var i = 0; i <= 6; i++)
        head +
            V3(
              x + math.sin(i / 6 * math.pi) * .08,
              -.2 + i * 0,
              -.62 + i / 6 * 1.24,
            ),
    ];
    for (var i = 0; i + 1 < pts.length; i++) {
      s.rod(pts[i], pts[i + 1], .035, seg: 4, caps: false);
    }
  }
}

/// A leopard with four wings of a fowl upon its back and four heads
/// (Daniel 7:6), at six times a leopard's size, facing east.
void leopard(MeshBuilder b) {
  const fur = 0xFFD9A84E, spot = 0xFF2E2216, pale = 0xFFF0DDB0;
  final s = _Sc(b, 6);
  const rings = [
    (V3(-1.7, 1.25, 0), .24, .2),
    (V3(-1.3, 1.3, 0), .4, .32),
    (V3(-.3, 1.32, 0), .42, .33),
    (V3(.7, 1.42, 0), .48, .36),
    (V3(1.2, 1.5, 0), .44, .36),
    (V3(1.45, 1.55, 0), .26, .26),
  ];
  b.color = fur;
  s.body(rings);
  for (final z in [-.22, .22]) {
    _leg(s, V3(.95, 1.25, z), V3(1.05, .65, z), V3(1.02, 0, z), .15, paw: fur);
    _leg(s, V3(-1.2, 1.2, z), V3(-1.4, .7, z), V3(-1.25, 0, z), .17, paw: fur);
  }
  // A long tail, curling up at its end.
  s.rod(const V3(-1.7, 1.28, 0), const V3(-2.4, .8, 0), .07, seg: 5);
  s.rod(const V3(-2.4, .8, 0), const V3(-2.9, .9, .1), .06, seg: 5);
  s.rod(const V3(-2.9, .9, .1), const V3(-3.1, 1.25, .1), .05, seg: 5);
  // Its spots.
  b.color = spot;
  final r = math.Random(5);
  for (var k = 0; k < 70; k++) {
    final x = -1.5 + r.nextDouble() * 2.8;
    final t = (r.nextDouble() - .5) * math.pi * 1.5;
    var ry = .4, rz = .32, y = 1.3;
    for (var i = 0; i + 1 < rings.length; i++) {
      final a = rings[i], c = rings[i + 1];
      if (x >= a.$1.x && x <= c.$1.x) {
        final f = (x - a.$1.x) / (c.$1.x - a.$1.x);
        ry = a.$2 + (c.$2 - a.$2) * f;
        rz = a.$3 + (c.$3 - a.$3) * f;
        y = a.$1.y + (c.$1.y - a.$1.y) * f;
      }
    }
    s.ball(
      V3(x, y + math.cos(t) * ry * .97, math.sin(t) * rz * .97),
      .045,
      seg: 4,
      squash: .6,
    );
  }
  // Four necks and four heads, spreading from the shoulders.
  for (var h = 0; h < 4; h++) {
    final spread = (h - 1.5) * .5;
    final lift = h == 1 || h == 2 ? .3 : 0.0;
    final head = V3(1.95 + lift * .2, 1.85 + lift, spread * 1.5);
    b.color = fur;
    s.body([
      (const V3(1.3, 1.6, 0), .22, .22),
      (V3(1.65, 1.72 + lift * .5, spread * .9), .18, .18),
      (head - const V3(.18, 0, 0), .17, .17),
    ], seg: 8);
    _catHead(s, head, .23, fur, muzzle: pale);
  }
  // Four wings of a fowl on its back.
  const plumage = (
    bone: 0xFF8C7A62,
    coverts: 0xFFA89474,
    flight: 0xFF7E6A52,
    tips: 0xFFE6DCCA,
  );
  for (final x in [.75, -.15]) {
    for (final k in [-1.0, 1.0]) {
      s.wing(
        V3(x, 1.68, k * .18),
        V3(-.2, .6, k * .9),
        V3(-1, -.1, 0),
        1.7,
        plumage,
        cup: .06 * k,
      );
    }
  }
}

/// The fourth beast: heavy, dark as iron, with great iron teeth, nails of
/// brass, and ten horns, three of them plucked up before the little horn,
/// which has the eyes of a man and a mouth (Daniel 7:7–8, 19–20); at about
/// seven times a beast's size, facing east.
void fourthBeast(
  MeshBuilder b, {
  required int body,
  required int horns,
  required int little,
}) {
  const hide = 0xFF3F4347, deep = 0xFF26292C, iron = 0xFFA8AEB4;
  const brass = 0xFFC8963E, horn = 0xFFD8CFBE;
  final s = _Sc(b, 7);
  b
    ..part = body
    ..color = hide;
  s.body([
    (const V3(-1.9, 1.3, 0), .3, .3),
    (const V3(-1.4, 1.45, 0), .7, .62),
    (const V3(-.4, 1.5, 0), .78, .7),
    (const V3(.6, 1.7, 0), .9, .74),
    (const V3(1.25, 1.75, 0), .72, .62),
    (const V3(1.6, 1.8, 0), .4, .4),
  ]);
  // Ridged plates down its back.
  b.color = deep;
  for (var k = 0; k < 9; k++) {
    final x = -1.6 + k * .38;
    final y = 1.45 + (x > 0 ? .3 : .08) + .55;
    s.rod(V3(x, y - .2, 0), V3(x - .12, y + .32, 0), .14, r2: 0, seg: 4);
  }
  // A heavy tail.
  b.color = hide;
  s.body([
    (const V3(-1.85, 1.35, 0), .26, .26),
    (const V3(-2.6, 1.0, 0), .16, .16),
    (const V3(-3.3, .6, .2), .08, .08),
  ], seg: 8);
  // Legs that stamp the residue, with claws of brass.
  for (final z in [-.48, .48]) {
    for (final (hip, knee, foot) in [
      (V3(1.1, 1.35, z), V3(1.3, .75, z * 1.08), V3(1.25, 0, z * 1.1)),
      (V3(-1.2, 1.3, z), V3(-1.45, .75, z * 1.08), V3(-1.3, 0, z * 1.1)),
    ]) {
      b.color = hide;
      _leg(s, hip, knee, foot, .3, paw: deep);
      b.color = brass;
      for (var c = -1; c <= 1; c++) {
        final at = foot + V3(.28, .08, c * .12);
        s.rod(at, at + const V3(.2, -.07, 0), .05, r2: 0, seg: 4);
      }
    }
  }
  // A thick neck and a long head, its jaws open on great iron teeth.
  const head = V3(2.15, 2.0, 0);
  b.color = hide;
  s
    ..body([
      (const V3(1.4, 1.85, 0), .55, .5),
      (const V3(1.85, 2.0, 0), .42, .4),
      (head, .36, .36),
    ])
    ..body([
      (head, .36, .36),
      (head + const V3(.45, .02, 0), .28, .3),
      (head + const V3(.8, -.02, 0), .16, .22),
    ], seg: 10)
    ..body([
      (head + const V3(.05, -.35, 0), .14, .3),
      (head + const V3(.7, -.42, 0), .08, .2),
    ], seg: 8);
  _eyes(s, head + const V3(.28, .2, 0), .26, .07, color: 0xFFE04018);
  b.color = iron;
  for (var k = 0; k < 6; k++) {
    final x = .2 + k * .11;
    for (final z in [-.17, .17]) {
      final zz = z * (1 - k * .08);
      s
        ..rod(
          head + V3(x, -.12, zz),
          head + V3(x + .02, -.36, zz),
          .045,
          r2: 0,
          seg: 4,
        )
        ..rod(
          head + V3(x, -.32, zz * .9),
          head + V3(x - .02, -.12, zz * .9),
          .04,
          r2: 0,
          seg: 4,
        );
    }
  }

  // The ten horns: seven standing on the head, and three of the first
  // plucked up by the roots before the little horn, lying at its feet.
  b
    ..part = horns
    ..color = horn;
  final standing = <V3>[
    for (var k = 0; k < 7; k++)
      head + V3(-.1 + (k % 2) * .16, .3, (k - 3) * .1),
  ];
  for (var k = 0; k < standing.length; k++) {
    final root = standing[k];
    final out = (k - 3) * .12;
    s.horn([
      root,
      root + V3(-.06, .4, out * .6),
      root + V3(-.18, .78, out),
    ], .065);
  }
  for (var k = 0; k < 3; k++) {
    final at = V3(2.45 + k * .32, .07, -.6 + k * .5);
    final a = k * 1.9;
    final d = V3(math.cos(a), 0, math.sin(a));
    s.horn([at, at + d * .38 + const V3(0, .03, 0), at + d * .72], .06);
    // The roots, torn.
    b.color = 0xFF7A6552;
    s.ball(at, .07, seg: 5);
    b.color = horn;
  }
  // The little horn, among them, stouter than its fellows, with eyes like
  // a man's and a mouth speaking great things.
  b
    ..part = little
    ..color = 0xFFE4D8C2;
  final root = head + const V3(.06, .32, 0);
  s.horn(
    [
      root,
      root + const V3(.02, .42, 0),
      root + const V3(-.04, .82, 0),
      root + const V3(-.14, 1.12, 0),
    ],
    .11,
    seg: 8,
  );
  final face = root + const V3(.07, .46, 0);
  b.color = 0xFFF6F0E4;
  for (final k in [-1.0, 1.0]) {
    s.ball(face + V3(0, .06, k * .045), .03, seg: 6);
  }
  b.color = 0xFF2A1C14;
  for (final k in [-1.0, 1.0]) {
    s.ball(face + V3(.022, .06, k * .045), .015, seg: 4);
  }
  b.color = 0xFF5A1E18;
  s.ball(face + const V3(.02, -.06, 0), .028, seg: 6, squash: .6);
}

// --- Daniel 7: the judgment -------------------------------------------------------

/// A robed figure at a man's size, facing +x, standing or seated, in
/// [robe], with [hair] and [skin]; [lit] gives the face light of its own
/// in place of features.
void _figure(
  MeshBuilder b, {
  required int robe,
  required int hair,
  required int skin,
  bool seated = false,
  bool lit = false,
  bool beard = true,
}) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 10;
    final shoulders = seated ? 2.05 : 2.75;
    b.color = robe;
    if (seated) {
      // Shins down to the feet, the lap forward to the knees, then the
      // body up from the seat.
      for (final z in [-.17, .17]) {
        b.cylinder(V3(.62, 1.0, z), V3(.66, .06, z), .17, r2: .22, segments: 8);
        b.cylinder(V3(.02, 1.05, z), V3(.64, 1.02, z), .22, segments: 8);
      }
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

/// The throne like the fiery flame, its wheels as burning fire, and the
/// Ancient of days upon it, his garment white as snow and his hair like
/// the pure wool (Daniel 7:9); facing +x, four times a man's size.
void throneOfFlame(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 12;
    const k = 4.0;
    // A dais of three steps.
    b.color = 0xFFEDE6D6;
    for (var i = 0; i < 3; i++) {
      final r = 12.0 - i * 2.5;
      b.cylinder(V3(0, i * .7, 0), V3(0, (i + 1) * .7, 0), r, segments: 24);
    }
    const top = 2.1;
    // The throne, glowing like flame.
    b
      ..emissive = true
      ..color = 0xFFFF9A2E;
    b.box(const V3(-1.6, top, -4.2), const V3(2.6, top + 3.8, 4.2));
    b.color = 0xFFFFB648;
    b.box(const V3(-2.6, top, -4.2), const V3(-1.6, top + 12, 4.2));
    b.color = 0xFFFF8A20;
    for (final z in [-4.6, 4.6]) {
      b.box(V3(-2.6, top, z - .5), V3(2.6, top + 6, z + .5));
    }
    b.emissive = false;
    for (var i = 0; i < 14; i++) {
      final z = -4.4 + i * (8.8 / 13);
      flameTongue(
        b,
        V3(-2.2, top + 11.6, z),
        height: 2.4 + math.sin(i * 1.7) * .8,
        width: .7,
        lean: const V3(-.1, 0, 0),
        phase: i * 1.3,
      );
    }
    for (final z in [-4.6, 4.6]) {
      for (var i = 0; i < 4; i++) {
        flameTongue(
          b,
          V3(-1.8 + i * 1.3, top + 5.8, z),
          height: 1.8,
          width: .6,
          phase: i + z,
        );
      }
    }
    // The wheels, burning, one either side.
    b.emissive = true;
    for (final z in [-6.6, 6.6]) {
      final c = V3(0, top + 4.2, z);
      const r = 4.6;
      final ring = [
        for (var i = 0; i <= 28; i++)
          c +
              V3(
                math.cos(i / 28 * math.pi * 2) * r,
                math.sin(i / 28 * math.pi * 2) * r,
                0,
              ),
      ];
      b
        ..color = 0xFFFF7A1C
        ..tube(ring, .38, segments: 6)
        ..tube([for (final p in ring) c + (p - c) * .78], .2, segments: 5);
      b.color = 0xFFFFC060;
      for (var i = 0; i < 8; i++) {
        final a = i / 8 * math.pi * 2;
        b.cylinder(
          c,
          c + V3(math.cos(a) * r, math.sin(a) * r, 0),
          .14,
          segments: 4,
          caps: false,
        );
      }
      b.sphere(c, .7, segments: 8);
    }
    b.emissive = false;
    // The Ancient of days, seated.
    b.scoped(() {
      b.origin = b.origin + _turned(b, const V3(-.6, top + .2, 0));
      _scaled(b, k, (inner) {
        _figure(
          inner,
          robe: 0xFFFFFFFF,
          hair: 0xFFFFFFFF,
          skin: 0xFFF4EBDD,
          seated: true,
          lit: true,
        );
      });
    });
    // The book opened, on a stand before the throne.
    b.color = 0xFF8A6A44;
    b.cylinder(const V3(9, 2.1, 0), const V3(9, 4.4, 0), .25, segments: 6);
    b.color = 0xFF6A4A2A;
    b.box(const V3(8.5, 4.4, -1.5), const V3(9.5, 4.6, 1.5));
    b
      ..color = 0xFFF4EEDC
      ..doubleSided = true;
    for (final side in [-1.0, 1.0]) {
      b.quad(
        const V3(9, 4.75, 0),
        V3(9, 4.75, side * 1.3),
        V3(8.6, 5.0, side * 1.3),
        const V3(8.6, 5.0, 0),
        normal: const V3(.5, .8, 0),
      );
    }
  });
}

/// [p] in the builder's own frame, turned by its yaw: to move the origin
/// of a shape built within it.
V3 _turned(MeshBuilder b, V3 p) {
  final c = math.cos(b.yaw), s = math.sin(b.yaw);
  return V3(p.x * c - p.z * s, p.y, p.x * s + p.z * c);
}

/// Runs [build], which draws into the builder it is given at a man's size,
/// and lays what it drew into [b] at [k] times the size, with [b]'s part,
/// layer, origin and turn.
void _scaled(MeshBuilder b, double k, void Function(MeshBuilder) build) {
  final scratch = MeshBuilder();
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
        ..emissive = f & TriFlag.emissive != 0
        ..doubleSided = f & TriFlag.doubleSided != 0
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

/// Ranks of those who minister, either side of and behind the throne.
void _ministers(MeshBuilder b) {
  final r = math.Random(17);
  for (final side in [-1.0, 1.0]) {
    for (var row = 0; row < 6; row++) {
      for (var col = 0; col < 8; col++) {
        final at = V3(
          -6 - row * 4.5 + (col.isOdd ? 1 : 0),
          0,
          side * (14 + col * 3.2),
        );
        b.scoped(() {
          b
            ..origin = b.origin + _turned(b, at)
            ..maxSegments = 6;
          // Facing the throne's front.
          b.yaw = b.yaw + side * .5;
          final shade = 0xFFF2F0EA - (r.nextInt(3) * 0x00060606);
          b
            ..color = shade
            ..cylinder(V3.zero, const V3(0, 2.8, 0), .55, r2: .3, segments: 6)
            ..color = 0xFFE8D8C0
            ..sphere(const V3(0, 3.1, 0), .24, segments: 6);
        });
      }
    }
  }
}

/// The thrones cast down (Daniel 7:9): the thrones of the ten horns, in a
/// ragged arc before the throne, each tipped over onto its back. A throne
/// stands with its back to -x; tipped a quarter turn about z it lies along
/// the ground, so its pieces are still boxes.
void _thrones(MeshBuilder b) {
  final r = math.Random(41);
  for (var i = 0; i < 10; i++) {
    final a = (i - 4.5) / 9 * math.pi * .85 + (r.nextDouble() - .5) * .12;
    final rr = 30.0 + r.nextDouble() * 8;
    final at = V3(math.cos(a) * rr + 6, 0, math.sin(a) * rr);
    b.scoped(() {
      b
        ..origin = b.origin + _turned(b, at)
        ..yaw = b.yaw + a + math.pi + (r.nextDouble() - .5) * 1.4
        ..maxSegments = 8
        ..color = 0xFF6E3F7C;
      // Seat (x -.9….9, y 0…1.3) and back and arms, turned onto the back:
      // (x, y) → (-y, x + 1).
      b
        ..box(const V3(-1.3, .1, -.9), const V3(0, 1.9, .9))
        ..color = 0xFFC99A3A
        ..box(const V3(-3.6, 0, -1.0), const V3(-1.3, .3, 1.0))
        ..box(const V3(-2.0, 0, -1.05), const V3(-1.3, 1.9, -.85))
        ..box(const V3(-2.0, 0, .85), const V3(-1.3, 1.9, 1.05));
    });
  }
}

/// One like the son of man, on the clouds of heaven, brought near before
/// the Ancient of days (Daniel 7:13), facing the throne; three times a
/// man's size.
void _sonOfMan(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 8;
    final r = math.Random(23);
    b.color = 0xFFF4F6F8;
    for (var k = 0; k < 26; k++) {
      final a = r.nextDouble() * math.pi * 2;
      final d = math.sqrt(r.nextDouble()) * 6.5;
      b.sphere(
        V3(math.cos(a) * d * 1.3, -1.5 + r.nextDouble() * 2.2, math.sin(a) * d),
        1.3 + r.nextDouble() * 1.4,
        segments: 8,
        squash: .55,
      );
    }
    b.color = 0xFFDCE2E8;
    for (var k = 0; k < 10; k++) {
      final a = r.nextDouble() * math.pi * 2;
      b.sphere(
        V3(math.cos(a) * 7, -2.2, math.sin(a) * 5),
        2,
        segments: 8,
        squash: .5,
      );
    }
    b.scoped(() {
      b.origin = b.origin + _turned(b, const V3(0, .8, 0));
      _scaled(b, 3.8, (inner) {
        _figure(inner, robe: 0xFFF6F2E8, hair: 0xFF4A3424, skin: 0xFFC89A74);
      });
    });
  });
}

/// The fiery stream from before the throne to the fourth beast (Daniel
/// 7:10–11), lying on the ground, with flames along it.
void _fieryStream(MeshBuilder b, int part) {
  final from = throneAt + const V3(-14, 0, 0);
  final to = fourthAt + const V3(26, 0, 4);
  final pts = <V3>[
    for (var i = 0; i <= 30; i++)
      lerp3(from, to, i / 30) +
          V3(0, 0, math.sin(i / 30 * math.pi * 3) * 18 * (i / 30)),
  ];
  b.scoped(() {
    b
      ..part = part
      ..layer = DanielLayer.judgment.index
      ..tex = Tex.solid
      ..ground = true
      ..emissive = true;
    for (var i = 0; i + 1 < pts.length; i++) {
      final d = (pts[i + 1] - pts[i]).unit;
      final side = V3(-d.z, 0, d.x);
      final w0 = 4 + i * .2, w1 = 4 + (i + 1) * .2;
      b
        ..color = i.isEven ? 0xFFFF7A1C : 0xFFFF9230
        ..quad(
          pts[i] + side * w0,
          pts[i + 1] + side * w1,
          pts[i + 1] - side * w1,
          pts[i] - side * w0,
          normal: V3.up,
        )
        ..color = 0xFFFFD070
        ..quad(
          pts[i] + side * (w0 * .3),
          pts[i + 1] + side * (w1 * .3),
          pts[i + 1] - side * (w1 * .3),
          pts[i] - side * (w0 * .3),
          normal: V3.up,
        );
    }
  });
  b.scoped(() {
    b
      ..part = part
      ..layer = DanielLayer.judgment.index;
    for (var i = 1; i < pts.length; i += 2) {
      flameTongue(
        b,
        pts[i] + const V3(0, .1, 0),
        height: 3 + (i % 3) * 1.5,
        width: 1.6,
        lean: const V3(0, 0, .2),
        phase: i * 1.1,
      );
    }
  });
}

// --- Daniel 8: the river, the ram and the goat --------------------------------------

/// The river Ulai, running east and west.
void _river(MeshBuilder b, int part) {
  b.scoped(() {
    b
      ..ground = true
      ..part = part
      ..layer = DanielLayer.ramGoat.index
      ..tex = Tex.solid;
    for (var x = -700.0; x < 1100; x += 50) {
      final z0 = ulaiZ + math.sin(x / 140) * 10;
      final z1 = ulaiZ + math.sin((x + 50) / 140) * 10;
      b
        ..color = 0xFF8FA36A
        ..quad(
          V3(x, 0, z0 - ulaiHalf - 6),
          V3(x, 0, z0 + ulaiHalf + 6),
          V3(x + 50, 0, z1 + ulaiHalf + 6),
          V3(x + 50, 0, z1 - ulaiHalf - 6),
          normal: V3.up,
        )
        ..color = 0xFF3D6F88
        ..quad(
          V3(x, 0, z0 - ulaiHalf),
          V3(x, 0, z0 + ulaiHalf),
          V3(x + 50, 0, z1 + ulaiHalf),
          V3(x + 50, 0, z1 - ulaiHalf),
          normal: V3.up,
        );
    }
  });
}

/// A beast of the flock, facing +x at a sheep's or goat's size scaled by
/// [scale]: body, legs, neck and head, the head's middle returned.
V3 _flockBody(_Sc s, int wool, int hoof, {bool goat = false}) {
  final b = s.b;
  // A ram in its fleece is broader than a goat.
  final k = goat ? 1.0 : 1.35;
  b.color = wool;
  s.body([
    (const V3(-.75, .78, 0), .2 * k, .18 * k),
    (const V3(-.55, .82, 0), .3 * k, .25 * k),
    (const V3(0, .84, 0), .32 * k, .26 * k),
    (const V3(.45, .88, 0), .3 * k, .25 * k),
    (const V3(.65, .92, 0), .16 * k, .16 * k),
  ]);
  for (final z in [-.15, .15]) {
    _leg(
      s,
      V3(.45, .7, z),
      V3(.48, .38, z),
      V3(.47, 0, z),
      .07,
      paw: hoof,
      hoof: true,
    );
    _leg(
      s,
      V3(-.55, .7, z),
      V3(-.62, .4, z),
      V3(-.56, 0, z),
      .08,
      paw: hoof,
      hoof: true,
    );
  }
  final head = goat ? const V3(.92, 1.22, 0) : const V3(.92, 1.12, 0);
  b.color = wool;
  s
    ..body([
      (const V3(.55, .95, 0), .17, .16),
      (head - const V3(.1, 0, 0), .11, .1),
    ], seg: 8)
    ..body([
      (head - const V3(.06, -.02, 0), .12, .1),
      (head + const V3(.12, -.05, 0), .1, .08),
      (head + const V3(.24, -.1, 0), .06, .05),
    ], seg: 8);
  _eyes(s, head + const V3(.05, .04, 0), .08, .018);
  if (goat) {
    // The beard, and a short tail held up.
    s.rod(
      head + const V3(.14, -.1, 0),
      head + const V3(.08, -.3, 0),
      .04,
      r2: .01,
      seg: 5,
    );
    s.rod(const V3(-.74, .85, 0), const V3(-.82, 1.0, 0), .04, r2: .02, seg: 5);
  } else {
    s.ball(const V3(-.78, .74, 0), .1, seg: 6);
  }
  return head;
}

/// The ram which had two high horns, the higher, on its right, come up
/// last (Daniel 8:3), at six times a ram's size, facing +x.
void ram(MeshBuilder b) {
  final s = _Sc(b, 6.5);
  final head = _flockBody(s, 0xFFE8DEC8, 0xFF3A2E24);
  b.color = 0xFFCDBB94;
  for (final (z, high) in [(-1.0, false), (1.0, true)]) {
    final root = head + V3(-.04, .08, z * .07);
    final h = high ? 1.0 : .62;
    s.horn([
      root,
      root + V3(-.08, .22 * h, z * .1),
      root + V3(-.16, .44 * h, z * .2),
      root + V3(-.12, .64 * h, z * .3),
      root + V3(.0, .74 * h, z * .34),
    ], .07);
  }
}

/// The he-goat with a notable horn between his eyes, coming from the west
/// and touching not the ground (Daniel 8:5), facing +x; or, without
/// [notable], the goat grown great, the great horn broken (8:8).
void heGoat(MeshBuilder b, {required bool notable, double scale = 6}) {
  final s = _Sc(b, scale);
  final head = _flockBody(s, 0xFF6A5A4A, 0xFF2A221C, goat: true);
  b.color = 0xFFD6C8A8;
  if (notable) {
    final root = head + const V3(.04, .08, 0);
    s.horn(
      [
        root,
        root + const V3(.14, .2, 0),
        root + const V3(.3, .32, 0),
        root + const V3(.46, .38, 0),
      ],
      .06,
      seg: 8,
    );
    // The ground beneath, swept by its speed.
    b.color = 0xFFD8CCB2;
    for (var k = 0; k < 6; k++) {
      s.rod(
        V3(-.9 - k * .25, .15 + k * .04, (k - 2.5) * .08),
        V3(-1.6 - k * .3, .25 + k * .05, (k - 2.5) * .1),
        .02,
        r2: 0,
        seg: 4,
      );
    }
  } else {
    // The stump of the great horn, broken.
    s.rod(
      head + const V3(.04, .08, 0),
      head + const V3(.1, .16, 0),
      .055,
      seg: 6,
    );
  }
}

/// The goat's four notable horns toward the four winds, and the little
/// horn out of the foremost, waxing great (Daniel 8:8–9).
void greatGoatHorns(MeshBuilder b, {required int four, required int little}) {
  final s = _Sc(b, 9);
  const head = V3(.92, 1.22, 0);
  b
    ..part = four
    ..color = 0xFFD6C8A8;
  final roots = <V3>[];
  for (var k = 0; k < 4; k++) {
    final a = k / 4 * math.pi * 2 + math.pi / 4;
    final d = V3(math.cos(a), 0, math.sin(a));
    final root = head + const V3(0, .1, 0) + d * .05;
    roots.add(root);
    s.horn([
      root,
      root + d * .1 + const V3(0, .18, 0),
      root + d * .26 + const V3(0, .32, 0),
      root + d * .55 + const V3(0, .5, 0),
    ], .065);
  }
  // The little horn, out of the foremost horn, reaching forward and up.
  b
    ..part = little
    ..color = 0xFFF2DC9C;
  final from = roots.first + const V3(.08, .22, .08);
  s.horn([
    from,
    from + const V3(.12, .16, .04),
    from + const V3(.24, .38, .1),
    from + const V3(.3, .64, .14),
    from + const V3(.3, .86, .16),
  ], .06);
}

// --- Daniel 9: the road of years -----------------------------------------------------

/// The road of seventy sevens on the ground: a stretch for each seven, with
/// a line at each year, the first seven sevens, the sixty-two, and the last
/// in their own colours; and a fainter path on past the seventy to AD 70.
void _road(MeshBuilder b, int Function(String) p) {
  b.scoped(() {
    b
      ..ground = true
      ..layer = DanielLayer.weeks.index
      ..tex = Tex.solid;
    final seven = p('sevenSevens');
    final sixty = p('sixtyTwo');
    final last = p('lastSeven');
    const z0 = roadZ - roadHalf, z1 = roadZ + roadHalf;
    for (var w = 0; w < sevens; w++) {
      final x0 = roadX(w * yearsPerSeven.toDouble());
      final x1 = roadX((w + 1) * yearsPerSeven.toDouble());
      final (part, color) = w < 7
          ? (seven, w.isEven ? 0xFFE8D9AE : 0xFFDCCB9C)
          : w < 69
          ? (sixty, w.isEven ? 0xFFBDA67A : 0xFFB09A70)
          : (last, 0xFFE6BE5E);
      b
        ..part = part
        ..color = color
        ..quad(
          V3(x0 + .4, 0, z0),
          V3(x0 + .4, 0, z1),
          V3(x1 - .4, 0, z1),
          V3(x1 - .4, 0, z0),
          normal: V3.up,
        );
      b.color = 0xFF7E6A4A;
      for (var y = 1; y < yearsPerSeven; y++) {
        final x = x0 + y * cubitsPerYear;
        b.quad(
          V3(x - .15, 0, z0 + .6),
          V3(x - .15, 0, z1 - .6),
          V3(x + .15, 0, z1 - .6),
          V3(x + .15, 0, z0 + .6),
          normal: V3.up,
        );
      }
    }
    // The way on to the desolation.
    b
      ..part = p('desolation')
      ..color = 0xFFCFC2A2;
    for (var y = endYear + 1.0; y < desolationYear; y += 2) {
      b.quad(
        V3(roadX(y), 0, roadZ - 2.5),
        V3(roadX(y), 0, roadZ + 2.5),
        V3(roadX(y + 1), 0, roadZ + 2.5),
        V3(roadX(y + 1), 0, roadZ - 2.5),
        normal: V3.up,
      );
    }
  });
}

/// What stands beside the road: the commandment, the wall built again, the
/// pillar of Messiah the Prince, the stake he was cut off on, the end of
/// the seventy, and the ruin of the city and the sanctuary.
void _roadMarkers(MeshBuilder b, int Function(String) p) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 12;
    const side = roadZ - roadHalf - 5;

    // The commandment: a stele with a scroll upon it.
    b
      ..part = p('decree')
      ..color = 0xFFD8CCB4
      ..box(V3(roadX(0) - 8, 0, side - 2), V3(roadX(0) - 5, 9, side + 2))
      ..color = 0xFFF0E4C4
      ..cylinder(
        V3(roadX(0) - 6.5, 9.6, side - 2.4),
        V3(roadX(0) - 6.5, 9.6, side + 2.4),
        .6,
        segments: 10,
      )
      ..color = 0xFF8A6A44;
    for (final z in [side - 2.6, side + 2.6]) {
      b.cylinder(
        V3(roadX(0) - 6.5, 9.6, z - .3),
        V3(roadX(0) - 6.5, 9.6, z + .3),
        .8,
        segments: 8,
      );
    }

    // The street and the wall built again: a stretch of wall and a gate
    // beside the first seven sevens.
    b
      ..part = p('sevenSevens')
      ..tex = Tex.ashlar
      ..color = 0xFFE2D4B6;
    final w0 = roadX(18), w1 = roadX(40);
    b.box(V3(w0, 0, side - 3), V3(w1, 10, side));
    for (var x = w0; x < w1 - 1; x += 3) {
      b.box(V3(x, 10, side - 3), V3(x + 1.6, 11.6, side));
    }
    b
      ..box(V3(w1, 0, side - 5), V3(w1 + 8, 15, side + 1))
      ..box(V3(w1 + 16, 0, side - 5), V3(w1 + 24, 15, side + 1))
      ..box(V3(w1 + 8, 11, side - 5), V3(w1 + 16, 15, side + 1))
      ..tex = Tex.solid;

    // Messiah the Prince: a white pillar with a crown upon it.
    final m = roadX(messiahYear.toDouble());
    b
      ..part = p('messiah')
      ..color = 0xFFF4F0E6
      ..cylinder(V3(m, 0, side), V3(m, 1, side), 2.2, segments: 12)
      ..cylinder(V3(m, 1, side), V3(m, 13, side), 1.2, segments: 12)
      ..color = 0xFFE3B649
      ..cylinder(V3(m, 13, side), V3(m, 14, side), 1.4, segments: 12);
    for (var k = 0; k < 8; k++) {
      final a = k / 8 * math.pi * 2;
      final at = V3(m + math.cos(a) * 1.3, 14, side + math.sin(a) * 1.3);
      b.cylinder(at, at + const V3(0, 1.2, 0), .25, r2: 0, segments: 4);
    }

    // Cut off at the end of the seventy: the stake and its crossbeam, just
    // short of the boundary stone.
    final c = roadX(cutOffYear) - 3;
    b
      ..part = p('cutOff')
      ..tex = Tex.wood
      ..color = 0xFF8A6440
      ..box(V3(c - .4, 0, side - .4), V3(c + .4, 10, side + .4))
      ..box(V3(c - .35, 7, side - 3), V3(c + .35, 7.7, side + 3))
      ..tex = Tex.solid
      ..color = 0xFF9A8A70;
    for (var k = 0; k < 6; k++) {
      final a = k / 6 * math.pi * 2;
      b.sphere(
        V3(c + math.cos(a) * 1.1, .3, side + math.sin(a) * 1.1),
        .6,
        segments: 6,
        squash: .6,
      );
    }

    // The end of the seventy sevens: a boundary stone.
    final e = roadX(endYear.toDouble()) + 2;
    b
      ..part = p('lastSeven')
      ..color = 0xFFD8CCB4
      ..box(V3(e - .8, 0, side - 1.2), V3(e + .8, 4, side + 1.2));

    // The city and the sanctuary destroyed: broken walls, fallen stones,
    // not one left upon another, and fire.
    final d = roadX(desolationYear.toDouble());
    b
      ..part = p('desolation')
      ..tex = Tex.herodian
      ..color = 0xFFDCCFB4;
    final r = math.Random(31);
    for (final (x, z, len, h) in [
      (d + 6.0, roadZ - 20.0, 26.0, 7.0),
      (d + 30.0, roadZ - 10.0, 14.0, 11.0),
      (d + 2.0, roadZ + 14.0, 18.0, 4.0),
      (d + 34.0, roadZ + 18.0, 10.0, 6.0),
    ]) {
      b.box(V3(x, 0, z), V3(x + len, h, z + 3));
      for (var x2 = x; x2 < x + len; x2 += 2.5) {
        final top = h + r.nextDouble() * 3;
        b.box(V3(x2, h, z), V3(x2 + 2.2, top, z + 3));
      }
    }
    for (var k = 0; k < 60; k++) {
      final at = V3(
        d + r.nextDouble() * 46,
        0,
        roadZ - 24 + r.nextDouble() * 48,
      );
      final sz = 1 + r.nextDouble() * 1.6;
      b.box(at, at + V3(sz * 1.6, sz, sz));
    }
    b.tex = Tex.solid;
    for (var k = 0; k < 9; k++) {
      flameTongue(
        b,
        V3(d + 8 + r.nextDouble() * 30, .2, roadZ - 14 + r.nextDouble() * 28),
        height: 4 + r.nextDouble() * 4,
        width: 1.6,
        phase: k * 1.7,
      );
    }
  });
}
