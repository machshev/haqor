// Jerusalem about the mount as it is today, on the ground and in the cubits
// of Herod's temple (herod_today.dart draws the mount itself): the old city
// built up within Suleiman's walls, and Silwan; and what is left of the
// city of Herod's day where it has been dug, each in the place Herod's
// model has it: the pool of Siloam laid bare, the pool at the tunnel's
// mouth, the pools of Bethesda in their pit by St Anne's, the burnt house
// and the great house of the upper city under the Jewish quarter, the
// tower in the citadel, and the tombs in the Kidron.

import 'dart:math' as math;

import 'herod_temple.dart';
import 'jerusalem.dart';
import 'scene.dart';
import 'temple_common.dart';
import 'walk_model.dart';

const _m = 1 / cubitMetres;
const _px = mountX, _pzN = mountNorth, _pzS = mountSouth;

/// The prayer plaza before the Western Wall, and the dug ground south of
/// it: no house stands there.
const todayPlazaW = -451.0;

/// The citadel by the Jaffa gate, in cubits: its court, kept level, and
/// the moat on its east.
const _citW = -838 * _m;
const _citN = 76 * _m, _citS = 214 * _m;
const _citY = 56.0;
const _moatX0 = -747 * _m, _moatX1 = -733 * _m;
const _moatZ0 = 84 * _m, _moatZ1 = 212 * _m, _moatY = _citY - 15;

/// Herod's tower in it, the tower of David: about 22 metres by 18, his
/// stones standing some 20 metres.
const _towerX = -761 * _m, _towerZ = 88.5 * _m;
const _towerHalfX = 11 * _m, _towerHalfZ = 9 * _m, _towerHerod = 20 * _m;

/// Where the citadel's tower stands, for the station that looks on it.
const towerOfDavidAt = V3(_towerX, _citY, _towerZ);

/// The dig at Bethesda: the east of both pools and the ground east of
/// them; the ground about it today, and the floors dug to.
const _digX0 = 28.0, _digX1 = 112.0, _digZ0 = -770.0, _digZ1 = -646.0;
const _bethY = -10.0;
const _digFloor = bethesdaRim - 15, _bathFloor = bethesdaRim + 3;

/// St Anne's, south-east of the dig: about 34 metres by 20.
const _anneX0 = 100.0, _anneX1 = 158.0, _anneZ0 = -636.0, _anneZ1 = -599.0;

/// The stair down into the dig, against its east side.
const _digStairX0 = 106.5, _digStairX1 = 111.5, _digStairN = -703.0;
const _digStairS = -650.0;

/// The pool at the tunnel's mouth as it is: about sixteen metres by five
/// and a half, sunk below the ground about it.
const _byzX0 = -186.5, _byzX1 = -176.0, _byzZ0 = 1661.0, _byzZ1 = 1691.5;
const _byzY = -196.0, _byzWater = _byzY - 5;

/// The floor of the great pool of Siloam, below its fifteen steps.
const _siloamFloor = siloamY - 7.5;

/// How deep the houses of Herod's day lie under the Jewish quarter, as
/// drawn.
const _dugDeep = 9.0;
const _burntY = -60.0, _mansionY = -66.0;

/// A dug house's pit: the house's ground, and two cubits round it.
(double, double, double, double) _pitOf((double, double, double, double) h) =>
    (h.$1 - h.$3 - 2, h.$2 - h.$4 - 2, h.$1 + h.$3 + 2, h.$2 + h.$4 + 2);

final _burntPit = _pitOf(dugBurntHouse), _mansionPit = _pitOf(dugMansion);

List<(double, double)> _outline((double, double, double, double) r) => [
  (r.$1, r.$2),
  (r.$3, r.$2),
  (r.$3, r.$4),
  (r.$1, r.$4),
];

Flat _about(
  (double, double, double, double) r,
  double y, {
  double out = 8,
  double margin = 26,
  double blend = 50,
}) => Flat(
  r.$1 - out,
  r.$2 - out,
  r.$3 + out,
  r.$4 + out,
  y: y,
  margin: margin,
  blend: blend,
);

/// The ground about the mount today: as Herod's model has it on the east
/// and south, where his walls stand clear to their foot; on the north and
/// the west above the plaza it lies as it does now, against the walls, as
/// high as the court or little below it. Level about what is dug, each
/// pit cut out of it.
final todaySite = JerusalemSite(
  dx: 0,
  dz: 0,
  level: 737,
  flats: [
    // Where two meet the earlier is kept whole.
    _about((_byzX0, _byzZ0, _byzX1, _byzZ1), _byzY, margin: 24, blend: 40),
    const Flat(
      -159,
      siloamPlazaZ0,
      -12.4,
      1866.7,
      y: siloamY,
      margin: 36,
      blend: 70,
    ),
    const Flat(
      _digX0 - 8,
      _digZ0 - 8,
      _anneX1 + 15,
      _anneZ1 + 4,
      y: _bethY,
      margin: 34,
      blend: 90,
    ),
    const Flat(_citW, _citN, _moatX1, _citS, y: _citY, margin: 34, blend: 60),
    _about(_burntPit, _burntY),
    _about(_mansionPit, _mansionY),
    ...kidronTombFlats,
    // North of the mount the ground is as high as the court, and on the
    // west above the plaza the street is some eleven metres below it.
    const Flat(-_px, -530, 150, _pzN + 24, y: -1.5, margin: 0, blend: 70),
    const Flat(-420, _pzN, -_px + 24, 130, y: -22, margin: 0, blend: 40),
    const Flat(-_px, _pzN, _px, _pzS, y: mountFoot),
  ],
  fine: const (-1750, -1200, 620, 2050),
  holes: [
    [for (final p in siloamPool) (p.x, p.z)],
    _outline((_byzX0, _byzZ0, _byzX1, _byzZ1)),
    _outline((_digX0, _digZ0, _digX1, _digZ1)),
    _outline((_moatX0, _moatZ0, _moatX1, _moatZ1)),
    _outline(_burntPit),
    _outline(_mansionPit),
  ],
);

bool _in((double, double, double, double) r, double x, double z) =>
    x > r.$1 && x < r.$3 && z > r.$2 && z < r.$4;

