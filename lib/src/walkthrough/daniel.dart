// The visions of Daniel, each seen where it belongs, as the tabernacle is
// pitched at each of its places: in Babylon, the great image of
// Nebuchadnezzar's dream with the stone and the mountain (Daniel 2) and the
// seventy sevens laid out as a road of years (Daniel 9), seen by Daniel
// there; on the shore of the great sea, the four beasts coming up on to the
// land of Israel, and the judgment (Daniel 7, daniel_sea.dart); by the river
// Ulai, the ram and the he-goat (Daniel 8, daniel_ulai.dart); and Jerusalem
// in AD 70, the city and the sanctuary destroyed (Daniel 9:26,
// daniel_siege.dart). Each part carries what it stands for as John Thomas
// read it (daniel_parts.dart).
//
// World axes, in cubits: x east, y up, z south. In Babylon the image stands
// at the middle facing east, the hill the stone was cut from to the
// north-east, and the road of years runs west to east to the north.

import 'dart:math' as math;

import 'daniel_parts.dart';
import 'daniel_sea.dart';
import 'daniel_shapes.dart';
import 'cherub.dart';
import 'daniel_siege.dart';
import 'daniel_ulai.dart';
import 'fire.dart';
import 'scene.dart';
import 'walk_model.dart';

/// The layers of every place Daniel's visions are seen, one list for all
/// of them; each place draws its own.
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
  weeks('The seventy sevens'),

  /// Jerusalem in AD 70: the temple and the city as Herod's temple draws
  /// them (herod_temple.dart).
  city('The city and the temple'),

  /// Within the holy house, and what stands below the mount outside it, as
  /// [HerodLayer.within] and [HerodLayer.below].
  within('Within the house', menu: false),
  below('Below the mount', menu: false),
  siege('The Roman armies'),
  burning('The burning'),

  /// The Mishnah's causeway over the Kidron, which Josephus does not give,
  /// as [HerodLayer.causeway].
  causeway('The heifer causeway (unconfirmed)');

  const DanielLayer(this.label, {this.menu = true});
  @override
  final String label;
  @override
  final bool menu;
  @override
  int get bit => 1 << index;
}

/// Every place the visions are seen; the first is the one the index lists.
final List<WalkModel> danielSites = [
  danielModel,
  danielSeaModel,
  danielUlaiModel,
  danielSiegeModel,
];

// --- where things are -----------------------------------------------------------

/// The image's height, as the image of Daniel 3:1.
const imageHeight = 60.0;

/// The image is built ten units high and scaled to [imageHeight].
const _imageScale = imageHeight / 10;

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

/// How far the plain of Babylon reaches each way.
const _plain = 1300.0;

// --- the model --------------------------------------------------------------------

/// Daniel 2 and Daniel 9, in Babylon.
class DanielModel extends WalkModel {
  DanielModel._();

  @override
  String get id => 'daniel';
  @override
  String get title => 'The visions of Daniel';
  @override
  String get indexTitle => 'The visions of Daniel';
  @override
  String get siteName => 'In Babylon (Daniel 2 and 9)';
  @override
  String get summary =>
      'The great image and the stone, the four beasts coming up on to the '
      'land, the ram and the he-goat by the Ulai, the seventy sevens as a '
      'road of years, and Jerusalem destroyed in AD 70, with what each '
      'stands for.';
  @override
  List<WalkModel> get sites => danielSites;
  @override
  List<WalkPart> get parts => danielBabylonParts;
  @override
  List<WalkLayer> get layers => DanielLayer.values;
  @override
  int get defaultHidden => DanielLayer.chaff.bit | DanielLayer.mountain.bit;
  @override
  double get extent => 1250;
  @override
  double get ceiling => 900;

  static const _image = [
    'The great image',
    'The head of gold',
    'The breast and arms of silver',
    'The belly and thighs of brass',
    'The legs of iron',
    'Feet of iron and clay',
    'The stone cut out without hands',
    'Broken to pieces together',
    'A great mountain that filled the earth',
  ];

