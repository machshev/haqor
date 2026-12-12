// Jerusalem in Hezekiah's day, when Sennacherib's host came against it (2
// Kings 18–20; 2 Chronicles 29–32; Isaiah 22, 36–39): Solomon's house, the
// city spread over the western hill and walled in, the broad wall, Gihon
// stopped and its water brought under the city to the pool, and the camp of
// the Assyrians before the wall.
//
// The model is Solomon's (solomon_temple.dart) on the same ground, its house
// drawn as one part; x east and z south in cubits, 0 at the middle of the
// great court.

import 'dart:math' as math;

import 'jerusalem.dart';
import 'scene.dart';
import 'solomon_temple.dart';
import 'temple_common.dart';
import 'walk_model.dart';

const _k2 = ScripturePassage.kings2, _c2 = ScripturePassage.chronicles2;
const _isa = ScripturePassage.isaiah, _neh = ScripturePassage.nehemiah;

const hezekiahParts = <WalkPart>[
  WalkPart(
    id: 'temple',
    name: 'The house of Yahweh',
    hebrew: 'בֵּית יְהוָה',
    transliteration: 'beit YHWH',
    text:
        'Solomon’s house. Ahaz had shut its doors (2 Chronicles 28:24), set '
        'his altar from the pattern at Damascus in the bronze altar’s place, '
        'cut off the borders of the bases and taken the sea down from the '
        'bronze oxen onto a pavement of stones (2 Kings 16:10–17). Hezekiah '
        'opened the doors in the first month of his reign, cleansed the house '
        'in sixteen days, and kept the passover (2 Chronicles 29:3, 17; 30). '
        'He cut off the gold from its doors and pillars for Sennacherib (2 '
        'Kings 18:16), spread Sennacherib’s letter before Yahweh (19:14), and '
        'went up to it on the third day after his sickness (20:5, 8).',
    passages: [
      ScripturePassage(_c2, 29, 3, 19),
      ScripturePassage(_k2, 16, 10, 18),
      ScripturePassage(_k2, 18, 15, 16),
      ScripturePassage(_k2, 19, 14, 19),
      ScripturePassage(_k2, 20, 5, 11),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.jeremiah, 52, 20)],
    notStated:
        'Drawn as Solomon built it; walk the temple of Solomon for its parts. '
        'Ahaz’s changes are not drawn, for what Hezekiah put back is not '
        'said; at the end Jeremiah still counts the twelve bronze bulls among '
        'the bronze Babylon carried away (52:20).',
  ),
  WalkPart(
    id: 'kingsHouse',
    name: 'The king’s house',
    hebrew: 'בֵּית הַמֶּלֶךְ',
    transliteration: 'beit hammelekh',
    text:
        'Sick to death, Hezekiah "turned his face to the wall, and prayed"; '
        'Isaiah had not gone out into "the middle court" when the word came '
        'that fifteen years were added to him (2 Kings 20:2–6). He showed the '
        'envoys of Babylon "all the house of his precious things... and all '
        'the house of his armour", and Isaiah foretold that all of it would '
        'be carried to Babylon (20:12–17; Isaiah 39:2–6).',
    passages: [
      ScripturePassage(_k2, 20, 1, 6),
      ScripturePassage(_k2, 20, 12, 18),
      ScripturePassage(_isa, 39, 1, 8),
    ],
    notStated:
        'Drawn as Solomon’s palace (1 Kings 7:1–12); what stood in '
        'Hezekiah’s day is not described. "The middle court" is the reading '
        'of the margin (qere); the written text has "the middle city".',
  ),
  WalkPart(
    id: 'forestHouse',
    name: 'The house of the forest',
    hebrew: 'בֵּית הַיָּעַר',
    transliteration: 'beit hayyaʿar',
    text:
        '"Thou didst look in that day to the armour of the house of the '
        'forest" (Isaiah 22:8): Solomon’s house of the forest of Lebanon, '
        'where his shields of gold had hung (1 Kings 10:17), become the '
        'armoury.',
    passages: [
      ScripturePassage(_isa, 22, 8),
      ScripturePassage(ScripturePassage.kings1, 10, 17),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.kings1, 7, 2, 5)],
    notStated: 'Drawn at Solomon’s measures (1 Kings 7:2).',
  ),
  WalkPart(
    id: 'cityOfDavid',
    name: 'The city of David',
    hebrew: 'עִיר דָּוִד',
    transliteration: 'ʿir david',
    text:
        '"Ye have seen also the breaches of the city of David, that they are '
        'many" (Isaiah 22:9). Hezekiah "repaired Millo in the city of David" '
        '(2 Chronicles 32:5), and brought Gihon’s water down to its west side '
        '(32:30).',
    passages: [
      ScripturePassage(_isa, 22, 9),
      ScripturePassage(_c2, 32, 5),
      ScripturePassage(_c2, 32, 30),
    ],
    notStated:
        'Its old wall is drawn on the ridge’s west side, inside the newer '
        'wall that takes in the western hill; the lanes and houses are illustrative.',
  ),
  WalkPart(
    id: 'mishneh',
    name: 'The second quarter',
    hebrew: 'הַמִּשְׁנֶה',
    transliteration: 'hammishneh',
    text:
        'Huldah the prophetess "dwelt in Jerusalem in the college", the '
        'mishneh or second quarter (2 Kings 22:14; 2 Chronicles 34:22); "a '
        'howling from the second" (Zephaniah 1:10).',
    passages: [
      ScripturePassage(_k2, 22, 14),
      ScripturePassage(_c2, 34, 22),
      ScripturePassage(22, 1, 10),
    ],
    notStated:
        'Where it was is not said. Drawn as the western hill, which was '
        'built over and walled in in the eighth century, as excavation '
        'shows. The courts and lanes illustrate a possible layout.',
    sources: ['Avigad, the Jewish Quarter excavations'],
  ),
  WalkPart(
    id: 'wall',
    name: 'The wall',
    hebrew: 'הַחוֹמָה',
    transliteration: 'haḥomah',
    text:
        'Hezekiah "built up all the wall that was broken, and raised it up to '
        'the towers, and another wall without" (2 Chronicles 32:5). "Ye have '
        'numbered the houses of Jerusalem, and the houses have ye broken down '
        'to fortify the wall" (Isaiah 22:10). The king’s men sat on it when '
        'Rabshakeh cried to them (Isaiah 36:11–12).',
    passages: [
      ScripturePassage(_c2, 32, 5),
      ScripturePassage(_isa, 22, 10),
      ScripturePassage(_isa, 36, 11, 12),
    ],
    notStated:
        'Its line is not given. Drawn round both hills where Josephus’s '
        '"first wall" ran (War 5.4.2), as a guide. The links to the excavated stretch are conjectural.',
    sources: ['Josephus, War 5.4.2'],
  ),
  WalkPart(
    id: 'broadWall',
    name: 'The broad wall',
    hebrew: 'הַחוֹמָה הָרְחָבָה',
    transliteration: 'haḥomah haraḥavah',
    text:
        'Named when Nehemiah’s men built: "they fortified Jerusalem unto the '
        'broad wall" (Nehemiah 3:8); the company of thanksgiving passed over '
        'it (12:38).',
    passages: [ScripturePassage(_neh, 3, 8), ScripturePassage(_neh, 12, 38)],
    seeAlso: [ScripturePassage(_isa, 22, 10)],
    notStated:
        'Drawn where a wall some seven metres thick was found across the '
        'western hill’s north, built over houses pulled down for it (compare '
        'Isaiah 22:10). That it is Hezekiah’s, and Nehemiah’s broad wall, is '
        'the excavator’s reading. The low foundations illustrate the demolished houses.',
    sources: ['Avigad, the broad wall (1970)'],
  ),
  WalkPart(
    id: 'gihon',
    name: 'Gihon',
    hebrew: 'גִּיחוֹן',
    transliteration: 'giḥon',
    text:
        'Hezekiah "stopped the upper watercourse of Gihon, and brought it '
        'straight down to the west side of the city of David" (2 Chronicles '
        '32:30). With his princes he stopped the fountains outside the city: '
        '"Why should the kings of Assyria come, and find much water?" '
        '(32:3–4).',
    passages: [ScripturePassage(_c2, 32, 2, 4), ScripturePassage(_c2, 32, 30)],
    seeAlso: [ScripturePassage(_c2, 33, 14)],
    notStated:
        'Excavators found massive walls around the spring and a fortified '
        'passage on the slope. The Iron Age city wall stood uphill, after '
        'the older passage fell out of use. Its remains are shown low. '
        'The tower’s date is debated. Its height and the opening over the '
        'spring are conjectural. The nearby rock-cut pool had been filled and '
        'built over by the Iron Age. It is omitted here.',
    sources: [
      'Israel Antiquities Authority, Jerusalem, City of David, Areas U and C (2025)',
      'Ronny Reich, The Reich-Shukron Excavations in the City of David (1995–2010)',
      'Regev et al., Absolute Dating of the Gihon Spring Fortifications, Jerusalem (2017)',
    ],
  ),
  WalkPart(
    id: 'tunnel',
    name: 'The conduit',
    hebrew: 'הַתְּעָלָה',
    transliteration: 'hatteʿalah',
    text:
        '"He made a pool, and a conduit, and brought water into the city" (2 '
        'Kings 20:20). The tunnel from Gihon to the pool is cut through the '
        'rock under the city of David. An inscription in it, found in 1880, '
        'tells how the hewers dug from both ends until they heard each '
        'other’s voices and struck pick against pick, and the water ran from '
        'the spring to the pool, 1,200 cubits.',
    passages: [ScripturePassage(_k2, 20, 20), ScripturePassage(_c2, 32, 30)],
    notStated:
        'It lies underground: drawn as a line on the ground over its winding '
        'course, about 533 metres, shown at its station. The course is '
        'traced roughly.',
    sources: ['The Siloam inscription'],
  ),
  WalkPart(
    id: 'pool',
    name: 'The pool',
    hebrew: 'הַבְּרֵכָה',
    transliteration: 'habberekhah',
    text:
        'Where the conduit brought the water into the city (2 Kings 20:20); '
        'in Nehemiah’s day "the pool of Siloah by the king’s garden" '
        '(Nehemiah 3:15).',
    passages: [ScripturePassage(_k2, 20, 20), ScripturePassage(_neh, 3, 15)],
    seeAlso: [ScripturePassage(_isa, 8, 6)],
    notStated:
        'Drawn at the tunnel’s outlet, where a pool was found (Bliss and '
        'Dickie 1898); its form in Hezekiah’s day is not known.',
    sources: ['Bliss and Dickie 1898'],
  ),
  WalkPart(
    id: 'lowerPool',
    name: 'The lower pool',
    hebrew: 'הַבְּרֵכָה הַתַּחְתּוֹנָה',
    transliteration: 'habberekhah hattaḥtonah',
    text:
        '"Ye gathered together the waters of the lower pool... Ye made also a '
        'ditch between the two walls for the water of the old pool: but ye '
        'have not looked unto the maker thereof" (Isaiah 22:9, 11).',
    passages: [ScripturePassage(_isa, 22, 9, 11)],
    notStated:
        'Drawn as a reservoir at the Tyropoeon’s mouth, between the old wall '
        'of the city of David and the outer wall, where the great pool '
        '(Birkat el-Ḥamra) lies. That it is Isaiah’s pool is a reading.',
  ),
  WalkPart(
    id: 'upperPool',
    name: 'The conduit of the upper pool',
    hebrew: 'תְּעָלַת הַבְּרֵכָה הָעֶלְיוֹנָה',
    transliteration: 'teʿalat habberekhah haʿelyonah',
    text:
        '"In the highway of the fuller’s field" (Isaiah 7:3): there Isaiah '
        'met Ahaz, and there Rabshakeh stood with a great host and cried '
        '"with a loud voice in the Jews’ language" to the men on the wall '
        '(2 Kings 18:17–28; Isaiah 36:2, 11–13).',
    passages: [
      ScripturePassage(_isa, 7, 3),
      ScripturePassage(_isa, 36, 2),
      ScripturePassage(_isa, 36, 11, 13),
      ScripturePassage(_k2, 18, 17, 18),
    ],
    notStated:
        'Its place is not given. Drawn outside the wall on the north-west, '
        'over against the camp, with its channel and the highway; many place '
        'it elsewhere, some at Gihon. The basin, steps and course of the '
        'channel are illustrative. No excavated pool here is securely '
        'identified with the one in Isaiah.',
  ),
  WalkPart(
    id: 'assyrianCamp',
    name: 'The camp of the Assyrians',
    hebrew: 'מַחֲנֵה אַשּׁוּר',
    transliteration: 'maḥaneh ʾashshur',
    text:
        'Sennacherib sent Tartan, Rabsaris and Rabshakeh "with a great host '
        'against Jerusalem" (2 Kings 18:17). "He shall not come into this '
        'city, nor shoot an arrow there, nor come before it with shield, nor '
        'cast a bank against it" (19:32). "And it came to pass that night, '
        'that the angel of Yahweh went out, and smote in the camp of the '
        'Assyrians an hundred fourscore and five thousand" (19:35).',
    passages: [
      ScripturePassage(_k2, 18, 17),
      ScripturePassage(_k2, 19, 32, 36),
      ScripturePassage(_isa, 37, 33, 37),
    ],
    seeAlso: [ScripturePassage(_c2, 32, 21)],
    notStated:
        'Drawn as a scatter of tents with their fires, a token of the host; '
        'no siege works (19:32). Placed on the north-west, which Josephus '
        'knew as "the camp of the Assyrians" (War 5.7.3; 5.12.2).',
    sources: ['Josephus, War 5.7.3; 5.12.2'],
  ),
  WalkPart(
    id: 'olives',
    name: 'The mount of Olives',
    hebrew: 'הַר הַזֵּיתִים',
    transliteration: 'har hazzeitim',
    text:
        'The mount "which is before Jerusalem on the east" (Zechariah 14:4). '
        'On its southern height, "the mount of corruption", the high places '
        'Solomon built for Ashtoreth, Chemosh and Milcom still stood until '
        'Josiah defiled them (2 Kings 23:13).',
    passages: [
      ScripturePassage(ScripturePassage.zechariah, 14, 4),
      ScripturePassage(_k2, 23, 13),
    ],
    notStated: 'Drawn from the ground as it is today, smoothed.',
  ),
  WalkPart(
    id: 'kidron',
    name: 'The brook Kidron',
    hebrew: 'נַחַל קִדְרוֹן',
    transliteration: 'naḥal qidron',
    text:
        'Hezekiah’s Levites carried out into it the uncleanness the priests '
        'found in the house of Yahweh (2 Chronicles 29:16), and the people '
        'cast into it the altars that were in Jerusalem (30:14).',
    passages: [ScripturePassage(_c2, 29, 16), ScripturePassage(_c2, 30, 14)],
    notStated:
        'Drawn from the ground as it is today, smoothed; the valley then lay '
        'deeper.',
  ),
  WalkPart(
    id: 'hinnom',
    name: 'The valley of the son of Hinnom',
    hebrew: 'גֵּי בֶן־הִנֹּם',
    transliteration: 'gei ven-hinnom',
    text:
        'Hezekiah’s father Ahaz "burnt incense in the valley of the son of '
        'Hinnom, and burnt his children in the fire" (2 Chronicles 28:3; 2 '
        'Kings 16:3), at Tophet (Jeremiah 7:31).',
    passages: [
      ScripturePassage(_c2, 28, 3),
      ScripturePassage(_k2, 16, 3),
      ScripturePassage(ScripturePassage.jeremiah, 7, 31),
    ],
    notStated: 'Drawn from the ground as it is today, smoothed.',
  ),
];