/// The floor of what is dug at ([x], [z]), where the land is cut away for
/// it: the lowest there, what is built in it standing higher.
double? todayDugFloor(double x, double z) {
  if (_in((_digX0, _digZ0, _digX1, _digZ1), x, z)) {
    return x > bethesdaX1 ? _bathFloor : _digFloor;
  }
  if (_in((_byzX0, _byzZ0, _byzX1, _byzZ1), x, z)) return _byzWater;
  if (_in((_moatX0, _moatZ0, _moatX1, _moatZ1), x, z)) return _moatY;
  if (_in(_burntPit, x, z)) return _burntY - _dugDeep;
  if (_in(_mansionPit, x, z)) return _mansionY - _dugDeep;
  final p = siloamPool;
  if (z > p[0].z && z < p[2].z) {
    final t = (z - p[0].z) / (p[2].z - p[0].z);
    final w = p[0].x + (p[3].x - p[0].x) * t;
    final e = p[1].x + (p[2].x - p[1].x) * t;
    if (x > w && x < e) return _siloamFloor;
  }
  return null;
}

// --- Parts and stations ------------------------------------------------------

const _jn = ScripturePassage.john, _lk = ScripturePassage.luke;
const _osm = 'OpenStreetMap';

const todayCityParts = <WalkPart>[
  WalkPart(
    id: 'siloamToday',
    name: 'The pool of Siloam, laid bare',
    hebrew: 'בְּרֵכַת הַשִּׁלֹחַ',
    transliteration: 'berekhat hashshiloach',
    text:
        '"Go, wash in the pool of Siloam" (John 9:7). The great pool of '
        'Herod’s day lay buried under an orchard, Birkat el-Hamra, at the '
        'mouth of the Tyropoeon, until workmen mending a sewer struck its '
        'steps in 2004. Reich and Shukron then laid bare its north-east '
        'side, some sixty-nine metres long: three flights of five steps '
        'with landings between, down to the water whatever its height. '
        'Since 2023 the orchard has been cleared and the rest of the pool '
        'dug. Before it on the north is the paved place where the stepped '
        'street begins, which goes up under Silwan to the mount.',
    passages: [
      ScripturePassage(_jn, 9, 1, 11),
      ScripturePassage(ScripturePassage.nehemiah, 3, 15),
    ],
    sources: [
      'Reich and Shukron, “The Siloam Pool in the Second Temple Period” '
          '(2011)',
      'Israel Antiquities Authority, the excavation of the pool (2023–)',
    ],
    notStated:
        'How much of it is open, and what its other sides are: drawn dug '
        'out whole and dry, in the shape Herod’s model gives it, its '
        'steps on the north.',
  ),
  WalkPart(
    id: 'tunnelPoolToday',
    name: 'The pool at the tunnel’s mouth',
    hebrew: 'عين سلوان',
    transliteration: 'ʿayn silwān',
    text:
        'Where the water of Gihon comes out of Hezekiah’s tunnel: a narrow '
        'pool sunk between walls, the stumps of columns standing in it. '
        'They are of the church the empress Eudocia built over the pool '
        'in the fifth century; a mosque stands by it now. Until 2004 this '
        'was shown as the pool of Siloam.',
    passages: [
      ScripturePassage(ScripturePassage.kings2, 20, 20),
      ScripturePassage(ScripturePassage.chronicles2, 32, 30),
    ],
    sources: ['Bliss and Dickie, Excavations at Jerusalem 1894–1897'],
    notStated:
        'Its measures: drawn sixteen metres by five and a half. The '
        'mosque is not drawn.',
  ),
  WalkPart(
    id: 'bethesdaToday',
    name: 'The pools of Bethesda, as dug',
    hebrew: 'Βηθεσδά',
    transliteration: 'Bēthesda',
    text:
        '"Now there is at Jerusalem by the sheep market a pool, which is '
        'called in the Hebrew tongue Bethesda, having five porches" (John '
        '5:2). Beside St Anne’s the White Fathers have dug since the '
        '1870s, and a deep pit lies open: the dam between the two pools, '
        'on which the fifth porch stood, and part of each pool on either '
        'side of it, some thirteen metres deep. In the pools stand the '
        'great piers on which a church of the fifth century was carried '
        'out over the water, and on the dam the walls of a chapel the '
        'Crusaders built in its ruins. East of the pools are small baths '
        'and caves cut in the rock, of a place of healing of Roman times. '
        'The west of both pools lies under the houses still.',
    passages: [ScripturePassage(_jn, 5, 1, 9)],
    sources: [
      'Gibson, “The Excavations at the Bethesda Pool in Jerusalem” (2011)',
      'Wikipedia, “Pool of Bethesda”',
    ],
    notStated:
        'What is open is drawn plainly: the east of both pools and the '
        'ground east of them, the piers and walls where they may stand. '
        'The ground of Herod’s day about the pools is drawn lower than it '
        'was, as his model has it, so the pit is deeper than it is.',
  ),
  WalkPart(
    id: 'stAnne',
    name: 'St Anne’s',
    hebrew: 'Sainte-Anne',
    transliteration: 'sɛ̃t an',
    text:
        'The church beside the pools, built by the Crusaders about 1138 '
        'and standing whole: three aisles, a small dome before the apse. '
        'Saladin made it a school; the sultan gave it to France in 1856, '
        'and the White Fathers keep it.',
    passages: [],
    sources: [_osm, 'Wikipedia, “Church of Saint Anne, Jerusalem”'],
    notStated: 'Its measures: drawn thirty-four metres by twenty.',
  ),
  WalkPart(
    id: 'burntHouseToday',
    name: 'The burnt house',
    hebrew: 'הַבַּיִת הַשָּׂרוּף',
    transliteration: 'habbayit hassaruf',
    text:
        'Under the Jewish quarter Avigad found in 1970 the lower rooms of '
        'a house of the upper city, as the fire left them a month after '
        'the temple fell: a small court, four rooms, a kitchen and a bath, '
        'their walls standing about a metre, soot and ash over everything; '
        'stone vessels and ovens, a spear in a corner, the bones of a '
        'young woman’s arm on the kitchen step. A stone weight is marked '
        '"of Bar Kathros", a house of high priests. "They shall not leave '
        'in thee one stone upon another" (Luke 19:44).',
    passages: [
      ScripturePassage(_lk, 19, 41, 44),
      ScripturePassage(_lk, 21, 20, 24),
    ],
    sources: ['Avigad, Discovering Jerusalem (1983)', _osm],
    notStated:
        'It lies in the cellar of a house of the quarter, a museum: drawn '
        'open to the sky, in a pit. Its rooms are drawn plainly.',
  ),
  WalkPart(
    id: 'herodianQuarter',
    name: 'The Herodian quarter',
    hebrew: 'הָרֹבַע הַהֵרוֹדְיָנִי',
    transliteration: 'harovaʿ hahherodyani',
    text:
        'South of the burnt house, some metres under the houses and '
        'a school of the Jewish quarter, the great houses of the upper '
        'city that Avigad dug in 1969–83: the greatest about six hundred '
        'square metres round a paved court, with a hall of painted '
        'plaster, mosaic floors and many baths for washing. They too '
        'were burnt in AD 70.',
    passages: [ScripturePassage(_lk, 21, 20, 24)],
    sources: ['Avigad, Discovering Jerusalem (1983)', _osm],
    notStated:
        'It lies under buildings, a museum: drawn open to the sky, in a '
        'pit, and only the great house of it. Its rooms are drawn plainly.',
  ),
  WalkPart(
    id: 'citadel',
    name: 'The citadel',
    hebrew: 'القلعة',
    transliteration: 'al-qalʿah',
    text:
        'By the Jaffa gate, where Herod’s three towers stood on the north '
        'of his palace. Titus left the towers standing when he threw down '
        'the city (War 7.1.1); a fortress has stood here since. What '
        'stands is mostly of the Mamluk sultan al-Nasir Muhammad, of '
        '1310, and of Suleiman: towers and walls round a court, a moat '
        'about them, and a minaret of 1635–55 at the south. In the court '
        'the first wall of the city has been dug, with its towers.',
    passages: [],
    seeAlso: [
      ScripturePassage(ScripturePassage.mark, 15, 16),
      ScripturePassage(_jn, 18, 28),
    ],
    sources: [
      _osm,
      'Wikipedia, “Tower of David”',
      'Josephus, Jewish War 7.1.1',
    ],
    notStated:
        'Its plan is drawn plainly, from the city wall on its west: four '
        'sides and three towers, the moat on the east only.',
  ),
  WalkPart(
    id: 'towerOfDavid',
    name: 'Herod’s tower, the tower of David',
    hebrew: 'מִגְדַּל דָּוִד',
    transliteration: 'migdal david',
    text:
        'The citadel’s north-east tower: sixteen courses of Herod’s great '
        'drafted stones, each over a ton, solid, about twenty-two metres by '
        'eighteen and standing some twenty high, with later building on '
        'top. It is one of the three towers of War 5.4.3: Phasael by its '
        'size, as most have held, or Hippicus, as Geva who dug here. The '
        'Byzantines took it for David’s, and the name has stayed.',
    passages: [],
    sources: [
      'Josephus, Jewish War 5.4.3',
      'Geva, “The ‘Tower of David’: Phasael or Hippicus?” (1981)',
      'Wikipedia, “Tower of David”',
    ],
    notStated:
        'Herod’s model sets the three towers and the palace by Josephus’s '
        'words, not at the citadel: they are not yet in one place.',
  ),
  WalkPart(
    id: 'kidronTombsToday',
    name: 'The tombs in the Kidron',
    hebrew: 'יַד אַבְשָׁלוֹם',
    transliteration: 'yad avshalom',
    text:
        'The tombs of Herod’s day stand in the Kidron as they did, cut '
        'from the rock of its east bank: the pillar called Absalom’s, the '
        'tomb of the sons of Hezir and the one called Zechariah’s. "Ye are '
        'like unto whited sepulchres" (Matthew 23:27).',
    passages: [ScripturePassage(ScripturePassage.matthew, 23, 27, 29)],
    seeAlso: [ScripturePassage(ScripturePassage.samuel2, 18, 18)],
    sources: ['Avigad, Ancient Monuments in the Kidron Valley (1954)'],
  ),
  WalkPart(
    id: 'silwan',
    name: 'Silwan',
    hebrew: 'سلوان',
    transliteration: 'silwān',
    text:
        'The village on the ridge south of the mount, where the city of '
        'David stood, and down to the pools: it keeps the name of Siloam.',
    passages: [ScripturePassage(_jn, 9, 7)],
    sources: [_osm],
    notStated: 'Its houses are drawn in rows, not as they stand.',
  ),
];

