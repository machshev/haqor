// The visions of Daniel, each seen where it belongs, as the tabernacle is
// pitched at each of its places: the great image of Nebuchadnezzar's dream
// with the stone and the mountain (Daniel 2); the four beasts coming up from
// the great sea on to the land of Israel, and the judgment (Daniel 7,
// daniel_sea.dart); the ram and the he-goat by the river Ulai (Daniel 8,
// daniel_ulai.dart); the seventy sevens laid out as a road of years, shown
// to Daniel in Babylon (Daniel 9); and Jerusalem as the Romans left it in
// AD 70 (Daniel 9:26, daniel_siege.dart). Each part carries what it stands
// for as John Thomas read it (daniel_parts.dart).
//
// World axes, in cubits: x east, y up, z south. The image stands at the
// middle facing east, the hill the stone was cut from to the north-east.
// The road of years runs west to east along z −650 on its own plain.

import 'dart:math' as math;

import 'aragats.dart';
import 'cherub.dart';
import 'daniel_dura.dart';
import 'daniel_parts.dart';
import 'daniel_sea.dart';
import 'daniel_shapes.dart';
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

  /// The Mishnah's causeway over the Kidron, which Josephus does not give,
  /// as [HerodLayer.causeway].
  causeway('The heifer causeway (unconfirmed)'),

  /// Daniel 3: the image of gold, the gathering and the furnace.
  dura('The image of gold and the furnace');

  const DanielLayer(this.label, {this.menu = true});
  @override
  final String label;
  @override
  final bool menu;
  @override
  int get bit => 1 << index;
}