/// A place [above] cubits over the ground at [mx], [mz] metres east and
/// south of the middle of Herod's later mount.
V3 _on(double mx, double mz, double above) {
  final (x, z) = hezekiahSite.model(mx, mz);
  return V3(x, hezekiahSite.height(x, z) + above, z);
}

final hezekiahStations = <WalkStation>[
  WalkStation(
    title: 'Jerusalem in Hezekiah’s day',
    parts: ['wall', 'mishneh', 'cityOfDavid'],
    eye: _on(-860, -285, 485),
    target: _on(-248, 371, 0),
    intro:
        'The city has spread west over the second hill and is walled in: '
        '"the houses have ye broken down to fortify the wall" (Isaiah 22:10). '
        'Measures are in cubits, drawn as royal cubits of about 52.5 cm.',
  ),
  WalkStation(
    title: 'The conduit of the upper pool',
    parts: ['upperPool'],
    eye: _on(-500, -345, 19),
    target: _on(-478, -311, 0),
    intro:
        'The location shown is conjectural. '
        '"Then Rabshakeh stood, and cried with a loud voice in the Jews’ '
        'language" (Isaiah 36:13).',
  ),
  WalkStation(
    title: 'The camp of the Assyrians',
    parts: ['assyrianCamp'],
    night: true,
    eye: _on(-616, -665, 6),
    target: _on(-617, -674, 2),
    intro:
        '"And it came to pass that night, that the angel of Yahweh went out, '
        'and smote in the camp of the Assyrians" (2 Kings 19:35).',
  ),
  WalkStation(
    title: 'The broad wall',
    parts: ['broadWall', 'wall'],
    eye: _on(-350, 125, 64),
    target: _on(broadWallCentre.$1, broadWallCentre.$2, 9),
    intro:
        'Low walls of houses run beneath the fortification (compare Isaiah 22:10).',
  ),
  WalkStation(
    title: 'The second quarter',
    parts: ['mishneh'],
    eye: _on(-470, 262, 46),
    target: _on(-620, 480, 0),
  ),
  const WalkStation(
    title: 'The house of Yahweh',
    parts: ['temple'],
    eye: V3(94, 100, 183),
    target: V3(-10, 39, 0),
    intro:
        '"And Hezekiah received the letter of the hand of the messengers, '
        'and read it: and Hezekiah went up into the house of Yahweh, and '
        'spread it before Yahweh" (2 Kings 19:14).',
  ),
  const WalkStation(
    title: 'The king’s house',
    parts: ['kingsHouse', 'forestHouse'],
    eye: V3(210, 15, 640),
    target: V3(40, -30, 420),
  ),
  WalkStation(
    title: 'Gihon',
    parts: ['gihon', 'cityOfDavid'],
    eye: _on(12, 550, 60),
    target: _on(24, 545, 6),
    intro:
        'The spring lies within massive stone walls. The main city wall runs uphill of the spring, beyond the remains of an older passage.',
  ),
  WalkStation(
    title: 'The conduit',
    parts: ['tunnel'],
    eye: _on(228, 582, 260),
    target: _on(-110, 671, 0),
    shown: {SolomonLayer.tunnel},
    intro:
        'Under the city of David from Gihon to the pool, about 533 metres: '
        'drawn as a line over its course.',
  ),
  WalkStation(
    title: 'Between the two walls',
    parts: ['pool', 'lowerPool'],
    eye: _on(-137, 1011, 70),
    target: _on(-174, 829, 0),
  ),
  const WalkStation(
    title: 'The mount of Olives',
    parts: ['olives', 'kidron'],
    eye: V3(1266, 58, -341),
    target: V3(-30, 10, 0),
  ),
  WalkStation(
    title: 'The valley of Hinnom',
    parts: ['hinnom'],
    eye: _on(-420, 1160, 20),
    target: _on(-185, 1027, 0),
  ),
  WalkStation(
    title: 'A lane on the western hill',
    parts: ['mishneh'],
    eye: _on(-510, 342, 4),
    target: _on(-510, 307, 5),
    intro:
        'An imagined walk among the houses of the second quarter. The course of this lane is unknown.',
  ),
];