const todayCityStations = <WalkStation>[
  WalkStation(
    title: 'The pool of Siloam, laid bare',
    parts: ['siloamToday', 'silwan'],
    eye: V3(-90, -150, 1640),
    target: V3(-85, -212, 1810),
    intro:
        'The great pool of Herod’s day, found in 2004 and now dug out: the '
        'steps on its north, the paved place before it.',
  ),
  WalkStation(
    title: 'The pool at the tunnel’s mouth',
    parts: ['tunnelPoolToday'],
    eye: V3(-150, -180, 1722),
    target: V3(-181, -200, 1672),
  ),
  WalkStation(
    title: 'The tombs in the Kidron today',
    parts: ['kidronTombsToday', 'kidron'],
    eye: V3(532, -64, 268),
    target: V3(644, -90, 274),
  ),
  WalkStation(
    title: 'Bethesda and St Anne’s',
    parts: ['bethesdaToday', 'stAnne'],
    eye: V3(-30, 44, -830),
    target: V3(80, -45, -700),
    intro:
        'North of the mount, by the Lions’ gate: the church the Crusaders '
        'built, and the pit where the pools have been dug.',
  ),
  WalkStation(
    title: 'Down in the pools of Bethesda',
    parts: ['bethesdaToday'],
    eye: V3(78, _bathFloor + eyeHeight, -658),
    target: V3(40, _digFloor + 8, -706),
    intro:
        'The dam between the pools, the steps of the southern one going '
        'down from it, and the piers of the church built over them.',
  ),
  WalkStation(
    title: 'The burnt house',
    parts: ['burntHouseToday', 'herodianQuarter'],
    eye: V3(-582, -30, 472),
    target: V3(-609.5, -69, 432),
    intro:
        'Under the Jewish quarter, as the fire of AD 70 left it; beyond '
        'it to the south, the great house of the upper city.',
  ),
  WalkStation(
    title: 'The Herodian quarter',
    parts: ['herodianQuarter'],
    eye: V3(-532, -24, 617),
    target: V3(-579, -75, 556),
  ),
  WalkStation(
    title: 'The citadel',
    parts: ['citadel', 'towerOfDavid'],
    eye: V3(-1290, 150, 120),
    target: V3(-1500, 60, 290),
    intro:
        'By the Jaffa gate, where Herod’s towers stood at the head of his '
        'palace.',
  ),
  WalkStation(
    title: 'The tower of David',
    parts: ['towerOfDavid'],
    eye: V3(_towerX + 90, _citY + 14, _towerZ - 70),
    target: V3(_towerX, _citY + 26, _towerZ),
    intro: 'Herod’s stones, sixteen courses of them, with later work above.',
  ),
];

// --- The houses ---------------------------------------------------------------