/// Every place the visions are seen, in the order of the book; the first
/// is the one the index lists.
final List<WalkModel> danielSites = [
  danielModel,
  danielDuraModel,
  danielSeaModel,
  danielUlaiModel,
  danielWeeksModel,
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

/// Which way the image falls when its feet are broken: back and away from
/// the stone, to the north-west.
const fallToward = V3(-.45, 0, -.893);

/// The hips the image's upper part topples about.
const imageHips = V3(0, 2.85 * _imageScale, 0);

/// The mound of dust it is broken into, where it fell, its reach and its
/// height.
const moundAt = V3(-10, 0, -20);
const moundRadius = 36.0, moundHeight = 15.0;

/// How far the plain reaches each way.
const _plain = 1300.0;

const _strikes = 'The stone cut out without hands';
const _mountainStation = 'A great mountain that filled the earth';

// --- Daniel 2 ---------------------------------------------------------------------

/// Daniel 2: the great image, the stone, and the mountain.
class DanielModel extends WalkModel {
  DanielModel._();

  @override
  String get id => 'daniel';
  @override
  String get title => 'The visions of Daniel';
  @override
  String get indexTitle => 'The visions of Daniel';
  @override
  String get siteName => 'The great image (Daniel 2)';
  @override
  String get summary =>
      'The great image and the stone, the image of gold on the plain of '
      'Dura and the furnace, the four beasts coming up on to the '
      'land, the ram and the he-goat by the Ulai, the seventy sevens as a '
      'road of years, and Jerusalem as Rome left it in AD 70, with what '
      'each stands for.';
  @override
  List<WalkModel> get sites => danielSites;
  @override
  List<WalkPart> get parts => danielImageParts;
  @override
  List<WalkLayer> get layers => DanielLayer.values;
  @override
  int get defaultHidden => DanielLayer.chaff.bit | DanielLayer.mountain.bit;

  /// The stone is not seen till it is cut out.
  @override
  Set<String> get eventParts => const {'stone'};
  @override
  double get extent => 1250;
  @override
  double get ceiling => 900;

  @override
  late final List<WalkTour> tours = [
    WalkTour('The great image (Daniel 2)', [
      for (final s in stations) s.title,
    ], summary: 'Nebuchadnezzar\'s dream: four kingdoms and the stone'),
  ];

  @override
  late final List<WalkStation> stations = () {
    const s = _imageScale;
    return const [
      WalkStation(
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
      WalkStation(
        title: 'The head of gold',
        parts: ['head'],
        eye: V3(30, 56, 14),
        target: V3(0, 8.7 * s, 0),
        intro: '"Thou art this head of gold" (Daniel 2:38): Babylon.',
      ),
      WalkStation(
        title: 'The breast and arms of silver',
        parts: ['silver'],
        eye: V3(42, 46, 26),
        target: V3(0, 6.6 * s, 0),
        intro:
            '"After thee shall arise another kingdom inferior to thee" '
            '(Daniel 2:39): Media and Persia, the two arms.',
      ),
      WalkStation(
        title: 'The belly and thighs of brass',
        parts: ['brass'],
        eye: V3(44, 30, 24),
        target: V3(0, 4.6 * s, 0),
        intro:
            '"Another third kingdom of brass, which shall bear rule over all '
            'the earth" (Daniel 2:39): Greece.',
      ),
      WalkStation(
        title: 'The legs of iron',
        parts: ['iron'],
        eye: V3(42, 14, 28),
        target: V3(0, 1.8 * s, 0),
        intro:
            '"The fourth kingdom shall be strong as iron" (Daniel 2:40): '
            'Rome, east and west.',
      ),
      WalkStation(
        title: 'Feet of iron and clay',
        parts: ['feet'],
        eye: V3(26, 7, 20),
        target: V3(2, 1.2, 0),
        intro:
            '"As the toes of the feet were part of iron, and part of clay, so '
            'the kingdom shall be partly strong, and partly broken" (Daniel '
            '2:42).',
      ),
      WalkStation(
        title: _strikes,
        parts: ['stone', 'quarry', 'chaff', 'feet'],
        eye: V3(118, 36, 84),
        target: V3(28, 22, -58),
        shown: {DanielLayer.chaff},
        intro:
            '"Thou sawest till that a stone was cut out without hands, which '
            'smote the image upon his feet that were of iron and clay, and '
            'brake them to pieces. Then was the iron, the clay, the brass, the '
            'silver, and the gold, broken to pieces together, and became like '
            'the chaff of the summer threshingfloors; and the wind carried them '
            'away, that no place was found for them" (Daniel 2:34–35). Cut out '
            'of the mountain to the north-east, the stone strikes the feet once, and '
            'the image falls under its own weight.',
      ),
      WalkStation(
        title: _mountainStation,
        parts: ['mountain', 'stone'],
        eye: V3(1180, 330, 760),
        target: V3(0, 160, 0),
        hidden: {DanielLayer.image},
        shown: {DanielLayer.mountain},
        intro:
            '"And the stone that smote the image became a great mountain, and '
            'filled the whole earth" (Daniel 2:35): the kingdom of God, which '
            'shall stand for ever.',
      ),
    ];
  }();

  /// What moves, in the order of [motions], numbered from 1.
  static const _chaffMotion = 7, _mountain = 8;
  static const _metals = {
    'head': 2,
    'silver': 3,
    'brass': 4,
    'iron': 5,
    'feet': 6,
  };

  /// The stone flies from the hollow in the hill and smites the feet; the
  /// image falls and is broken to dust, and the wind carries the dust
  /// away; the stone grows to the mountain.
  @override
  late final List<WalkMotion> motions = [
    WalkMotion(plays: const {_strikes: 0}, pivot: stoneAt, pose: _stoneFlight),
    // The gold, the silver and the brass.
    for (var k = 0; k < 3; k++)
      WalkMotion(
        plays: const {_strikes: 0},
        pivot: imageHips,
        holds: true,
        pose: (t) => _toppling(t, 2 - k),
      ),
    WalkMotion(
      plays: const {_strikes: 0},
      pivot: const V3(0, 2.5, 0),
      holds: true,
      pose: _legsBuckling,
    ),
    WalkMotion(
      plays: const {_strikes: 0},
      pivot: V3.zero,
      holds: true,
      pose: _feetShattered,
    ),
    WalkMotion(
      plays: const {_strikes: 0},
      pivot: moundAt,
      holds: true,
      pose: _dustBlownAway,
    ),
    WalkMotion(
      plays: const {_mountainStation: 0},
      pivot: _growsFrom,
      holds: true,
      pose: _stoneGrowing,
    ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);
    _plainGround(b);
    b.scoped(() {
      b.layer = DanielLayer.image.index;
      greatImage(b, {
        for (final id in _metals.keys) id: p(id),
      }, motions: _metals);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.stone.index
        ..part = p('stone');
      _stone(b, hill: p('quarry'));
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.chaff.index
        ..part = p('chaff')
        ..motion = _chaffMotion;
      _chaff(b);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.mountain.index
        ..part = p('mountain')
        ..motion = _mountain;
      _greatMountain(b);
    });
    return b.build();
  }

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) => _plainView(hidden, highlightPart, night);

  @override
  String get about =>
      'The visions of Daniel, drawn as Daniel describes them and each seen '
      'in its own place, with what each stands for as John Thomas read '
      'them. Here: the image of Daniel 2. From the places menu: the four '
      'beasts coming up from the great sea on to the land of Israel (Daniel '
      '7), the ram and the he-goat by the Ulai (Daniel 8), the seventy '
      'sevens (Daniel 9), and Jerusalem as the Romans left it in AD 70 '
      '(Daniel 9:26).\n\n'
      'The readings taken:\n'
      '• The image and the four beasts are the same four kingdoms: Babylon, '
      'Media and Persia, Greece and Rome. The angel names the second and '
      'third in Daniel 8:20–21.\n'
      '• The feet and toes and the ten horns are the kingdoms of Rome\'s '
      'lands in the latter days: the iron the west, the clay the Russian '
      'power. The image stands whole again under Gog when the stone, '
      'Christ at his return, strikes it; the mountain is the kingdom of God '
      'filling the earth.\n\n'
      'What moves: the stone is cut out of the hill, not seen till then, and flies once and strikes the feet; the '
      'feet shatter, the legs give way and the image, heavy above, topples '
      'and is broken to a mound of dust, which the wind carries away; then '
      'the stone grows into the mountain that fills the earth.\n\n'
      'Where Daniel 2 is seen is not said: it is Nebuchadnezzar\'s dream. '
      'The image is drawn sixty cubits high, as the image of gold he set up '
      'on the plain of Dura (Daniel 3:1), on a level plain. Royal cubits of '
      'about 52.5 cm give the scale.\n\n'
      'After John Thomas: Elpis Israel, Exposition of Daniel and Eureka.\n\n'
      'Tap a part to see what the text says, what it stands for, and what '
      'the text leaves open.';
}

final danielModel = DanielModel._();

// --- Daniel 9 ---------------------------------------------------------------------

/// Daniel 9: the seventy sevens as a road of years, shown to Daniel in
/// Babylon in the first year of Darius the Mede.
class DanielWeeksModel extends WalkModel {
  DanielWeeksModel._();

  @override
  String get id => 'daniel-weeks';
  @override
  String get title => 'The seventy sevens';
  @override
  String get indexTitle => 'The visions of Daniel: the seventy sevens';
  @override
  String get siteName => 'The seventy sevens (Daniel 9)';
  @override
  String get summary =>
      'Seventy sevens as a road of years, from the commandment to Messiah '
      'the Prince.';
  @override
  List<WalkModel> get sites => danielSites;
  @override
  List<WalkPart> get parts => danielWeeksParts;
  @override
  List<WalkLayer> get layers => DanielLayer.values;
  @override
  double get extent => 1250;
  @override
  double get ceiling => 900;

  @override
  late final List<WalkTour> tours = [
    WalkTour('The seventy sevens (Daniel 9)', [
      for (final s in stations) s.title,
    ], summary: 'A road of 490 years, from the commandment to Messiah'),
  ];

  @override
  late final List<WalkStation> stations = [
    WalkStation(
      title: 'Seventy sevens',
      parts: const ['decree', 'sevenSevens', 'sixtyTwo', 'lastSeven'],
      eye: V3(roadX(-19), 52, roadZ + 47),
      target: V3(roadX(45), 0, roadZ),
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
          '(Daniel 9:26): Rome, in AD 70. See Jerusalem as they left it from '
          'the places menu.',
    ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);
    _plainGround(b);
    _road(b, p);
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
  }) => _plainView(hidden, highlightPart, night);

  @override
  String get about =>
      'Daniel 9, the seventy sevens, laid out as a road of years, three '
      'cubits to a year, with what each part stands for as John Thomas read '
      'it.\n\n'
      'The reading taken: the seventy sevens are 490 years from '
      'Artaxerxes\' commandment to Nehemiah in his twentieth year: 483 years '
      'to John\'s proclamation of Messiah the Prince, Christ\'s ministry the '
      'latter half of the last seven, and the stake at its end. The city '
      'and sanctuary fell after, in AD 70.\n\n'
      'After John Thomas: Elpis Israel, Exposition of Daniel and Eureka.';
}