final hezekiahModel = HezekiahCityModel._();

class HezekiahCityModel extends SolomonTempleModel {
  HezekiahCityModel._();

  @override
  String get id => 'hezekiah';
  @override
  String get title => 'Hezekiah’s Jerusalem';
  @override
  String get indexTitle => 'Jerusalem in Hezekiah’s day';
  @override
  String get summary =>
      'The city walled in over the western hill, the broad wall, Gihon’s '
      'water brought under the city to the pool, and the camp of the '
      'Assyrians before the wall (2 Kings 18–20; Isaiah 22, 36–37).';
  @override
  List<WalkPart> get parts => hezekiahParts;
  @override
  List<WalkStation> get stations => hezekiahStations;
  // The cloud and the fire belong to the dedication, not drawn here.
  @override
  List<WalkLayer> get layers =>
      SolomonLayer.values.where((l) => l != SolomonLayer.glory).toList();
  @override
  int get defaultHidden => SolomonLayer.tunnel.bit;
  @override
  double floorAt(double x, double z) => hezekiahSite.surface(x, z);
  @override
  Mesh buildMesh() => _build(this);

  @override
  String get about =>
      'Jerusalem when Sennacherib’s host came against it, from 2 Kings '
      '18–20, 2 Chronicles 29–32 and Isaiah 22 and 36–39, in cubits, drawn as '
      'royal cubits of about 52.5 cm. The house is Solomon’s; walk the temple '
      'of Solomon for its parts.\n\n'
      'Scripture names the works but not their places. Where it is silent '
      'the model follows what has been found, and each part says so:\n'
      '• The second quarter is the western hill, walled in where Josephus’s '
      'first wall later ran, with the broad wall where it was found.\n'
      '• The conduit is the tunnel from Gihon, whose inscription tells of '
      'its cutting; the pool is at its outlet, and the lower pool between '
      'the two walls below it.\n'
      '• The upper pool and the camp are placed on the north-west, which '
      'Josephus calls the camp of the Assyrians; the text does not place '
      'them.\n\n'
      'Tap a part to see what the text says and what it leaves open.';
}