/// Suleiman's walls, in metres: from the mount's north-east corner round by
/// the north, the west and the south to the mount's south wall. The gap
/// is the breach by the Jaffa gate.
const todayCityWalls = [
  [
    (150.0, -234.0),
    (149.0, -281.0),
    (148.0, -296.0),
    (149.0, -357.0),
    (156.0, -373.0),
    (152.0, -393.0),
    (155.0, -423.0),
    (157.0, -456.0),
    (154.0, -524.0),
    (155.0, -559.0),
    (152.0, -613.0),
    (122.0, -613.0),
    (88.0, -607.0),
    (50.0, -599.0),
    (24.0, -593.0),
    (7.0, -588.0),
    (-14.0, -576.0),
    (-29.0, -571.0),
    (-95.0, -558.0),
    (-153.0, -544.0),
    (-202.0, -534.0),
    (-206.0, -518.0),
    (-231.0, -515.0),
    (-257.0, -519.0),
    (-274.0, -526.0),
    (-303.0, -521.0),
    (-327.0, -503.0),
    (-338.0, -490.0),
    (-360.0, -470.0),
    (-380.0, -451.0),
    (-400.0, -440.0),
    (-420.0, -432.0),
    (-447.0, -404.0),
    (-463.0, -404.0),
    (-483.0, -395.0),
    (-490.0, -379.0),
    (-587.0, -310.0),
    (-602.0, -304.0),
    (-634.0, -280.0),
    (-675.0, -253.0),
    (-690.0, -286.0),
    (-751.0, -255.0),
    (-798.0, -239.0),
    (-817.0, -232.0),
    (-834.0, -225.0),
    (-853.0, -225.0),
    (-839.0, -192.0),
    (-867.0, -169.0),
    (-897.0, -147.0),
    (-887.0, -135.0),
    (-887.0, -118.0),
    (-802.0, 32.0),
    (-792.0, 47.0),
  ],
  [
    (-782.0, 64.0),
    (-794.0, 75.0),
    (-783.0, 87.0),
    (-805.0, 127.0),
    (-827.0, 150.0),
    (-812.0, 155.0),
    (-817.0, 173.0),
    (-835.0, 212.0),
    (-844.0, 231.0),
    (-856.0, 259.0),
    (-871.0, 270.0),
    (-886.0, 318.0),
    (-893.0, 361.0),
    (-906.0, 373.0),
    (-912.0, 400.0),
    (-925.0, 416.0),
    (-837.0, 431.0),
    (-748.0, 446.0),
    (-727.0, 457.0),
    (-629.0, 460.0),
    (-623.0, 463.0),
    (-589.0, 458.0),
    (-534.0, 454.0),
    (-444.0, 442.0),
    (-418.0, 401.0),
    (-401.0, 384.0),
    (-321.0, 368.0),
    (-277.0, 325.0),
    (-262.0, 325.0),
    (-219.0, 326.0),
    (-68.0, 329.0),
    (-47.0, 329.0),
    (-47.0, 299.0),
    (-47.0, 269.0),
    (-28.0, 261.0),
    (-30.0, 243.0),
  ],
];

/// The old city's outline, for its houses: the walls, and the mount's south
/// and east walls between their ends.
final _cityOutline = [
  ...todayCityWalls[0],
  ...todayCityWalls[1],
  (150.0, 244.0),
];

/// Silwan, on the ridge south of the mount and the Kidron's west slope, in
/// metres.
const _silwan = [
  (-20.0, 330.0),
  (120.0, 300.0),
  (260.0, 520.0),
  (240.0, 900.0),
  (60.0, 1010.0),
  (-130.0, 1010.0),
  (-180.0, 880.0),
  (-120.0, 700.0),
];

/// The old city's great streets, in metres, drawn as ways left between
/// the houses: the street of the valley from the Damascus gate to the
/// plaza, the market street from it south to the Zion gate, the street
/// from the Jaffa gate to the gate of the chain, and the street in from
/// the Lions' gate.
const todayStreets = [
  [(-265.0, -520.0), (-232.0, -380.0), (-205.0, -200.0), (-200.0, -40.0)],
  [(-200.0, -40.0), (-215.0, 78.0)],
  [
    (-265.0, -520.0),
    (-380.0, -330.0),
    (-440.0, -150.0),
    (-468.0, 50.0),
    (-480.0, 220.0),
    (-520.0, 448.0),
  ],
  [(-780.0, 57.0), (-468.0, 50.0), (-160.0, 92.0)],
  [(150.0, -290.0), (-150.0, -284.0), (-212.0, -270.0)],
];

/// Whether no house of the old city stands at ([x], [z]): on the mount,
/// the plaza or the dug ground south of it, where something of its own
/// is drawn, on a great street or on the walls.
bool _noHouse(double x, double z) {
  if (x > -_px - 2 && x < _px + 2 && z > _pzN - 2 && z < _pzS + 2) return true;
  if (x > todayPlazaW - 20 && z > 140) return true;
  const out = 8.0;
  for (final r in [
    (_citW - 30, _citN - 14, _moatX1 + 10, _citS + 14),
    (_digX0, _digZ0, _digX1, _digZ1),
    (_anneX0, _anneZ0, _anneX1 + 8, _anneZ1),
    _burntPit,
    _mansionPit,
  ]) {
    if (x > r.$1 - out && x < r.$3 + out && z > r.$2 - out && z < r.$4 + out) {
      return true;
    }
  }
  for (final s in todayStreets) {
    if (todaySite.near(x, z, s, 5)) return true;
  }
  for (final w in todayCityWalls) {
    if (todaySite.near(x, z, w, 9)) return true;
  }
  return false;
}

/// The houses of the old city within its walls: built close, of two
/// storeys, some about a court; smaller ones where the ground is steep.
final List<House> todayCityHouses = () {
  final great = todaySite.blocks(
    _cityOutline,
    size: 32,
    lane: 5,
    seed: 8,
    courts: .3,
    steep: 12,
    skip: _noHouse,
  );
  bool taken(double x, double z) => great.any(
    (h) =>
        (x - h.foot.x).abs() < h.halfX + 4 &&
        (z - h.foot.z).abs() < h.halfZ + 4,
  );
  return [
    ...great,
    ...todaySite.blocks(
      _cityOutline,
      size: 21,
      lane: 4.5,
      seed: 11,
      steep: 12,
      skip: (x, z) => _noHouse(x, z) || taken(x, z),
    ),
  ];
}();