final danielWeeksModel = DanielWeeksModel._();

/// The level plain both Babylon's places are drawn on.
void _plainGround(MeshBuilder b) {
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
}

RenderOptions _plainView(int hidden, int? highlightPart, bool night) =>
    RenderOptions(
      hiddenLayers: hidden,
      highlightPart: highlightPart,
      dark: night,
      fogStart: 500,
      fogRange: 4000,
      fogMost: .45,
    );

// --- the motions of Daniel 2 ------------------------------------------------------

/// Where the stone flew from: the hollow in the side of the hill.
V3 get stoneFrom {
  final toward = (stoneAt - quarryAt).unit;
  return quarryAt + toward * 40 + const V3(0, 26, 0);
}

/// When the stone is clear of the hill, and when it strikes the feet.
const _cut = 1.6, _struck = 3.4;

/// The stone [t] seconds on: cut out of the hill, coming forth from its
/// hollow; then cast once in an arc, gathering speed and turning over, to
/// strike the feet and lie there.
Pose _stoneFlight(double t) {
  if (t >= _struck) return Pose.rest;
  final toward = (stoneAt - quarryAt).unit;
  if (t < _cut) {
    // Coming forth, a little shaken, from deep in its hollow.
    final u = _ease(t, .4, _cut - .4);
    final shake = math.sin(t * 50) * .25 * (1 - u);
    return Pose(
      offset: stoneFrom - stoneAt + toward * (-3 + 8 * u) + V3(shake, 0, 0),
    );
  }
  final u = (t - _cut) / (_struck - _cut);
  final s = u * u;
  final from = stoneFrom + toward * 5;
  return Pose(
    offset: (from - stoneAt) * (1 - s) + V3(0, math.sin(s * math.pi) * 18, 0),
    pitch: (1 - s) * math.pi * 4,
  );
}