// --- Building ---------------------------------------------------------------

// The water openings and the terraces around them share one footprint.
// Allow a full fine-grid diagonal outside each rim so every triangle
// intersecting the cut is level, including at the corners.
Flat _basin((double, double) centre, double hx, double hz) {
  final (x, z) = _model(centre.$1, centre.$2);
  return Flat(x - hx, z - hz, x + hx, z + hz, margin: 34, blend: 75);
}

final _upperBed = _basin(_upperPool, 22, 16);
final _springBed = _basin(_spring, 5, 6);

final _beds = [_upperBed, _springBed, _pit(_poolM), _pit(_lowerPoolM)];

final hezekiahSite = JerusalemSite(
  dx: solomonDx,
  dz: solomonDz,
  gridX: solomonGridX,
  gridZ: solomonGridZ,
  level: 740,
  fine: const (-1100, -800, 220, 1810),
  holes: [
    for (final f in _beds)
      [(f.x0, f.z0), (f.x1, f.z0), (f.x1, f.z1), (f.x0, f.z1)],
  ],
  flats: [const Flat(-150, -110, 220, 110, y: 0), palaceFlat, ..._beds],
);

/// Metres (x0, z0, x1, z1) of the pool at the tunnel's outlet and of the
/// lower pool.
const _poolM = (-224.4, 776.2, -201.6, 797.8);
const _lowerPoolM = (-198.0, 837.0, -128.0, 887.0);