/// Silwan's houses, clear of the pools and the tombs.
final List<House> todaySilwanHouses = todaySite.blocks(
  _silwan,
  size: 25,
  lane: 9,
  seed: 9,
  steep: 13,
  skip: (x, z) =>
      todaySite.flats
          .take(todaySite.flats.length - 1)
          .any((f) => f.distance(x, z) < 20) ||
      // The dug ground south of the mount.
      (z < 640 && x > -120 && x < _px + 10),
);

void _houses(MeshBuilder b, List<House> houses, {bool domes = false}) {
  for (final h in houses) {
    todaySite.house(b, h, lampLayer: herodLampLayer);
    // Here and there a small dome on the roof, as the old city's have.
    if (!domes || h.court != 0 || h.seed % 4 != 0) continue;
    final r = math.min(h.halfX, h.halfZ) * .55;
    b.scoped(() {
      b
        ..tex = Tex.plaster
        ..color = 0xFFEFE8D8
        ..maxSegments = 8;
      b.sphere(
        V3(h.foot.x, h.foot.y + h.height - JerusalemSite.parapet, h.foot.z),
        r,
        squash: .6,
      );
    });
  }
}

void _walls(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFD9CDB4;
  for (final line in todayCityWalls) {
    todaySite.wall(b, line, height: 23, thickness: 6);
  }
}

// --- What is dug ----------------------------------------------------------------

/// The sides of a pit from [x0], [z0] to [x1], [z1], from [floor] up to
/// [rim], each facing in, and a low wall round its rim but where [gap]
/// (along the south side) is left for a way in.
void _pit(
  MeshBuilder b,
  double x0,
  double z0,
  double x1,
  double z1,
  double floor,
  double rim, {
  (double, double)? gap,
  double rail = 2,
}) {
  b
    ..rect(const V3(0, 0, 1), V3(x0, floor, z0), V3(x1, rim, z0), cell: 8)
    ..rect(const V3(0, 0, -1), V3(x0, floor, z1), V3(x1, rim, z1), cell: 8)
    ..rect(const V3(1, 0, 0), V3(x0, floor, z0), V3(x0, rim, z1), cell: 8)
    ..rect(const V3(-1, 0, 0), V3(x1, floor, z0), V3(x1, rim, z1), cell: 8);
  if (rail > 0) _rail(b, x0, z0, x1, z1, rim, gap: gap, rail: rail);
}

/// A low wall round a pit's rim, but where [gap] (along the south side) is
/// left for a way in.
void _rail(
  MeshBuilder b,
  double x0,
  double z0,
  double x1,
  double z1,
  double rim, {
  (double, double)? gap,
  double rail = 2,
}) {
  const t = .8;
  void run(V3 lo, V3 hi) =>
      b.box(lo, V3(hi.x, rim + rail, hi.z), cell: 6, open: const {'bottom'});
  run(V3(x0 - t, rim, z0 - t), V3(x1 + t, rim, z0));
  run(V3(x0 - t, rim, z0), V3(x0, rim, z1));
  run(V3(x1, rim, z0), V3(x1 + t, rim, z1));
  if (gap == null) {
    run(V3(x0 - t, rim, z1), V3(x1 + t, rim, z1 + t));
  } else {
    run(V3(x0 - t, rim, z1), V3(gap.$1, rim, z1 + t));
    run(V3(gap.$2, rim, z1), V3(x1 + t, rim, z1 + t));
  }
}

const _dugEarth = 0xFFC2B292, _retaining = 0xFFCFC6B2, _oldStone = 0xFFDDD2BA;

void _floor(
  MeshBuilder b,
  double x0,
  double z0,
  double x1,
  double z1,
  double y,
) {
  b.rect(V3.up, V3(x0, y, z0), V3(x1, y, z1), cell: 12);
}

void _siloam(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = 0xFFE6DCC6;
  // The paved place on its north, at the pool's rim.
  b.rect(
    V3.up,
    V3(siloamPool[0].x, siloamY + .05, siloamPlazaZ0),
    V3(siloamPool[1].x, siloamY + .05, siloamPool[0].z),
    cell: 20,
  );
  // The steps as found, and the pool's bed dry.
  JerusalemSite.flightPool(
    b,
    siloamPool,
    siloamY,
    water: _dugEarth,
    cut: true,
    stepped: const {0},
  );
}

void _tunnelPool(MeshBuilder b) {
  const x0 = _byzX0, x1 = _byzX1, z0 = _byzZ0, z1 = _byzZ1;
  const y = _byzY, w = _byzWater;
  b
    ..tex = Tex.ashlar
    ..color = _oldStone;
  // Its walls down to the water; in the north one, the tunnel's mouth.
  b
    ..rect(
      const V3(0, 0, 1),
      const V3(x0, w - 1, z0),
      const V3(x1, y, z0),
      cell: 6,
      holes: const [(V3(x0 + 4, w - 1, z0), V3(x0 + 6.6, y - 1, z0))],
      depth: 1.5,
      back: (a, du, dv) => b.scoped(() {
        b
          ..tex = Tex.solid
          ..color = 0xFF1E1A15;
        b.quad(a, a + du, a + du + dv, a + dv, normal: const V3(0, 0, 1));
      }),
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(x0, w - 1, z1),
      const V3(x1, y, z1),
      cell: 6,
    )
    ..rect(
      const V3(1, 0, 0),
      const V3(x0, w - 1, z0),
      const V3(x0, y, z1),
      cell: 6,
    )
    ..rect(
      const V3(-1, 0, 0),
      const V3(x1, w - 1, z0),
      const V3(x1, y, z1),
      cell: 6,
    );
  // The walk round it.
  b
    ..tex = Tex.paving
    ..ground = true;
  const walk = 5.0, up = y + .05;
  b
    ..rect(
      V3.up,
      const V3(x0 - walk, up, z0 - walk),
      const V3(x1 + walk, up, z0),
      cell: 10,
    )
    ..rect(
      V3.up,
      const V3(x0 - walk, up, z1),
      const V3(x1 + walk, up, z1 + walk),
      cell: 10,
    )
    ..rect(V3.up, const V3(x0 - walk, up, z0), const V3(x0, up, z1), cell: 10)
    ..rect(V3.up, const V3(x1, up, z0), const V3(x1 + walk, up, z1), cell: 10);
  b.ground = false;
  // The stumps of the church's columns, in the water and beside it.
  b
    ..tex = Tex.marble
    ..color = 0xFFD8D2C4
    ..maxSegments = 8;
  for (final (x, z, base, high) in const [
    (x1 - 1.6, z0 + 5.0, w, 6.5),
    (x1 - 1.6, z0 + 12.0, w, 4.5),
    (x1 - 1.6, z0 + 19.0, w, 7.5),
    (x1 - 1.6, z0 + 26.0, w, 3.5),
    (x1 + 2.5, z0 + 8.5, y, 3.0),
    (x1 + 2.5, z0 + 22.5, y, 2.0),
  ]) {
    b.cylinder(V3(x, base - 1, z), V3(x, base + high, z), .9, piece: 12);
  }
  b
    ..tex = Tex.solid
    ..color = TempleColor.water;
  b.rect(V3.up, const V3(x0, w, z0), const V3(x1, w, z1), cell: 12);
}