  @override
  late final List<WalkTour> tours = [
    const WalkTour(
      'The great image (Daniel 2)',
      _image,
      summary: 'Nebuchadnezzar\'s dream: four kingdoms and the stone',
    ),
    WalkTour('The seventy sevens (Daniel 9)', [
      for (final s in stations)
        if (!_image.contains(s.title)) s.title,
    ], summary: 'A road of 490 years, from the commandment to Messiah'),
  ];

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
        hidden: {DanielLayer.image, DanielLayer.stone, DanielLayer.weeks},
        shown: {DanielLayer.mountain},
        intro:
            '"The stone that smote the image became a great mountain, and '
            'filled the whole earth" (Daniel 2:35): the kingdom of God, which '
            'shall stand for ever.',
      ),
      WalkStation(
        title: 'Seventy sevens',
        parts: const ['decree', 'sevenSevens', 'sixtyTwo', 'lastSeven'],
        eye: V3(roadX(16), 80, roadZ + 110),
        target: V3(roadX(200), 0, roadZ),
        intro:
            '"Seventy weeks are determined upon thy people and upon thy holy '
            'city" (Daniel 9:24): 490 years, a road of seventy stretches, '
            'three cubits to a year. Daniel was shown it in Babylon, in the '
            'first year of Darius the Mede (9:1–2).',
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
        eye: V3(roadX(cutOffYear) - 15, 8, roadZ + 1),
        target: V3(roadX(cutOffYear) + 1, 6, roadZ - 12),
        intro:
            '"After threescore and two weeks shall Messiah be cut off, but not '
            'for himself … and in the midst of the week he shall cause the '
            'sacrifice and the oblation to cease" (Daniel 9:26–27).',
      ),
      WalkStation(
        title: 'The way on to AD 70',
        parts: const ['desolation'],
        eye: V3(roadX(desolationYear - 28), 22, roadZ + 40),
        target: V3(roadX(desolationYear), 3, roadZ - 6),
        intro:
            '"The people of the prince that shall come shall destroy the city '
            'and the sanctuary; and the end thereof shall be with a flood" '
            '(Daniel 9:26): Rome, in AD 70. See it done in Jerusalem, AD 70, '
            'from the ways menu.',
      ),
    ];
  }

  /// The stone flies from the hollow in the hill and smites the feet,
  /// over again while the eye stays.
  @override
  List<WalkMotion> get motions => [
    WalkMotion(
      plays: const {'The stone cut out without hands': 0},
      pivot: stoneAt,
      period: 6,
      pose: _stoneFlight,
    ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);

    // The plain, and the road on it.
    b.scoped(() {
      b
        ..ground = true
        ..layer = DanielLayer.ground.index
        ..tex = Tex.silt
        ..color = 0xFFE6D7B4;
      for (var x = -_plain; x < _plain; x += 100) {
        for (var z = -_plain; z < _plain; z += 100) {
          final near = x.abs() < 300 && z.abs() < 300;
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
    _road(b, p);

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
    fogStart: 500,
    fogRange: 4000,
    fogMost: .45,
  );

  @override
  String get about =>
      'The visions of Daniel, drawn as Daniel describes them and each seen '
      'where it belongs, with what each stands for as John Thomas read '
      'them. Here in Babylon: the image of Daniel 2, and the seventy sevens '
      'of Daniel 9. From the ways and the places menus: the four beasts '
      'coming up from the great sea on to the land of Israel (Daniel 7), the '
      'ram and the he-goat by the Ulai (Daniel 8), and Jerusalem destroyed '
      'in AD 70 (Daniel 9:26).\n\n'
      'The readings taken:\n'
      '• The image and the four beasts are the same four kingdoms: Babylon, '
      'Media and Persia, Greece and Rome. The angel names the second and '
      'third in Daniel 8:20–21.\n'
      '• The feet and toes and the ten horns are the kingdoms of Rome\'s '
      'lands in the latter days: the iron the west, the clay the Russian '
      'power. The image stands whole again under Gog when the stone, '
      'Christ at his return, strikes it; the mountain is the kingdom of God '
      'filling the earth.\n'
      '• The seventy sevens are 490 years from Artaxerxes\' commandment to '
      'Nehemiah in his twentieth year: 483 years to John\'s proclamation of '
      'Messiah the Prince, Christ\'s ministry the latter half of the last '
      'seven, and the stake at its end. The city and sanctuary fell after, '
      'in AD 70.\n\n'
      'Sizes the text does not give are chosen to be seen: the image is '
      'sixty cubits high, as the image of Daniel 3:1. Royal cubits of about '
      '52.5 cm give the scale.\n\n'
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

final danielModel = DanielModel._();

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
    final s = Sc(b, _imageScale);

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
    beastEyes(s, const V3(.5, 8.86, 0), .18, .075, color: 0xFF5E400E);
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
      ..motion = 1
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
/// pillar of Messiah the Prince, the stake he was lifted up on, the end of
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

    // Cut off at the end of the seventy: a stake with the serpent of brass
    // upon it, "so must the Son of man be lifted up", just short of the
    // boundary stone.
    final c = roadX(cutOffYear) - 3;
    b
      ..part = p('cutOff')
      ..tex = Tex.wood
      ..color = 0xFF8A6440
      ..box(V3(c - .4, 0, side - .4), V3(c + .4, 10, side + .4))
      ..tex = Tex.solid
      ..color = 0xFFD09A48;
    // Coiled two turns and a half round the top of the stake, rising to its
    // head, which looks out over the road.
    const turns = 2.5, steps = 30;
    V3 coil(int k) {
      final u = k / steps, a = u * turns * math.pi * 2;
      return V3(c + math.cos(a) * .72, 5.6 + u * 3.6, side + math.sin(a) * .72);
    }

    for (var k = 0; k < steps; k++) {
      b.cylinder(
        coil(k),
        coil(k + 1),
        .14 + .16 * (k + 1) / steps,
        segments: 6,
      );
    }
    final head = V3(c + .2, 10.9, side + .8);
    b
      ..cylinder(coil(steps), head, .28, segments: 6)
      ..sphere(head, .42, segments: 6, squash: .7)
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