double _ease(double t, double from, double len) {
  final x = ((t - from) / len).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// The line about which the image topples toward [fallToward].
final _fallAxis = V3.up.cross(fallToward).unit;

/// The feet, struck: broken and sunk into the dust.
Pose _feetShattered(double t) {
  const len = .8;
  if (t >= _struck + len) return Pose.gone;
  final u = _ease(t, _struck, len);
  if (u == 0) return Pose.rest;
  final shake = math.sin(t * 60) * .3 * (1 - u);
  return Pose(offset: V3(shake, -7 * u, 0), sunkBelow: 0);
}

/// The legs of iron, their feet gone: they buckle and go down.
Pose _legsBuckling(double t) {
  const from = _struck + .15, len = 1.3;
  if (t >= from + len) return Pose.gone;
  final u = ((t - from) / len).clamp(0.0, 1.0);
  if (u == 0) return Pose.rest;
  return Pose(
    axis: _fallAxis,
    angle: .5 * u,
    offset: V3(0, -17 * u * u, 0),
    sunkBelow: 0,
  );
}

/// The upper image, heavy with its gold and silver, topples about its hips
/// as the legs give way, gathering speed, and strikes the ground; each
/// metal is broken and goes into the dust, the gold [k] 2 flung furthest.
Pose _toppling(double t, int k) {
  const from = _struck + .25, fall = 1.5;
  const hit = from + fall;
  final end = hit + 1.6 + k * .25;
  if (t >= end) return Pose.gone;
  final u = ((t - from) / fall).clamp(0.0, 1.0);
  if (u == 0) return Pose.rest;
  final down = u * u;
  // Broken where it struck, scattering and sinking into the dust.
  final v = ((t - hit) / (end - hit)).clamp(0.0, 1.0);
  final burst = math.sin(math.min(v * 3, 1) * math.pi / 2);
  return Pose(
    axis: _fallAxis,
    angle: (math.pi / 2 - .08) * down,
    offset:
        V3(0, -(imageHips.y - 2) * down, 0) +
        fallToward * (burst * (2 + k * 4)) +
        V3(0, burst * (1 + k) * (1 - v) * 3 - 14 * v * v, 0),
    sunkBelow: v > 0 ? 0 : null,
  );
}

/// The mound of dust rises where the image fell; then the wind carries it
/// away, and no place is found for it.
Pose _dustBlownAway(double t) {
  const rise = (from: _struck + 1.4, len: 2.0);
  const blow = (from: 9.5, len: 4.0);
  if (t >= blow.from + blow.len) return Pose.gone;
  final u = _ease(t, rise.from, rise.len);
  if (u == 0) return Pose.gone;
  final w = ((t - blow.from) / blow.len).clamp(0.0, 1.0);
  if (u == 1 && w == 0) return _heaped;
  return Pose(
    scale: 1 / _dustSeed,
    offset: V3(0, -30 * (1 - u), 0) + V3(320 * w * w, 70 * w * w, -40 * w),
    sunkBelow: u < 1 ? 0 : null,
  );
}

/// Where the mountain grows from: the stone where it lay at the feet.
const _growsFrom = V3(9, 0, 2);

/// How small the mountain is built, as the stone: it rests so, unseen,
/// and only grows at its station.
const _seed = .005;
const _grown = Pose(scale: 1 / _seed);

/// The stone grows to a great mountain and fills the earth, and stays so.
///
/// It grows steadily in size, swiftly at first and slowing as it fills the
/// plain, so it is seen growing from the start.
Pose _stoneGrowing(double t) {
  const from = .4, len = 7.0;
  if (t >= from + len) return _grown;
  final x = ((t - from) / len).clamp(0.0, 1.0);
  final u = 1 - (1 - x) * (1 - x);
  return Pose(scale: 1 + (1 / _seed - 1) * u);
}

/// How small the dust is built, so it is not seen before the image is
/// broken, even while the eye comes to the station; and the mound it
/// rises to.
const _dustSeed = .001;
const _heaped = Pose(scale: 1 / _dustSeed);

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
void greatImage(
  MeshBuilder b,
  Map<String, int> parts, {
  Map<String, int> motions = const {},
}) {
  void metal(String id) {
    b.part = parts[id]!;
    b.motion = motions[id] ?? b.motion;
  }

  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 16;
    final s = Sc(b, _imageScale);

    // The feet, of iron and clay, and the ten toes, iron and clay by turns.
    metal('feet');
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
    metal('iron');
    b.color = _M.iron;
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
    metal('brass');
    b.color = _M.brass;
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
    metal('silver');
    b.color = _M.silver;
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
    metal('head');
    b.color = _M.gold;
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
void _stone(MeshBuilder b, {required int hill}) {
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
    final stone = b.part;
    b
      ..motion = 0
      ..origin = quarryAt
      ..part = hill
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
    // Cut out with the stone, and seen with it.
    b.part = stone;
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

/// The image broken to pieces together into a mound like the chaff of the
/// summer threshingfloors (Daniel 2:35), where it fell: dust of every metal
/// heaped highest in the middle, and some already lifting on the wind.
void _chaff(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 5;
    final r = math.Random(7);
    const metals = [_M.gold, _M.silver, _M.brass, _M.iron, _M.clay];
    const dust = 0xFFB8A888;
    for (var k = 0; k < 900; k++) {
      final aloft = k % 6 == 0;
      final a = r.nextDouble() * math.pi * 2;
      final d = math.sqrt(r.nextDouble());
      final V3 at;
      if (aloft) {
        at =
            moundAt +
            V3(
              10 + r.nextDouble() * 50,
              4 + r.nextDouble() * 22,
              math.sin(a) * d * 30,
            );
      } else {
        // Heaped: highest at the middle, falling away to the edge.
        final x = math.cos(a) * d * moundRadius;
        final z = math.sin(a) * d * moundRadius * .75;
        final y = (1 - d * d) * moundHeight * (.55 + r.nextDouble() * .45);
        at = moundAt + V3(x, y, z);
      }
      b
        ..color = k % 3 == 0 ? metals[k ~/ 3 % metals.length] : dust
        ..sphere(
          moundAt + (at - moundAt) * _dustSeed,
          (aloft ? .5 + r.nextDouble() * 1.2 : 2.2 + r.nextDouble() * 3.4) *
              _dustSeed,
          segments: 5,
          squash: aloft ? .35 : .55,
        );
    }
  });
}

/// The mountain the stone became, rising where the image stood and
/// spreading over the plain (Daniel 2:35): green slopes, lesser heights
/// about it, and a high summit.
void _greatMountain(MeshBuilder b) {
  // Drawn after the shape of Aragats about its summit, the mountain of the
  // Eden walkthrough (eden.dart), made small and raised, and spread over the
  // plain.
  const crop = 26000.0, reach = 1250.0, across = reach / crop;
  const base = 2000.0, up = .117, cells = 84;
  final land = AragatsLand(centre: 'summit');
  final r = math.Random(3);
  (double, double) at(double x, double z) {
    final d = math.sqrt(x * x + z * z) / reach;
    if (d >= 1) return (0, base);
    final m = land.metres(land.surface(x / across, z / across));
    final edge = d < .8 ? 1.0 : 1 - _ease(d, .8, .2);
    return (math.max(0.0, m - base) / cubitMetres * up * edge, m);
  }

  const step = reach * 2 / cells;
  final ys = <V3>[];
  final ms = <double>[];
  for (var j = 0; j <= cells; j++) {
    for (var i = 0; i <= cells; i++) {
      final x = -reach + i * step, z = -reach + j * step;
      final (y, m) = at(x, z);
      ys.add(V3(x, y, z));
      ms.add(m);
    }
  }
  b.scoped(() {
    b.tex = Tex.solid;
    void face(int a, int c, int d) {
      final p = ys[a], q = ys[c], s = ys[d];
      if (p.y < .3 && q.y < .3 && s.y < .3) return;
      var n = (q - p).cross(s - p).unit;
      if (n.y < 0) n = -n;
      final m = (ms[a] + ms[c] + ms[d]) / 3;
      b.color = land.groundColor(m, (1 - n.y) * .5, r.nextInt(1 << 20));
      V3 small(V3 v) => _growsFrom + (v - _growsFrom) * _seed;
      b.tri(small(p), small(q), small(s), normal: n);
    }

    for (var j = 0; j < cells; j++) {
      for (var i = 0; i < cells; i++) {
        final k = j * (cells + 1) + i;
        face(k, k + 1, k + cells + 2);
        face(k, k + cells + 2, k + cells + 1);
      }
    }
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
    // Separate the road, year marks and plain for the GPU depth buffer.
    const surface = .02, mark = .04;
    const z0 = roadZ - roadHalf, z1 = roadZ + roadHalf;
    for (var w = 0; w < sevens; w++) {
      final x0 = roadX(w * yearsPerSeven.toDouble());
      final x1 = roadX((w + 1) * yearsPerSeven.toDouble());
      final (part, color) = w < 7
          ? (seven, w.isEven ? 0xFFE8D9AE : 0xFFDCCB9C)
          : w < 69
          ? (sixty, w.isEven ? 0xFF948372 : 0xFF837463)
          : (last, 0xFFE6BE5E);
      b
        ..part = part
        ..color = color
        ..quad(
          V3(x0 + .4, surface, z0),
          V3(x0 + .4, surface, z1),
          V3(x1 - .4, surface, z1),
          V3(x1 - .4, surface, z0),
          normal: V3.up,
        );
      b.color = w >= 7 && w < 69 ? 0xFFE7DABC : 0xFF7E6A4A;
      for (var y = 1; y < yearsPerSeven; y++) {
        final x = x0 + y * cubitsPerYear;
        b.quad(
          V3(x - .15, mark, z0 + .6),
          V3(x - .15, mark, z1 - .6),
          V3(x + .15, mark, z1 - .6),
          V3(x + .15, mark, z0 + .6),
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
        V3(roadX(y), surface, roadZ - 2.5),
        V3(roadX(y), surface, roadZ + 2.5),
        V3(roadX(y + 1), surface, roadZ + 2.5),
        V3(roadX(y + 1), surface, roadZ - 2.5),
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