void _bethesda(MeshBuilder b) {
  const x0 = _digX0, x1 = _digX1, z0 = _digZ0, z1 = _digZ1;
  const px = bethesdaX1, damN = bethesdaDamN, damS = bethesdaDamS;
  const low = _digFloor, high = _bathFloor, rim = _bethY;
  // The pit's sides, in two depths: the pools on the west, the ground
  // east of them not so deep.
  b
    ..tex = Tex.ashlar
    ..color = _retaining;
  b
    ..rect(
      const V3(1, 0, 0),
      const V3(x0, low, z0),
      const V3(x0, rim, z1),
      cell: 8,
    )
    ..rect(
      const V3(-1, 0, 0),
      const V3(x1, high, z0),
      const V3(x1, rim, z1),
      cell: 8,
    );
  for (final (n, z) in const [(V3(0, 0, 1), z0), (V3(0, 0, -1), z1)]) {
    b
      ..rect(n, V3(x0, low, z), V3(px, rim, z), cell: 8)
      ..rect(n, V3(px, high, z), V3(x1, rim, z), cell: 8);
  }
  // The pools' east wall, of Herod's day, under the higher floor.
  b
    ..tex = Tex.herodian
    ..color = _oldStone;
  b.rect(
    const V3(-1, 0, 0),
    const V3(px, low, z0),
    const V3(px, high, z1),
    cell: 8,
  );
  // A low wall round the rim, open at the stair's head.
  b
    ..tex = Tex.ashlar
    ..color = _retaining;
  _rail(b, x0, z0, x1, z1, rim, gap: (_digStairX0, _digStairX1));
  // The beds of the pools, and the floor east of them.
  b
    ..tex = Tex.earth
    ..color = _dugEarth;
  _floor(b, x0, z0, px, damN, low);
  _floor(b, x0, damS, px, z1, low);
  b
    ..tex = Tex.paving
    ..color = 0xFFDCD0B6;
  _floor(b, px, z0, x1, z1, high);
  // The dam, to the floor of the porch that stood on it.
  b
    ..tex = Tex.herodian
    ..color = _oldStone;
  b.box(
    const V3(x0, low, damN),
    const V3(px, bethesdaRim, damS),
    cell: 8,
    open: const {'bottom', '-x', '+x'},
  );
  // The southern pool's steps down from it, as far as they are dug, and
  // what they stand on.
  const steps = 9, rise = .55, run = 1.1;
  const footY = bethesdaRim - steps * rise, footZ = damS + steps * run;
  stairs(
    b,
    const V3((x0 + px) / 2, footY, footZ),
    const V3(0, 0, -1),
    px - x0,
    steps,
    rise: rise,
    run: run,
    sides: false,
    end: false,
  );
  b.box(
    const V3(x0, low, damS),
    const V3(px, footY, footZ),
    cell: 8,
    open: const {'bottom', 'top', '-x', '+x', '-z'},
  );
  // The piers of the church built out over the pools, one row in each,
  // an arch still across two of the northern.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFCDBFA4;
  const pierTop = bethesdaRim + 21;
  for (final z in const [damN - 18, footZ + 14]) {
    for (final x in const [x0 + 8, x0 + 22, x0 + 36]) {
      b.box(
        V3(x - 2.5, low, z - 2.5),
        V3(x + 2.5, pierTop, z + 2.5),
        cell: 6,
        open: const {'bottom'},
      );
    }
  }
  b.box(
    const V3(x0 + 10.5, pierTop - 3.5, damN - 20.5),
    const V3(x0 + 19.5, pierTop, damN - 15.5),
    cell: 6,
  );
  // The Crusaders' chapel on the dam: its side walls, and its apse.
  b.color = 0xFFD9CDB2;
  const chapel = bethesdaRim + 17;
  b
    ..box(
      const V3(x0 + 6, bethesdaRim, damN),
      const V3(px - 4, chapel, damN + 1.4),
      cell: 6,
      open: const {'bottom'},
    )
    ..box(
      const V3(x0 + 6, bethesdaRim, damS - 1.4),
      const V3(px - 4, chapel - 6, damS),
      cell: 6,
      open: const {'bottom'},
    );
  b.cylinder(
    const V3(px - 4, bethesdaRim, (damN + damS) / 2),
    const V3(px - 4, chapel, (damN + damS) / 2),
    (damS - damN) / 2,
    segments: 10,
    caps: false,
    piece: 8,
  );
  // East of the pools: the church's east end, low walls and its apse,
  // and the small baths of the place of healing.
  b.color = 0xFFCDBFA4;
  for (final z in const [damN - 14.0, damS + 14.0]) {
    b.box(
      V3(px + 3, high, z - 1),
      V3(x1 - 14, high + 4, z + 1),
      cell: 6,
      open: const {'bottom'},
    );
  }
  b.cylinder(
    const V3(x1 - 14, high, (damN + damS) / 2),
    const V3(x1 - 14, high + 5, (damN + damS) / 2),
    9,
    segments: 12,
    caps: false,
    piece: 8,
  );
  b
    ..tex = Tex.rock
    ..color = 0xFFC9BC9E;
  for (final (x, z) in const [(px + 12.0, z0 + 14.0), (px + 24.0, z0 + 22.0)]) {
    // A bath: a kerb about a little water.
    b.box(
      V3(x - 4, high, z - 3),
      V3(x + 4, high + 1.2, z + 3),
      cell: 4,
      open: const {'bottom'},
    );
    b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF6E98C2;
      b.rect(
        V3.up,
        V3(x - 3, high + 1.25, z - 2),
        V3(x + 3, high + 1.25, z + 2),
      );
    });
  }
  // The stair down from the rim, against the east side.
  b
    ..tex = Tex.ashlar
    ..color = _retaining;
  const count = 53;
  stairs(
    b,
    const V3((_digStairX0 + _digStairX1) / 2, high, _digStairN),
    const V3(0, 0, 1),
    _digStairX1 - _digStairX0,
    count,
    rise: (rim - high) / count,
    run: (_digStairS - _digStairN) / count,
  );
  b.box(
    const V3(_digStairX0, high, _digStairS),
    const V3(_digStairX1, rim, z1),
    cell: 6,
    open: const {'bottom', '+z', '+x'},
  );
}