Flat _pit((double, double, double, double) m) {
  final (x0, z0) = _model(m.$1, m.$2);
  final (x1, z1) = _model(m.$3, m.$4);
  return Flat(x0, z0, x1, z1, margin: 34, blend: 60);
}

(double, double) _model(double mx, double mz) =>
    (mx / cubitMetres - solomonDx, mz / cubitMetres - solomonDz);

/// The outer wall, from the broad wall's east end round by the north and
/// east and south and the western hill back to its west end, in metres.
const _aboveSpring = (-11.0, 545.0);
const _outerWall = [
  _wallEast,
  (-270.0, 105.0),
  (-200.0, -30.0),
  (-200.0, -190.0),
  (140.0, -190.0),
  (160.0, 60.0),
  (108.0, 315.0),
  _aboveSpring,
  (-19.0, 592.0),
  (-67.0, 775.0),
  (-133.0, 905.0),
  (-201.0, 948.0),
  (-320.0, 1010.0),
  (-620.0, 900.0),
  (-780.0, 600.0),
  (-830.0, 150.0),
  (-760.0, 48.0),
  _wallWest,
];

// Centre of the exposed remains in the Jewish Quarter. Only this point
// is fixed by the map. Continue the wall roughly 65 m around it.
final broadWallCentre = mountMetres(31.776083, 35.231889);
const _wallWest = (-408.0, 140.0), _wallEast = (-374.0, 196.0);
final _broadWall = [_wallWest, broadWallCentre, _wallEast];

/// The city of David's old wall on its west, inside the outer wall.
const _oldWall = [
  (-67.0, 775.0),
  (-136.0, 823.0),
  (-186.0, 826.0),
  (-239.0, 829.0),
  (-172.0, 616.0),
  (-156.0, 315.0),
  (-200.0, 40.0),
  (-200.0, -30.0),
];

/// The city of David within its old walls, and the second quarter.
const _davidOutline = [
  (-200.0, -190.0),
  (140.0, -190.0),
  (160.0, 60.0),
  (108.0, 315.0),
  _aboveSpring,
  (-19.0, 592.0),
  (-67.0, 775.0),
  (-136.0, 823.0),
  (-186.0, 826.0),
  (-239.0, 829.0),
  (-172.0, 616.0),
  (-156.0, 315.0),
  (-200.0, 40.0),
];
const _mishnehOutline = [
  (-200.0, -30.0),
  (-270.0, 105.0),
  _wallEast,
  _wallWest,
  (-760.0, 48.0),
  (-830.0, 150.0),
  (-780.0, 600.0),
  (-620.0, 900.0),
  (-320.0, 1010.0),
  (-241.0, 944.0),
  (-239.0, 829.0),
  (-172.0, 616.0),
  (-156.0, 315.0),
  (-200.0, 40.0),
];

const _lane = [(-510.0, 160.0), (-510.0, 770.0)];
const _springApproach = [_spring, (-4.0, 545.0)];

const _spring = (25.0, 545.0);

/// The tunnel's course from Gihon to the pool, in metres.
const _tunnel = [
  _spring,
  (-5.0, 520.0),
  (-40.0, 535.0),
  (-62.0, 590.0),
  (-8.0, 645.0),
  (-30.0, 712.0),
  (-88.0, 752.0),
  (-138.0, 776.0),
  (-178.0, 750.0),
  (-197.0, 792.0),
  (-213.0, 786.0),
];

/// The upper pool's middle, in metres.
const _upperPool = (-480.0, -320.0);

Mesh _build(WalkModel model) {
  final b = MeshBuilder();
  void part(String id, SolomonLayer layer, void Function() build) {
    b.scoped(() {
      b.part = model.partIndex(id);
      b.layer = layer.index;
      build();
    });
  }

  solomonGround(b, model, hezekiahSite);
  part('olives', SolomonLayer.city, () {
    hezekiahSite.olives(b, const (
      380,
      -1500,
      1150,
      900,
    ), where: (l) => l == Land.olives);
  });
  part('cityOfDavid', SolomonLayer.city, () {
    b.tex = Tex.ashlar;
    for (final h in hezekiahSite.blocks(
      _davidOutline,
      seed: 2,
      skip: (x, z) =>
          hezekiahSite.metres(x, z).$2 < 290 ||
          hezekiahSite.near(x, z, _oldWall, 14) ||
          hezekiahSite.near(x, z, _outerWall, 16) ||
          hezekiahSite.near(x, z, _springApproach, 32) ||
          hezekiahSite.metres(x, z).$2 > 755,
    )) {
      hezekiahSite.house(b, h, lampLayer: SolomonLayer.cityLamps.index);
    }
    b.color = 0xFFDCCDB0;
    hezekiahSite.wall(b, _oldWall, height: 14, noTower: const {0, 7});
  });
  part('mishneh', SolomonLayer.city, () {
    b.scoped(() {
      b
        ..ground = true
        ..tex = Tex.earth
        ..color = 0xFFD8C7A2;
      _strip(b, _lane, 10);
    });
    b.tex = Tex.ashlar;
    for (final h in hezekiahSite.blocks(
      _mishnehOutline,
      size: 31,
      lane: 7,
      courts: .32,
      seed: 9,
      skip: (x, z) =>
          hezekiahSite.near(x, z, _lane, 12) ||
          hezekiahSite.near(x, z, _broadWall, 52) ||
          hezekiahSite.near(x, z, _oldWall, 20) ||
          hezekiahSite.near(x, z, _outerWall, 20),
    )) {
      hezekiahSite.house(b, h, lampLayer: SolomonLayer.cityLamps.index);
    }
  });
  part('wall', SolomonLayer.city, () {
    b
      ..tex = Tex.ashlar
      ..color = 0xFFE4D8BE;
    hezekiahSite.wall(
      b,
      _outerWall,
      height: 18,
      noTower: {0, _outerWall.indexOf(_aboveSpring), _outerWall.length - 1},
    );
  });
  part('broadWall', SolomonLayer.city, () {
    // Broken room walls continue under the later masonry.
    final (x, z) = hezekiahSite.model(broadWallCentre.$1, broadWallCentre.$2);
    b
      ..tex = Tex.houseStone
      ..color = 0xFFBDA785;
    void footing(double dx, double dz, double hx, double hz, double rise) {
      final y = hezekiahSite.surface(x + dx, z + dz);
      hezekiahSite.groundedBox(
        b,
        V3(x + dx, y, z + dz),
        V3(hx, 0, 0),
        V3(0, 0, hz),
        y + rise,
      );
    }

    for (final dz in [-16.0, 0.0, 16.0]) {
      footing(0, dz, 24, .8, dz == 0 ? 2.4 : 1.7);
    }
    footing(-23, 0, .8, 16, 2);
    footing(23, -10, .8, 6, 1.6);
    footing(23, 8, .8, 8, 2.1);

    b
      ..tex = Tex.ashlar
      ..color = 0xFFE0D2B4;
    hezekiahSite.wall(
      b,
      _broadWall,
      height: 18,
      thickness: 7 / cubitMetres,
      towers: false,
    );
  });
  part('kingsHouse', SolomonLayer.city, () => buildKingsHouse(b));
  part('forestHouse', SolomonLayer.city, () => buildForestHouse(b));
  part('gihon', SolomonLayer.city, () => _gihon(b));
  part('pool', SolomonLayer.city, () => _pool(b, _poolM, 4));
  part('lowerPool', SolomonLayer.city, () => _pool(b, _lowerPoolM, 3));
  part('upperPool', SolomonLayer.city, () => _upper(b));
  part('tunnel', SolomonLayer.tunnel, () => _conduit(b..sunk = true));
  part('assyrianCamp', SolomonLayer.assyrians, () => _camp(b));
  buildSolomonTemple(b, model, partFor: (_) => 'temple');
  return b.build();
}