void _stAnne(MeshBuilder b) {
  const x0 = _anneX0, x1 = _anneX1, z0 = _anneZ0, z1 = _anneZ1;
  const y = _bethY, aisle = y + 18, nave = y + 28;
  const mid = (z0 + z1) / 2, half = 7.5;
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE9E0CB;
  // The aisles, and the west front with its door and the window over it.
  b.box(
    const V3(x0, y, z0),
    const V3(x1, aisle, z1),
    cell: 6,
    open: const {'bottom', '-x'},
  );
  void dark(V3 a, V3 du, V3 dv) => b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF2A241D;
    b.quad(a, a + du, a + du + dv, a + dv, normal: const V3(-1, 0, 0));
  });
  b.rect(
    const V3(-1, 0, 0),
    const V3(x0, y, z0),
    const V3(x0, aisle, z1),
    cell: 6,
    holes: const [(V3(x0, y, mid - 2.5), V3(x0, y + 8, mid + 2.5))],
    back: dark,
  );
  // The nave above them, the crossing, and the dome on it.
  b.box(
    const V3(x0, aisle, mid - half),
    const V3(x1, nave, mid + half),
    cell: 6,
    open: const {'bottom', '-x'},
  );
  b.rect(
    const V3(-1, 0, 0),
    const V3(x0, aisle, mid - half),
    const V3(x0, nave, mid + half),
    cell: 6,
    holes: const [(V3(x0, aisle + 2, mid - 1.5), V3(x0, aisle + 8, mid + 1.5))],
    back: dark,
  );
  const cross = x1 - 16;
  b.box(
    const V3(cross - half, aisle, z0 + 3),
    const V3(cross + half, nave, z1 - 3),
    cell: 6,
    open: const {'bottom'},
  );
  b.cylinder(
    const V3(cross, nave, mid),
    const V3(cross, nave + 3, mid),
    6.5,
    segments: 12,
    caps: false,
  );
  b.scoped(() {
    b
      ..tex = Tex.plaster
      ..color = 0xFFDAD2C2;
    b.sphere(const V3(cross, nave + 3, mid), 6.5, segments: 12, squash: .75);
  });
  // The three apses on the east.
  for (final (z, r, top) in const [
    (mid, 7.0, nave - 4),
    (z0 + 6.0, 4.5, aisle - 3),
    (z1 - 6.0, 4.5, aisle - 3),
  ]) {
    b.cylinder(V3(x1, y, z), V3(x1, top, z), r, segments: 12, piece: 8);
  }
}

/// What is left of a house of Herod's day, in its pit: its outer walls
/// standing a little, and the walls between its rooms, about a court
/// where it had one.
void _dugHouse(
  MeshBuilder b,
  (double, double, double, double) house,
  double rim, {
  double court = 0,
  bool burnt = false,
}) {
  final (cx, cz, hx, hz) = house;
  final (x0, z0, x1, z1) = _pitOf(house);
  final floor = rim - _dugDeep;
  b
    ..tex = Tex.ashlar
    ..color = _retaining;
  _pit(b, x0, z0, x1, z1, floor, rim);
  b
    ..tex = burnt ? Tex.earth : Tex.paving
    ..color = burnt ? 0xFF5A4E42 : 0xFFD9CFB8;
  _floor(b, x0, z0, x1, z1, floor);
  b
    ..tex = Tex.houseStone
    ..color = burnt ? 0xFF8A7B68 : 0xFFD6CAB0;
  final rnd = math.Random(burnt ? 4 : 7);
  // A wall from ([ax], [az]) to ([bx], [bz]), standing as it was found.
  void wall(double ax, double az, double bx, double bz) {
    const t = .7;
    b.box(
      V3(math.min(ax, bx) - t, floor, math.min(az, bz) - t),
      V3(
        math.max(ax, bx) + t,
        floor + 2 + rnd.nextDouble() * 2.2,
        math.max(az, bz) + t,
      ),
      cell: 4,
      open: const {'bottom'},
    );
  }

  final w = cx - hx, e = cx + hx, n = cz - hz, s = cz + hz;
  wall(w, n, e, n);
  wall(w, s, e, s);
  wall(w, n, w, s);
  wall(e, n, e, s);
  if (court > 0) {
    // Rooms round the court.
    final cw = cx - hx * court, ce = cx + hx * court;
    final cn = cz - hz * court, cs = cz + hz * court;
    wall(cw, cn, ce, cn);
    wall(cw, cs, ce, cs);
    wall(cw, cn, cw, cs);
    wall(ce, cn, ce, cs);
    wall(w, cn, cw, cn);
    wall(ce, cs, e, cs);
    wall(cw, n, cw, cn);
    wall(ce, cs, ce, s);
    wall(w, cz + hz * .1, cw, cz + hz * .1);
    wall(ce, cz - hz * .1, e, cz - hz * .1);
    wall(cx + hx * .1, n, cx + hx * .1, cn);
    wall(cx - hx * .1, cs, cx - hx * .1, s);
  } else {
    // A small court on the north-west, four rooms, a kitchen and a bath.
    wall(w, cz - hz * .2, e, cz - hz * .2);
    wall(cx - hx * .15, cz - hz * .2, cx - hx * .15, s);
    wall(cx + hx * .45, n, cx + hx * .45, cz - hz * .2);
    wall(cx - hx * .15, cz + hz * .4, e, cz + hz * .4);
    wall(w, cz + hz * .5, cx - hx * .15, cz + hz * .5);
    // Stone jars and an oven, where they were left.
    b
      ..tex = Tex.rock
      ..color = 0xFFCFC6B4
      ..maxSegments = 8;
    for (final (dx, dz, r, h) in const [
      (.6, .1, .7, 1.6),
      (.75, .15, .5, 1.2),
      (.3, .7, .6, 1.4),
      (-.6, .75, .9, 1.0),
      (-.5, .05, .6, 1.5),
    ]) {
      final p = V3(cx + hx * dx, floor, cz + hz * dz);
      b.cylinder(p, p + V3(0, h, 0), r, r2: r * .7, piece: 4);
    }
  }
}

// --- The citadel ----------------------------------------------------------------