void _pool(MeshBuilder b, (double, double, double, double) m, int steps) {
  final (x0, z0) = _model(m.$1, m.$2);
  final (x1, z1) = _model(m.$3, m.$4);
  final y = hezekiahSite.height((x0 + x1) / 2, (z0 + z1) / 2);
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  JerusalemSite.steppedPool(
    b,
    x0,
    z0,
    x1,
    z1,
    y,
    steps: steps,
    run: 1.5,
    rise: .7,
    cut: true,
    water: TempleColor.water,
  );
}

/// A strip [width] cubits broad along [line] (metres), laid on the ground.
void _strip(MeshBuilder b, List<(double, double)> line, double width) {
  for (var i = 0; i + 1 < line.length; i++) {
    final (ax, az) = hezekiahSite.model(line[i].$1, line[i].$2);
    final (cx, cz) = hezekiahSite.model(line[i + 1].$1, line[i + 1].$2);
    final along = V3(cx - ax, 0, cz - az);
    final pieces = math.max(1, (along.length / 20).ceil());
    final half = along.cross(V3.up).unit * (width / 2);
    for (var k = 0; k < pieces; k++) {
      final p = V3(ax, 0, az) + along * (k / pieces);
      final q = V3(ax, 0, az) + along * ((k + 1) / pieces);
      V3 on(V3 v) => V3(v.x, hezekiahSite.surface(v.x, v.z) + .3, v.z);
      b.quad(
        on(p - half),
        on(p + half),
        on(q + half),
        on(q - half),
        normal: V3.up,
      );
    }
  }
}

void _conduit(MeshBuilder b) {
  b
    ..ground = true
    ..tex = Tex.solid
    ..color = 0xFF2F6FA8;
  _strip(b, _tunnel, 5);
}

void _gihon(MeshBuilder b) {
  final (x, z) = hezekiahSite.model(_spring.$1, _spring.$2);
  final y = hezekiahSite.surface(x, z);
  final f = _springBed;
  b
    ..tex = Tex.rock
    ..color = 0xFFBAA888;
  // A small opening into the spring, distinct from the filled rock-cut pool.
  JerusalemSite.steppedPool(
    b,
    f.x0,
    f.z0,
    f.x1,
    f.z1,
    y,
    steps: 1,
    run: .45,
    rise: 2,
    water: TempleColor.water,
    cut: true,
  );

  // Roughly 16 m across. Leave the west side open to the older passage.
  b
    ..tex = Tex.houseStone
    ..color = 0xFFC5B494;
  void masonry(double dx, double dz, double hx, double hz, double height) {
    final p = V3(x + dx, 0, z + dz);
    hezekiahSite.groundedBox(
      b,
      p,
      V3(hx, 0, 0),
      V3(0, 0, hz),
      hezekiahSite.surface(p.x, p.z) + height,
    );
  }

  masonry(11, 0, 4, 8, 22);
  for (final side in [-1.0, 1.0]) {
    masonry(0, side * 11.5, 15, 3.5, 22);
    masonry(-11, side * 6, 4, 2, 22);
    // The western end of the southern wall was largely missing.
    for (var i = 0; i < (side < 0 ? 4 : 2); i++) {
      masonry(-20 - i * 10.0, side * 6, 5, 2, 2.5 - i * .5);
    }
  }
}

void _upper(MeshBuilder b) {
  final (x, z) = hezekiahSite.model(_upperPool.$1, _upperPool.$2);
  final y = hezekiahSite.surface(x, z);
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  JerusalemSite.steppedPool(
    b,
    _upperBed.x0,
    _upperBed.z0,
    _upperBed.x1,
    _upperBed.z1,
    y + 1,
    steps: 3,
    run: 1.5,
    rise: .8,
    cut: true,
    water: TempleColor.water,
  );
  // A low rim, standing a cubit over the ground about it.
  for (final (a, c) in [
    (V3(x - 23, y - 1, z - 17), V3(x + 23, y + 1, z - 16)),
    (V3(x - 23, y - 1, z + 16), V3(x + 23, y + 1, z + 17)),
    (V3(x - 23, y - 1, z - 16), V3(x - 22, y + 1, z + 16)),
    (V3(x + 22, y - 1, z - 16), V3(x + 23, y + 1, z + 16)),
  ]) {
    b.box(a, c, cell: 10, open: const {'bottom'});
  }
  b.scoped(() {
    b.ground = true;
    // Its channel toward the city, and the highway of the fuller's field.
    b
      ..tex = Tex.solid
      ..color = 0xFF3F7AAE;
    _strip(b, const [
      (-480.0, -312.0),
      (-470.0, -230.0),
      (-440.0, -150.0),
      (-450.0, 0.0),
      (-460.0, 125.0),
    ], 2);
    b
      ..tex = Tex.earth
      ..color = 0xFFD8C7A2;
    _strip(b, const [
      (-760.0, -600.0),
      (-560.0, -380.0),
      (-505.0, -330.0),
      (-470.0, -180.0),
      (-460.0, -125.0),
      (-470.0, 0.0),
      (-480.0, 118.0),
    ], 10);
  });
}

double _hash(int i, int j, int seed) {
  var h = i * 374761393 + j * 668265263 + seed * 2246822519;
  h = (h ^ (h >> 13)) * 1274126177;
  h ^= h >> 16;
  return (h & 0xFFFFFF) / 0x1000000;
}

void _camp(MeshBuilder b) {
  // Keep the tents around the tour stop fixed across platforms.
  final (cx, cz) = hezekiahSite.model(-616, -673);
  _campFire(b, cx, cz);
  _tent(b, cx - 9, cz - 5, true, .3);
  _tent(b, cx + 9, cz - 6, false, .7);
  _tent(b, cx, cz - 16, true, .4);
  const step = 24.0;
  for (var i = 0; i < 26; i++) {
    for (var j = 0; j < 22; j++) {
      if (_hash(i, j, 3) < .45) continue;
      final mx = -1080 + (i + _hash(i, j, 4) * .6) * step;
      final mz = -1040 + (j + _hash(i, j, 5) * .6) * step;
      // Clear of the upper pool and the highway.
      if ((mx - _upperPool.$1).abs() < 70 && (mz - _upperPool.$2).abs() < 60) {
        continue;
      }
      if (mz > -400 || ((mx + 616).abs() < 14 && (mz + 673).abs() < 14)) {
        continue;
      }
      final (x, z) = hezekiahSite.model(mx, mz);
      final along = _hash(i, j, 6) < .5;
      _tent(b, x, z, along, _hash(i, j, 7));
      if (_hash(i, j, 8) < .12) _campFire(b, x + 8, z + 8);
    }
  }
}

void _campFire(MeshBuilder b, double x, double z) {
  final y = hezekiahSite.surface(x, z);
  b.scoped(() {
    b
      ..tex = Tex.wood
      ..color = 0xFF60412C;
    for (final side in [-1.0, 1.0]) {
      b.cylinder(
        V3(x - 1.4, y + .15, z + side * .7),
        V3(x + 1.4, y + .15, z + side * .7),
        .22,
        segments: 5,
      );
    }
    b
      ..emissive = true
      ..tex = Tex.solid
      ..color = TempleColor.ember;
    b.cylinder(
      V3(x, y - .2, z),
      V3(x + .15, y + 2.2, z),
      .7,
      r2: .05,
      segments: 5,
    );
    b.color = 0xFFFFD075;
    for (final side in [-1.0, 1.0]) {
      b.cylinder(
        V3(x + side * .54, y + .1, z + .2),
        V3(x + side * .8, y + 1.35 + side * .25, z + .1),
        .38,
        r2: .03,
        segments: 4,
      );
    }
  });
}

void _tent(MeshBuilder b, double x, double z, bool along, double shade) {
  final y = hezekiahSite.surface(x, z);
  final hx = along ? 5.0 : 3.5, hz = along ? 3.5 : 5.0, h = 4.0;
  b
    ..tex = Tex.solid
    ..color = shade < .5 ? 0xFFE6DCC6 : 0xFFCDBB9A;
  final c = V3(x, y - .5, z);
  if (along) {
    final r0 = c + V3(-hx, h, 0), r1 = c + V3(hx, h, 0);
    b.quad(
      c + V3(-hx, 0, hz),
      c + V3(hx, 0, hz),
      r1,
      r0,
      normal: V3(0, hx, h).unit,
    );
    b.quad(
      c + V3(hx, 0, -hz),
      c + V3(-hx, 0, -hz),
      r0,
      r1,
      normal: V3(0, hx, -h).unit,
    );
    b.tri(c + V3(hx, 0, hz), c + V3(hx, 0, -hz), r1, normal: const V3(1, 0, 0));
    b.tri(
      c + V3(-hx, 0, -hz),
      c + V3(-hx, 0, hz),
      r0,
      normal: const V3(-1, 0, 0),
    );
  } else {
    final r0 = c + V3(0, h, -hz), r1 = c + V3(0, h, hz);
    b.quad(
      c + V3(hx, 0, -hz),
      c + V3(hx, 0, hz),
      r1,
      r0,
      normal: V3(h, hz, 0).unit,
    );
    b.quad(
      c + V3(-hx, 0, hz),
      c + V3(-hx, 0, -hz),
      r0,
      r1,
      normal: V3(-h, hz, 0).unit,
    );
    b.tri(c + V3(-hx, 0, hz), c + V3(hx, 0, hz), r1, normal: const V3(0, 0, 1));
    b.tri(
      c + V3(hx, 0, -hz),
      c + V3(-hx, 0, -hz),
      r0,
      normal: const V3(0, 0, -1),
    );
  }
}

/// The length of the tunnel as drawn, in metres.
double tunnelMetres() {
  var total = 0.0;
  for (var i = 0; i + 1 < _tunnel.length; i++) {
    final dx = _tunnel[i + 1].$1 - _tunnel[i].$1;
    final dz = _tunnel[i + 1].$2 - _tunnel[i].$2;
    total += math.sqrt(dx * dx + dz * dz);
  }
  return total;
}