void _citadel(MeshBuilder b) {
  const y = _citY, curtain = 27.0;
  b
    ..tex = Tex.ashlar
    ..color = 0xFFD9CDB4;
  // Its north, east and south walls; the city's wall is its west.
  for (final line in const [
    [(-794.0, 75.0), (-772.0, 77.0)],
    [(-750.0, 97.5), (-750.0, 214.0)],
    [(-750.0, 214.0), (-835.0, 212.0)],
  ]) {
    todaySite.wall(b, line, height: curtain, thickness: 6, towers: false);
  }
  // The towers at the south-east and over the gate on the east, and the
  // bridge to it over the moat.
  const gateX = -756 * _m, gateZ = 150 * _m;
  for (final (x, z, hx, hz, high) in const [
    (-757 * _m, 207 * _m, 13.0, 13.0, 36.0),
    (gateX, gateZ, 11.0, 15.0, 34.0),
  ]) {
    todaySite.groundedBox(
      b,
      V3(x, 0, z),
      V3(hx, 0, 0),
      V3(0, 0, hz),
      y + high,
      cell: 8,
    );
    b.box(
      V3(x - hx - .8, y + high, z - hz - .8),
      V3(x + hx + .8, y + high + 3, z + hz + .8),
      cell: 6,
    );
  }
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF2A241D;
    b.rect(
      const V3(1, 0, 0),
      const V3(gateX + 11.12, y, gateZ - 3),
      const V3(gateX + 11.12, y + 9, gateZ + 3),
    );
  });
  b
    ..box(
      const V3(gateX + 11, y - 1.5, gateZ - 5),
      const V3(_moatX1, y, gateZ + 5),
      cell: 6,
    )
    ..box(
      const V3((_moatX0 + _moatX1) / 2 - 2, _moatY, gateZ - 5),
      const V3((_moatX0 + _moatX1) / 2 + 2, y - 1.5, gateZ + 5),
      cell: 6,
      open: const {'bottom', 'top'},
    );
  // The moat.
  b.color = _retaining;
  _pit(b, _moatX0, _moatZ0, _moatX1, _moatZ1, _moatY, y, rail: 0);
  b
    ..tex = Tex.earth
    ..color = 0xFFC9BE9F;
  _floor(b, _moatX0, _moatZ0, _moatX1, _moatZ1, _moatY);
  // In the court, the first wall of the city as dug, and two of its
  // towers' feet.
  b
    ..tex = Tex.herodian
    ..color = 0xFFCFC3A8;
  const wallX = -790 * _m;
  b.box(
    const V3(wallX - 3, y, 106 * _m),
    const V3(wallX + 3, y + 5, 196 * _m),
    cell: 8,
    open: const {'bottom'},
  );
  for (final z in const [128 * _m, 176 * _m]) {
    b.box(
      V3(wallX - 19, y, z - 9),
      V3(wallX - 3, y + 6.5, z + 9),
      cell: 8,
      open: const {'bottom'},
    );
  }
  // The minaret at the south: a square foot, a round shaft, the gallery
  // and the shaft above it.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE2D8C2
    ..maxSegments = 12;
  const mx = -812 * _m, mz = 203 * _m;
  b.box(
    const V3(mx - 4.5, y, mz - 4.5),
    const V3(mx + 4.5, y + 30, mz + 4.5),
    cell: 6,
    open: const {'bottom'},
  );
  b
    ..cylinder(
      const V3(mx, y + 30, mz),
      const V3(mx, y + 50, mz),
      3.4,
      segments: 12,
      caps: false,
      piece: 10,
    )
    ..cylinder(
      const V3(mx, y + 50, mz),
      const V3(mx, y + 51.5, mz),
      4.8,
      segments: 12,
    )
    ..cylinder(
      const V3(mx, y + 51.5, mz),
      const V3(mx, y + 60, mz),
      2.5,
      segments: 12,
      caps: false,
      piece: 10,
    )
    ..cylinder(
      const V3(mx, y + 60, mz),
      const V3(mx, y + 65, mz),
      2.5,
      r2: .2,
      segments: 12,
      caps: false,
    );
}

void _towerOfDavid(MeshBuilder b) {
  const y = _citY, hx = _towerHalfX, hz = _towerHalfZ;
  // Herod's courses, solid.
  b
    ..tex = Tex.herodian
    ..color = 0xFFEFE6D2;
  todaySite.groundedBox(
    b,
    const V3(_towerX, 0, _towerZ),
    const V3(hx, 0, 0),
    const V3(0, 0, hz),
    y + _towerHerod,
    cell: 10,
  );
  // The later building on them, set in a little, under its battlement.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFD9CDB4;
  const top = y + _towerHerod + 15;
  b
    ..box(
      const V3(_towerX - hx + 1, y + _towerHerod, _towerZ - hz + 1),
      const V3(_towerX + hx - 1, top, _towerZ + hz - 1),
      cell: 6,
      open: const {'bottom'},
    )
    ..box(
      const V3(_towerX - hx + .2, top, _towerZ - hz + .2),
      const V3(_towerX + hx - .2, top + 3, _towerZ + hz - .2),
      cell: 6,
    );
}

/// Adds the city about the mount as it is today to [b], each part and
/// layer set by [part].
void addTodayCity(
  MeshBuilder b,
  void Function(String id, HerodLayer layer, void Function() build) part,
) {
  part('oldCity', HerodLayer.oldCity, () {
    _walls(b);
    _houses(b, todayCityHouses, domes: true);
  });
  part('silwan', HerodLayer.oldCity, () => _houses(b, todaySilwanHouses));
  part('citadel', HerodLayer.oldCity, () => _citadel(b));
  part('towerOfDavid', HerodLayer.oldCity, () => _towerOfDavid(b));
  part('stAnne', HerodLayer.oldCity, () => _stAnne(b));
  part('kidronTombsToday', HerodLayer.oldCity, () => addKidronTombs(b));
  part('siloamToday', HerodLayer.excavations, () => _siloam(b));
  part('tunnelPoolToday', HerodLayer.excavations, () => _tunnelPool(b));
  part('bethesdaToday', HerodLayer.excavations, () => _bethesda(b));
  part('burntHouseToday', HerodLayer.excavations, () {
    _dugHouse(b, dugBurntHouse, _burntY, burnt: true);
  });
  part('herodianQuarter', HerodLayer.excavations, () {
    _dugHouse(b, dugMansion, _mansionY, court: dugMansionCourt);
  });
}

/// Whether the ground at ([x], [z]) is trodden bare, between the houses of
/// the old city or of Silwan.
bool todayTrodden(double x, double z) =>
    todaySite.inside(x, z, _cityOutline) || todaySite.inside(x, z, _silwan);
