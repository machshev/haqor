// The temple as Herod rebuilt it, the house of the gospels and Acts: the
// mount with its cloisters, the courts and gates, the holy house, and the
// tower of Antonia. Scripture names its parts but gives few measures, so
// the measures are Josephus's, a priest who served in it (Jewish War 5.5;
// Antiquities 15.11); where he is silent, the Mishnah's (Middot), written
// down later, or the walls of the mount that still stand. See
// doc/temples.md for the readings chosen.
//
// Layout, x east, z south, in cubits: the mount is drawn as a rectangle
// x −285…285, z −445…465, its top the level of the outer court (y 0), the
// ground about it at y −45. The sanctuary is built about [sanctuaryAt], the
// middle of the holy house's front.

import 'dart:math' as math;

import 'jerusalem.dart';
import 'fire.dart';
import 'herod_today.dart';
import 'priest.dart';
import 'scene.dart';
import 'tabernacle_model.dart' show HolyVessels;
import 'temple_common.dart';
import 'walk_model.dart';

/// The middle of the holy house's front, on the mount.
const sanctuaryAt = V3(_ox, 0, _oz);
const _ox = 0.0, _oz = -2.0;

/// The levels, as Ritmeyer draws them: the women's court at the mount's
/// level; the court of Israel and the priests six cubits up, by fifteen
/// steps from the women's court and by the terrace (חֵיל), twelve steps
/// of half a cubit, on its other three sides (Middot 2:3); and the house
/// up twelve more, its floor on the top of the rock, which rose three
/// fingers in the holy of holies (Yoma 5:2).
const terrace = 6.0, womenCourt = 0.0, innerCourt = 6.0, houseFloor = 12.0;
const _ground = -45.0;

// The mount's walls, their inner faces, and the cloisters' roofs.
const _px = 285.0, _pzN = -445.0, _pzS = 465.0, _pw = 5.0;
const _roofLow = 25.0, _roofTop = 27.0, _parapet = 29.0;

// The royal cloister: four rows (Antiquities 15.11.5), its aisles 30, 45
// and 30 feet broad, 50 and 100 feet high, as cubits.
const _row1 = 399.2, _row2 = 416.6, _row3 = 442.6, _row4 = 458.5;
const _columnTop = 15.7, _aisleRoof = 29.0, _naveRoof = 58.0;

enum HerodLayer implements WalkLayer {
  ground('Ground'),
  mount('Walls of the mount'),
  cloisters('Cloisters'),
  antonia('The tower of Antonia'),
  courts('Courts and gates'),
  altar('The altar'),
  house('The holy house'),

  /// The inside of the holy place and the holy of holies.
  within('Within the house', menu: false),

  /// The golden doors standing open within, drawn over the walls they lie
  /// against.
  doors('The doors within', menu: false),
  vessels('Lampstand, table, altar, veil'),

  /// What stands below the mount's top outside it, which the paving hides
  /// from on the mount ([RenderOptions.groundHides]).
  below('Below the mount', menu: false),
  city('The city'),

  /// The Mishnah's causeway over the Kidron (Parah 3:6), which Josephus and
  /// the remains do not give.
  causeway('The heifer causeway (unconfirmed)'),

  /// The mount as it is today (herod_today.dart).
  shrines('Domes and the mosque'),
  esplanade('The platform, its arcades and trees'),
  excavations('The excavations and the plaza'),
  oldCity('The old city');

  const HerodLayer(this.label, {this.menu = true});
  @override
  final String label;
  @override
  final bool menu;
  @override
  int get bit => 1 << index;
}

const _mt = ScripturePassage.matthew, _mk = ScripturePassage.mark;
const _lk = ScripturePassage.luke, _jn = ScripturePassage.john;
const _ac = ScripturePassage.acts;

const _war = 'Josephus, Jewish War';
const _ant = 'Josephus, Antiquities';
const _ritmeyer =
    'Leen Ritmeyer, The Quest: Revealing the Temple Mount in Jerusalem (2006)';

const herodParts = <WalkPart>[
  WalkPart(
    id: 'mount',
    name: 'The mount of the house',
    hebrew: 'הַר הַבַּיִת',
    transliteration: 'har habbayit',
    text:
        '"Forty and six years was this temple in building" (John 2:20). The '
        'disciples showed Jesus "what manner of stones and what buildings" '
        '(Mark 13:1), adorned with goodly stones and gifts (Luke 21:5); not '
        'one stone would be left upon another (Matthew 24:2). Josephus says '
        'Herod walled the hill about, the lowest courses rising 300 cubits '
        'in places, with stones of 40 cubits (War 5.5.1), and began it in '
        'his eighteenth year (Antiquities 15.11.1).',
    passages: [
      ScripturePassage(_jn, 2, 19, 21),
      ScripturePassage(_mk, 13, 1, 2),
      ScripturePassage(_lk, 21, 5, 6),
      ScripturePassage(_mt, 24, 1, 2),
    ],
    sources: [
      '$_war 5.5.1',
      '$_ant 15.11.1–3',
      'The walls of the mount that remain',
    ],
    notStated:
        'Its size. Josephus gives each side a furlong (Antiquities 15.11.3) '
        'and the courts six furlongs round with Antonia (War 5.5.2). It is '
        'drawn as a rectangle about the size of the walls that still stand, '
        '570 by 910 cubits (they run about 535 on the south, 600 on the '
        'north, 930 on the west and 888 on the east), forty-five cubits '
        'above the ground about it. The stones are drawn with the drafted '
        'margins seen in those walls.',
  ),
  WalkPart(
    id: 'southGates',
    name: 'The south gates and steps',
    hebrew: 'שַׁעֲרֵי חֻלְדָּה',
    transliteration: 'shaʿarei chuldah',
    text:
        'Two gates in the south wall, a double and a triple, about seventy '
        'metres apart, their sills some six metres above the street at the '
        'wall’s foot. The Mishnah names the south gates for Huldah (Middot '
        '1:3). Before the double gate broad steps go up from the street, '
        'thirty, broad and narrow by turns, some cut in the rock; they are '
        'still there, below the al-Aqsa mosque. Before the triple gate the '
        'steps are mostly gone. Ritual baths were found at their foot.',
    passages: [],
    sources: [
      'The south wall and the steps (Mazar’s excavations)',
      'Mishnah, Middot 1:3',
    ],
    notStated:
        'Josephus leaves the number of the south gates blank (Antiquities '
        '15.11.5). The gates are drawn where they are seen in the wall, the '
        'double gate as two doorways of eleven cubits and the triple as three '
        'of four metres. The steps before the triple gate are drawn thirty '
        'cubits broad; how broad they were is not known.',
  ),
  WalkPart(
    id: 'southPassages',
    name: 'The passages under the royal cloister',
    hebrew: 'מְבוֹאוֹת',
    transliteration: 'mevoʾot',
    text:
        'Within each south gate a vaulted hall, then a passage rising by '
        'steps under the royal cloister to the court. The double gate’s hall '
        'remains under the al-Aqsa mosque: four domes carried on a column in '
        'the middle, its passage two aisles side by side, about eighty '
        'metres long and thirteen broad, coming out north of the mosque. The '
        'triple gate’s passage now leads into the vaults called Solomon’s '
        'stables. The Mishnah says those coming in went in at the right and '
        'out at the left, but mourners the other way round (Middot 2:2).',
    passages: [],
    sources: [
      'The passages within the double and triple gates',
      'Mishnah, Middot 1:3; 2:2',
    ],
    notStated:
        'Whether the domes over the double gate’s hall are Herod’s or were '
        'rebuilt after: drawn as they are. The triple gate’s passage is '
        'drawn as the double’s, in three aisles. Where the passages came '
        'up into the court: drawn as open stairs north of the royal '
        'cloister, walled round.',
  ),
  WalkPart(
    id: 'robinsonsArch',
    name: 'The stair at the south-west corner',
    hebrew: 'מַעֲלוֹת',
    transliteration: 'maʿalot',
    text:
        'Of the four gates on the west (Antiquities 15.11.5), the last went '
        'down by many steps into the valley and up again to the city. Twelve '
        'metres from the south-west corner the springing of a great arch '
        'remains, fifteen metres across, with its pier over the street, four '
        'small shops in its foot. It carried a stair from the street up to '
        'the royal cloister, on vaults going down southward.',
    passages: [],
    sources: [
      '$_ant 15.11.5',
      'The arch at the south-west corner (Robinson 1838; Mazar)',
    ],
    notStated:
        'Its form above the springing: drawn as one span to the pier and a '
        'flight of ninety steps going down southward, ten cubits broad. Its '
        'height: the arch’s crown drawn seventeen metres over the street.',
  ),
  WalkPart(
    id: 'eastArch',
    name: 'The stair at the south-east',
    hebrew: 'מַעֲלוֹת',
    transliteration: 'maʿalot',
    text:
        'In the east wall, just south of the straight joint 32 metres from '
        'the south-east corner, the spring of an arch remains on its impost '
        'blocks, and above it the outline of a double doorway, now blocked. '
        'Ritmeyer reads it as Robinson’s arch in small on the east side: '
        'the arch carried a stair up from the road along the wall to the '
        'double doorway, which went in, not up to the court, but to the '
        'vaults that bore the mount’s south-east corner, Herod’s '
        'storerooms, where Solomon’s Stables are now.',
    passages: [],
    sources: [
      _ritmeyer,
      'L. and K. Ritmeyer, “Reconstructing Herod’s Temple Mount in '
          'Jerusalem”, Biblical Archaeology Review 15:6 (1989)',
    ],
    notStated:
        'Its size: the arch drawn seven metres across, the doorway’s sill '
        'at the floor of the vaults, twelve and a half metres under the '
        'court, and the stair going down southward along the wall to the '
        'road, ten cubits broad, as Robinson’s. What lies within the '
        'doorway: left dark.',
  ),
  WalkPart(
    id: 'wilsonsArch',
    name: 'The bridge on the west',
    hebrew: 'γέφυρα',
    transliteration: 'gephura',
    text:
        'The first of the gates on the west went over the valley to the '
        'king’s palace (Antiquities 15.11.5): a bridge joining the temple to '
        'the upper city, where Titus stood to speak to the Jews (War '
        '6.6.2). Its first arch, under the street of the chain, remains '
        'whole, thirteen metres across, its crown twenty-two metres above '
        'the rock.',
    passages: [],
    sources: [
      '$_ant 15.11.5',
      '$_war 6.6.2; 6.8.1',
      'Wilson’s arch (Wilson 1864)',
      'Regev, Uziel and others, “Radiocarbon dating and microarchaeology '
          'untangle the history of Jerusalem’s Temple Mount” (PLOS ONE 2020)',
      'Onn, Weksler-Bdolah and Bar-Nathan, the great causeway (2011)',
    ],
    notStated:
        'Its arches beyond the first. Mortar from Wilson’s arch dates the '
        'first bridge, seven and a half metres broad, to about 20 BC–AD 20, '
        'and its widening to nearly fifteen to AD 30–60 (Regev, Uziel and '
        'others 2020): drawn as first built. The rows of vaults that carry '
        'the street west of the arch today were built after the city fell; '
        'before, a massive wall across the valley carried the way (Onn and '
        'Weksler-Bdolah), so beyond the one arch it is drawn solid until the '
        'ground of the upper city comes up to it. The lower aqueduct from '
        'Solomon’s pools came into the temple over it; its channel is not '
        'drawn.',
  ),
  WalkPart(
    id: 'westGates',
    name: 'The gates to the suburbs',
    hebrew: 'שַׁעַר קִיפּוֹנוֹס',
    transliteration: 'shaʿar qiponos',
    text:
        'Two of the gates on the west led to the suburbs (Antiquities '
        '15.11.5). Two gates at the street’s level remain in the west wall: '
        'Barclay’s, below the Mughrabi gate, its lintel seven metres long, '
        'reached from the street by a stair; and Warren’s, further north, '
        'whose passage, six metres broad, now holds water. From each a '
        'passage went in and up to the court. The Mishnah names one gate on '
        'the west, Kiponus (Middot 1:3).',
    passages: [],
    sources: [
      '$_ant 15.11.5',
      'Barclay’s and Warren’s gates',
      'Mishnah, Middot 1:3',
    ],
    notStated:
        'Which of them is Kiponus, and how their passages went up: drawn '
        'straight in and up by steps to the court. Warren’s gate is drawn '
        'about forty metres north of the bridge.',
  ),
  WalkPart(
    id: 'westStreet',
    name: 'The street under the west wall',
    hebrew: 'רְחוֹב',
    transliteration: 'rechov',
    text:
        'A paved street ran along the foot of the west and south walls, over '
        'a drain, with shops along it. On it lie the great stones thrown '
        'down from the walls when the city fell (Matthew 24:2).',
    passages: [ScripturePassage(_mt, 24, 1, 2)],
    sources: ['The street at the walls’ foot (Mazar; Reich and Shukron)'],
    notStated:
        'Its breadth: drawn twenty cubits (about eight and a half metres '
        'between its kerbs were found by Robinson’s arch). The shops along '
        'its west side are drawn as a row, each about three metres square as '
        'those found. Whether its paving was finished when Jesus taught here '
        'is not known: the latest coin beneath it is of Pilate, and Reich '
        'and Billig put the paving in the last generation before the city '
        'fell.',
  ),
  WalkPart(
    id: 'royalStoa',
    name: 'The royal cloister',
    hebrew: 'βασίλειος στοά',
    transliteration: 'basileios stoa',
    text:
        'Along the south, from the east valley to the west: 162 pillars in '
        'four rows, the fourth built into the wall, each so thick three men '
        'with arms stretched out could just compass it, 27 feet high, with '
        'Corinthian heads. Three walks, the two side ones 30 feet broad and '
        '50 high, the middle one half as broad again and twice as high, '
        'with roofs of carved wood (Antiquities 15.11.5). Here the sellers '
        'and the money changers may have sat (Matthew 21:12; John 2:14).',
    passages: [
      ScripturePassage(_mt, 21, 12, 13),
      ScripturePassage(_jn, 2, 13, 16),
    ],
    sources: ['$_ant 15.11.5'],
    notStated:
        'How the 162 pillars fall in the rows (drawn 41, 40, 41 and 40); '
        'the walls above the pillars; and the windows of the middle walk. '
        'Where in the outer court the sellers sat is not said. The apse at '
        'the east end of the middle walk, with the Sanhedrin’s seats, is '
        'Ritmeyer’s: the Talmud says the Sanhedrin left the chamber of hewn '
        'stone for the "shops" on the mount forty years before the house '
        'fell (Shabbat 15a).',
  ),
  WalkPart(
    id: 'pinnacle',
    name: 'The pinnacle of the temple',
    hebrew: 'τὸ πτερύγιον τοῦ ἱεροῦ',
    transliteration: 'to pterygion tou hierou',
    text:
        'The false accuser, the delegation of the leaders who would have '
        'made him their king, set Jesus on the pinnacle of the temple: '
        '"cast yourself down" (Matthew 4:5–6; Luke 4:9). From the top of the royal '
        'cloister, Josephus says, one looking down into the valley would be '
        'giddy, the sight not reaching the bottom (Antiquities 15.11.5). At '
        'the south-west corner, over the busiest crossing of the city’s '
        'streets, a priest stood to blow the trumpet that began and ended '
        'the sabbath (War 4.9.12). Hegesippus has James set on the pinnacle '
        'so that all the people gathered below could hear him (in Eusebius, '
        'Church History 2.23).',
    passages: [ScripturePassage(_mt, 4, 5, 7), ScripturePassage(_lk, 4, 9, 12)],
    sources: [
      '$_ant 15.11.5',
      '$_war 4.9.12',
      _ritmeyer,
      'Hegesippus, in Eusebius, Church History 2.23',
    ],
    notStated:
        'Which corner, and its form. The word is "the little wing": an edge '
        'or corner of the building, not a spire. Drawn as the south-west '
        'corner of the royal cloister’s roof with its parapet, the place '
        'of trumpeting, which Ritmeyer (and Mazar, as he tells) thought the '
        'likelier, since far more people passed below it; he puts its top '
        'about fifteen metres above the court and some forty above the '
        'street. A like tower is drawn at the south-east corner, where '
        'later tradition puts the pinnacle (the Bordeaux pilgrim, AD 333) '
        'and the drop into the Kidron is greatest; Matthew and Luke do not '
        'say.',
  ),
  WalkPart(
    id: 'trumpetingStone',
    name: 'The place of trumpeting',
    hebrew: 'לְבֵית הַתְּקִיעָה',
    transliteration: 'leveit hatteqiʿah',
    text:
        'The corner stone of the parapet at the mount’s south-west, found '
        'in 1968 lying on the street at the corner’s foot, the first stone '
        'thrown down from the top and under all the rest. Cut on it is "to '
        'the place of trumpeting, to…", and there the stone is broken. '
        'Josephus tells of the place "where it was the custom for one of '
        'the priests to stand and to give notice, by sound of trumpet, in '
        'the afternoon of the approach, and on the following evening of the '
        'close, of every seventh day" (War 4.9.12). "There shall not be '
        'left here one stone upon another, that shall not be thrown down" '
        '(Matthew 24:2).',
    passages: [
      ScripturePassage(_mt, 24, 1, 2),
      ScripturePassage(ScripturePassage.numbers, 10, 10),
    ],
    sources: [
      '$_war 4.9.12',
      'B. Mazar’s excavations at the south-west corner, 1968',
      _ritmeyer,
    ],
    notStated:
        'How the writing ended: "to proclaim" (Ben-Hayyim, and Ritmeyer), '
        '"for the priest" (Mazar), "toward the temple" (Yadin) or "to '
        'divide" the holy from the common (Demsky). The piece with the '
        'writing is 86 centimetres long; the whole stone about 2.4 metres '
        'long and a metre high. A niche is cut in its inner side on the '
        'south, with the writing over it (Ritmeyer); the niche’s size is '
        'not published, and it is drawn a metre wide with the priest '
        'standing before it. The writing is drawn as strokes.',
  ),
  WalkPart(
    id: 'trumpetStair',
    name: 'The stair to the place of trumpeting',
    hebrew: 'מְסִבָּה',
    transliteration: 'mesibbah',
    text:
        'The priest who sounded the sabbath in and out stood on the wall’s '
        'top at the mount’s south-west corner, over the roof of the royal '
        'cloister (Josephus, War 4.9.12), some thirty cubits above the '
        'court. He went up from the court. The holy house had such a way '
        'of its own: a winding stair (mesibbah) went up from its '
        'north-east corner to the roofs of its chambers (Middot 4:5), as '
        'Solomon’s house had winding stairs to its upper chambers (1 Kings '
        '6:8).',
    passages: [
      ScripturePassage(ScripturePassage.kings1, 6, 8),
      ScripturePassage(ScripturePassage.numbers, 10, 10),
    ],
    sources: ['$_war 4.9.12', 'Mishnah, Middot 4:5'],
    notStated:
        'How the priest went up. No source tells it, and nothing of the '
        'cloister’s roof remains. The roofs of the other cloisters do not '
        'lead there: the royal cloister’s middle walk stands twice as high '
        'as its side walks and shuts the corner off from the north. A '
        'stair is drawn within the cloister itself, in the west end of '
        'its south walk between the mount’s wall and the first pillar: '
        'five flights of twelve steps turning about a spine wall, its '
        'door on the walk, coming up through the roof to the wall’s top '
        'at the corner.',
  ),
  WalkPart(
    id: 'solomonsPorch',
    name: 'Solomon’s porch',
    hebrew: 'στοὰ Σολομῶνος',
    transliteration: 'stoa Solomōnos',
    text:
        'Jesus walked in the temple in Solomon’s porch in winter (John '
        '10:23); the people ran together there to Peter and John (Acts '
        '3:11), and the disciples met there with one accord (5:12). '
        'Josephus counts the east cloister as the old work of the kings, '
        'over the valley (Antiquities 15.11.3). Ritmeyer takes it as the '
        'colonnade the Hasmoneans left on the east wall of the old square '
        'of five hundred cubits, lower than Herod’s cloisters, which met it '
        'north and south: Herod kept it as it was.',
    passages: [
      ScripturePassage(_jn, 10, 22, 24),
      ScripturePassage(_ac, 3, 11),
      ScripturePassage(_ac, 5, 12),
    ],
    sources: ['$_ant 15.11.3', '$_war 5.5.1', _ritmeyer],
    notStated:
        'That the east cloister is the one Luke and John name: Josephus '
        'ties the east side to the old kings, and John and Luke give the '
        'name without its place. Its height: drawn with columns of six '
        'metres, the length of the old square’s east wall, as Ritmeyer '
        'suggests.',
  ),
  WalkPart(
    id: 'eastGate',
    name: 'The east gate',
    hebrew: 'שַׁעַר שׁוּשַׁן',
    transliteration: 'shaʿar shushan',
    text:
        'The Mishnah names one gate of the mount on the east, with the '
        'palace of Shushan portrayed on it. By it the priest who burned the '
        'red heifer went out to the mount of Olives (Middot 1:3). The east '
        'wall was kept low, so that from there he could look into the '
        'doorway of the house (2:4). The golden gate stands on the spot '
        'today, walled up, with an older arched gate seen beneath it in '
        '1969.',
    passages: [],
    sources: [
      'Mishnah, Middot 1:3; 2:3–4',
      'The golden gate and the arch beneath it',
    ],
    notStated:
        'Its place and size. Drawn where the golden gate stands, on the '
        'remains beneath it, ten cubits broad and twenty high, as the '
        'Mishnah gives every gate but Nicanor’s (Middot 2:3). The golden '
        'gate itself was built after the temple fell. The east wall is '
        'drawn at the cloister’s height, not lower.',
  ),
  WalkPart(
    id: 'cloisters',
    name: 'The cloisters',
    hebrew: 'στοαὶ διπλαῖ',
    transliteration: 'stoai diplai',
    text:
        'All the cloisters were double, their pillars twenty-five cubits '
        'high, each a single stone of white marble, their roofs of carved '
        'cedar; thirty cubits broad (War 5.5.2).',
    passages: [ScripturePassage(_jn, 10, 23)],
    sources: ['$_war 5.5.2'],
    notStated:
        'How far apart the pillars stood, and how thick: drawn fourteen '
        'cubits apart.',
  ),
  WalkPart(
    id: 'courtGentiles',
    name: 'The court without',
    hebrew: 'ἡ αὐλὴ ἡ ἔξωθεν',
    transliteration: 'hē aulē hē exōthen',
    text:
        '"The court which is without the temple leave out, and measure it '
        'not; for it is given to the Gentiles" (Revelation 11:2). The open '
        'courts were laid with stones of all sorts (War 5.5.2).',
    passages: [
      ScripturePassage(ScripturePassage.revelation, 11, 1, 2),
      ScripturePassage(_mk, 11, 15, 17),
    ],
    sources: ['$_war 5.5.2'],
  ),
  WalkPart(
    id: 'soreg',
    name: 'The middle wall of partition',
    hebrew: 'τὸ μεσότοιχον τοῦ φραγμοῦ',
    transliteration: 'to mesotoichon tou phragmou',
    text:
        'A partition of stone three cubits high, finely made, with pillars '
        'on it at equal distances declaring, some in Greek and some in '
        'Latin, that no foreigner should go within the sanctuary (War '
        '5.5.2), on pain of death (Antiquities 15.11.5). Paul was seized '
        'when it was thought he had brought Greeks within (Acts 21:28–29); '
        'Christ "has broken down the middle wall of partition" (Ephesians '
        '2:14). A Greek stone of the warning was found in 1871, a piece of '
        'another in 1935; their words are drawn on the pillars.',
    passages: [
      ScripturePassage(ScripturePassage.ephesians, 2, 13, 16),
      ScripturePassage(_ac, 21, 27, 30),
    ],
    sources: ['$_war 5.5.2', '$_ant 15.11.5', 'The warning stones'],
    notStated:
        'Where it ran: drawn at the foot of the terrace’s steps and round '
        'the women’s court, open before each gate.',
  ),
  WalkPart(
    id: 'terrace',
    name: 'The steps and the terrace',
    hebrew: 'חֵיל',
    transliteration: 'cheil',
    text:
        'Within the partition, a level ten cubits broad on the south, west '
        'and north of the inner court, gone up to by twelve steps, each half '
        'a cubit high and half a cubit deep (Middot 2:3); on it the rabbis '
        'taught, and there Ritmeyer sets Jesus at twelve, hearing them and '
        'asking them questions (Luke 2:46). The women’s court on the east '
        'stood on the mount’s level.',
    passages: [
      ScripturePassage(_lk, 2, 41, 52),
      ScripturePassage(ScripturePassage.psalms, 48, 13, 14),
    ],
    sources: ['Mishnah, Middot 2:3', '$_war 5.5.2', _ritmeyer],
    notStated:
        'Josephus gives fourteen steps, and five more to the gates; drawn '
        'as the Mishnah and Ritmeyer give them.',
  ),
  WalkPart(
    id: 'courtWomen',
    name: 'The court of the women',
    hebrew: 'עֶזְרַת נָשִׁים',
    transliteration: 'ʿezrat nashim',
    text:
        'Before the inner court on the east, walled off for the women, who '
        'went no further; with its own gates on the north and south and a '
        'great gate on the east (War 5.5.2). Jesus sat over against the '
        'treasury and saw the widow cast in her two mites (Mark 12:41–44); '
        'he spoke "in the treasury, as he taught in the temple" (John '
        '8:20). Anna "departed not from the temple" (Luke 2:37).',
    passages: [
      ScripturePassage(_mk, 12, 41, 44),
      ScripturePassage(_lk, 21, 1, 4),
      ScripturePassage(_jn, 8, 20),
      ScripturePassage(_lk, 2, 36, 38),
    ],
    sources: ['$_war 5.5.2', 'Mishnah, Middot 2:5', _ritmeyer],
    notStated:
        'Its size: drawn 135 cubits square, as the Mishnah gives it (Middot '
        '2:5). Its level: the mount’s, as Ritmeyer draws it, the court of '
        'Israel six cubits above it; Josephus has steps up to its gates. '
        'Its cloisters and the treasury’s chests are not drawn.',
  ),
  WalkPart(
    id: 'gates',
    name: 'The gates of the inner courts',
    hebrew: 'שְׁעָרִים',
    transliteration: 'sheʿarim',
    text:
        'Four gates on the north and four on the south, and two on the east '
        '(War 5.5.2); nine overlaid with gold and silver, posts and lintels '
        'too. Each had two doors, thirty cubits high and fifteen broad, and '
        'within it rooms thirty cubits square, rising like towers above '
        'forty cubits (5.5.3). The gatekeepers shut them when Paul was '
        'dragged out (Acts 21:30).',
    passages: [ScripturePassage(_ac, 21, 30)],
    sources: ['$_war 5.5.2–3', '$_ant 15.11.5'],
    notStated:
        'Their places. Antiquities gives three on the north and three on '
        'the south of the inner court (15.11.5); with the women’s court’s '
        'own, that is War’s four. The gate houses are drawn twenty cubits '
        'deep, not thirty, to fit the courts as the Mishnah measures them.',
  ),
  WalkPart(
    id: 'corinthianGate',
    name: 'The Corinthian gate',
    hebrew: 'שַׁעַר נִקָנוֹר',
    transliteration: 'shaʿar niqanor',
    text:
        'One gate, outside the holy house, was of Corinthian bronze and far '
        'exceeded those plated with silver and gold: fifty cubits high, its '
        'doors forty, on the east over against the gate of the house; '
        'fifteen steps led up to it from the women’s court (War 5.5.3), '
        'semicircular, where the Levites sang the fifteen songs of degrees '
        '(Psalms 120–134; Middot 2:5). Under the court of Israel, either '
        'side of them, were chambers opening to the women’s court where the '
        'Levites kept their instruments (Middot 2:6). '
        'Peter and John healed the lame man laid daily "at the gate of the '
        'temple which is called Beautiful" (Acts 3:2, 10).',
    passages: [ScripturePassage(_ac, 3, 1, 10)],
    sources: ['$_war 5.5.3', 'Mishnah, Middot 1:4; 2:3, 5, 6', _ritmeyer],
    notStated:
        'Whether this is Luke’s gate Beautiful: Luke does not say which '
        'gate it was. The Mishnah calls this gate Nicanor’s. Its breadth '
        'is not given: drawn twenty.',
  ),
  WalkPart(
    id: 'innerCourt',
    name: 'The court of Israel and of the priests',
    hebrew: 'עֲזָרָה',
    transliteration: 'ʿazarah',
    text:
        'Foursquare, its buildings forty cubits high without and twenty-five '
        'within (War 5.5.2). About the house and the altar ran a low wall of '
        'fine stone, a cubit high, keeping the people from the priests '
        '(5.5.6). Zacharias went in from here to burn incense while the '
        'people prayed without (Luke 1:9–10).',
    passages: [
      ScripturePassage(_lk, 1, 8, 10),
      ScripturePassage(_lk, 18, 10, 13),
    ],
    sources: ['$_war 5.5.2', '$_war 5.5.6', 'Mishnah, Middot 2:6; 5:1'],
    notStated:
        'Its size: drawn 187 by 135 cubits, as the Mishnah gives it (Middot '
        '5:1): eleven behind the house, the house a hundred, twenty-two to '
        'the altar, the altar thirty-two, then eleven for the priests and '
        'eleven for Israel. Where the low wall ran: drawn between those '
        'two, across the court.',
  ),
  WalkPart(
    id: 'altar',
    name: 'The altar',
    hebrew: 'מִזְבֵּחַ',
    transliteration: 'mizbeach',
    text:
        'Foursquare, with horn-like corners, gone up to by a gentle slope; '
        'made without any iron tool (War 5.5.6; Exodus 20:25). Zacharias was slain "between '
        'the temple and the altar" (Matthew 23:35).',
    passages: [
      ScripturePassage(_mt, 23, 18, 20),
      ScripturePassage(_mt, 23, 35),
      ScripturePassage(_mt, 5, 23, 24),
    ],
    sources: ['$_war 5.5.6', 'Mishnah, Middot 3:1–4'],
    notStated:
        'Its size. Josephus gives fifty square and fifteen high; the '
        'Mishnah thirty-two square at the foot, going in at one cubit, six '
        'and nine, with horns a cubit high, and a slope thirty-two long and '
        'sixteen broad on the south (Middot 3:1, 3). The Mishnah’s is '
        'drawn: with Josephus’s, the courts do not fit between the rock and '
        'the east cloister.',
  ),
  WalkPart(
    id: 'torches',
    name: 'Fires and lamps by night',
    hebrew: 'אֲבוּקָה',
    transliteration: 'avuqah',
    text:
        'Before dawn the priests went round the court in two companies '
        'with lighted torches in their hands, to see that all was in its '
        'place (Mishnah, Tamid 1:3). The fire on the altar was never to go '
        'out (Leviticus 6:13). Those who came for Jesus to the garden came '
        '"with lanterns and torches and weapons" (John 18:3), and in the '
        'high priest’s court the servants "had made a fire of coals, for '
        'it was cold" (John 18:18).',
    passages: [ScripturePassage(_jn, 18, 3), ScripturePassage(_jn, 18, 18)],
    sources: ['Mishnah, Tamid 1:3'],
    notStated:
        'Standing lights. None is told of, in the courts or the city. '
        'They are drawn by night only, to see by, where the guided way '
        'stops: bowls of fire on posts in the courts, the cloisters, the '
        'streets and by the pools; torches in brackets on the walls of '
        'the gates’ passages and of the stair to the place of trumpeting; '
        'braziers of coals on the pinnacles, on Antonia’s towers, before '
        'the palace, at the tombs and in the garden; oil lamps on stands '
        'in the Sanhedrin’s apse. Each is put out with the layer it stands '
        'by.',
  ),
  WalkPart(
    id: 'house',
    name: 'The holy house',
    hebrew: 'ναός',
    transliteration: 'naos',
    text:
        'Up twelve steps; its front as high as it was broad, a hundred '
        'cubits, the back forty narrower, the front standing out twenty on '
        'each side like shoulders (War 5.5.4). Its front was covered with '
        'plates of gold, so that at sunrise it threw back a fiery splendour, '
        'and from afar it looked like a mountain covered with snow, where '
        'it was not gold it was so white; on its top were sharp spikes of '
        'gold so that no bird should settle (5.5.6). Its length was a '
        'hundred cubits (Antiquities 15.11.3).',
    passages: [
      ScripturePassage(_jn, 2, 19, 21),
      ScripturePassage(_mt, 23, 16, 17),
    ],
    sources: ['$_war 5.5.4–6', '$_ant 15.11.3'],
    notStated:
        'The thickness of its walls and the side chambers’ measures: the '
        'lower part is drawn sixty broad (twenty within) and the upper part '
        'thirty-two, the "narrower" upper house (War 5.5.5). The spikes are '
        'drawn along the front.',
  ),
  WalkPart(
    id: 'porch',
    name: 'The porch',
    hebrew: 'הָאוּלָם',
    transliteration: 'haʾulam',
    text:
        'Its first gate was seventy cubits high and twenty-five broad, with '
        'no doors, showing heaven open to all; all its face was gilded. '
        'Within, the first part was ninety cubits high, fifty long and '
        'twenty through (War 5.5.4).',
    passages: [ScripturePassage(_jn, 2, 19, 21)],
    sources: ['$_war 5.5.4'],
  ),
  WalkPart(
    id: 'vine',
    name: 'The golden vine',
    hebrew: 'גֶּפֶן זָהָב',
    transliteration: 'gefen zahav',
    text:
        'Over the gate of the house, golden vines, with clusters of grapes '
        'hanging as tall as a man (War 5.5.4). "I am the true vine" (John '
        '15:1).',
    passages: [
      ScripturePassage(_jn, 15, 1, 5),
      ScripturePassage(ScripturePassage.psalms, 80, 9, 12),
    ],
    sources: ['$_war 5.5.4', '$_ant 15.11.3', 'Mishnah, Middot 3:8'],
    notStated: 'Its size: drawn across the wall above the doors.',
  ),
  WalkPart(
    id: 'curtain',
    name: 'The curtain before the doors',
    hebrew: 'καταπέτασμα',
    transliteration: 'katapetasma',
    text:
        'The doors of the house were golden, fifty-five cubits high and '
        'sixteen broad. Before them hung a curtain of the same size, a '
        'Babylonian curtain of blue, fine linen, scarlet and purple, '
        'embroidered with all that was mystical in the heavens (War 5.5.4).',
    passages: [ScripturePassage(ScripturePassage.hebrews, 9, 2, 3)],
    sources: ['$_war 5.5.4'],
    notStated: 'How the heavens were worked on it: drawn as stars.',
  ),
  WalkPart(
    id: 'holyPlace',
    name: 'The holy place',
    hebrew: 'הַהֵיכָל',
    transliteration: 'haheikhal',
    text:
        'The lower part of the house was sixty cubits high, sixty long and '
        'twenty broad; the first forty, the holy place, held the lampstand, '
        'the table and the altar of incense (War 5.5.5). Side rooms of three '
        'storeys stood about it; the upper house had none (5.5.5).',
    passages: [
      ScripturePassage(ScripturePassage.hebrews, 9, 2, 6),
      ScripturePassage(_lk, 1, 8, 9),
    ],
    sources: ['$_war 5.5.5'],
    notStated:
        'How the walls within were finished: drawn gilded. The golden doors '
        'are drawn standing open within.',
  ),
  WalkPart(
    id: 'lampstand',
    name: 'The lampstand',
    hebrew: 'מְנוֹרָה',
    transliteration: 'menorah',
    text:
        'With seven lamps (War 5.5.5); carried in Titus’s triumph and '
        'carved on his arch at Rome (7.5.5).',
    passages: [ScripturePassage(ScripturePassage.hebrews, 9, 2)],
    sources: ['$_war 5.5.5', '$_war 7.5.5'],
    notStated: 'Its form: drawn as the tabernacle’s.',
  ),
  WalkPart(
    id: 'table',
    name: 'The table',
    hebrew: 'שֻׁלְחָן',
    transliteration: 'shulchan',
    text:
        'With twelve loaves (War 5.5.5): the showbread David ate (Matthew '
        '12:3–4).',
    passages: [
      ScripturePassage(ScripturePassage.hebrews, 9, 2),
      ScripturePassage(_mt, 12, 3, 4),
    ],
    sources: ['$_war 5.5.5'],
    notStated: 'Its form: drawn as the tabernacle’s.',
  ),
  WalkPart(
    id: 'incenseAltar',
    name: 'The altar of incense',
    hebrew: 'מִזְבַּח הַקְּטֹרֶת',
    transliteration: 'mizbach haqqetoret',
    text:
        'With thirteen kinds of spices (War 5.5.5). An angel stood on the '
        'right side of it when Zacharias burned incense (Luke 1:11).',
    passages: [ScripturePassage(_lk, 1, 8, 13)],
    sources: ['$_war 5.5.5'],
    notStated: 'Its form: drawn as the tabernacle’s, before the veil.',
  ),
  WalkPart(
    id: 'veil',
    name: 'The veil',
    hebrew: 'τὸ καταπέτασμα',
    transliteration: 'to katapetasma',
    text:
        'A veil parted the inmost twenty cubits from the holy place (War '
        '5.5.5). When Jesus yielded up his spirit, "the veil of the temple '
        'was rent in twain from the top to the bottom" (Matthew 27:51; Mark '
        '15:38; Luke 23:45): the new and living way "through the veil, that '
        'is to say, his flesh" (Hebrews 10:20).',
    passages: [
      ScripturePassage(_mt, 27, 50, 51),
      ScripturePassage(_mk, 15, 37, 38),
      ScripturePassage(_lk, 23, 45, 46),
      ScripturePassage(ScripturePassage.hebrews, 10, 19, 22),
    ],
    sources: ['$_war 5.5.5'],
    notStated:
        'Its colours: drawn as the curtain before the doors, in bands. The '
        'Mishnah has two curtains here a cubit apart (Middot 4:7); Josephus '
        'one.',
  ),
  WalkPart(
    id: 'holyOfHolies',
    name: 'The holy of holies',
    hebrew: 'קֹדֶשׁ הַקֳּדָשִׁים',
    transliteration: 'qodesh haqqodashim',
    text:
        'Twenty cubits, parted by the veil; nothing at all was in it, and '
        'none might go in nor look in (War 5.5.5). "Into the second went the '
        'high priest alone once every year, not without blood" (Hebrews '
        '9:7); Christ entered "into heaven itself" (9:24). From the ark’s '
        'removal a stone stood there, three fingers above the floor, called '
        'the stone of foundation, on which the high priest set the censer '
        '(Yoma 5:2). It is the top of the rock under the Dome of the Rock: '
        'Ritmeyer finds the room’s back wall against the rock’s western '
        'scarp, its south wall in a trench cut along the rock’s south end, '
        'and in the middle of the room a flat cut a cubit and a half by two '
        'and a half, the ark’s own size, where the ark had stood.',
    passages: [
      ScripturePassage(ScripturePassage.hebrews, 9, 3, 12),
      ScripturePassage(ScripturePassage.hebrews, 9, 24),
    ],
    sources: ['$_war 5.5.5', 'Mishnah, Yoma 5:2', _ritmeyer],
    notStated: 'The rock’s outline within the room: drawn roughly.',
  ),
  WalkPart(
    id: 'antonia',
    name: 'The castle: Antonia',
    hebrew: 'παρεμβολή',
    transliteration: 'parembolē',
    text:
        'At the corner of the west and north cloisters, on a rock fifty '
        'cubits high, its tower forty; four towers at its corners, three '
        'fifty high and the south-east one seventy, from which the whole '
        'temple could be seen; with passages down to both cloisters, by '
        'which the soldiers came down at the feasts (War 5.5.8). The chief '
        'captain ran down to Paul, and Paul spoke to the people from the '
        'stairs (Acts 21:31–40).',
    passages: [
      ScripturePassage(_ac, 21, 31, 40),
      ScripturePassage(_ac, 22, 24),
      ScripturePassage(_ac, 23, 10),
    ],
    sources: ['$_war 5.5.8', '$_ant 15.11.4', _ritmeyer],
    notStated:
        'Its plan. What is left is the rock scarp at the mount’s north-west, '
        'with the sockets of its beams: drawn on that plateau, 120 metres '
        'by 45, as Ritmeyer finds it. Josephus gives the rest: the rock '
        'faced from its foot with smooth slabs, a breastwork of three '
        'cubits, and within "all kinds of rooms", courts, baths and broad '
        'spaces for the soldiers, so one court with a cloister is drawn in '
        'its midst; the stairs down from the north cloister’s roof. The '
        'pavement shown as Pilate’s under the convent north of it is of '
        'Hadrian’s day. The soldiers’ camp on the rock north of it is not '
        'drawn.',
  ),
  WalkPart(
    id: 'struthion',
    name: 'The pool Struthion',
    hebrew: 'Στρουθίον',
    transliteration: 'Strouthion',
    text:
        'When Titus raised his banks against Antonia, one was "at the middle '
        'of the pool called Struthion" (War 5.11.4). It lies north-west of '
        'the castle, cut in the rock of its moat, 52 metres by 14 and five '
        'or six deep, with steps cut down its long sides. It was open to '
        'the sky then: the vaults over it now are Hadrian’s.',
    passages: [],
    sources: [
      '$_war 5.11.4',
      'The pool under the convent of the sisters of Zion',
    ],
    notStated:
        'It runs from north-west to south-east; drawn north to south, '
        'beside the mount’s line.',
  ),
  WalkPart(
    id: 'palatialMansion',
    name: 'A great house of the upper city',
    hebrew: 'בַּיִת',
    transliteration: 'bayit',
    text:
        'Where the rich and the chief priests lived, across the valley from '
        'the temple: Peter followed "afar off unto the high priest’s palace, '
        'and went in" to its court, where a fire was kindled (Matthew 26:58; '
        'Luke 22:55). This house was dug by Avigad in the Jewish quarter and '
        'can be gone into today: about 600 square metres on terraces down '
        'the slope, of two storeys, its rooms about a paved court eight '
        'metres square, with a hall eleven metres long plastered white, '
        'painted rooms and mosaic floors, and in its basement cisterns and '
        'four baths for purifying. It was burnt in AD 70.',
    passages: [
      ScripturePassage(_mt, 26, 57, 58),
      ScripturePassage(_lk, 22, 54, 55),
      ScripturePassage(_mk, 14, 15),
    ],
    sources: ['Avigad, Discovering Jerusalem (1983)'],
    notStated:
        'Whose it was. Its walls stand two or three metres: its height, '
        'roof and windows are drawn as the city’s other houses are. Placed '
        'from the map, where it was found.',
  ),
  WalkPart(
    id: 'burntHouse',
    name: 'The burnt house',
    hebrew: 'בֵּית קַתְרוֹס',
    transliteration: 'beit qatros',
    text:
        'A house of the upper city found as it fell, a month after the '
        'temple, when the Romans "set fire to the houses" (War 6.8.5): the '
        'ground floor of a small court, four rooms, a kitchen and a little '
        'bath, under ash and fallen beams, with coins of the revolt’s '
        'years, a spear, and the arm of a young woman. A stone weight in '
        'it reads "of Bar Kathros", a house of high priests.',
    passages: [ScripturePassage(_lk, 21, 20, 24)],
    sources: [
      '$_war 6.8.5',
      'Avigad, Discovering Jerusalem (1983)',
      'Babylonian Talmud, Pesachim 57a',
    ],
    notStated:
        'Only part of its ground floor was dug, some 55 square metres: its '
        'whole size and what stood above are drawn as a small house about '
        'its court. Placed from the map, where it was found.',
  ),
  WalkPart(
    id: 'upperAgora',
    name: 'The upper market place',
    hebrew: 'ἡ ἄνω ἀγορά',
    transliteration: 'hē anō agora',
    text:
        'Josephus calls the upper city "the upper market place" (War '
        '5.4.1), and tells how Florus sent his soldiers to plunder "what '
        'is called the upper market place", who slew all they met (War '
        '2.14.9). Jesus saw the children "sitting in the markets, and '
        'calling unto their fellows" (Matthew 11:16), and the scribes who '
        'loved "greetings in the markets" (Mark 12:38).',
    passages: [
      ScripturePassage(_mt, 11, 16, 17),
      ScripturePassage(_mk, 12, 38),
      ScripturePassage(_mk, 7, 4),
    ],
    sources: ['$_war 5.4.1', '$_war 2.14.9'],
    notStated:
        'Where it stood, its size and its form: nothing of it has been '
        'found. Drawn east of the palace as a paved square with a cloister '
        'round it and shops behind, as the markets of the day were built, '
        'the shops as those found along the streets.',
  ),
  WalkPart(
    id: 'city',
    name: 'Jerusalem',
    hebrew: 'יְרוּשָׁלַיִם',
    transliteration: 'yerushalayim',
    text:
        '"When he was come near, he beheld the city, and wept over it" (Luke '
        '19:41). Josephus describes it built on two hills facing one '
        'another: the upper city on the higher, western hill, the lower city '
        'on the other, and between them the valley of the cheesemongers (the '
        'Tyropoeon), running down to Siloam. The oldest wall ran from the '
        'tower Hippicus to the temple’s west cloister, and round by Siloam to '
        'its east cloister; the second, from the gate Gennath, enclosed only '
        'the northern quarter, as far as Antonia (War 5.4.1–2).',
    passages: [
      ScripturePassage(_lk, 19, 41, 44),
      ScripturePassage(_mt, 23, 37, 38),
      ScripturePassage(_mt, 21, 10),
    ],
    sources: ['$_war 5.4.1', '$_war 5.4.2'],
    notStated:
        'The houses are set out by rule, not from a plan: no street of '
        'the city is known but those drawn. On the western hill they are '
        'great houses of two storeys about an open court, as those dug in '
        'the upper city (Avigad’s Herodian quarter: the largest about 600 '
        'square metres, its court eight metres square); in the lower city '
        'and the north, small houses close together. Their roofs are flat '
        'within a parapet (Deuteronomy 22:8), their windows few, small and '
        'high. By night a lamp shows in some. The walls follow '
        'Josephus’s line as the ground allows. The third wall, which Agrippa '
        'began after the crucifixion (War 5.4.2), is not drawn, nor Herod’s '
        'palace. The land is drawn from the ground as it is today, smoothed.',
  ),
  WalkPart(
    id: 'siloam',
    name: 'The pool of Siloam',
    hebrew: 'הַשִּׁלֹחַ',
    transliteration: 'hashshiloaḥ',
    text:
        '"Go, wash in the pool of Siloam (which is by interpretation, Sent)" '
        '(John 9:7). Its waters came from Gihon by the conduit Hezekiah made '
        '(2 Kings 20:20; 2 Chronicles 32:30); Isaiah calls them "the waters '
        'of Shiloah that go softly" (Isaiah 8:6), and Nehemiah names "the '
        'wall of the pool of Siloah by the king’s garden" (Nehemiah 3:15). '
        'The tower in Siloam fell on eighteen (Luke 13:4).',
    passages: [
      ScripturePassage(_jn, 9, 6, 11),
      ScripturePassage(ScripturePassage.isaiah, 8, 6),
      ScripturePassage(ScripturePassage.nehemiah, 3, 15),
      ScripturePassage(_lk, 13, 4),
    ],
    seeAlso: [
      ScripturePassage(ScripturePassage.kings2, 20, 20),
      ScripturePassage(ScripturePassage.chronicles2, 32, 30),
    ],
    sources: [
      '$_war 5.4.1',
      '$_war 5.4.2',
      'Reich and Shukron, excavations of 2004–2005',
      'Szanton, “The Siloam Pool and Solomon’s Pool: Location and Function” '
          '(2023)',
      'Szanton, Vukosavović and Berko, “New archaeological discoveries in '
          'the excavations of Birket al-Hamra” (2024)',
    ],
    notStated:
        'Which pool John means is disputed. Reich and Shukron, who uncovered '
        'this great stepped pool in 2004, identify it as Siloam. Szanton '
        '(2023), following Elitzur, argues it is the pool Josephus calls '
        'Solomon’s, beside Siloam (War 5.4.2), a public bathing pool, and '
        'that Siloam is the smaller covered pool at the tunnel’s outlet, '
        'also drawn. Drawn from its remains: a soft trapezoid about 70 metres '
        'along its north side, its corners a little over square, stepped '
        'along the north in three flights of five steps with landings '
        'between, a paved plaza to its north. The digging of 2023–2024 found '
        'that the steps do not go on round the east side, and that below '
        'them a plastered wall drops to a basin not yet bottomed; its '
        'excavators think the steps may have been seats. So the east, south '
        'and west are drawn as plain walls. Its full size is not known: '
        'drawn about 55 metres north to south, the steps half a cubit high. '
        'The dam on its east is of about 800 BC (Regev and others 2025).',
  ),
  WalkPart(
    id: 'tunnelPool',
    name: 'The pool at the tunnel’s outlet',
    hebrew: 'בְּרֵכַת הַשֶּׁלַח',
    transliteration: 'berekhat hashshelaḥ',
    text:
        'Hezekiah "stopped the upper watercourse of Gihon, and brought it '
        'straight down to the west side of the city of David" (2 Chronicles '
        '32:30); "he made a pool, and a conduit, and brought water into the '
        'city" (2 Kings 20:20). Where the conduit comes out, Bliss and Dickie '
        'uncovered an almost square pool, 22.8 by 21.6 metres, surrounded by '
        'a colonnade of arches that carried covering stones, with a stepped '
        'street on its west and another on its east. Szanton (2023) dates it '
        'to the late Second Temple period and identifies it as the pool of '
        'Siloam: a covered pool of living water from Gihon, for purifying '
        'before going up to the temple. Nehemiah names "the wall of the pool '
        'of Siloah by the king’s garden" (Nehemiah 3:15).',
    passages: [
      ScripturePassage(ScripturePassage.chronicles2, 32, 30),
      ScripturePassage(ScripturePassage.kings2, 20, 20),
      ScripturePassage(ScripturePassage.nehemiah, 3, 15),
      ScripturePassage(_jn, 9, 7),
    ],
    sources: [
      'Bliss and Dickie, Excavations at Jerusalem 1894–1897 (1898)',
      'Szanton, “The Siloam Pool and Solomon’s Pool: Location and Function” '
          '(2023)',
    ],
    notStated:
        'Its depth and the height of its colonnade are not given: drawn three '
        'cubits to the water, the colonnade twelve high. Its Hebrew is '
        'Nehemiah’s name for the pool.',
  ),
  WalkPart(
    id: 'olives',
    name: 'The mount of Olives',
    hebrew: 'הַר הַזֵּיתִים',
    transliteration: 'har hazzeitim',
    text:
        'Jesus came down "the descent of the mount of Olives" and wept over '
        'the city (Luke 19:37–41), and "as he sat upon the mount of Olives '
        'over against the temple" foretold its fall (Mark 13:1–3). By day he '
        'taught in the temple and at night lodged on the mount (Luke 21:37); '
        'from it, "a sabbath day’s journey" from Jerusalem, he was taken up '
        '(Acts 1:9–12). Zechariah saw Yahweh’s feet stand upon it "in that '
        'day" (Zechariah 14:4). Josephus puts it over against the city on '
        'the east, parted from it by the deep valley of the Kidron.',
    passages: [
      ScripturePassage(_lk, 19, 37, 41),
      ScripturePassage(_mk, 13, 1, 3),
      ScripturePassage(_lk, 21, 37),
      ScripturePassage(_ac, 1, 9, 12),
      ScripturePassage(ScripturePassage.zechariah, 14, 4),
    ],
    seeAlso: [
      ScripturePassage(_mt, 24, 3),
      ScripturePassage(_mt, 21, 1),
      ScripturePassage(ScripturePassage.samuel2, 15, 30),
    ],
    sources: ['$_war 5.2.3'],
    notStated:
        'Drawn from the ground as it is today, smoothed: its ridge some 80 '
        'metres above the court of the Gentiles and a kilometre east.',
  ),
  WalkPart(
    id: 'gethsemane',
    name: 'Gethsemane',
    hebrew: 'גַּת שְׁמָנִים',
    transliteration: 'gat shemanim',
    text:
        'Jesus "went forth with his disciples over the brook Cedron, where '
        'was a garden" (John 18:1), "a place which was named Gethsemane" '
        '(Mark 14:32), on the mount of Olives, "as he was wont" (Luke 22:39). '
        'The name is taken to mean an oil press.',
    passages: [
      ScripturePassage(_jn, 18, 1, 2),
      ScripturePassage(_mk, 14, 32),
      ScripturePassage(_mt, 26, 36),
      ScripturePassage(_lk, 22, 39),
    ],
    notStated:
        'Where on the slope it lay: drawn as an olive grove across the '
        'Kidron from the mount. The Hebrew is the name’s likely source, not '
        'given in the text.',
  ),
  WalkPart(
    id: 'kidron',
    name: 'The brook Kidron',
    hebrew: 'נַחַל קִדְרוֹן',
    transliteration: 'naḥal qidron',
    text:
        'The valley between the mount of the house and the mount of Olives, '
        '"a deep valley" Josephus calls it, below the east cloister. Jesus '
        'went over "the brook Cedron" to the garden the night he was '
        'betrayed (John 18:1), as David had crossed it weeping, fleeing '
        'Absalom (2 Samuel 15:23).',
    passages: [
      ScripturePassage(_jn, 18, 1),
      ScripturePassage(ScripturePassage.samuel2, 15, 23),
    ],
    seeAlso: [
      ScripturePassage(ScripturePassage.kings1, 15, 13),
      ScripturePassage(ScripturePassage.kings2, 23, 4, 6),
    ],
    sources: ['$_war 5.2.3'],
    notStated:
        'Drawn from the ground as it is today, smoothed; it then lay deeper, '
        'before the city’s ruins filled it, and fell further below the '
        'mount’s walls than drawn.',
  ),
  WalkPart(
    id: 'heiferCauseway',
    name: 'The causeway of the heifer',
    hebrew: 'כֶּבֶשׁ הַפָּרָה',
    transliteration: 'kevesh happarah',
    text:
        'The red heifer was burnt "without the camp" (Numbers 19:3), and '
        'Jesus "suffered without the gate" (Hebrews 13:12). The Mishnah says '
        'a causeway was built from the mount of the house to the mount of '
        'Olives, "arches upon arches", each arch over against a pier '
        'beneath, so that no grave below could make the priest unclean as '
        'he led the heifer out (Parah 3:6). It names a "causeway of the '
        'heifer" kept from the temple’s funds (Shekalim 4:2). The priest '
        'went out by the east gate (Middot 1:3), and the east wall was kept '
        'low so that from the mount of Olives he could look into the '
        'doorway of the house (2:4).',
    passages: [
      ScripturePassage(ScripturePassage.numbers, 19, 2, 10),
      ScripturePassage(ScripturePassage.hebrews, 13, 11, 13),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.hebrews, 9, 13, 14)],
    sources: [
      'Mishnah, Parah 3:6',
      'Mishnah, Shekalim 4:2',
      'Mishnah, Middot 1:3; 2:4',
    ],
    notStated:
        'An unconfirmed reading, on its own layer. Scripture and '
        'Josephus do not mention it, though Josephus describes the bridge on '
        'the west (War 6.6.2), and no remains of it are known. It is drawn '
        'straight out from the east gate, level with the court until it '
        'meets the slope of the mount of Olives. Its breadth and the size '
        'of its arches are not given.',
  ),
  WalkPart(
    id: 'hinnom',
    name: 'The valley of the son of Hinnom',
    hebrew: 'גֵּי בֶן־הִנֹּם',
    transliteration: 'gei ven-hinnom',
    text:
        'The valley west and south of the city, Judah’s border "unto the '
        'south side of the Jebusite; the same is Jerusalem" (Joshua 15:8), '
        'where Tophet stood (2 Kings 23:10; Jeremiah 7:31–32). Gehenna, '
        'which the gospels use and the English renders "hell" (Matthew '
        '5:22; 10:28; Mark 9:43–47), is the valley’s name.',
    passages: [
      ScripturePassage(ScripturePassage.joshua, 15, 8),
      ScripturePassage(ScripturePassage.kings2, 23, 10),
      ScripturePassage(ScripturePassage.jeremiah, 7, 31, 32),
      ScripturePassage(_mt, 5, 22),
      ScripturePassage(_mt, 10, 28),
      ScripturePassage(_mk, 9, 43, 47),
    ],
    notStated: 'Drawn from the ground as it is today, smoothed.',
  ),
  WalkPart(
    id: 'street',
    name: 'The way up from Siloam',
    hebrew: 'שִׁיר הַמַּעֲלוֹת',
    transliteration: 'shir hammaʿalot',
    text:
        'The feasts brought Israel up to the house: "Our feet shall stand '
        'within thy gates, O Jerusalem… whither the tribes go up, the tribes '
        'of Yah" (Psalm 122:2–4), the songs of the ascents (Psalms 120–134). '
        'Jesus’ parents "went to Jerusalem every year at the feast of the '
        'passover" (Luke 2:41–42), and he went up himself at the feast of '
        'tabernacles and taught in the temple (John 7:10, 14).',
    passages: [
      ScripturePassage(ScripturePassage.psalms, 122, 1, 4),
      ScripturePassage(_lk, 2, 41, 42),
      ScripturePassage(_jn, 7, 10, 14),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.isaiah, 2, 3)],
    notStated:
        'Neither scripture nor Josephus describes this street: it is known '
        'from its remains, a stepped way from Siloam up the Tyropoeon to the '
        'mount’s south-west corner, about 600 metres long, from six and a '
        'half to eight metres broad, in low steps with long landings '
        'between. More than a hundred coins beneath its paving run to AD '
        '30–31, so it was laid under Pilate, then or soon after (Szanton and '
        'others 2019); it was opened along its whole length in 2025. Fronts '
        'of hewn stone lined both sides, with small rooms opening on the '
        'paving, and against its east kerb some 220 metres up from the pool '
        'stood a stepped podium of pink stone whose use is not known. Under '
        'it ran a drain roofed with slabs, with covers in the paving to '
        'reach it; there the last of the city hid when it fell, and a Roman '
        'sword and cooking pots were found in it (War 6.9.4). Drawn fifteen '
        'cubits broad, its landings as long as the ground’s climb needs, '
        'the shops a row on each side (how far they ran is not known), with '
        'a narrower street on the tunnel pool’s west. At the mount’s '
        'corner it runs on as the street under the west wall. The Hebrew is the '
        'psalms’ title, "a song of the ascents".',
  ),
  WalkPart(
    id: 'herodsPalace',
    name: 'Herod’s palace and towers',
    hebrew: 'ἡ τοῦ βασιλέως αὐλή',
    transliteration: 'hē tou basileōs aulē',
    text:
        'On the old wall’s north-west Herod built three towers and named '
        'them for his friend Hippicus, his brother Phasael and his wife '
        'Mariamne: Hippicus twenty-five cubits square and eighty high, '
        'Phasael forty square and ninety high, Mariamne twenty square. South '
        'of them lay his palace, walled round thirty cubits high with towers '
        'at equal distances, its two great houses among groves, walks and '
        'canals (War 5.4.3–4).',
    passages: [],
    sources: [
      '$_war 5.4.3',
      '$_war 5.4.4',
      'The palace’s podium (Bahat and Broshi; Re’em at the Kishle)',
      'The tower in the Citadel (Geva)',
    ],
    seeAlso: [
      ScripturePassage(_mk, 15, 16),
      ScripturePassage(_jn, 18, 28),
      ScripturePassage(_lk, 23, 7, 11),
    ],
    notStated:
        'Whether Pilate judged here or at Antonia: the gospels name the '
        'praetorium but not where it stood. Of the palace only its podium '
        'is left: walls holding a fill some three or four metres deep, '
        'about 330 metres by 130, found in the Citadel, the Armenian garden '
        'and under the Kishle, with nothing of what stood on it. One '
        'tower’s solid base stands in the Citadel, some twenty metres '
        'high. So its plan is from Josephus alone, and where each thing '
        'stood is not given: drawn on the levelled ground as its wall and '
        'towers, the two great houses each about a court with a cloister '
        'round it, and between them the garden with its groves, walks, '
        'canals and dovecotes. The towers are drawn solid below, as he '
        'tells, with their rooms above; Mariamne is drawn fifty high.',
  ),
  WalkPart(
    id: 'poolIsrael',
    name: 'The pool against the north wall',
    hebrew: 'بركة إسرائيل',
    transliteration: 'birkat isrāʾīl',
    text:
        'A great reservoir along the mount’s north wall at its east end, '
        'about 110 metres by 38, filled in only in the 1930s. Ritmeyer '
        'takes it as built with Herod’s mount, its south side the mount’s '
        'wall, where a valley north of the old mount had to be dammed.',
    passages: [],
    sources: [_ritmeyer],
    notStated:
        'When it was made: others put it under Hadrian or later, for '
        'Josephus does not name it. Its depth: drawn twenty cubits to the '
        'water.',
  ),
  WalkPart(
    id: 'mikvaot',
    name: 'The immersion pools',
    hebrew: 'מִקְוֵה מַיִם',
    transliteration: 'miqveh mayim',
    text:
        'The law bade the unclean wash in water before coming near what '
        'was holy (Leviticus 15:13; Numbers 19:19), and "many went out of '
        'the country up to Jerusalem before the passover, to purify '
        'themselves" (John 11:55). Paul purified himself and went into the '
        'temple (Acts 21:26). Stepped pools cut in the rock and plastered '
        'lie thick about the mount’s south side, more than forty of them, '
        'at the foot of the stairs the people went up by. There was no '
        'lack of water near the temple when three thousand were baptized '
        'in a day (Acts 2:41).',
    passages: [
      ScripturePassage(_jn, 11, 55),
      ScripturePassage(_ac, 21, 26),
      ScripturePassage(_ac, 2, 41),
      ScripturePassage(ScripturePassage.leviticus, 15, 13),
      ScripturePassage(ScripturePassage.numbers, 19, 19),
    ],
    sources: [
      'B. Mazar’s excavations south of the mount, 1968–1978',
      _ritmeyer,
      'Leibner and Peleg-Barkat’s excavations on the Ophel',
    ],
    notStated:
        'Neither scripture nor Josephus tells of them: they are known from '
        'the digging. Two groups are drawn of the many. Between the two '
        'stairways Ritmeyer puts a bathhouse over the baths cut in the '
        'rock there; its plan is not known, and it is drawn as a range of '
        'rooms with a court, and in the court, open so that it is seen, '
        'one bath like that found there whose steps are parted by a low '
        'wall (it was probably roofed). At the foot of the triple gate’s '
        'stair, a house of three vaulted baths behind a front of hewn '
        'stone, built about AD 10, with an open pool beside it of twelve '
        'metres by ten stepped on all four sides; it stood askew to the '
        'mount and some fifty metres from the gate, and is drawn square '
        'and a little nearer, where the ground is kept level. The council '
        'house Ritmeyer puts beside the bathhouse is not drawn, nor the '
        'baths under the houses of the city.',
  ),
  WalkPart(
    id: 'davidTombs',
    name: 'The sepulchres of David',
    hebrew: 'קִבְרֵי דָוִיד',
    transliteration: 'qivrei david',
    text:
        '"David slept with his fathers, and was buried in the city of '
        'David" (1 Kings 2:10), and the kings of his house after him. '
        'Nehemiah’s builders repaired "over against the sepulchres of '
        'David" (Nehemiah 3:16). Peter said at Pentecost, "he is both dead '
        'and buried, and his sepulchre is with us unto this day", and that '
        'David spoke of the resurrection of the Christ, whose soul was not '
        'left in the grave (Acts 2:29–31). Josephus tells that Hyrcanus '
        'opened it and took three thousand talents, and that Herod went in '
        'by night after more and, frightened out, built a memorial of '
        'white stone at its mouth (Antiquities 7.15.3; 16.7.1).',
    passages: [
      ScripturePassage(_ac, 2, 29, 31),
      ScripturePassage(ScripturePassage.kings1, 2, 10),
      ScripturePassage(ScripturePassage.nehemiah, 3, 16),
    ],
    sources: [
      '$_ant 7.15.3',
      '$_ant 16.7.1',
      'Weill, La Cité de David (1920): the excavations of 1913–1914',
    ],
    notStated:
        'Where they were. Drawn where Weill found great tunnels cut in the '
        'rock at the south of the city of David’s ridge: the greatest '
        '(his T1) 16.5 metres long, 2.4 broad and, where its floor was '
        'lowered, 3.7 high, a second beside it. Whether these are the '
        'kings’ tombs is disputed: Kenyon and Reich take them as cisterns, '
        'Ussishkin as tombs but not royal; Shanks and Zorn hold that they '
        'are. The hilltop was quarried away afterward, some three metres '
        'of rock, so their fronts are lost: the rock face and the mouths '
        'are drawn whole, and only the mouths, not the tunnels within. '
        'Nothing is left of Herod’s memorial; it is drawn as a doorway of '
        'white stone before the greater mouth. Their place is set from the '
        'pool at the tunnel’s outlet, about 125 metres up the ridge. The '
        'tomb of Helena of Adiabene north of the city, called the tombs '
        'of the kings, was not made till some twenty years later, and is '
        'not drawn.',
  ),
  WalkPart(
    id: 'kidronTombs',
    name: 'The tombs in the Kidron',
    hebrew: 'τοὺς τάφους τῶν προφητῶν',
    transliteration: 'tous taphous tōn prophētōn',
    text:
        'Over against the temple, in the rock of the Kidron’s east bank, '
        'stand great tombs. Jesus, teaching in the temple, said, "ye are '
        'like unto whited sepulchres, which indeed appear beautiful '
        'outward, but are within full of dead men’s bones"; "ye build the '
        'tombs of the prophets, and garnish the sepulchres of the '
        'righteous" (Matthew 23:27–29). One bears the names of priests of '
        'the sons of Hezir, whose course was the seventeenth (1 Chronicles '
        '24:15). The valley was a burying place from of old: Josiah cast '
        'the dust of the grove "upon the graves of the children of the '
        'people" there (2 Kings 23:6).',
    passages: [
      ScripturePassage(_mt, 23, 27, 29),
      ScripturePassage(ScripturePassage.chronicles1, 24, 15),
      ScripturePassage(ScripturePassage.kings2, 23, 6),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.samuel2, 18, 18)],
    sources: [
      'Avigad, Ancient Monuments in the Kidron Valley (1954)',
      'Barag, “The 2000–2001 Exploration of the Tombs of Benei Hezir and '
          'Zechariah” (2003)',
    ],
    notStated:
        'Whose they were, but for the sons of Hezir, whose names are cut '
        'over their porch; the names of Absalom and Zechariah are later '
        'tradition (Absalom’s own pillar was "in the king’s dale", 2 '
        'Samuel 18:18, a thousand years before). The tomb of the sons of '
        'Hezir is of the second century BC. Zechariah’s is later than '
        'it, of the first century BC or AD. Absalom’s is put early in the '
        'first century AD (Avigad) or anywhere from 31 BC to AD 68 '
        '(Kloner and Zissu), so whether it stood yet at the crucifixion '
        'is not sure. Absalom’s is 19.7 metres high: a base, a cube cut '
        'from the rock about six metres each way, and built on it an '
        'attic, a drum and a hollow-sided cone. Zechariah’s is one stone, '
        'a cube with a pyramid, about five and a half metres square and '
        'twelve high. The porch of the sons of Hezir has two columns of '
        'three metres between side posts, in a cliff of some fifteen '
        'metres, six up from its foot; its breadth is not published and '
        'is drawn 6.4 metres. Their half-columns and mouldings, and the '
        'chambers within, are not drawn. They are placed from their '
        'bearings from the mount’s south-east corner, moved a little east '
        'to the foot of the bank as the model’s smoothed valley has it.',
  ),
  WalkPart(
    id: 'bethesda',
    name: 'The pool of Bethesda',
    hebrew: 'בֵּית חַסְדָּא',
    transliteration: 'beit ḥasda',
    text:
        '"Now there is at Jerusalem by the sheep market a pool, which is '
        'called in the Hebrew tongue Bethesda, having five porches. In these '
        'lay a great multitude of impotent folk" (John 5:2–3). There Jesus '
        'bade a man infirm thirty and eight years take up his bed and walk, '
        'on the sabbath (5:5–9).',
    passages: [ScripturePassage(_jn, 5, 1, 15)],
    seeAlso: [
      ScripturePassage(ScripturePassage.nehemiah, 3, 1),
      ScripturePassage(ScripturePassage.nehemiah, 12, 39),
    ],
    sources: [
      'Gibson, “The Excavations at the Bethesda Pool in Jerusalem: '
          'Preliminary Report” (2011)',
      'von Wahlde, “The Puzzling Pool of Bethesda” (2011)',
    ],
    notStated:
        'At St Anne’s two plastered pools widen toward the south. A dam '
        'about 6.5 metres wide and 13.5 metres deep separates them. A '
        'shaft and sluice linked the northern reservoir to the southern '
        'pool. Steps with broad landings descend eastward from the west '
        'side of the southern pool. Gibson interprets this as a place of '
        'ritual washing. Others take both pools as reservoirs. '
        'The model follows von Wahlde’s account of four, three and two '
        'steps. The water levels, exact outlines and spacing of the steps '
        'are estimates. The northwest corner remains uncertain. John '
        'names five porches. Their flat roofs and the placing of four '
        'around the pools and one on the dam follow Gibson’s reconstruction.',
  ),
];

const herodStations = <WalkStation>[
  WalkStation(
    title: 'The mount of the house',
    parts: ['mount', 'house'],
    eye: V3(430, 330, 640),
    target: V3(-40, 0, -40),
    intro:
        '"Destroy this temple, and in three days I will raise it up … he '
        'spoke of the temple of his body" (John 2:19–21). Measures are in '
        'cubits, drawn as royal cubits of about 52.5 cm.',
  ),
  WalkStation(
    title: 'The south gates',
    parts: ['southGates', 'mount'],
    // Look over the houses towards both gate landings.
    eye: V3(27, 8, 595),
    target: V3(27, -26, 465),
    intro:
        'The steps before the double gate remain, below the al-Aqsa mosque; '
        'the Davidson centre is by them, to the west.',
  ),
  WalkStation(
    title: 'Within the double gate',
    parts: ['southPassages'],
    eye: V3(-48, -34 + eyeHeight, 457),
    target: V3(-36, -27, 400),
    intro:
        'The hall within the double gate, its domes on a column, and the '
        'passage going up to the court: under the al-Aqsa mosque today.',
  ),
  WalkStation(
    title: 'Up into the court',
    parts: ['southPassages', 'royalStoa'],
    eye: V3(-60, 30, 280),
    target: V3(-30, -8, 350),
  ),
  WalkStation(
    title: 'The stair at the corner',
    parts: ['robinsonsArch', 'westStreet'],
    eye: V3(-296, _ground + 6, 345),
    target: V3(-300, -22, 440),
  ),
  WalkStation(
    title: 'The stair at the south-east',
    parts: ['eastArch', 'mount'],
    eye: V3(330, _ground + 8, 455),
    target: V3(290, -30, 392),
  ),
  WalkStation(
    title: 'The street under the west wall',
    parts: ['westStreet', 'westGates'],
    eye: V3(-296, _ground + eyeHeight, 405),
    target: V3(-292, -36, 250),
  ),
  WalkStation(
    title: 'The bridge on the west',
    parts: ['wilsonsArch'],
    eye: V3(-430, -20, 300),
    target: V3(-300, -14, _bridgeZ),
  ),
  WalkStation(
    title: 'The royal cloister',
    parts: ['royalStoa'],
    eye: V3(140, eyeHeight, 429.6),
    target: V3(-60, 14, 429.6),
  ),
  WalkStation(
    title: 'The Sanhedrin in the royal cloister',
    parts: ['royalStoa'],
    eye: V3(236, eyeHeight + 2, 429.6),
    target: V3(280, 6, 429.6),
    intro:
        'The apse at the east end of the middle walk, where Ritmeyer seats '
        'the Sanhedrin in its last forty years.',
  ),
  WalkStation(
    title: 'The pinnacle',
    parts: ['pinnacle', 'trumpetingStone'],
    eye: V3(-430, 30, 610),
    target: V3(-285, 20, 455),
  ),
  WalkStation(
    title: 'The stair to the place of trumpeting',
    parts: ['trumpetStair', 'royalStoa'],
    eye: V3(_stairX1 + 15, eyeHeight + .6, _stairDoorZ1 + 6.5),
    target: V3(_stairX1, 3.2, _stairDoorZ1 - 1),
    intro:
        'In the west end of the royal cloister’s south walk: the door of '
        'the stair the priest is drawn going up by. Walk in and up it to '
        'the corner of the wall.',
  ),
  WalkStation(
    title: 'The place of trumpeting',

    parts: ['trumpetingStone', 'pinnacle'],
    eye: V3(_stairX1 - .9, _towerFloor + eyeHeight + .3, _stairZ1 - 1.4),
    target: V3(-283, _towerFloor + 1.6, 463.6),
    intro:
        'On the roof at the south-west corner, where the priest stood to '
        'sound the sabbath in and out over the city.',
  ),
  WalkStation(
    title: 'Solomon’s porch',
    parts: ['solomonsPorch', 'cloisters'],
    eye: V3(272, eyeHeight, -80),
    target: V3(262, 12, 120),
  ),
  WalkStation(
    title: 'The east gate',
    parts: ['eastGate'],
    eye: V3(330, eyeHeight, -146),
    target: V3(285, 10, -158),
    intro:
        'Where the golden gate stands today, on the remains of an older '
        'gate.',
  ),
  WalkStation(
    title: 'The court without',
    parts: ['courtGentiles', 'cloisters'],
    eye: V3(150, 30, 190),
    target: V3(-70, 40, -110),
  ),
  WalkStation(
    title: 'The partition',
    parts: ['soreg', 'terrace'],
    eye: V3(_ox + 125, eyeHeight, _oz + 108),
    target: V3(_ox + 114, 3, _oz + 96.4),
  ),
  WalkStation(
    title: 'The court of the women',
    parts: ['courtWomen', 'gates'],
    eye: V3(_ox + 208, womenCourt + eyeHeight, _oz + 30),
    target: V3(_ox + 82, womenCourt + 14, _oz),
  ),
  WalkStation(
    title: 'The Corinthian gate',
    parts: ['corinthianGate'],
    eye: V3(_ox + 114, womenCourt + eyeHeight, _oz + 10),
    target: V3(_ox + 78, innerCourt + 25, _oz),
  ),
  WalkStation(
    title: 'The altar',
    parts: ['altar', 'innerCourt', 'torches'],
    eye: V3(_ox + 72, innerCourt + 6, _oz - 48),
    target: V3(_ox + 38, innerCourt + 5, _oz),
  ),
  WalkStation(
    title: 'The holy house',
    parts: ['house', 'porch'],
    eye: V3(_ox + 70, innerCourt + 22, _oz + 32),
    target: V3(_ox - 20, houseFloor + 49, _oz),
  ),
  WalkStation(
    title: 'Before the doors',
    parts: ['curtain', 'vine'],
    eye: V3(_ox - 7, houseFloor + eyeHeight, _oz + 6),
    target: V3(_ox - 25, houseFloor + 17, _oz),
  ),
  WalkStation(
    title: 'The holy place',
    parts: ['holyPlace', 'lampstand', 'table', 'incenseAltar'],
    eye: V3(_ox - 33, houseFloor + eyeHeight, _oz + 3),
    target: V3(_ox - 71, houseFloor + 6, _oz),
  ),
  WalkStation(
    title: 'The veil',
    parts: ['veil'],
    eye: V3(_ox - 52, houseFloor + eyeHeight, _oz + 6),
    target: V3(_ox - 71, houseFloor + 14, _oz - 2),
  ),
  WalkStation(
    title: 'The holy of holies',
    parts: ['holyOfHolies'],
    eye: V3(_ox - 73, houseFloor + eyeHeight + 1, _oz + 8),
    target: V3(_ox - 84, houseFloor - 1, _oz - 1),
    intro: '"Nothing at all was in it" (Josephus, War 5.5.5).',
  ),
  WalkStation(
    title: 'The tower of Antonia',
    parts: ['antonia', 'struthion'],
    eye: V3(-110, 46, -290),
    target: V3(-195, 26, -440),
  ),
  WalkStation(
    title: 'The city',
    parts: ['city', 'siloam', 'hinnom'],
    eye: V3(-1714, 200, 2095),
    target: V3(-250, -40, 300),
    intro:
        'From over the valley of Hinnom: the upper city on the western hill, '
        'the lower city across the Tyropoeon, Siloam at its foot, and the '
        'mount of the house above them.',
  ),
  WalkStation(
    title: 'The pool of Siloam',
    parts: ['siloam', 'tunnelPool', 'street'],
    eye: V3(-265, -186, 1713),
    target: V3(-400, -190, 1448),
    intro:
        'At the Tyropoeon’s mouth: the great stepped pool and its plaza, the '
        'covered pool at the tunnel’s outlet beyond, and the stepped street '
        'up the valley to the mount.',
  ),
  WalkStation(
    title: 'A great house of the upper city',
    parts: ['palatialMansion', 'burntHouse'],
    eye: V3(_mansionX + 75, _mansionTop + 45, _mansionZ + 80),
    target: V3(_mansionX, _mansionTop - 8, _mansionZ),
    intro:
        'The upper city, looking down on a house dug in the Jewish quarter '
        'and open today, and beyond it the burnt house.',
  ),
  WalkStation(
    title: 'The upper market place',
    parts: ['upperAgora'],
    eye: V3(_agoraX1 + 70, 110, _agoraZ1 + 90),
    target: V3((_agoraX0 + _agoraX1) / 2, 30, (_agoraZ0 + _agoraZ1) / 2),
  ),
  WalkStation(
    title: 'Herod’s palace',
    parts: ['herodsPalace'],
    eye: V3(-1030, 150, 690),
    target: V3(-1390, 70, 300),
  ),
  WalkStation(
    title: 'The immersion pools',
    parts: ['mikvaot'],
    eye: V3(150, -14, 585),
    target: V3(88, -45, 530),
    intro:
        'At the foot of the stairs to the south gates, where those going '
        'up washed.',
  ),
  WalkStation(
    title: 'The sepulchres of David',
    parts: ['davidTombs'],
    eye: V3(_tombX + 9, _tombY + 6, _tombZ + 27),
    target: V3(_tombX - 2, _tombY + 3, _tombZ),
    intro:
        '"His sepulchre is with us unto this day" (Acts 2:29): on the '
        'ridge of the city of David, above Siloam.',
  ),
  WalkStation(
    title: 'The tombs in the Kidron',
    parts: ['kidronTombs', 'kidron'],
    eye: kidronTombEye,
    target: kidronTombTarget,
    intro:
        'Across the valley from the mount’s south-east: the pillar called '
        'Absalom’s, the tomb of the sons of Hezir, and Zechariah’s.',
  ),
  WalkStation(
    title: 'The pool against the north wall',
    parts: ['poolIsrael'],
    eye: V3(300, -20, -560),
    target: V3(170, -60, -470),
  ),
  WalkStation(
    title: 'The pool of Bethesda',
    parts: ['bethesda'],
    eye: bethesdaEye,
    target: bethesdaTarget,
    outline: bethesdaOutline,
    intro:
        'Gold outlines the two pools at their rims. The fifth porch '
        'crosses the dam between them. Switch to Today to compare the '
        'excavation from the same position.',
  ),
  WalkStation(
    title: 'On the steps of Bethesda',
    parts: ['bethesda'],
    eye: V3(50, bethesdaRim - 4 * _bethRise + eyeHeight, -652),
    target: V3(67, bethesdaRim - 6, -692),
    intro:
        'On a landing of the western steps, looking toward the dam '
        'that separated the pools (John 5:2–9).',
  ),
  WalkStation(
    title: 'The mount of Olives',
    parts: ['olives', 'gethsemane', 'kidron'],
    eye: V3(1238, 62, -343),
    target: V3(-75, 10, -100),
    intro:
        '"As he sat upon the mount of Olives over against the temple" (Mark '
        '13:3): the Kidron below, the garden across it.',
  ),
  WalkStation(
    title: 'The causeway of the heifer',
    parts: ['heiferCauseway', 'kidron'],
    eye: V3(640, -60, -48),
    target: V3(540, -55, -158),
    intro:
        'An unconfirmed reading, from the Mishnah alone: arches upon arches '
        'over the Kidron (Parah 3:6).',
  ),
];

/// Whether [p] is on the mount or above it.
bool onMount(V3 p) => p.y > -1 && p.x.abs() < _px && p.z > _pzN && p.z < _pzS;

/// Whether [p] is inside the holy house, or in its doorway past the
/// curtain.
bool insideHouse(V3 p) {
  final x = p.x - _ox, z = p.z - _oz;
  if (p.y <= houseFloor) return false;
  if (x >= -31 && x < -25 && z.abs() < 8) return p.y < houseFloor + 55;
  return x > -91 && x < -31 && z.abs() < 10 && p.y < houseFloor + 60;
}

const _lampLight = V3(_ox - 51, houseFloor + 4, _oz + 6);

final herodModel = HerodTempleModel._();

class HerodTempleModel extends WalkModel {
  HerodTempleModel._();

  @override
  String get id => 'herod';
  @override
  String get title => 'Herod’s temple';
  @override
  String get indexTitle => 'The temple of Herod';
  @override
  String get siteName => 'In the days of Christ';
  @override
  String? get frame => 'herodMount';
  @override
  List<WalkModel> get sites => [this, herodTodayModel];
  @override
  String get summary =>
      'The temple of the gospels and Acts, from Josephus who served in it '
      '(War 5.5; Antiquities 15.11): the mount and its cloisters, the '
      'partition, the courts and gates, the holy house, and Antonia.';
  @override
  List<WalkPart> get parts => herodParts;
  @override
  List<WalkStation> get stations => herodStations;
  @override
  List<WalkLayer> get layers => HerodLayer.values;
  @override
  double get extent => 2800;
  @override
  double get ceiling => 900;
  @override
  double floorAt(double x, double z) => herodFloorAt(x, z);

  /// The lights by night are walked through: by day they are not there.
  @override
  Set<String> get passableParts => const {'torches'};
  @override
  Mesh buildMesh() => buildHerodMesh(this);

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) {
    // The fires are lit by night, where what they stand by is shown.
    var mask = hidden;
    for (final MapEntry(key: by, value: layer) in herodFireLayers.entries) {
      if (!night || hidden & by.bit != 0) mask |= 1 << layer;
    }

    // And the lamps in the city's windows.
    if (!night || hidden & HerodLayer.city.bit != 0) {
      mask |= 1 << herodLampLayer;
    }
    final inside = insideHouse(eye);
    var backdrop = 0;
    var hideIndoor = false;
    if (inside) {
      for (final l in [
        HerodLayer.mount,
        HerodLayer.cloisters,
        HerodLayer.antonia,
        HerodLayer.below,
        HerodLayer.city,
        HerodLayer.causeway,
      ]) {
        mask |= l.bit;
      }
      // Out through the doors the porch, the court and the altar through
      // its gate, and the olives beyond, sorted with the walls within.
      backdrop =
          HerodLayer.within.bit |
          HerodLayer.ground.bit |
          HerodLayer.house.bit |
          HerodLayer.courts.bit |
          HerodLayer.altar.bit;
    } else {
      hideIndoor = mask & HerodLayer.house.bit == 0;
    }
    return RenderOptions(
      hiddenLayers: mask,
      highlightPart: highlightPart,
      lamp: inside ? _lampLight : null,
      dark: night,
      hideIndoor: hideIndoor,
      backdropLayers: backdrop,
      // From on the mount or above it, what lies below the court, within
      // the walls or beyond them, would show through the paving.
      groundHides:
          (onMount(eye) || eye.y > 0) && mask & HerodLayer.ground.bit == 0,
      landHides: mask & HerodLayer.ground.bit == 0,
    );
  }

  @override
  String get about =>
      'Scripture names the parts of this temple but measures few of them. '
      'The measures are Josephus’s, a priest who served in it (Jewish '
      'War 5.5; Antiquities 15.11). Where he is silent they come from the '
      'Mishnah (Middot), written down later, or from the walls of the mount '
      'that still stand. Each part says which.\n\n'
      'Readings chosen:\n'
      '• The mount is drawn as a rectangle the size of its remaining walls; '
      'Josephus gives a furlong a side.\n'
      '• The holy house stands with its holy of holies over the rock, '
      'where the Dome of the Rock is now. The courts and the altar are the '
      'Mishnah’s size, which fit between the rock and the east cloister; the gates stand three on each side of the inner court and one '
      'on each side of the women’s, as Antiquities and War together count '
      'them.\n'
      '• The holy house is a hundred cubits long, high and broad at the '
      'front, sixty broad behind; its rooms sixty high within.\n'
      '• The Corinthian gate may be the gate called Beautiful (Acts 3:2); '
      'Luke does not say.\n'
      '• Unconfirmed, on its own layer: the Mishnah’s causeway of the '
      'heifer over the Kidron (Parah 3:6), which Josephus does not mention '
      'and of which no remains are known.\n\n'
      'Tap a part to see its verses, its sources and what they leave open.';
}

// --- Building ---------------------------------------------------------------

Mesh buildHerodMesh(WalkModel model) {
  final b = MeshBuilder();
  addHerodMesh(b, model);
  return b.build();
}

/// Where [buildHerodMesh] draws each layer: by default as itself, or as
/// another model that draws the temple among its own work numbers them.
int Function(HerodLayer) _layerOf = _ownLayer;
int _ownLayer(HerodLayer l) => l.index;

/// Adds the temple, the city and the land to [b], each part named by
/// [model] (its [WalkModel.partIndex] of the temple's ids) and each layer
/// drawn as [layerOf] says. The ground the city stands on is named [cityGround].

void addHerodMesh(
  MeshBuilder b,
  WalkModel model, {
  int Function(HerodLayer) layerOf = _ownLayer,
  String cityGround = 'city',
  bool ruined = false,
}) {
  _layerOf = layerOf;
  try {
    b.scoped(() => _addHerodMesh(b, model, cityGround, ruined));
  } finally {
    _layerOf = _ownLayer;
  }
}

void _addHerodMesh(
  MeshBuilder b,
  WalkModel model,
  String cityGround,
  bool ruined,
) {
  void part(String id, HerodLayer layer, void Function() build) {
    b.scoped(() {
      b.part = model.partIndex(id);
      b.layer = _layerOf(layer);
      build();
    });
  }

  // The sanctuary is built about its own middle.
  void inner(String id, HerodLayer layer, void Function() build) =>
      part(id, layer, () {
        b.origin = sanctuaryAt;
        build();
      });

  _land(b, model, cityGround, ruined);
  part('olives', HerodLayer.ground, () {
    herodSite.olives(b, const (
      420,
      -1500,
      1150,
      900,
    ), where: (l) => l == Land.olives);
  });
  part('gethsemane', HerodLayer.ground, () {
    herodSite.olives(b, const (340, -180, 440, -60), spacing: 16, keep: .6);
  });
  part('city', HerodLayer.city, () => _city(b));
  part('siloam', HerodLayer.city, () => _siloam(b));
  part('tunnelPool', HerodLayer.city, () => _tunnelPool(b));
  part('street', HerodLayer.city, () => _streetUp(b));
  part('herodsPalace', HerodLayer.city, () => _palace(b));
  final lamps = _layerOf == _ownLayer ? herodLampLayer : null;
  part('palatialMansion', HerodLayer.city, () {
    herodSite.house(b, herodMansion, lampLayer: lamps);
  });
  part('burntHouse', HerodLayer.city, () {
    herodSite.house(b, herodBurntHouse, lampLayer: lamps);
  });
  part('upperAgora', HerodLayer.city, () => _agora(b));
  part('struthion', HerodLayer.city, () => _struthion(b));
  part('bethesda', HerodLayer.city, () => _bethesda(b));
  part('mikvaot', HerodLayer.city, () => _mikvaot(b));
  part('davidTombs', HerodLayer.city, () => _davidTombs(b));
  part('kidronTombs', HerodLayer.city, () => _kidronTombs(b));
  part('poolIsrael', HerodLayer.city, () => _poolOfIsrael(b));
  part('courtGentiles', HerodLayer.ground, () {
    if (!ruined) return _paving(b);
    // The cloisters and women's court normally supply their own paving.
    // Their meshes are removed in AD 70, including those floors.
    _floor(
      b,
      const V3(-_px + _pw, 0, _pzN + _pw),
      const V3(_px - _pw, 0, _pzS - _pw),
      holes: passageExits,
    );
    // The rock beneath Antonia remains at the court's level.
    _floor(b, const V3(-_px, 0, _antoniaN), const V3(_antoniaE, 0, _pzN));
  });
  inner('terrace', HerodLayer.courts, () => _terrace(b));
  inner('courtWomen', HerodLayer.courts, () => _womenCourt(b));
  inner('innerCourt', HerodLayer.courts, () => _innerCourtFloor(b));
  inner('house', HerodLayer.house, () => _houseBase(b));
  part('mount', HerodLayer.mount, () => _mountWalls(b));
  part('mount', HerodLayer.mount, () => eastSeam(b, _parapet));
  part('southGates', HerodLayer.below, () => _southGates(b));
  part('robinsonsArch', HerodLayer.below, () => _robinsonsArch(b));
  part('eastArch', HerodLayer.below, () => _eastArch(b));
  part('southPassages', HerodLayer.mount, () {
    for (final p in _southPassages) {
      p.build(b);
    }
  });
  part('westGates', HerodLayer.mount, () {
    for (final p in _westPassages) {
      p.build(b);
    }
  });
  part('westGates', HerodLayer.below, () => _barclayStair(b));
  part('westStreet', HerodLayer.below, () => _streets(b));
  part('wilsonsArch', HerodLayer.mount, () => _bridge(b));
  part('eastGate', HerodLayer.mount, () => _eastGate(b));
  part('heiferCauseway', HerodLayer.causeway, () => _heiferCauseway(b));
  part('cloisters', HerodLayer.cloisters, () => _cloisters(b));
  part('solomonsPorch', HerodLayer.cloisters, () => _eastCloister(b));
  part('cloisters', HerodLayer.cloisters, () => _eastHerodCloister(b));
  part('royalStoa', HerodLayer.cloisters, () => _royalStoa(b));
  part('royalStoa', HerodLayer.cloisters, () => _sanhedrinApse(b));
  part('pinnacle', HerodLayer.cloisters, () {
    _cornerTower(b, -1, stone: true);
    _cornerTower(b, 1);
  });
  part('trumpetingStone', HerodLayer.cloisters, () => _trumpetingStone(b));
  part('trumpetStair', HerodLayer.cloisters, () => _trumpetStair(b));
  part(ruined ? 'mount' : 'antonia', HerodLayer.below, () => _antoniaRock(b));
  if (!ruined) part('antonia', HerodLayer.antonia, () => _antonia(b));
  inner('soreg', HerodLayer.courts, () => _soreg(b));
  inner('courtWomen', HerodLayer.courts, () => _womenWalls(b));
  inner('innerCourt', HerodLayer.courts, () => _innerWalls(b));
  inner('gates', HerodLayer.courts, () => _gates(b));
  inner('corinthianGate', HerodLayer.courts, () => _corinthianGate(b));
  inner('altar', HerodLayer.altar, () => _altar(b));
  // The fires by night: the temple's own, not drawn where another model
  // draws the temple among its work and numbers the layers.
  if (_layerOf == _ownLayer) {
    inner('torches', HerodLayer.courts, () {
      b.layer = herodTorchLayer;
      _torches(b);
    });
    for (final MapEntry(key: by, value: layer) in herodFireLayers.entries) {
      part('torches', by, () {
        b.layer = layer;
        _nightLights(b, by);
        if (by == HerodLayer.city) _streetLights(b);
      });
    }
  }
  inner('house', HerodLayer.house, () => _house(b));
  inner('porch', HerodLayer.house, () => _porch(b));
  inner('vine', HerodLayer.house, () => _vine(b));
  inner('curtain', HerodLayer.house, () => _curtain(b));
  b.indoor = true;
  inner('holyPlace', HerodLayer.within, () => _holyPlace(b));
  inner('holyPlace', HerodLayer.doors, () => _doors(b));
  inner('holyOfHolies', HerodLayer.within, () => _holyOfHolies(b));
  inner('lampstand', HerodLayer.vessels, () {
    HolyVessels.lampstand(b, const V3(-50, houseFloor, 6));
  });
  inner('table', HerodLayer.vessels, () {
    HolyVessels.table(b, const V3(-50, houseFloor, -6));
  });
  inner('incenseAltar', HerodLayer.vessels, () {
    HolyVessels.incenseAltar(b, const V3(-66, houseFloor, 0));
  });
  inner('veil', HerodLayer.vessels, () => _veil(b));
}

const _white = 0xFFF7F3EA;

/// The great stepped pool at the Tyropoeon's mouth (Birkat el-Ḥamra), in
/// the model's cubits, where OpenStreetMap has the pool laid bare (31.7704
/// N, 35.2351 E): a soft trapezoid, its north side 70 metres, its
/// corners a little over square; and the paved plaza north of it.
const _bigPool = [
  V3(-377.4, 0, 1589.9),
  V3(-244.0, 0, 1589.9),
  V3(-237.4, 0, 1694.7),
  V3(-384.0, 0, 1694.7),
];
const _plazaZ0 = 1551.8;

/// The plaza's level: the Tyropoeon's bed there, 628.5 metres above the
/// sea.
const _siloamY = -206.6;

/// The pool at the outlet of Hezekiah's tunnel: 22.8 by 21.6 metres (Bliss
/// and Dickie).
const _tunnelX0 = -427.7, _tunnelX1 = -384.2;
const _tunnelZ0 = 1483.6, _tunnelZ1 = 1524.8;

/// Herod's palace, on the upper city's north-west, south of its towers:
/// from the citadel south over the Kishle, where its podium was dug, and
/// the Armenian garden, along the city's west wall.
const _palaceX0 = -1500.0, _palaceX1 = -1280.0;
const _palaceZ0 = 215.0, _palaceZ1 = 765.0;

/// St Anne’s. Keep the east end of the dam registered with the modern
/// dig (31.7815 N, 35.2360 E). Gibson 2011 pp. 23–25 gives approximate
/// dimensions, not surveyed corners. Model the southward widening in
/// von Wahlde's plan with a straight east edge in the mount's axes.
const _bethX1 = 142.0, bethesdaDamCentreZ = -708.0;
const _bethDam = 6.5 / cubitMetres;
const _bethZ0 = bethesdaDamN - 40 / cubitMetres;
const _bethZ1 = bethesdaDamS + 52 / cubitMetres;
const _bethNW = _bethX1 - 47 / cubitMetres;
const _bethWestDam = _bethX1 - 50 / cubitMetres;
const _bethX0 = _bethX1 - 53 / cubitMetres;

// The land cut and the pool lining must use exactly the same corners.
const bethesdaNorth = [
  (_bethNW, _bethZ0),
  (_bethX1, _bethZ0),
  (_bethX1, bethesdaDamN),
  (_bethWestDam, bethesdaDamN),
];
const bethesdaSouth = [
  (_bethWestDam, bethesdaDamS),
  (_bethX1, bethesdaDamS),
  (_bethX1, _bethZ1),
  (_bethX0, _bethZ1),
];

// One north-facing view and one reference plane for both periods.
const bethesdaEye = V3(112, 185, -627);
const bethesdaTarget = V3(112, bethesdaRim, bethesdaDamCentreZ + 15);
const bethesdaOutline = WalkOutline('Ancient pool outlines', bethesdaRim, [
  bethesdaNorth,
  bethesdaSouth,
]);

/// The mount in Jerusalem: its court 737 metres above the sea, the ground
/// kept level at its foot about the walls and Antonia's rock, and about the
/// pools and the palace.
const _israelOpening = [
  (_israelX0, _israelZ0),
  (_px, _israelZ0),
  (_px, _pzN),
  (_israelX0, _pzN),
];

final herodSite = JerusalemSite(
  dx: 0,
  dz: 0,
  level: 737,
  flats: const [
    // Where two meet the earlier is kept whole: the great pool's plaza
    // before the tunnel pool above it, and the mount last.
    Flat(-384, _plazaZ0, -237.4, 1694.7, y: _siloamY, margin: 40, blend: 80),
    // The tunnel pool three metres above it, so the streets between
    // them climb no bank.
    Flat(
      _tunnelX0 - 8,
      _tunnelZ0 - 8,
      _tunnelX1 + 8,
      _tunnelZ1 + 8,
      y: _siloamY + 6,
      margin: 20,
      blend: 60,
    ),
    Flat(_palaceX0, _palaceZ0, _palaceX1, _palaceZ1, margin: 40, blend: 120),
    // Bethesda lies within the ground kept level north of the mount.
    Flat(
      _bethX0,
      _bethZ0,
      _bethX1,
      _bethZ1,
      y: _ground,
      margin: 40,
      blend: 100,
    ),
    Flat(_agoraX0, _agoraZ0, _agoraX1, _agoraZ1, margin: 34, blend: 70),
    Flat(
      _struthionX0,
      _struthionZ0,
      _struthionX1,
      _struthionZ1,
      y: _ground,
      margin: 34,
      blend: 60,
    ),
    // The court cut before the sepulchres' mouths.
    Flat(
      _tombX - 9,
      _tombZ,
      _tombX + 9,
      _tombZ + 14,
      y: _tombY,
      margin: 2,
      blend: 16,
    ),
    ...kidronTombFlats,
    Flat(-_px, -545, _px, _pzS, y: _ground),
  ],
  // The streets' beds, level across.
  ways: const [Way(_street), Way(_westStreet)],
  // The city and its pools in finer cells.
  fine: const (-1750, -1200, 620, 2050),
  holes: const [
    [
      (_struthionX0, _struthionZ0),
      (_struthionX1, _struthionZ0),
      (_struthionX1, _struthionZ1),
      (_struthionX0, _struthionZ1),
    ],
    [(-377.4, 1589.9), (-244.0, 1589.9), (-237.4, 1694.7), (-384.0, 1694.7)],
    _tunnelFoot,
    [
      (_bathX0, _bathZ0),
      (_bathX1, _bathZ0),
      (_bathX1, _bathZ1),
      (_bathX0, _bathZ1),
    ],
    [
      (_openX0, _openZ0),
      (_openX1, _openZ0),
      (_openX1, _openZ1),
      (_openX0, _openZ1),
    ],
    bethesdaNorth,
    bethesdaSouth,
    _israelOpening,
  ],
);

/// The bath with the divided stair, between the south stairways, and the
/// open pool at the foot of the triple gate's stair: twelve metres by ten.
const _bathX0 = 31.0, _bathX1 = 39.0, _bathZ0 = 496.0, _bathZ1 = 506.0;
const _openX0 = 100.0, _openX1 = _openX0 + 12 / cubitMetres;
const _openZ0 = 531.0, _openZ1 = _openZ0 + 10 / cubitMetres;

/// The sepulchres of David, where Weill found the great rock-cut tunnels:
/// on the ridge's crest some 125 metres up from the pool at the tunnel's
/// outlet. The court before their mouths is cut level into the hill.
const _tombX = -118 / cubitMetres, _tombZ = 690 / cubitMetres;
const _tombY = -141.0;

/// The tombs in the Kidron's east bank, where OpenStreetMap has them:
/// Absalom's pillar 284 metres east and 128 south of the mount's middle
/// (31.77726 N, 35.23890 E), the tomb of the sons of Hezir 274 and 179,
/// Zechariah's 284 and 197; drawn in a line at the foot of the bank.
const _cliffX = 285 / cubitMetres;
const _absalomZ = 128 / cubitMetres, _absalomY = -95.0;
const _hezirZ = 179 / cubitMetres, _zechZ = 197 / cubitMetres;
const _cliffY = -100.0;

/// The upper market place (War 5.4.1), in the upper city east of the
/// palace: its place is not known.
const _agoraX0 = -1180.0, _agoraX1 = -1050.0;
const _agoraZ0 = 260.0, _agoraZ1 = 440.0;

/// The Struthion pool, north-west of Antonia across its moat: 52 metres
/// by 14, drawn north to south.
const _struthionX0 = -326.0, _struthionX1 = _struthionX0 + 14 / cubitMetres;
const _struthionZ1 = -471.0;
const _struthionZ0 = _struthionZ1 - 52 / cubitMetres;

/// The houses dug in the upper city, where OpenStreetMap has their
/// museums: the great house of the Herodian quarter (31.7752 N, 35.2321
/// E), about 600 square metres about a court of eight, and the burnt house
/// north-east of it (31.77559 N, 35.23270 E).
const _mansionX = -372 / cubitMetres, _mansionZ = 268 / cubitMetres;

/// About the top of the great house, for the station that looks on it.
const _mansionTop = -49.0;
const _burntX = -322 / cubitMetres, _burntZ = 233 / cubitMetres;

final House herodMansion = herodSite.houseAt(
  _mansionX,
  _mansionZ,
  23,
  23.5,
  15,
  court: .33,
  upper: 0,
  lit: true,
  seed: 6,
);
final House herodBurntHouse = herodSite.houseAt(
  _burntX,
  _burntZ,
  12,
  11,
  8.5,
  court: .28,
  upper: 3,
  lit: true,
  seed: 9,
);

/// The ground the tunnel pool's building stands on: the pool, the walk
/// round it and its outer wall.
const _tunnelOut = 9.5;
const _tunnelFoot = [
  (_tunnelX0 - _tunnelOut, _tunnelZ0 - _tunnelOut),
  (_tunnelX1 + _tunnelOut, _tunnelZ0 - _tunnelOut),
  (_tunnelX1 + _tunnelOut, _tunnelZ1 + _tunnelOut),
  (_tunnelX0 - _tunnelOut, _tunnelZ1 + _tunnelOut),
];

/// The pool of Israel's west and north sides.
const _israelX0 = _px - 110 / cubitMetres, _israelZ0 = _pzN - 38 / cubitMetres;

/// The stepped street up from Siloam to the mount's south-west corner, in
/// metres.
/// It leaves the plaza square to its north edge, and comes square onto
/// the street under the mount's west wall, which carries it on.
const _street = [
  (-163.1, 814.7),
  (-163.1, 807.7),
  (-168.1, 798.7),
  (-186.1, 785.7),
  (-190.1, 759.7),
  (-190.0, 700.0),
  (-176.0, 600.0),
  (-166.0, 450.0),
  (-162.0, 330.0),
  (-154.9, 293.0),
  (-154.9, 275.6),
];

/// The street on the tunnel pool's west. Both pass clear of the pool's
/// building, one on each side of it.
/// It leaves the plaza by its west side and comes into the great street
/// above the pool.
const _westStreet = [
  (-198.1, 821.7),
  (-236.1, 821.7),
  (-236.1, 769.7),
  (-222.0, 738.0),
  (-190.05, 722.0),
];

/// The streets' lines and breadths, for tests.
const herodStreetLines = [(_street, 15.0), (_westStreet, 10.0)];

// The walls of the city, in metres east and south of the mount's middle
// (War 5.4.2): the first from the temple's west cloister by Hippicus round
// by Siloam to the east cloister; the second from Gennath to Antonia,
// east of where the church of the Holy Sepulchre stands, which was without
// the wall.
const _firstWall = [
  // North, above the bridge, to the three towers at the citadel.
  (-150.0, 84.0),
  (-400.0, 92.0),
  (-668.0, 92.0),
  (-712.0, 84.0),
  (-770.0, 72.0),
  // South along the palace, where Suleiman's wall stands on it, and on
  // round the western hill above Hinnom.
  (-797.0, 120.0),
  (-803.0, 290.0),
  (-815.0, 400.0),
  (-822.0, 470.0),
  (-800.0, 620.0),
  (-700.0, 760.0),
  (-520.0, 880.0),
  (-320.0, 960.0),
  // Below the pools, and up the Kidron's side of the city of David.
  (-210.0, 960.0),
  (-130.0, 930.0),
  (-95.0, 860.0),
  (-70.0, 775.0),
  (-10.0, 592.0),
  (70.0, 420.0),
  (150.0, 244.0),
];
const _secondWall = [
  (-540.0, 92.0),
  (-500.0, -60.0),
  (-470.0, -300.0),
  (-430.0, -450.0),
  (-300.0, -520.0),
  (-150.0, -286.0),
];
const _cityOutline = [
  ..._secondWall,
  (150.0, -286.0),
  (150.0, 244.0),
  (70.0, 420.0),
  (-10.0, 592.0),
  (-70.0, 775.0),
  (-95.0, 860.0),
  (-130.0, 930.0),
  (-210.0, 960.0),
  (-320.0, 960.0),
  (-520.0, 880.0),
  (-700.0, 760.0),
  (-800.0, 620.0),
  (-822.0, 470.0),
  (-815.0, 400.0),
  (-803.0, 290.0),
  (-797.0, 120.0),
  (-770.0, 72.0),
  (-712.0, 84.0),
  (-668.0, 92.0),
];

void _land(MeshBuilder b, WalkModel model, String cityGround, bool ruined) {
  b.scoped(() {
    b.layer = _layerOf(HerodLayer.ground);
    herodSite.land(
      b,
      (land) => switch (land) {
        Land.olives => model.partIndex('olives'),
        Land.kidron => model.partIndex('kidron'),
        Land.hinnom => model.partIndex('hinnom'),
        Land.cityOfDavid ||
        Land.tyropoeon ||
        Land.westernHill => model.partIndex(cityGround),
        _ => null,
      },
      // The siege removes all other pool meshes. Keep their ground intact.
      openings: ruined ? const [_israelOpening] : null,
      // Between the houses the ground is trodden bare.
      trodden: (x, z) => herodSite.inside(x, z, _cityOutline),
    );
  });
}

/// Whether no house stands at ([x], [z]): on a street or by the bridge,
/// about the mount, the pools and the palace, or on the walls.
bool _noHouse(double x, double z) {
  if (x > -332 && x < _px + 20 && z > -640 && z < _stepsFoot + 45) return true;
  for (final f in herodSite.flats.take(herodSite.flats.length - 1)) {
    if (f.distance(x, z) < 16) return true;
  }
  // Under and beside the bridge, as far as the upper city's ground comes
  // up to it.
  if ((z - _bridgeZ).abs() < _bridgeHalf + 10 &&
      x < -_px &&
      x > -1100 &&
      herodSite.height(x, _bridgeZ) < 3) {
    return true;
  }
  return herodSite.near(x, z, _street, 17) ||
      herodSite.near(x, z, _westStreet, 12) ||
      herodSite.near(x, z, _firstWall, 12) ||
      herodSite.near(x, z, _secondWall, 12);
}

/// The houses of the city within its walls, as [_city] builds them: the
/// upper city's on the western hill great houses about a court, as those
/// dug in the Herodian quarter (Avigad), the lower city's and the northern
/// quarter's small and close.
final List<House> herodCityHouses = () {
  // Not where a house that was dug is drawn in its own place.
  final dug = [herodMansion, herodBurntHouse];
  bool found(double x, double z) => dug.any(
    (h) =>
        (x - h.foot.x).abs() < h.halfX + 30 &&
        (z - h.foot.z).abs() < h.halfZ + 30,
  );
  final great = herodSite.blocks(
    _cityOutline,
    size: 42,
    lane: 6,
    seed: 3,
    courts: .8,
    steep: 14,
    skip: (x, z) =>
        herodSite.landOf(x, z) != Land.westernHill ||
        _noHouse(x, z) ||
        found(x, z),
  );
  // Small houses everywhere else, and on the western hill where the
  // ground is too steep for a great one.
  // A small house may be broader than one that was dug: kept a small
  // house's breadth off those, so none lies over one.
  bool taken(double x, double z) =>
      great.any(
        (h) =>
            (x - h.foot.x).abs() < h.halfX + 4 &&
            (z - h.foot.z).abs() < h.halfZ + 4,
      ) ||
      dug.any(
        (h) =>
            (x - h.foot.x).abs() < h.halfX + 18 &&
            (z - h.foot.z).abs() < h.halfZ + 18,
      );
  return [
    ...great,
    ...herodSite.blocks(
      _cityOutline,
      size: 23,
      lane: 4.5,
      seed: 5,
      skip: (x, z) => _noHouse(x, z) || taken(x, z),
    ),
  ];
}();

void _city(MeshBuilder b) {
  // Lamps in the windows by night: the temple's own, as its fires are.
  final lamps = _layerOf == _ownLayer ? herodLampLayer : null;
  for (final h in herodCityHouses) {
    herodSite.house(b, h, lampLayer: lamps);
  }
  b
    ..tex = Tex.herodian
    ..color = 0xFFE6DCC6;
  // Hippicus stands at the first wall's bend; it is built with the palace.
  herodSite.wall(b, _firstWall, height: 26, noTower: {2, 3, 4});
  herodSite.wall(b, _secondWall, height: 24);
}

void _siloam(MeshBuilder b) {
  final y = herodSite.flats[0].y!;
  b
    ..tex = Tex.paving
    ..color = _white;
  // The plaza on its north.
  b.rect(V3.up, V3(-377.4, y, _plazaZ0), V3(-244.0, y, 1589.9), cell: 20);
  // Three flights of five steps, landings between, on the north, east and
  // west; the south a wall.
  JerusalemSite.flightPool(
    b,
    _bigPool,
    y,
    water: TempleColor.water,
    cut: true,
    stepped: const {0},
  );
}

void _tunnelPool(MeshBuilder b) {
  const x0 = _tunnelX0, x1 = _tunnelX1, z0 = _tunnelZ0, z1 = _tunnelZ1;
  // On its own level, above the great pool's plaza: founded where the
  // ground falls from it, the ground held back where it rises.
  final y = herodSite.flats[1].y!;
  const walk = 7.0, wall = 2.5, roof = 12.0;
  b
    ..tex = Tex.herodian
    ..color = 0xFFE6DCC6;
  herodSite.skirt(b, _tunnelFoot, y);
  b
    ..tex = Tex.paving
    ..color = _white;
  // The floor under the east and west sides, which have no wall.
  b
    ..rect(
      V3.up,
      V3(x0 - walk - wall, y, z0 - walk),
      V3(x0 - walk, y, z1 + walk),
      cell: 20,
    )
    ..rect(
      V3.up,
      V3(x1 + walk, y, z0 - walk),
      V3(x1 + walk + wall, y, z1 + walk),
      cell: 20,
    );
  // The walk round under the colonnade.
  b
    ..rect(V3.up, V3(x0 - walk, y, z0 - walk), V3(x1 + walk, y, z0), cell: 20)
    ..rect(V3.up, V3(x0 - walk, y, z1), V3(x1 + walk, y, z1 + walk), cell: 20)
    ..rect(V3.up, V3(x0 - walk, y, z0), V3(x0, y, z1), cell: 20)
    ..rect(V3.up, V3(x1, y, z0), V3(x1 + walk, y, z1), cell: 20);
  // The pool's walls inside, down to the water.
  final w = y - 3;
  b
    ..rect(const V3(0, 0, 1), V3(x0, w, z0), V3(x1, y, z0), cell: 20)
    ..rect(const V3(0, 0, -1), V3(x0, w, z1), V3(x1, y, z1), cell: 20)
    ..rect(const V3(1, 0, 0), V3(x0, w, z0), V3(x0, y, z1), cell: 20)
    ..rect(const V3(-1, 0, 0), V3(x1, w, z0), V3(x1, y, z1), cell: 20);
  // Columns at the pool's edge, with a low rounded banister between, and
  // the covering stones over the walk.
  b
    ..tex = Tex.ashlar
    ..color = _white;
  final edge = [
    for (var x = x0; x <= x1 + .1; x += (x1 - x0) / 6) ...[
      V3(x, y, z0),
      V3(x, y, z1),
    ],
    for (var z = z0 + (z1 - z0) / 6; z < z1 - .1; z += (z1 - z0) / 6) ...[
      V3(x0, y, z),
      V3(x1, y, z),
    ],
  ];
  for (final p in edge) {
    b.box(
      V3(p.x - .8, y, p.z - .8),
      V3(p.x + .8, y + roof, p.z + .8),
      cell: 20,
      open: const {'bottom'},
    );
  }
  for (final (a, c) in [
    (V3(x0, y, z0), V3(x1, y, z0)),
    (V3(x0, y, z1), V3(x1, y, z1)),
    (V3(x0, y, z0), V3(x0, y, z1)),
    (V3(x1, y, z0), V3(x1, y, z1)),
  ]) {
    final lo = V3(math.min(a.x, c.x) - .3, y, math.min(a.z, c.z) - .3);
    final hi = V3(math.max(a.x, c.x) + .3, y + 1.4, math.max(a.z, c.z) + .3);
    b.box(lo, hi, cell: 20, open: const {'bottom'});
  }
  b
    ..box(
      V3(x0 - walk, y + roof, z0 - walk),
      V3(x1 + walk, y + roof + 1.5, z0 + 1),
      cell: 30,
      open: const {'bottom'},
    )
    ..box(
      V3(x0 - walk, y + roof, z1 - 1),
      V3(x1 + walk, y + roof + 1.5, z1 + walk),
      cell: 30,
      open: const {'bottom'},
    )
    ..box(
      V3(x0 - walk, y + roof, z0 + 1),
      V3(x0 + 1, y + roof + 1.5, z1 - 1),
      cell: 30,
      open: const {'bottom'},
    )
    ..box(
      V3(x1 - 1, y + roof, z0 + 1),
      V3(x1 + walk, y + roof + 1.5, z1 - 1),
      cell: 30,
      open: const {'bottom'},
    );
  // The outer wall round, under the roof's outer edge.
  b
    ..box(
      V3(x0 - walk - wall, y - 1, z0 - walk - wall),
      V3(x1 + walk + wall, y + roof, z0 - walk),
      cell: 30,
      open: const {'bottom'},
    )
    ..box(
      V3(x0 - walk - wall, y - 1, z1 + walk),
      V3(x1 + walk + wall, y + roof, z1 + walk + wall),
      cell: 30,
      open: const {'bottom'},
    );
  b.pool(TempleColor.water, () {
    b.rect(V3.up, V3(x0, w + .6, z0), V3(x1, w + .6, z1), cell: 40);
  });
}

void _streetUp(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = 0xFFEDE4D0;
  // From the plaza's paving to the paving at the mount's foot.
  final plaza = herodSite.flats[0].y!;
  final run = _streetRun = herodSite.road(
    b,
    _street,
    from: plaza,
    to: _ground + .05,
  );
  V3 on(List<(double, double)> line, int i) {
    final (x, z) = herodSite.model(line[i].$1, line[i].$2);
    return V3(x, 0, z);
  }

  final west = on(_westStreet, _westStreet.length - 1);
  herodSite.road(
    b,
    _westStreet,
    width: 10,
    from: plaza,
    to: run.levelNear(west.x, west.z),
  );
  _streetShops(b, run);
  _streetDrain(b, run);
  _podium(b, run);
}

const _streetHalf = 7.5;

/// Small shops along both sides of the street, each a room of about three
/// metres open to the paving, as those found beside it.
void _streetShops(MeshBuilder b, Paved run) {
  const deep = 6.0, wide = 5.6, high = 7.0, pitch = 6.2;
  b
    ..tex = Tex.houseStone
    ..color = 0xFFE8DFCC;
  var k = 0;
  for (var s = 30.0; s < run.length - 60; s += pitch, k++) {
    final p = run.at(s), d = run.dir(s);
    for (final side in [-1.0, 1.0]) {
      // Here and there a gap, an alley between them.
      if (JerusalemSite.chance(k, side.round(), 41) < .16) continue;
      final out = d.cross(V3.up).unit * side;
      final o = p + out * (_streetHalf + .4), far = o + out * deep;
      if (herodSite.flats
              .take(herodSite.flats.length - 1)
              .any((f) => f.distance(far.x, far.z) < 6) ||
          herodSite.near(far.x, far.z, _westStreet, 8) ||
          far.z < _stepsFoot + 30) {
        continue;
      }
      b.scoped(() {
        // Built facing +x, turned to face the street.
        b
          ..origin = V3(o.x, 0, o.z)
          ..yaw = math.atan2(-out.z, -out.x);
        final y = p.y - .3;
        block(
          b,
          V3(-deep, y - 2.5, -wide / 2),
          V3(0, y + high, wide / 2),
          holes: {
            '+x': [(V3(0, y, -1.5), V3(0, y + 4.5, 1.5))],
          },
          back: (a, du, dv) => b.scoped(() {
            b
              ..tex = Tex.solid
              ..color = 0xFF2A241C;
            b.quad(a + dv, a + du + dv, a + du, a, normal: const V3(1, 0, 0));
          }),
          cell: 6,
        );
      });
    }
  }
}

/// The covers over the drain that runs under the street: a slab with two
/// holes to lift it by, as the one found by the podium.
void _streetDrain(MeshBuilder b, Paved run) {
  b.tex = Tex.solid;
  for (var s = 55.0; s < run.length - 20; s += 46) {
    final p = run.at(s), d = run.dir(s);
    final across = d.cross(V3.up).unit;
    final c = p + across * 2.6 + const V3(0, .04, 0);
    final u = d * .57, v = across * .5;
    b.color = 0xFFCDBFA6;
    b.quad(c - u - v, c + u - v, c + u + v, c - u + v, normal: V3.up);
    b.color = 0xFF2A241C;
    for (final t in [-.3, .3]) {
      final h = c + d * t + const V3(0, .03, 0);
      final hu = d * .08, hv = across * .08;
      b.quad(h - hu - hv, h + hu - hv, h + hu + hv, h - hu + hv, normal: V3.up);
    }
  }
}

/// The stepped podium against the street's east kerb, about 220 metres up
/// from the pool: four courses, each set in from the one below.
void _podium(MeshBuilder b, Paved run) {
  const s = 220 / cubitMetres;
  if (s > run.length) return;
  final p = run.at(s), d = run.dir(s);
  var out = d.cross(V3.up).unit;
  if (out.x < 0) out = -out;
  final c = p + out * (_streetHalf - 1.9);
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE9D0C6;
  b.scoped(() {
    b
      ..origin = V3(c.x, p.y, c.z)
      ..yaw = math.atan2(d.z, d.x);
    for (var k = 0; k < 4; k++) {
      // Longer along the street than across it; its steps on three sides.
      block(
        b,
        V3(-3.4 + k * .65, k * .52, -1.8 + k * .45),
        V3(3.4 - k * .65, (k + 1) * .52, 1.8),
        cell: 3,
      );
    }
  });
}

/// Herod's three towers (War 5.4.3), in metres along the old wall: each
/// its side, the height of its solid base, and its whole height, in
/// cubits. Hippicus, Phasael and Mariamne. Phasael is set where the tower
/// of his stones stands in the citadel's north-east (31.7765 N, 35.2284
/// E), Hippicus at the citadel's north-west, Mariamne east of them.
const _towers = [
  (-770.0, 72.0, 25.0, 30.0, 80.0),
  (-712.0, 84.0, 40.0, 40.0, 90.0),
  (-668.0, 92.0, 20.0, 20.0, 50.0),
];

/// A plain column on [foot], [high] to the top of its capital.
void _plainColumn(MeshBuilder b, V3 foot, double high) => b.scoped(() {
  b
    ..tex = Tex.marble
    ..color = TempleColor.white
    ..maxSegments = 8;
  b.cylinder(foot, foot + V3(0, high - .8, 0), .9, piece: 30);
  b.box(foot + V3(-1.2, high - .8, -1.2), foot + V3(1.2, high, 1.2), cell: 4);
});

/// The upper market place: a paved square with a cloister round it and
/// shops behind, a way in at the middle of each side.
void _agora(MeshBuilder b) {
  const x0 = _agoraX0, x1 = _agoraX1, z0 = _agoraZ0, z1 = _agoraZ1;
  final y = herodSite.flats[4].y!;
  const shop = 10.0, walk = 9.0, high = 12.0, gate = 12.0;
  b
    ..tex = Tex.paving
    ..color = _white;
  b.rect(V3.up, V3(x0, y + .15, z0), V3(x1, y + .15, z1), cell: 10);
  // One half of a side from [a] to [c], [inward] toward the square: the
  // shops' range, the columns before it, and the cloister's roof.
  void range(V3 a, V3 c, V3 inward) {
    final lo = V3(
      [a.x, c.x, a.x + inward.x * shop].reduce(math.min),
      y,
      [a.z, c.z, a.z + inward.z * shop].reduce(math.min),
    );
    final hi = V3(
      [a.x, c.x, a.x + inward.x * shop].reduce(math.max),
      y + high,
      [a.z, c.z, a.z + inward.z * shop].reduce(math.max),
    );
    b
      ..tex = Tex.houseStone
      ..color = 0xFFE8DFCC;
    b.box(lo, hi, cell: 6, open: const {'bottom'});
    final n = math.max(1, ((c - a).length / 9).round());
    for (var i = 0; i <= n; i++) {
      final p = a + (c - a) * (i / n) + inward * (shop + walk);
      _plainColumn(b, V3(p.x, y, p.z), high - 1.5);
      // A shop's door between each pair of columns.
      if (i == n) continue;
      final d = a + (c - a) * ((i + .5) / n) + inward * (shop + .06);
      final along = (c - a).unit * 1.6;
      b
        ..tex = Tex.solid
        ..color = 0xFF2A241C;
      b.quad(
        V3(d.x - along.x, y + 5, d.z - along.z),
        V3(d.x + along.x, y + 5, d.z + along.z),
        V3(d.x + along.x, y + .15, d.z + along.z),
        V3(d.x - along.x, y + .15, d.z - along.z),
        normal: inward,
      );
    }
    final e = inward * (shop + walk + 1.2), s = inward * shop;
    b
      ..tex = Tex.ashlar
      ..color = _white;
    b.box(
      V3(
        [a.x + s.x, c.x + s.x, a.x + e.x].reduce(math.min),
        y + high - 1.5,
        [a.z + s.z, c.z + s.z, a.z + e.z].reduce(math.min),
      ),
      V3(
        [a.x + s.x, c.x + s.x, a.x + e.x].reduce(math.max),
        y + high,
        [a.z + s.z, c.z + s.z, a.z + e.z].reduce(math.max),
      ),
      cell: 10,
    );
  }

  const mx = (x0 + x1) / 2, mz = (z0 + z1) / 2;
  for (final (a, c, inward) in [
    (V3(x0, 0, z0), V3(mx - gate, 0, z0), const V3(0, 0, 1)),
    (V3(mx + gate, 0, z0), V3(x1, 0, z0), const V3(0, 0, 1)),
    (V3(x0, 0, z1), V3(mx - gate, 0, z1), const V3(0, 0, -1)),
    (V3(mx + gate, 0, z1), V3(x1, 0, z1), const V3(0, 0, -1)),
    (V3(x0, 0, z0 + shop), V3(x0, 0, mz - gate), const V3(1, 0, 0)),
    (V3(x0, 0, mz + gate), V3(x0, 0, z1 - shop), const V3(1, 0, 0)),
    (V3(x1, 0, z0 + shop), V3(x1, 0, mz - gate), const V3(-1, 0, 0)),
    (V3(x1, 0, mz + gate), V3(x1, 0, z1 - shop), const V3(-1, 0, 0)),
  ]) {
    range(a, c, inward);
  }
}

/// The Struthion pool, open to the sky, with steps cut down its sides.
void _struthion(MeshBuilder b) {
  b
    ..tex = Tex.rock
    ..color = 0xFFD8C8A8;
  JerusalemSite.steppedPool(
    b,
    _struthionX0,
    _struthionZ0,
    _struthionX1,
    _struthionZ1,
    _ground,
    steps: 4,
    run: 1.6,
    rise: 2.2,
    water: 0xFF6E98C2,
    cut: true,
  );
}

void _palace(MeshBuilder b) {
  final y = herodSite.surface(
    (_palaceX0 + _palaceX1) / 2,
    (_palaceZ0 + _palaceZ1) / 2,
  );
  b
    ..tex = Tex.herodian
    ..color = _white
    ..maxSegments = 8;
  // The towers: a solid base of great stones, and the rooms above it set
  // in a little, under battlements.
  for (final (mx, mz, side, solid, height) in _towers) {
    final (x, z) = herodSite.model(mx, mz);
    final foot = herodSite.surface(x, z) - 3, h = side / 2;
    b.box(
      V3(x - h, foot, z - h),
      V3(x + h, foot + 3 + solid, z + h),
      cell: 10,
      open: const {'bottom'},
    );
    final top = foot + 3 + height, in_ = h - 2.5;
    b.tex = Tex.ashlar;
    b.box(
      V3(x - in_, foot + 3 + solid, z - in_),
      V3(x + in_, top - 3, z + in_),
      cell: 10,
      open: const {'bottom'},
    );
    // The battlements, standing out over the wall.
    b.box(
      V3(x - in_ - 1, top - 3, z - in_ - 1),
      V3(x + in_ + 1, top, z + in_ + 1),
      cell: 10,
    );
    b.tex = Tex.herodian;
  }
  // The wall round, thirty cubits high, with towers at equal distances
  // (War 5.4.4).
  const t = 4.0, h = 30.0;
  b
    ..box(
      V3(_palaceX0, y - 3, _palaceZ0),
      V3(_palaceX1, y + h, _palaceZ0 + t),
      cell: 15,
      open: const {'bottom'},
    )
    ..box(
      V3(_palaceX0, y - 3, _palaceZ1 - t),
      V3(_palaceX1, y + h, _palaceZ1),
      cell: 15,
      open: const {'bottom'},
    )
    ..box(
      V3(_palaceX0, y - 3, _palaceZ0 + t),
      V3(_palaceX0 + t, y + h, _palaceZ1 - t),
      cell: 15,
      open: const {'bottom'},
    )
    ..box(
      V3(_palaceX1 - t, y - 3, _palaceZ0 + t),
      V3(_palaceX1, y + h, _palaceZ1 - t),
      cell: 15,
      open: const {'bottom'},
    );
  for (final x in [_palaceX0, _palaceX1]) {
    for (var z = _palaceZ0; z <= _palaceZ1 + 1; z += 110) {
      b.box(
        V3(x - 8, y - 3, z - 8),
        V3(x + 8, y + h + 8, z + 8),
        cell: 15,
        open: const {'bottom'},
      );
    }
  }
  const mid = (_palaceX0 + _palaceX1) / 2;

  void column(double x, double z, double high) =>
      _plainColumn(b, V3(x, y, z), high);

  // The two great houses (War 5.4.4), each four ranges of two storeys
  // about a paved court with a cloister round it, its banqueting hall
  // the higher range, away from the garden.
  for (final (z0, z1, hallNorth) in [
    (_palaceZ0 + 18, _palaceZ0 + 150, true),
    (_palaceZ1 - 150, _palaceZ1 - 18, false),
  ]) {
    const hw = 86.0, deep = 26.0, high = 28.0, hall = 40.0, porch = 13.0;
    b
      ..tex = Tex.ashlar
      ..color = _white;
    b
      ..box(
        V3(mid - hw, y, z0),
        V3(mid + hw, y + (hallNorth ? hall : high), z0 + deep),
        cell: 10,
        open: const {'bottom'},
      )
      ..box(
        V3(mid - hw, y, z1 - deep),
        V3(mid + hw, y + (hallNorth ? high : hall), z1),
        cell: 10,
        open: const {'bottom'},
      )
      ..box(
        V3(mid - hw, y, z0 + deep),
        V3(mid - hw + deep, y + high, z1 - deep),
        cell: 10,
        open: const {'bottom'},
      )
      ..box(
        V3(mid + hw - deep, y, z0 + deep),
        V3(mid + hw, y + high, z1 - deep),
        cell: 10,
        open: const {'bottom'},
      );
    // The court, and the cloister round it: columns, and its roof from
    // them back to the ranges.
    final cx0 = mid - hw + deep, cx1 = mid + hw - deep;
    final cz0 = z0 + deep, cz1 = z1 - deep;
    b
      ..tex = Tex.paving
      ..color = _white;
    b.rect(V3.up, V3(cx0, y + .1, cz0), V3(cx1, y + .1, cz1), cell: 10);
    const walk = 8.0;
    final nx = ((cx1 - cx0 - 2 * walk) / 8.5).round();
    final nz = ((cz1 - cz0 - 2 * walk) / 8.5).round();
    for (var i = 0; i <= nx; i++) {
      final x = cx0 + walk + (cx1 - cx0 - 2 * walk) * i / nx;
      column(x, cz0 + walk, porch);
      column(x, cz1 - walk, porch);
    }
    for (var j = 1; j < nz; j++) {
      final z = cz0 + walk + (cz1 - cz0 - 2 * walk) * j / nz;
      column(cx0 + walk, z, porch);
      column(cx1 - walk, z, porch);
    }
    b
      ..tex = Tex.ashlar
      ..color = _white;
    const e = walk + 1.2;
    b
      ..box(
        V3(cx0, y + porch, cz0),
        V3(cx1, y + porch + 1.5, cz0 + e),
        cell: 10,
      )
      ..box(
        V3(cx0, y + porch, cz1 - e),
        V3(cx1, y + porch + 1.5, cz1),
        cell: 10,
      )
      ..box(
        V3(cx0, y + porch, cz0 + e),
        V3(cx0 + e, y + porch + 1.5, cz1 - e),
        cell: 10,
      )
      ..box(
        V3(cx1 - e, y + porch, cz0 + e),
        V3(cx1, y + porch + 1.5, cz1 - e),
        cell: 10,
      );
  }

  // Between them the garden: groves and walks, long canals, a basin in
  // the middle, cloisters along its sides and dovecotes at its corners.
  const gz0 = _palaceZ0 + 162, gz1 = _palaceZ1 - 162;
  const gx0 = _palaceX0 + t, gx1 = _palaceX1 - t;
  b
    ..tex = Tex.solid
    ..color = 0xFF9BA56E;
  b.rect(V3.up, V3(gx0, y + .1, gz0), V3(gx1, y + .1, gz1), cell: 40);
  // The walks, crossing at the basin.
  b
    ..tex = Tex.paving
    ..color = _white;
  const gmz = (gz0 + gz1) / 2;
  b
    ..rect(V3.up, V3(mid - 5, y + .2, gz0), V3(mid + 5, y + .2, gz1), cell: 10)
    ..rect(V3.up, V3(gx0, y + .2, gmz - 5), V3(gx1, y + .2, gmz + 5), cell: 10);
  for (final cx in [mid - 42, mid + 42]) {
    for (final (z0, z1) in [(gz0 + 14, gmz - 22), (gmz + 22, gz1 - 14)]) {
      // A canal: its kerb of stone, and the water within.
      b
        ..tex = Tex.ashlar
        ..color = _white;
      b.box(V3(cx - 6, y, z0), V3(cx + 6, y + .9, z1), cell: 6);
      b.pool(TempleColor.water, () {
        b.rect(
          V3.up,
          V3(cx - 4.8, y + .95, z0 + 1.2),
          V3(cx + 4.8, y + .95, z1 - 1.2),
          cell: 20,
        );
      });
    }
  }
  b
    ..tex = Tex.ashlar
    ..color = _white;
  b.cylinder(
    V3(mid, y, gmz),
    V3(mid, y + 1.1, gmz),
    12,
    segments: 16,
    piece: 4,
  );
  b
    ..tex = Tex.solid
    ..color = TempleColor.water;
  b.cylinder(
    V3(mid, y + 1.1, gmz),
    V3(mid, y + 1.18, gmz),
    10.5,
    segments: 16,
    piece: 4,
  );
  // The cloisters along the garden's east and west.
  for (final (x, dir) in [(gx0, 1.0), (gx1, -1.0)]) {
    final n = ((gz1 - gz0 - 30) / 9).round();
    for (var i = 0; i <= n; i++) {
      column(x + dir * 11, gz0 + 15 + (gz1 - gz0 - 30) * i / n, 13);
    }
    b
      ..tex = Tex.ashlar
      ..color = _white;
    b.box(
      V3(math.min(x, x + dir * 12.4), y + 13, gz0 + 13),
      V3(math.max(x, x + dir * 12.4), y + 14.5, gz1 - 13),
      cell: 10,
    );
  }
  // The dovecotes: round towers with a low cone for a roof.
  for (final x in [gx0 + 28, gx1 - 28]) {
    for (final z in [gz0 + 10, gz1 - 10]) {
      b
        ..tex = Tex.houseStone
        ..color = _white;
      b.cylinder(V3(x, y, z), V3(x, y + 15, z), 5, piece: 6, caps: false);
      b
        ..tex = Tex.plaster
        ..color = 0xFFE4D8C4;
      b.cylinder(V3(x, y + 15, z), V3(x, y + 18, z), 5.6, r2: .4, piece: 6);
    }
  }
  // The groves.
  for (var i = 0; i < 6; i++) {
    for (var j = 0; j < 8; j++) {
      final x = gx0 + 24 + i * (gx1 - gx0 - 48) / 5;
      final z = gz0 + 22 + j * (gz1 - gz0 - 44) / 7;
      if ((x - mid).abs() < 9 || (z - gmz).abs() < 16) continue;
      if (((x - mid).abs() - 42).abs() < 10) continue;
      herodSite.olive(b, x, z, size: 12);
    }
  }
}

/// The immersion pools south of the mount: the bathhouse between the two
/// stairways (Ritmeyer), with one bath in its court whose stair is parted
/// down the middle; and at the foot of the triple gate's stair a house of
/// three vaulted baths with an open stepped pool beside it.
void _mikvaot(MeshBuilder b) {
  const y = _ground;
  void dark(V3 a, V3 du, V3 dv, V3 n) => b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF2A241C;
    b.quad(a + dv, a + du + dv, a + du, a, normal: n);
  });
  b
    ..tex = Tex.ashlar
    ..color = _white;
  // The bathhouse: its rooms on the north, doors to a walled court.
  block(
    b,
    const V3(24, y, 481),
    const V3(52, y + 9, 493),
    holes: {
      '+z': [
        for (var i = 0; i < 3; i++)
          (V3(27.5 + i * 9, y, 493), V3(30.5 + i * 9, y + 4.5, 493)),
      ],
    },
    back: (a, du, dv) => dark(a, du, dv, const V3(0, 0, 1)),
    cell: 6,
  );
  for (final (lo, hi) in const [
    (V3(24, y, 493), V3(24.8, y + 3.5, 509)),
    (V3(51.2, y, 493), V3(52, y + 3.5, 509)),
    (V3(24.8, y, 508.2), V3(41, y + 3.5, 509)),
    (V3(45, y, 508.2), V3(51.2, y + 3.5, 509)),
  ]) {
    b.box(lo, hi, cell: 4, open: const {'bottom'});
  }
  // The bath in the court: seven steps down to the water, a low wall
  // down their middle parting those going down from those coming up.
  b
    ..tex = Tex.plaster
    ..color = 0xFFE4D8C4;
  const rise = .7, n = 7, mid = (_bathX0 + _bathX1) / 2;
  const water = y - n * rise + .02, basin = _bathZ1 - n + 1;
  for (var k = 0; k < n; k++) {
    final za = _bathZ1 - k, zb = k == n - 1 ? _bathZ0 : za - 1;
    final top = y - k * rise, hgt = k == n - 1 ? water : top - rise;
    b.quad(
      V3(_bathX0, hgt, za),
      V3(_bathX1, hgt, za),
      V3(_bathX1, top, za),
      V3(_bathX0, top, za),
      normal: const V3(0, 0, -1),
    );
    b
      ..quad(
        V3(_bathX0, hgt, zb),
        V3(_bathX0, hgt, za),
        V3(_bathX0, y, za),
        V3(_bathX0, y, zb),
        normal: const V3(1, 0, 0),
      )
      ..quad(
        V3(_bathX1, hgt, za),
        V3(_bathX1, hgt, zb),
        V3(_bathX1, y, zb),
        V3(_bathX1, y, za),
        normal: const V3(-1, 0, 0),
      );
    if (k == n - 1) break;
    b.rect(V3.up, V3(_bathX0, hgt, zb), V3(_bathX1, hgt, za));
    b.box(
      V3(mid - .15, hgt, zb),
      V3(mid + .15, hgt + .6, za),
      open: const {'bottom'},
    );
  }
  b.rect(
    const V3(0, 0, 1),
    const V3(_bathX0, water, _bathZ0),
    const V3(_bathX1, y, _bathZ0),
  );
  b.pool(0xFF6E98C2, () {
    b.rect(
      V3.up,
      const V3(_bathX0, water, _bathZ0),
      const V3(_bathX1, water, basin),
    );
  });
  // At the foot of the triple gate's stair: the house of three vaulted
  // baths behind a front of hewn stone, and the open pool, stepped on all
  // four sides.
  b
    ..tex = Tex.ashlar
    ..color = _white;
  const hx0 = _openX0 - 34, hx1 = _openX0 - 4;
  block(
    b,
    const V3(hx0, y, _openZ0),
    const V3(hx1, y + 9, _openZ1),
    holes: {
      '+x': [
        for (var i = 0; i < 3; i++)
          (
            V3(hx1, y, _openZ0 + 2 + i * 6.2),
            V3(hx1, y + 4.5, _openZ0 + 4.8 + i * 6.2),
          ),
      ],
    },
    back: (a, du, dv) => dark(a, du, dv, const V3(1, 0, 0)),
    cell: 6,
  );
  b
    ..tex = Tex.plaster
    ..color = 0xFFE4D8C4;
  JerusalemSite.steppedPool(
    b,
    _openX0,
    _openZ0,
    _openX1,
    _openZ1,
    y,
    steps: 5,
    run: 1.4,
    rise: .7,
    water: 0xFF6E98C2,
    cut: true,
  );
  // The paving about them, from the street at the stair's foot.
  b
    ..tex = Tex.paving
    ..color = 0xFFEDE5D4
    ..ground = true;
  const p = y + .05;
  final street = _stepsFoot + 13;
  b
    ..rect(V3.up, V3(hx0 - 4, p, street), V3(_openX1 + 4, p, _openZ0), cell: 6)
    ..rect(
      V3.up,
      const V3(hx0 - 4, p, _openZ0),
      const V3(hx0, p, _openZ1),
      cell: 6,
    )
    ..rect(
      V3.up,
      const V3(hx1, p, _openZ0),
      const V3(_openX0, p, _openZ1),
      cell: 6,
    )
    ..rect(
      V3.up,
      const V3(_openX1, p, _openZ0),
      const V3(_openX1 + 4, p, _openZ1),
      cell: 6,
    )
    ..rect(
      V3.up,
      const V3(hx0 - 4, p, _openZ1),
      const V3(_openX1 + 4, p, _openZ1 + 4),
      cell: 6,
    );
  b.ground = false;
}

/// The sepulchres of David: the mouths of the two great tunnels in the
/// rock, the western (T1) 2.4 metres broad and 3.7 high, and before it
/// Herod's memorial of white stone, drawn as a doorway.
void _davidTombs(MeshBuilder b) {
  const y = _tombY, z1 = _tombZ;
  const t1 = _tombX - 4, t2 = _tombX + 4.5;
  const w = 2.4 / cubitMetres / 2;
  b
    ..tex = Tex.rock
    ..color = 0xFFD8C8A8;
  block(
    b,
    const V3(_tombX - 12, y - 4, z1 - 12),
    const V3(_tombX + 12, y + 10, z1),
    open: {'bottom'},
    holes: {
      '+z': [
        (const V3(t1 - w, y, z1), const V3(t1 + w, y + 7, z1)),
        (const V3(t2 - w, y, z1), const V3(t2 + w, y + 3.5, z1)),
      ],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF1E1A15;
      b.quad(a + dv, a + du + dv, a + du, a, normal: const V3(0, 0, 1));
    }),
    cell: 8,
  );
  b
    ..tex = Tex.ashlar
    ..color = 0xFFFBF8F0;
  for (final x in [t1 - w - 2, t1 + w]) {
    b.box(V3(x, y, z1), V3(x + 2, y + 8, z1 + 2), open: const {'bottom'});
  }
  b.box(
    const V3(t1 - w - 2.6, y + 8, z1),
    const V3(t1 + w + 2.6, y + 9.8, z1 + 2.6),
    cell: 3,
  );
}

/// The tombs cut in the rock of the Kidron's east bank: Absalom's pillar,
/// the tomb of the sons of Hezir, and Zechariah's.
void _kidronTombs(MeshBuilder b) {
  const rock = 0xFFF4EBD6, m = 1 / cubitMetres;
  b
    ..tex = Tex.rock
    ..color = rock;
  // A square pier standing on [y], [side] broad and [high].
  void pier(double x, double y, double z, double side, double high) => b.box(
    V3(x - side / 2, y, z - side / 2),
    V3(x + side / 2, y + high, z + side / 2),
    open: const {'bottom'},
    cell: 6,
  );
  // Absalom's pillar: a stepped base, a cube cut from the rock, and built
  // on it a square attic, a drum and a hollow-sided cone; 19.7 metres.
  const ax = _cliffX - 10, ay = _absalomY;
  b.box(
    const V3(_cliffX + 2, ay - 4, _absalomZ - 13),
    const V3(_cliffX + 22, ay + 13, _absalomZ + 13),
    open: const {'bottom'},
    cell: 8,
  );
  pier(ax, ay, _absalomZ, 7.5 * m, 1.5 * m);
  pier(ax, ay + 1.5 * m, _absalomZ, 6.5 * m, .5 * m);
  pier(ax, ay + 2 * m, _absalomZ, 6 * m, 6.4 * m);
  b
    ..tex = Tex.ashlar
    ..color = 0xFFEFE6D2;
  var y = ay + 8.4 * m;
  pier(ax, y, _absalomZ, 6 * m, 2 * m);
  y += 2 * m;
  b.cylinder(
    V3(ax, y, _absalomZ),
    V3(ax, y + 2.5 * m, _absalomZ),
    2.9 * m,
    segments: 16,
    piece: 6,
  );
  y += 2.5 * m;
  const rings = 5, cone = 6.3 * m;
  double radius(int k) => 2.9 * m * math.pow(1 - k / rings, 1.9) + .25;
  for (var k = 0; k < rings; k++) {
    b.cylinder(
      V3(ax, y + cone * k / rings, _absalomZ),
      V3(ax, y + cone * (k + 1) / rings, _absalomZ),
      radius(k),
      r2: radius(k + 1),
      segments: 16,
      caps: false,
      piece: 6,
    );
  }
  // The cliff, some fifteen metres, with the porch of the sons of Hezir
  // cut in it six metres up: two columns between its side posts.
  b
    ..tex = Tex.rock
    ..color = rock;
  const top = _cliffY + 15 * m, porch = _cliffY + 6 * m;
  const pw = 6.4 * m / 2, ph = 3 * m;
  block(
    b,
    const V3(_cliffX, _cliffY - 6, _hezirZ - 22),
    const V3(_cliffX + 80, top, _zechZ + 26),
    open: {'bottom'},
    holes: {
      '-x': [
        (
          const V3(_cliffX, porch, _hezirZ - pw),
          const V3(_cliffX, porch + ph, _hezirZ + pw),
        ),
      ],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF1E1A15;
      b.quad(a + dv, a + du + dv, a + du, a, normal: const V3(-1, 0, 0));
    }),
    cell: 10,
  );
  b.color = 0xFFEADFC8;
  for (final z in [_hezirZ - pw / 3, _hezirZ + pw / 3]) {
    b.cylinder(
      V3(_cliffX + .5, porch, z),
      V3(_cliffX + .5, porch + ph, z),
      .45,
      segments: 10,
      caps: false,
      piece: 6,
    );
  }
  // Its Doric frieze over the porch.
  b.box(
    const V3(_cliffX - .25, porch + ph, _hezirZ - pw - 1),
    const V3(_cliffX, porch + ph + .95 * m, _hezirZ + pw + 1),
    cell: 3,
  );
  // Zechariah's: one stone cut free of the cliff, a cube with a pyramid
  // on it.
  b.color = rock;
  const zx = _cliffX - 10, side = 5.5 * m, cube = 7.5 * m, tip = 12 * m;
  pier(zx, _cliffY, _zechZ, side, cube);
  const apex = V3(zx, _cliffY + tip, _zechZ);
  final corners = [
    for (final (dx, dz) in const [(-1, -1), (1, -1), (1, 1), (-1, 1)])
      V3(zx + dx * side / 2, _cliffY + cube, _zechZ + dz * side / 2),
  ];
  for (var i = 0; i < 4; i++) {
    final a = corners[i], c = corners[(i + 1) % 4];
    final out = (a + c) * .5 - V3(zx, a.y, _zechZ);
    b.tri(a, c, apex, normal: V3(out.x, side / 2, out.z).unit);
  }
}

const _bethRise = .55, _bethNorthDrop = 4.0;
const _bethFlights = [4, 3, 2];
final _bethSouthDrop = _bethFlights.reduce((a, b) => a + b) * _bethRise;

// The general terrain is level at the rim. Within each cut, let the
// walker stand on the mesh steps above the water instead of on that plane.
double? _bethesdaFloor(double x, double z) {
  if (x <= _bethX0 || x >= _bethX1 || z <= _bethZ0 || z >= _bethZ1) {
    return null;
  }
  if (z >= bethesdaDamN && z <= bethesdaDamS) return null;
  final north = z < bethesdaDamN;
  final outline = north ? bethesdaNorth : bethesdaSouth;
  final (x0, z0) = outline.first;
  final (x1, z1) = outline.last;
  final west = x0 + (x1 - x0) * (z - z0) / (z1 - z0);
  if (x <= west) return null;
  return bethesdaRim - (north ? _bethNorthDrop : _bethSouthDrop);
}

void _bethesda(MeshBuilder b) {
  const y = bethesdaRim, damN = bethesdaDamN, damS = bethesdaDamS;
  List<V3> rim(List<(double, double)> outline) => [
    for (final (x, z) in outline) V3(x, 0, z),
  ];
  b
    ..tex = Tex.plaster
    ..color = 0xFFD4C6AB;
  // Only the lining above the assumed water level is visible.
  JerusalemSite.flightPool(
    b,
    rim(bethesdaNorth),
    y,
    stepped: const {},
    flights: const [1],
    spans: 10,
    rise: _bethNorthDrop,
    water: 0xFF48777E,
    cut: true,
  );
  // Gibson F306–309 on the west. The visible sequence of flights is
  // after von Wahlde. Individual tread and landing sizes are estimates.
  JerusalemSite.flightPool(
    b,
    rim(bethesdaSouth),
    y,
    stepped: const {3},
    flights: _bethFlights,
    spans: 24,
    tread: 1.1,
    rise: _bethRise,
    landing: 5,
    water: 0xFF568D91,
    cut: true,
  );
  // Paved approach between the straight west porch and the two rims.
  b.scoped(() {
    b
      ..ground = true
      ..tex = Tex.paving
      ..color = _white;
    V3 at(double x, double z) => V3(x, y + .05, z);
    b.quad(
      at(_bethX0, _bethZ0),
      at(_bethNW, _bethZ0),
      at(_bethWestDam, damN),
      at(_bethX0, damN),
      normal: V3.up,
    );
    b.tri(
      at(_bethX0, damS),
      at(_bethWestDam, damS),
      at(_bethX0, _bethZ1),
      normal: V3.up,
    );
  });
  b
    ..tex = Tex.ashlar
    ..color = _white;
  // Five porches, flat-roofed: round the four sides, and on the dam, open
  // to both pools.
  const roof = 12.0, deep = 9.0;
  void porch(double x0, double z0, double x1, double z1) {
    b.scoped(() {
      b
        ..tex = Tex.paving
        ..ground = true;
      b.rect(V3.up, V3(x0, y + .05, z0), V3(x1, y + .05, z1), cell: 10);
    });
    final alongX = x1 - x0 > z1 - z0;
    final long = alongX ? x1 - x0 : z1 - z0;
    final n = math.max(1, (long - 2.4) ~/ 9);
    for (var i = 0; i <= n; i++) {
      final t = 1.2 + (long - 2.4) * i / n;
      for (final edge in [1.2, (alongX ? z1 - z0 : x1 - x0) - 1.2]) {
        _plainColumn(
          b,
          alongX ? V3(x0 + t, y, z0 + edge) : V3(x0 + edge, y, z0 + t),
          roof,
        );
      }
    }
    b.box(V3(x0, y + roof, z0), V3(x1, y + roof + 1.5, z1), cell: 12);
  }

  porch(_bethX0 - deep, _bethZ0 - deep, _bethX1 + deep, _bethZ0);
  porch(_bethX0 - deep, _bethZ1, _bethX1 + deep, _bethZ1 + deep);
  porch(_bethX0 - deep, _bethZ0, _bethX0, _bethZ1);
  porch(_bethX1, _bethZ0, _bethX1 + deep, _bethZ1);
  porch(_bethX0, damN, _bethX1, damS);
}

// The open court within the cloisters; each cloister paves its own floor,
// so it stands on one when it is seen alone.
const _cloisterIn = 31.5;
const _courtW = -_px + _pw + _cloisterIn, _courtE = _px - _pw - _cloisterIn;
const _courtN = _pzN + _pw + _cloisterIn, _courtS = _row1 - 1.5;

void _paving(MeshBuilder b) => _floor(
  b,
  const V3(_courtW, 0, _courtN),
  const V3(_courtE, 0, _courtS),
  holes: [
    ...passageExits,
    // The women's court, on the same level, has its own floor.
    (
      const V3(_ox + _innerE + _wall, 0, _oz - _half),
      const V3(_ox + _womenE, 0, _oz + _half),
    ),
  ],
);

/// The mount's paving from [lo] to [hi], at the court's level, open
/// over [holes].
void _floor(MeshBuilder b, V3 lo, V3 hi, {List<(V3, V3)> holes = const []}) =>
    b.scoped(() {
      b
        ..ground = true
        ..tex = Tex.paving
        ..color = 0xFFF2ECE0;
      b.rect(V3.up, lo, hi, cell: 22, holes: holes, depth: 0, through: true);
    });

// --- The sanctuary's levels (local to the house's front) ---------------------

// The courts within their walls: the inner court x −111…94, the women's
// court x 100…235, both z −67.5…67.5; walls six thick round them.
const _innerW = -111.0, _innerE = 76.0, _womenE = 217.0, _half = 67.5;
const _wall = 6.0;
const _chelHalf = _half + _wall + 10, _chelW = _innerW - _wall - 10;

// The terrace ends on the east with the inner court's wall; the partition
// goes on round the women's court to [_chelE].
const _chelEnd = _innerE + _wall, _chelE = _womenE + _wall + 10;

// Twelve steps, each half a cubit high and deep (Middot 2:3).
const _steps = 12;
const _stepRun = .5, _stepsOut = _steps * _stepRun;

/// The terrace on the south, west and north of the inner court, ten cubits
/// broad, and its twelve steps up from the outer court; the women's court
/// on the east stands on the mount's level (Ritmeyer, after Middot 2:3).
void _terrace(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = _white
    ..ground = true;
  b.rect(
    V3.up,
    const V3(_chelW, terrace, -_chelHalf),
    const V3(_chelEnd, terrace, _chelHalf),
    cell: 12,
    // The court within, on the same level, is its own floor.
    holes: const [
      (
        V3(_innerW - _wall, terrace, -_half - _wall),
        V3(_chelEnd, terrace, _half + _wall),
      ),
    ],
    depth: 0,
    through: true,
  );
  b
    ..ground = false
    ..tex = Tex.ashlar;
  const outW = _chelW - _stepsOut;
  for (final s in [-1.0, 1.0]) {
    stairs(
      b,
      V3((outW + _chelEnd) / 2, 0, s * (_chelHalf + _stepsOut)),
      V3(0, 0, -s),
      _chelEnd - outW,
      _steps,
      run: _stepRun,
    );
    // Its end on the east, over the women's court's side.
    b.rect(
      const V3(1, 0, 0),
      V3(_chelEnd, 0, s < 0 ? -_chelHalf : _half + _wall),
      V3(_chelEnd, terrace, s < 0 ? -_half - _wall : _chelHalf),
      cell: 4,
    );
  }
  stairs(
    b,
    const V3(outW, 0, 0),
    const V3(1, 0, 0),
    _chelHalf * 2,
    _steps,
    run: _stepRun,
    sides: false,
  );
}

void _womenCourt(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = _white
    ..ground = true;
  b.rect(
    V3.up,
    const V3(_innerE + _wall, womenCourt, -_half),
    const V3(_womenE, womenCourt, _half),
    cell: 10,
  );
}

void _innerCourtFloor(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = _white
    ..ground = true;
  b.rect(
    V3.up,
    const V3(_innerW, innerCourt, -_half),
    const V3(_innerE, innerCourt, _half),
    cell: 10,
  );
}

/// The house's base, twelve steps up from the court (War 5.5.4).
void _houseBase(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = _white;
  b.scoped(() {
    b.ground = true;
    b.rect(
      V3.up,
      const V3(-31, houseFloor, -50),
      const V3(0, houseFloor, 50),
      cell: 8,
    );
    b.rect(
      V3.up,
      const V3(-100, houseFloor, -30),
      const V3(-31, houseFloor, 30),
      cell: 8,
    );
  });
  b.tex = Tex.ashlar;
  for (final s in [-1.0, 1.0]) {
    b.rect(
      const V3(1, 0, 0),
      V3(0, innerCourt, s < 0 ? -50 : 25),
      V3(0, houseFloor, s < 0 ? -25 : 50),
    );
    b.rect(V3(0, 0, s), V3(-31, innerCourt, s * 50), V3(0, houseFloor, s * 50));
    b.rect(
      V3(0, 0, s),
      V3(-100, innerCourt, s * 30),
      V3(-31, houseFloor, s * 30),
    );
    b.rect(
      const V3(-1, 0, 0),
      V3(-31, innerCourt, s < 0 ? -50 : 30),
      V3(-31, houseFloor, s < 0 ? -30 : 50),
    );
  }
  b.rect(
    const V3(-1, 0, 0),
    const V3(-100, innerCourt, -30),
    const V3(-100, houseFloor, 30),
  );
  stairs(b, const V3(12, innerCourt, 0), const V3(-1, 0, 0), 50, 12);
}

// --- The mount ----------------------------------------------------------------

void _mountWalls(MeshBuilder b) {
  void wallBlock(
    V3 min,
    V3 max, {
    required String outer,
    Map<String, double> from = const {},
    Set<String> open = const {},
    Map<String, List<(V3, V3)>> holes = const {},
  }) {
    b.scoped(() {
      // The outside in the drafted stones of the walls that remain.
      b
        ..tex = Tex.herodian
        ..color = 0xFFF1E9DA;
      block(
        b,
        min,
        max,
        from: {outer: _ground, ...from},
        open: {
          ...open,
          for (final f in ['+x', '-x', '+z', '-z'])
            if (f != outer) f,
          'top',
        },
        holes: holes,
        cell: 10,
      );
      b
        ..tex = Tex.ashlar
        ..color = _white;
      block(
        b,
        min,
        max,
        from: {
          for (final f in ['+x', '-x', '+z', '-z']) f: 0,
          ...from,
        },
        open: {...open, outer},
        holes: holes,
        cell: 10,
      );
    });
  }

  // North, two runs: behind Antonia it stops at the cloister's roof and
  // its face is hidden by the rock.
  wallBlock(
    const V3(-_px, _ground, _pzN),
    const V3(_antoniaE, _roofTop, _pzN + _pw),
    outer: '-z',
    open: {'-z', '+x'},
    from: {'-x': _ground},
  );
  wallBlock(
    const V3(_antoniaE, _ground, _pzN),
    const V3(_px, _parapet, _pzN + _pw),
    outer: '-z',
    from: {'+x': _ground, '-x': _roofTop},
  );
  // West and east, in runs by the height of what stands against them.
  for (final s in [-1.0, 1.0]) {
    final x0 = s < 0 ? -_px : _px - _pw, x1 = s < 0 ? -_px + _pw : _px;
    final outer = s < 0 ? '-x' : '+x';
    const runs = [
      (_pzN + _pw, 397.7, _parapet),
      (397.7, 415.1, 32.0),
      (415.1, 444.1, 61.0),
      (444.1, _pzS - _pw, 32.0),
    ];
    for (var i = 0; i < runs.length; i++) {
      final (z0, z1, top) = runs[i];
      final before = i == 0 ? null : runs[i - 1].$3;
      final after = i == runs.length - 1 ? null : runs[i + 1].$3;
      wallBlock(
        V3(x0, _ground, z0),
        V3(x1, top, z1),
        outer: outer,
        open: {
          if (before == null || before >= top) '-z',
          if (after == null || after >= top) '+z',
        },
        from: {'-z': ?before, '+z': ?after},
        holes: _wallHoles(s, z0, z1),
      );
    }
  }
  // South: the back of the royal cloister, its ends the mount's corners.
  b.scoped(() {
    b
      ..tex = Tex.herodian
      ..color = 0xFFF1E9DA;
    b.rect(
      const V3(0, 0, 1),
      const V3(-_px, _ground, _pzS),
      const V3(_px, 32, _pzS),
      cell: 10,
      holes: [for (final p in _southPassages) ...p.doorways],
      depth: _pw,
      through: true,
    );
    for (final s in [-1.0, 1.0]) {
      b.rect(
        V3(s, 0, 0),
        V3(s * _px, _ground, _pzS - _pw),
        V3(s * _px, 32, _pzS),
        cell: 10,
      );
    }
    b
      ..tex = Tex.ashlar
      ..color = _white;
    b.rect(
      const V3(0, 0, -1),
      const V3(-_px + _pw, 0, _pzS - _pw),
      const V3(_px - _pw, _aisleRoof, _pzS - _pw),
      cell: 10,
    );
    b.rect(
      const V3(0, 0, -1),
      const V3(-_px + _pw, _aisleRoof + 1.5, _pzS - _pw),
      const V3(_px - _pw, 32, _pzS - _pw),
      cell: 10,
    );
    b.rect(
      V3.up,
      const V3(-_px + _towerSide, 32, _pzS - _pw),
      const V3(_px - _towerSide, 32, _pzS),
      cell: 10,
    );
  });
}

// --- The gates below the court ---------------------------------------------

/// A passage up from a gate in the mount's wall to the court, as the
/// remains show the south and west gates' to have gone. It is built going
/// north (−z) from the inner face of the wall at z 0, [half] either side of
/// x 0, and set in place at [at] (the middle of its mouth on the inner
/// face), turned by [turns] quarter turns. Its floor lies at [sill] for
/// [flat] cubits, a hall vaulted in [cells] across; then it rises by steps
/// of half a cubit, [run] deep, to the court. Its roof is [height] over the
/// floor until it meets the court's paving; beyond, it is open, a
/// stairwell walled round.
class _Passage {
  const _Passage(
    this.at, {
    this.turns = 0,
    required this.sill,
    required this.half,
    required this.flat,
    required this.run,
    required this.doors,
    required this.doorHeight,
    this.cells = 1,
    this.top = 0,
    this.roofed = false,
    this.walled = false,
  });
  final V3 at;
  final int turns;
  final double sill, half, flat, run;

  /// From the floor to the roof.
  double get height => 16;
  final int cells;

  /// The doorways in the wall, across the mouth (from, to), [doorHeight]
  /// high from the sill.
  /// The level the steps rise to: the court's, unless [roofed].
  final double top;

  /// Roofed to its end, under the paving, with no stairwell: as the double
  /// gate's passage is today, under al-Aqsa.
  final bool roofed;

  /// Its doorways walled up, as the south gates' are today.
  final bool walled;

  final List<(double, double)> doors;
  final double doorHeight;

  int get count => ((top - sill) / .5).round();
  double get length => flat + count * run;

  /// The roof's lowest, under the paving.
  static const _under = -1.5;

  /// Where the roof meets the paving and the stairwell opens.
  double get open => roofed
      ? length
      : math.min(length, flat + run * (_under - height - sill) / .5);

  /// The line under the steps, [s] cubits in from the wall.
  double _line(double s) => sill + ((s - flat) / run).clamp(0, count) * .5;

  /// The floor stood on, [s] cubits in from the wall.
  double floor(double s) => s < flat
      ? sill
      : sill + math.min(count, ((s - flat) / run).floor() + 1) * .5;

  double _roof(double s) =>
      !roofed && s >= open ? 0 : math.min(_line(s) + height, _under);

  /// A point given across ([x]), up ([y]) and in from the wall ([s]), in
  /// the mount's cubits.
  V3 world(double x, double y, double s) {
    var (px, pz) = (x, -s);
    for (var i = 0; i < turns % 4; i++) {
      (px, pz) = (-pz, px);
    }
    return V3(at.x + px, y, at.z + pz);
  }

  /// The rectangle, level, between two corners given as [world] takes them.
  (V3, V3) _span(double x0, double s0, double x1, double s1, double y) {
    final a = world(x0, y, s0), c = world(x1, y, s1);
    return (
      V3(math.min(a.x, c.x), y, math.min(a.z, c.z)),
      V3(math.max(a.x, c.x), y, math.max(a.z, c.z)),
    );
  }

  /// The doorways on the wall's face [depth] cubits out from the mouth.
  List<(V3, V3)> wallHoles(double depth) => [
    for (final (d0, d1) in doors)
      () {
        final a = world(d0, sill, -depth);
        final c = world(d1, sill + doorHeight, -depth);
        return (
          V3(math.min(a.x, c.x), sill, math.min(a.z, c.z)),
          V3(math.max(a.x, c.x), sill + doorHeight, math.max(a.z, c.z)),
        );
      }(),
  ];

  /// The south wall's doorways, on its outer face.
  List<(V3, V3)> get doorways => wallHoles(_pw);

  /// The stairwell's mouth in the court.
  (V3, V3) get exit => _span(-half, open, half, length, 0);

  /// The floor at ([x], [z]) if it is within the passage.
  double? floorAt(double x, double z) {
    var (px, pz) = (x - at.x, z - at.z);
    for (var i = 0; i < turns % 4; i++) {
      (px, pz) = (pz, -px);
    }
    final s = -pz;
    // From the wall's outer face, through the doorway.
    if (px.abs() > half || s < (walled ? 0 : -_pw) || s > length) return null;
    return floor(s);
  }

  void build(MeshBuilder b) => b.scoped(() {
    b
      ..origin = at
      ..turns = turns
      ..tex = Tex.ashlar
      ..color = _white;
    final cw = 2 * half / cells;
    final along = math.max(1, (flat / cw).round());
    final cs = flat / along;
    final r = math.sqrt(cw * cw + cs * cs) / 2;
    final base = sill + height;
    double sideArch(double d) =>
        base + math.sqrt(math.max(0, cs * cs / 4 - d * d));
    double endArch(double d) =>
        base + math.sqrt(math.max(0, cw * cw / 4 - d * d));

    // The hall's floor, carpeted where it is a mosque, and the steps up.
    b.scoped(() {
      if (walled) {
        b
          ..tex = Tex.carpet
          ..color = 0xFFFFFFFF;
      }
      b.rect(V3.up, V3(-half, sill, -flat), V3(half, sill, 0), cell: 6);
    });
    stairs(
      b,
      V3(0, sill, -flat),
      const V3(0, 0, -1),
      2 * half,
      count,
      run: run,
      sides: false,
    );

    // The walls on either side: in the hall up to the vaults' arches,
    // then up to the roof, then, in the stairwell, to the court.
    for (final side in [-1.0, 1.0]) {
      final x = side * half, n = V3(-side, 0, 0);
      final cuts = <double>[
        for (var k = 0; k <= along * 8; k++) flat * k / (along * 8),
        for (var s = flat + 4; s < length; s += 4) s,
        open,
        length,
      ]..sort();
      for (var i = 0; i + 1 < cuts.length; i++) {
        final s0 = cuts[i], s1 = cuts[i + 1];
        if (s1 - s0 < 1e-6) continue;
        double top(double s) {
          if (s <= flat) {
            final cell = math.min(along - 1, (s / cs).floor());
            return sideArch(s - (cell + .5) * cs);
          }
          return _roof(s);
        }

        final mid = (s0 + s1) / 2;
        final t0 = mid <= flat ? top(s0 + 1e-6) : top(s0);
        final t1 = mid <= flat ? top(s1 - 1e-6) : top(s1);
        final f0 = s0 < flat ? sill : _line(s0),
            f1 = s1 <= flat ? sill : _line(s1);
        final h0 = mid >= open ? 0.0 : t0, h1 = mid >= open ? 0.0 : t1;
        // In courses of about four cubits, so the stones keep their size.
        final rows = math.max(1, ((math.max(h0 - f0, h1 - f1)) / 4).round());
        for (var k = 0; k < rows; k++) {
          final a = k / rows, c = (k + 1) / rows;
          b.quad(
            V3(x, f0 + (h0 - f0) * a, -s0),
            V3(x, f1 + (h1 - f1) * a, -s1),
            V3(x, f1 + (h1 - f1) * c, -s1),
            V3(x, f0 + (h0 - f0) * c, -s0),
            normal: n,
          );
        }
      }
    }

    // The wall's inner face, the doorways through it, and over them the
    // vaults' arches.
    b.rect(
      const V3(0, 0, -1),
      V3(-half, sill, 0),
      V3(half, base, 0),
      cell: 6,
      // Walled up, the doorways are filled in their place.
      holes: [
        for (final (d0, d1) in doors)
          (V3(d0, sill, 0), V3(d1, sill + doorHeight, 0)),
      ],
      depth: 0,
      through: true,
    );
    // The lunettes under the vaults at the hall's two ends.
    for (final (s, n) in [(0.0, -1.0), (flat, 1.0)]) {
      for (var c = 0; c < cells; c++) {
        final x0 = -half + c * cw;
        const segs = 8;
        for (var k = 0; k < segs; k++) {
          final xa = x0 + cw * k / segs, xb = x0 + cw * (k + 1) / segs;
          final ya = endArch(xa - x0 - cw / 2), yb = endArch(xb - x0 - cw / 2);
          b.quad(
            V3(xa, base, -s),
            V3(xb, base, -s),
            V3(xb, yb, -s),
            V3(xa, ya, -s),
            normal: V3(0, 0, n),
          );
        }
      }
    }

    // The vaults: one over each cell, springing from its corners.
    b.scoped(() {
      b
        ..tex = Tex.ashlar
        ..doubleSided = true;
      const g = 8;
      for (var i = 0; i < cells; i++) {
        for (var j = 0; j < along; j++) {
          final cx = -half + (i + .5) * cw, cz = -(j + .5) * cs;
          V3 at(int u, int v) {
            final dx = (u / g - .5) * cw, dz = (v / g - .5) * cs;
            final y = base + math.sqrt(math.max(0, r * r - dx * dx - dz * dz));
            return V3(cx + dx, y, cz + dz);
          }

          for (var u = 0; u < g; u++) {
            for (var v = 0; v < g; v++) {
              final a = at(u, v), c = at(u + 1, v + 1);
              final mid = (a + c) * .5;
              final n = V3(cx - mid.x, base - mid.y, cz - mid.z).unit;
              b.quad(a, at(u + 1, v), c, at(u, v + 1), normal: n);
            }
          }
        }
      }
    });
    // The pillars the vaults spring from, where four meet.
    b.scoped(() {
      b
        ..tex = Tex.marble
        ..color = 0xFFF4EFE4;
      for (var i = 1; i < cells; i++) {
        for (var j = 1; j < along; j++) {
          final p = V3(-half + i * cw, sill, -j * cs);
          b.cylinder(p, V3(p.x, base, p.z), 1.3, segments: 12);
        }
      }
    });

    // The roof over the steps, to the stairwell: rising with them, its
    // underside faces down and back down the passage, as is seen from
    // below it farther down.
    for (var s = flat; s < open - 1e-6; s += 4) {
      final s1 = math.min(s + 4, open);
      final r0 = _roof(s), r1 = _roof(s1);
      b.quad(
        V3(-half, r0, -s),
        V3(half, r0, -s),
        V3(half, r1, -s1),
        V3(-half, r1, -s1),
        normal: V3(0, -(s1 - s), -(r1 - r0)).unit,
      );
    }
    // Rows of piers between the aisles, under the roof.
    for (var i = 1; i < cells; i++) {
      final x = -half + i * cw;
      for (var s = flat + 4; s + 3 < open; s += 10) {
        block(
          b,
          V3(x - 1, _line(s) - .5, -s - 3),
          V3(x + 1, _roof(s + 3), -s),
          open: {'top'},
          cell: 4,
        );
      }
    }
    if (roofed) return;
    // Where the stairwell opens: the edge of the court over the roof's
    // end, and a low wall round it on the court.
    b.rect(const V3(0, 0, -1), V3(-half, _under, -open), V3(half, 0, -open));
    block(b, V3(-half - 1, 0, -open), V3(half + 1, 1.5, -open + 1));
    for (final side in [-1.0, 1.0]) {
      final x = side * (half + .5);
      block(b, V3(x - .5, 0, -length), V3(x + .5, 1.5, -open + 1), cell: 6);
    }
  });
}

/// The double gate and the triple gate, where they are seen in the south
/// wall, their sills six metres over the street below; the passages in
/// from them under the royal cloister, eighty metres or so, to the court
/// north of it (the remains; Middot 1:3).
const _southPassages = [
  _Passage(
    V3(-41, 0, _pzS - _pw),
    sill: -34,
    half: 13,
    flat: 26,
    run: 1.91,
    cells: 2,
    doors: [(-13, -2), (2, 13)],
    doorHeight: 16,
  ),
  _Passage(
    V3(96, 0, _pzS - _pw),
    sill: -34,
    half: 14.55,
    flat: 19.4,
    run: 2,
    cells: 3,
    doors: [(-14.55, -6.85), (-3.85, 3.85), (6.85, 14.55)],
    doorHeight: 14,
  ),
];

/// The gates of the west wall at the street, Barclay's and Warren's, with
/// their passages east and up to the court.
const _westPassages = [
  _Passage(
    V3(-_px + _pw, 0, 300),
    turns: 1,
    sill: -37.5,
    half: 5.35,
    flat: 20,
    run: 1.2,
    doors: [(-5.35, 5.35)],
    doorHeight: 15,
  ),
  _Passage(
    V3(-_px + _pw, 0, 60),
    turns: 1,
    sill: -44.5,
    half: 5.7,
    flat: 53,
    run: .8,
    doors: [(-5.7, 5.7)],
    doorHeight: 12,
  ),
];

const _passages = [..._southPassages, ..._westPassages];

/// The double gate's passage as it is today, al-Aqsa al-Qadima under the
/// mosque: its doorways walled up, the eastern one with a mihrab, and its
/// hall's four domes on their column. Herod's steps go on up the eastern
/// aisle, roofed now to its end under the mosque's north front, six cubits
/// under the paving; the western aisle is walled off at their foot. Its
/// floor was raised in 1996 and its steps smoothed; they are drawn as
/// Herod left them.
const _qadima = _Passage(
  V3(-41, 0, _pzS - _pw),
  sill: -34,
  half: 13,
  flat: 26,
  run: 125 / 56,
  cells: 2,
  doors: [(-13, -2), (2, 13)],
  doorHeight: 16,
  top: -6,
  roofed: true,
  walled: true,
);

/// Where al-Aqsa al-Qadima ends, under the mosque's north front, and its
/// floor there.
const aqsaQadimaEndZ = _pzS - _pw - 151.0, aqsaQadimaTop = -6.0;

/// The floor of al-Aqsa al-Qadima at ([x], [z]), if it runs there.
double? aqsaQadimaFloor(double x, double z) => _qadima.floorAt(x, z);

/// Builds al-Aqsa al-Qadima, with [stair] (across, from the middle of its
/// mouth) left open in its north end for the steps up.
void buildAqsaQadima(MeshBuilder b, {required (double, double) stair}) {
  final p = _qadima;
  p.build(b);
  b.scoped(() {
    b
      ..origin = p.at
      ..tex = Tex.ashlar
      ..color = _white;
    // The western aisle walled off at the foot of its steps, and the row
    // of piers between the aisles walled up beyond.
    final s0 = p.flat + 4;
    b.rect(
      const V3(0, 0, 1),
      V3(-p.half, p._line(s0) - .5, -s0),
      V3(0, p._roof(s0), -s0),
      cell: 4,
    );
    for (var s = s0; s < p.length - 1e-6; s += 4) {
      final s1 = math.min(s + 4, p.length);
      b.quad(
        V3(0, p._line(s) - .5, -s),
        V3(0, p._line(s1) - .5, -s1),
        V3(0, p._roof(s1), -s1),
        V3(0, p._roof(s), -s),
        normal: const V3(1, 0, 0),
      );
    }
    // The north end, the stair's way left open.
    final end = p.length, floor = p._line(end);
    for (final (x0, x1) in [(0.0, stair.$1), (stair.$2, p.half)]) {
      if (x1 - x0 < 1e-6) continue;
      b.rect(
        const V3(0, 0, 1),
        V3(x0, floor, -end),
        V3(x1, _Passage._under, -end),
        cell: 4,
      );
    }
    // The doorways' stones a shade apart, and in the eastern the mihrab.
    final niche = V3((p.doors[1].$1 + p.doors[1].$2) / 2, p.sill, 0);
    b.color = 0xFFDDD2BC;
    for (final (i, (d0, d1)) in p.doors.indexed) {
      b.rect(
        const V3(0, 0, -1),
        V3(d0, p.sill, 0),
        V3(d1, p.sill + p.doorHeight, 0),
        cell: 4,
        holes: [if (i == 1) mihrabHole(niche, 4, 8)],
        depth: 0,
        through: true,
      );
    }
    mihrab(b, niche, 4, 8);
  });
}

/// The hole a [mihrab] at [at], [width] and [height], fills in a wall
/// facing north (−z): its frame's bounds.
(V3, V3) mihrabHole(V3 at, double width, double height) => (
  at + V3(-width / 2 - 1.2, 0, 0),
  at + V3(width / 2 + 1.2, height + 1.4, 0),
);

/// A mihrab in a wall facing north (−z), its foot's middle at [at]: a
/// niche [width] across and [height] high to its arch's crown in a marble
/// frame, between two small columns. It lies in the wall's plane, filling
/// [mihrabHole], which the wall leaves open for it.
void mihrab(MeshBuilder b, V3 at, double width, double height) => b.scoped(() {
  const n = V3(0, 0, -1);
  final hw = width / 2, spring = height - hw;
  b
    ..tex = Tex.marble
    ..color = 0xFFEDE7DA;
  final (lo, hi) = mihrabHole(at, width, height);
  b.rect(
    n,
    lo,
    hi,
    cell: 2,
    holes: [(at + V3(-hw, 0, 0), at + V3(hw, height, 0))],
    depth: 0,
    through: true,
  );
  // The niche, dark within its arch; the frame round the arch's head.
  const strips = 10;
  for (var k = 0; k < strips; k++) {
    final x0 = -hw + width * k / strips, x1 = -hw + width * (k + 1) / strips;
    double arc(double x) => spring + math.sqrt(math.max(0, hw * hw - x * x));
    final a0 = arc(x0), a1 = arc(x1);
    b
      ..tex = Tex.solid
      ..color = 0xFF5B4A3A;
    b.quad(
      at + V3(x1, 0, 0),
      at + V3(x0, 0, 0),
      at + V3(x0, a0, 0),
      at + V3(x1, a1, 0),
      normal: n,
    );
    b
      ..tex = Tex.marble
      ..color = 0xFFEDE7DA;
    b.quad(
      at + V3(x1, a1, 0),
      at + V3(x0, a0, 0),
      at + V3(x0, height, 0),
      at + V3(x1, height, 0),
      normal: n,
    );
  }
  b.color = 0xFFC9B48A;
  for (final s in [-1.0, 1.0]) {
    final c = at + V3(s * (hw + .5), 0, -.5);
    b.cylinder(c, c + V3(0, spring, 0), .3, segments: 8);
  }
});

/// The stairwells where the passages come up into the court.
List<(V3, V3)> get passageExits => [for (final p in _passages) p.exit];

/// The floor of a passage at ([x], [z]), if one runs there.
double? passageFloor(double x, double z) {
  for (final p in _passages) {
    final f = p.floorAt(x, z);
    if (f != null) return f;
  }
  return null;
}

/// The gate at the head of Robinson's stair, and the bridge's gate on the
/// west: through the wall at the court's level.
const _robinsonZ0 = 417.0, _robinsonZ1 = 446.0;
const _bridgeZ = 181.5, _bridgeHalf = 7.2;

/// The openings through the west or east wall ([side] −1 or 1) between
/// [z0] and [z1], on both its faces.
Map<String, List<(V3, V3)>> _wallHoles(double side, double z0, double z1) {
  final outer = side * _px, inner = side * (_px - _pw);
  // The double doorway over the eastern arch goes into the vaults, closed
  // at the wall's back by their dark; it is not cut in the inner face.
  final vaults = [
    if (side > 0)
      for (final (a, c) in _eastDoors)
        if (a >= z0 && c <= z1)
          (V3(outer, _eastArchDeck, a), V3(outer, _eastArchDeck + 7, c)),
  ];
  final spans = <(double, double, double, double)>[
    if (side > 0)
      (_eastZ - 5, _eastZ + 5, 0, 20)
    else ...[
      (431.5 - 5, 431.5 + 5, 0, 20),
      (_bridgeZ - 5, _bridgeZ + 5, 0, 20),
      for (final p in _westPassages)
        for (final (a, c) in p.wallHoles(0)) (a.z, c.z, a.y, c.y),
    ],
  ].where((h) => h.$1 >= z0 && h.$2 <= z1).toList();
  if (spans.isEmpty && vaults.isEmpty) return const {};
  return {
    side < 0 ? '-x' : '+x': [
      for (final (a, c, y0, y1) in spans) (V3(outer, y0, a), V3(outer, y1, c)),
      ...vaults,
    ],
    side < 0 ? '+x' : '-x': [
      for (final (a, c, y0, y1) in spans) (V3(inner, y0, a), V3(inner, y1, c)),
    ],
  };
}

/// The street along the south wall at the gates' sills, and the steps up
/// to it from the street below.
const _sill = -34.0, _plazaZ = _pzS + 13;

/// The broad steps: thirty, broad and narrow by turns as they remain, from
/// the street below to the gates' street.
final _stepTreads = [for (var k = 0; k < 30; k++) k.isEven ? 1.714 : .571];
final double _stepsFoot = _plazaZ + _stepTreads.reduce((a, b) => a + b);

void _southGates(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = _white;
  const x0 = -102.0, x1 = 118.0;
  // The street along the wall before the gates.
  b.rect(
    V3.up,
    const V3(x0, _sill, _pzS),
    const V3(x1, _sill, _plazaZ),
    cell: 8,
  );
  b.tex = Tex.herodian;
  b.rect(
    const V3(0, 0, 1),
    const V3(x0, _ground, _plazaZ),
    const V3(x1, _sill, _plazaZ),
    cell: 6,
  );
  b.rect(
    const V3(-1, 0, 0),
    const V3(x0, _ground, _pzS),
    const V3(x0, _sill, _plazaZ),
  );
  b.rect(
    const V3(1, 0, 0),
    const V3(x1, _ground, _pzS),
    const V3(x1, _sill, _plazaZ),
  );
  // The plaza below the broad steps (Ritmeyer), as far as the ground is
  // kept level.
  b.scoped(() {
    b
      ..tex = Tex.paving
      ..color = 0xFFEDE5D4
      ..ground = true;
    b.rect(
      V3.up,
      V3(-102, _ground + .05, _stepsFoot + 13),
      V3(20, _ground + .05, _stepsFoot + 41),
      cell: 6,
    );
  });
  // The broad steps before the double gate, and the narrower before the
  // triple, mostly gone.
  b.tex = Tex.ashlar;
  for (final (cx, width) in const [(-41.0, 122.0), (96.0, 30.0)]) {
    const rise = (_sill - _ground) / 30;
    var z = _stepsFoot;
    for (var k = 0; k < _stepTreads.length; k++) {
      final y = _ground + k * rise;
      stairs(
        b,
        V3(cx, y, z),
        const V3(0, 0, -1),
        width,
        1,
        rise: rise,
        run: _stepTreads[k],
        sides: false,
      );
      for (final side in [-1.0, 1.0]) {
        final x = cx + side * width / 2;
        b.quad(
          V3(x, _ground, z),
          V3(x, _ground, z - _stepTreads[k]),
          V3(x, y + rise, z - _stepTreads[k]),
          V3(x, y + rise, z),
          normal: V3(side, 0, 0),
        );
      }
      z -= _stepTreads[k];
    }
  }
}

/// The street at the walls' foot: along the south wall below the steps, and
/// along the west wall, under the arch and the bridge, with shops on its
/// far side.
void _streets(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = 0xFFEDE5D4
    ..ground = true;
  const y = _ground + .05;
  b.rect(
    V3.up,
    // Under the foot of the stair from the arch too.
    V3(-326, y, _stepsFoot),
    V3(_px + 20, y, _stepsFoot + 13),
    cell: 6,
  );
  b.rect(V3.up, V3(-305, y, -300), V3(-_px, y, _stepsFoot), cell: 6);
  b.ground = false;
  // Shops along its west side, their doors open to the street.
  b
    ..tex = Tex.herodian
    ..color = 0xFFE8DFCC;
  for (var z = -290.0; z < 404; z += 9) {
    if ((z + 4 - _bridgeZ).abs() < _bridgeHalf + 8) continue;
    block(
      b,
      V3(-314, _ground, z),
      V3(-305, _ground + 7, z + 8),
      holes: {
        '+x': [(V3(-305, _ground, z + 2.5), V3(-305, _ground + 4.5, z + 5.5))],
      },
      back: (a, du, dv) => b.scoped(() {
        b
          ..tex = Tex.solid
          ..color = 0xFF2A241C;
        b.quad(a + dv, a + du + dv, a + du, a, normal: const V3(1, 0, 0));
      }),
      cell: 6,
    );
  }
}

/// Robinson's arch: the springing remains in the wall, twelve metres from
/// the corner, and its pier with four shops opening on the street. It
/// carried a stair down southward on vaults to the street.
void _robinsonsArch(MeshBuilder b) {
  b
    ..tex = Tex.herodian
    ..color = 0xFFF1E9DA;
  const z0 = _robinsonZ0, z1 = _robinsonZ1;
  const pierW = -320.5, pierE = -313.6, crown = -13.0;
  // The span, fifteen metres, from the wall to the pier.
  const rad = (-_px - pierE) / 2, spring = crown - rad;
  const segs = 12;
  for (var k = 0; k < segs; k++) {
    final ta = math.pi * k / segs, tc = math.pi * (k + 1) / segs;
    final xa = pierE + rad - rad * math.cos(ta);
    final xc = pierE + rad - rad * math.cos(tc);
    final ya = spring + rad * math.sin(ta), yc = spring + rad * math.sin(tc);
    for (final (z, n) in const [(z0, -1.0), (z1, 1.0)]) {
      b.quad(
        V3(xa, ya, z),
        V3(xc, yc, z),
        V3(xc, 0, z),
        V3(xa, 0, z),
        normal: V3(0, 0, n),
      );
    }
    b.quad(
      V3(xa, ya, z0),
      V3(xa, ya, z1),
      V3(xc, yc, z1),
      V3(xc, yc, z0),
      normal: V3(pierE + rad - (xa + xc) / 2, spring - (ya + yc) / 2, 0).unit,
    );
  }
  b.rect(V3.up, const V3(pierW, 0, z0), const V3(-_px, 0, z1), cell: 6);
  for (final (a, c) in const [(z0, z0 + 1), (z1 - 1, z1)]) {
    block(b, V3(pierE, 0, a), V3(-_px, 1.5, c), cell: 6);
  }
  // The pier, its foot with four shops on the street.
  void dark(V3 a, V3 du, V3 dv) => b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF2A241C;
    b.quad(a + dv, a + du + dv, a + du, a, normal: const V3(1, 0, 0));
  });
  block(
    b,
    const V3(pierW, _ground, z0),
    const V3(pierE, 0, z1),
    open: {'top'},
    holes: {
      '+x': [
        for (var i = 0; i < 4; i++)
          (
            V3(pierE, _ground, z0 + 2.5 + i * 6.6),
            V3(pierE, _ground + 6, z0 + 6.5 + i * 6.6),
          ),
      ],
    },
    back: dark,
    cell: 6,
  );
  // The stair down southward, ninety steps on vaults, with shops in the
  // vaults' feet.
  const x = (pierW + pierE) / 2, run = .75, count = 90;
  stairs(
    b,
    const V3(x, _ground, z1 + count * run),
    const V3(0, 0, -1),
    10,
    count,
    run: run,
    sides: false,
  );
  // Its sides on the vaults, in courses.
  _stairSideSteps(b, x, z1, count, run);
  for (var k = 0; k < count; k += 6) {
    final za = z1 + (count - k) * run, zc = z1 + (count - k - 6) * run;
    final ya = _ground + (k + 1) * .5, yc = _ground + (k + 6) * .5;
    for (final side in [-1.0, 1.0]) {
      final sx = x + side * 5;
      final rows = math.max(1, (yc - _ground) ~/ 4);
      for (var i = 0; i < rows; i++) {
        final a = i / rows, c = (i + 1) / rows;
        b.quad(
          V3(sx, _ground + (ya - _ground) * a, za),
          V3(sx, _ground + (yc - _ground) * a, zc),
          V3(sx, _ground + (yc - _ground) * c, zc),
          V3(sx, _ground + (ya - _ground) * c, za),
          normal: V3(side, 0, 0),
        );
      }
    }
  }
  for (var z = z1 + 3; z < z1 + count * run - 12; z += 9) {
    b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF2A241C;
      b.quad(
        V3(x + 5.05, _ground, z + 4),
        V3(x + 5.05, _ground, z),
        V3(x + 5.05, _ground + 5, z),
        V3(x + 5.05, _ground + 5, z + 4),
        normal: const V3(1, 0, 0),
      );
    });
  }
}

/// The arch at the south-east (Ritmeyer): its middle a little south of the
/// straight joint, its deck at the vaults' floor, and the two doorways of
/// the double doorway over it.
const _eastArchZ0 = 386.0, _eastArchZ1 = 396.0;
const _eastArchDeck = -12.5 / cubitMetres;
const _eastDoors = [(386.9, 390.6), (391.4, 395.1)];

/// The stair at the south-east: an arch of thirteen cubits from the wall to
/// a pier, its deck before the double doorway into the vaults, and a stair
/// down southward along the wall to the road.
void _eastArch(MeshBuilder b) {
  b
    ..tex = Tex.herodian
    ..color = 0xFFF1E9DA;
  const z0 = _eastArchZ0, z1 = _eastArchZ1, deck = _eastArchDeck;
  const pierW = _px + 13, pierE = pierW + 10;
  const crown = deck - 2, rad = (pierW - _px) / 2, spring = crown - rad;
  const segs = 10;
  for (var k = 0; k < segs; k++) {
    final ta = math.pi * k / segs, tc = math.pi * (k + 1) / segs;
    final xa = _px + rad - rad * math.cos(ta);
    final xc = _px + rad - rad * math.cos(tc);
    final ya = spring + rad * math.sin(ta), yc = spring + rad * math.sin(tc);
    for (final (z, n) in const [(z0, -1.0), (z1, 1.0)]) {
      b.quad(
        V3(xa, ya, z),
        V3(xc, yc, z),
        V3(xc, deck, z),
        V3(xa, deck, z),
        normal: V3(0, 0, n),
      );
    }
    b.quad(
      V3(xa, ya, z0),
      V3(xa, ya, z1),
      V3(xc, yc, z1),
      V3(xc, yc, z0),
      normal: V3(_px + rad - (xa + xc) / 2, spring - (ya + yc) / 2, 0).unit,
    );
  }
  // The pier's face under the arch; the wall is the other side.
  b.quad(
    const V3(pierW, spring, z1),
    const V3(pierW, spring, z0),
    const V3(pierW, _ground, z0),
    const V3(pierW, _ground, z1),
    normal: const V3(-1, 0, 0),
  );
  // The deck before the doorways, from the wall over the pier, its
  // parapet on the north.
  b.rect(V3.up, const V3(_px, deck, z0), const V3(pierE, deck, z1), cell: 6);
  block(b, const V3(_px, deck, z0), V3(pierE, deck + 1.5, z0 + 1), cell: 6);
  block(
    b,
    const V3(pierW, _ground, z0),
    const V3(pierE, deck, z1),
    open: {'top', '-x'},
    cell: 6,
  );
  // The doorways open on the vaults' dark, at the back of the wall.
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF1E1A14;
    for (final (a, c) in _eastDoors) {
      b.rect(
        const V3(1, 0, 0),
        V3(_px - _pw, deck, a),
        V3(_px - _pw, deck + 7, c),
        cell: 6,
      );
    }
  });
  // The stair down southward from the deck on vaults, ten cubits broad,
  // half-cubit steps of three quarters.
  const x = (pierW + pierE) / 2, run = .75;
  final count = ((deck - _ground) / .5).round();
  stairs(
    b,
    V3(x, _ground, z1 + count * run),
    const V3(0, 0, -1),
    10,
    count,
    run: run,
    sides: false,
  );
  _stairSideSteps(b, x, z1, count, run);
  for (var k = 0; k < count; k += 6) {
    final kc = math.min(count, k + 6);
    final za = z1 + (count - k) * run, zc = z1 + (count - kc) * run;
    final ya = _ground + (k + 1) * .5, yc = _ground + kc * .5;
    for (final side in [-1.0, 1.0]) {
      final sx = x + side * 5;
      b.quad(
        V3(sx, _ground, za),
        V3(sx, _ground, zc),
        V3(sx, yc, zc),
        V3(sx, ya, za),
        normal: V3(side, 0, 0),
      );
    }
  }
}

/// The double doorway over the arch at the south-east, on the east wall's
/// outer face, walled up today.
final eastArchDoorways = [
  for (final (a, c) in _eastDoors)
    (V3(_px, _eastArchDeck, a), V3(_px, _eastArchDeck + 7, c)),
];

/// What remains of the stair at the south-east in the east wall today: the
/// spring of the arch on its impost blocks (the doorway over it is walled
/// up with the gates, [eastArchDoorways]).
void eastArchRemains(MeshBuilder b) => b.scoped(() {
  b
    ..tex = Tex.herodian
    ..color = 0xFFE6DCC8;
  const z0 = _eastArchZ0, z1 = _eastArchZ1, deck = _eastArchDeck;
  const rad = 13 / 2, spring = deck - 2 - rad;
  // The impost, a course jutting from the wall, and the first voussoirs.
  block(b, const V3(_px, spring - 1, z0), const V3(_px + 1, spring, z1));
  const segs = 3;
  for (var k = 0; k < segs; k++) {
    final ta = math.pi * k / 10, tc = math.pi * (k + 1) / 10;
    final xa = _px + rad - rad * math.cos(ta);
    final xc = _px + rad - rad * math.cos(tc);
    final ya = spring + rad * math.sin(ta), yc = spring + rad * math.sin(tc);
    final top = spring + rad * math.sin(math.pi * segs / 10) + 1;
    for (final (z, n) in const [(z0, -1.0), (z1, 1.0)]) {
      b.quad(
        V3(xa, ya, z),
        V3(xc, yc, z),
        V3(xc, top, z),
        V3(xa, top, z),
        normal: V3(0, 0, n),
      );
    }
    b.quad(
      V3(xa, ya, z0),
      V3(xa, ya, z1),
      V3(xc, yc, z1),
      V3(xc, yc, z0),
      normal: V3(_px + rad - (xa + xc) / 2, spring - (ya + yc) / 2, 0).unit,
    );
    if (k == segs - 1) {
      b.rect(V3.up, V3(_px, top, z0), V3(xc, top, z1), cell: 4);
      b.rect(const V3(1, 0, 0), V3(xc, yc, z0), V3(xc, top, z1), cell: 4);
    }
  }
});

/// The bridge on the west, from the gate at the court's level over the
/// street and the valley to the upper city (Antiquities 15.11.5; War
/// 6.6.2): Wilson's arch, the first of its arches, remains.
void _bridge(MeshBuilder b) => b.scoped(() {
  b.turns = 2;
  _arcade(
    b,
    from: _px,
    z: -_bridgeZ,
    half: _bridgeHalf,
    ground: (x) => herodSite.height(-x, _bridgeZ),
    bay: 29,
    arches: 1,
  );
});

/// The stair up from the street to Barclay's gate, along the wall.
void _barclayStair(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = _white;
  final p = _westPassages.first;
  const x0 = -_px - 8, x1 = -_px;
  final z0 = p.at.z - p.half - 1, z1 = p.at.z + 6;
  final top = p.sill;
  final count = ((top - _ground) / .5).round();
  block(b, V3(x0, _ground, z0), V3(x1, top, z1), open: {'+x'}, cell: 6);
  stairs(
    b,
    V3((x0 + x1) / 2, _ground, z1 + count * .8),
    const V3(0, 0, -1),
    x1 - x0,
    count,
    run: .8,
  );
}

/// The gate on the east (Middot 1:3), drawn where the golden gate stands
/// on its remains: its middle, and the face of its tower before the wall.
const _eastZ = -158.0, _gateOut = _px + 8;

void _eastGate(MeshBuilder b) {
  b
    ..tex = Tex.herodian
    ..color = 0xFFF1E9DA;
  // Its tower before the wall, the way through it ten broad and twenty high,
  // as the Mishnah gives every gate but Nicanor's (Middot 2:3).
  block(
    b,
    const V3(_px, _ground, _eastZ - 12),
    const V3(_gateOut, 36, _eastZ + 12),
    from: {'-x': _parapet},
    holes: {
      '+x': [
        (const V3(_gateOut, 0, _eastZ - 5), const V3(_gateOut, 20, _eastZ + 5)),
      ],
    },
    cell: 8,
  );
}

/// The causeway of the heifer (Mishnah, Parah 3:6), an unconfirmed
/// reading: straight out from the east gate, its deck level with the court,
/// over the Kidron to where the slope of the mount of Olives comes up to it.
void _heiferCauseway(MeshBuilder b) => _arcade(
  b,
  from: _gateOut,
  z: _eastZ,
  half: 5,
  ground: (x) => herodSite.height(x, _eastZ),
);

/// A causeway on arches going out toward +x from [from], [half] either side
/// of [z], its deck level with the court until [ground] comes up to it: two
/// tiers of arches in bays of [bay], the lower where the ground falls below
/// the foot of the mount's walls, each upper arch over a pier below.
void _arcade(
  MeshBuilder b, {
  required double from,
  required double z,
  required double half,
  required double Function(double x) ground,
  double bay = 20,
  double pier = 4,
  int? arches,
}) {
  final z0 = z - half, z1 = z + half;
  const deck = 0.0, deckUnder = -3.0, tier = _ground;
  final r = (bay - pier) / 2;
  const cell = 5.0;
  var end = from + bay;
  while (ground(end) < deck) {
    end += bay;
  }

  // A face at z = [z] (facing [n]) from [x0] to [x1], its bottom running
  // straight from [y0] to [y1], up to [top]: cut into cells of [cell]
  // cubits so the stones keep their size.
  void face(
    double z,
    double n,
    double x0,
    double x1,
    double y0,
    double y1,
    double top,
  ) {
    if (x1 - x0 < 1e-6) return;
    final xs = <double>[x0];
    for (var c = (x0 / cell).floor() + 1.0; c * cell < x1; c++) {
      xs.add(c * cell);
    }
    xs.add(x1);
    double bottom(double x) => y0 + (y1 - y0) * (x - x0) / (x1 - x0);
    for (var i = 0; i + 1 < xs.length; i++) {
      final a = xs[i], c = xs[i + 1];
      final cx = ((a + c) / 2 / cell).floor() * cell;
      final lo = math.min(bottom(a), bottom(c));
      for (var band = (lo / cell).floor() * cell; band < top; band += cell) {
        final hi = math.min(band + cell, top);
        // The strip a..c above its bottom, clipped to the band.
        var poly = <(double, double)>[
          (a, bottom(a)),
          (c, bottom(c)),
          (c, top),
          (a, top),
        ];
        poly = _clipY(_clipY(poly, band, true), hi, false);
        if (poly.length < 3) continue;
        (double, double) uv((double, double) p) =>
            ((p.$1 - cx) / cell, (band + cell - p.$2) / cell);
        V3 at((double, double) p) => V3(p.$1, p.$2, z);
        final order = n > 0 ? poly : poly.reversed.toList();
        for (var k = 1; k + 1 < order.length; k++) {
          b.tri(
            at(order[0]),
            at(order[k]),
            at(order[k + 1]),
            normal: V3(0, 0, n),
            ua: uv(order[0]),
            ub: uv(order[k]),
            uc: uv(order[k + 1]),
          );
        }
      }
    }
  }

  void bothFaces(double x0, double x1, double y0, double y1, double top) {
    face(z1, 1, x0, x1, y0, y1, top);
    face(z0, -1, x0, x1, y0, y1, top);
  }

  // One tier from its [floor] to [top], arched where the floor lies below
  // the springing.
  void arcade(
    double Function(double) floor,
    double top,
    double crown, {
    double shift = 0,
    int? arches,
  }) {
    final spring = crown - r;
    var n = -1;
    for (var p = from - shift; p < end; p += bay) {
      n++;
      // The pier: its faces from the floor to the top.
      final pa = math.max(p, from), pc = math.min(p + pier, end);
      if (pc <= pa) continue;
      if (floor(pa) < top || floor(pc) < top) {
        bothFaces(pa, pc, floor(pa), floor(pc), top);
      }
      final oa = pc, oc = math.min(p + bay, end);
      if (oc <= oa) continue;
      var highest = -1e9;
      for (var x = oa; x <= oc; x += 1) {
        highest = math.max(highest, floor(x));
      }
      if (highest >= top) continue;
      if (highest > spring - 1 ||
          oc - oa < bay - pier ||
          (arches != null && n >= arches)) {
        // Too little room beneath: walled up to the ground.
        for (var x = oa; x < oc; x += 2) {
          final c = math.min(x + 2, oc);
          bothFaces(x, c, floor(x), floor(c), top);
        }
        continue;
      }
      // The arch: spandrels above its curve, the soffit beneath, and the
      // piers' inner faces down to the floor.
      const segs = 10;
      final mid = (oa + oc) / 2;
      final arc = [
        for (var k = 0; k <= segs; k++)
          (
            mid - r * math.cos(math.pi * k / segs),
            spring + r * math.sin(math.pi * k / segs),
          ),
      ];
      for (var k = 0; k < segs; k++) {
        bothFaces(arc[k].$1, arc[k + 1].$1, arc[k].$2, arc[k + 1].$2, top);
        final a = arc[k], c = arc[k + 1];
        b.quad(
          V3(a.$1, a.$2, z0),
          V3(a.$1, a.$2, z1),
          V3(c.$1, c.$2, z1),
          V3(c.$1, c.$2, z0),
          normal: V3(mid - (a.$1 + c.$1) / 2, spring - (a.$2 + c.$2) / 2, 0),
        );
      }
      for (final (x, n) in [(oa, 1.0), (oc, -1.0)]) {
        final f = floor(x);
        if (f < spring) {
          b.rect(V3(n, 0, 0), V3(x, f, z0), V3(x, spring, z1), cell: cell);
        }
      }
    }
  }

  b
    ..tex = Tex.herodian
    ..color = 0xFFF1E9DA;
  // The upper tier from the walls' foot (or the ground) to the deck.
  arcade((x) => math.max(ground(x), tier), deck, deckUnder - 2, arches: arches);
  // The lower tier, where the valley falls below the walls' foot, its
  // piers under the upper arches' crowns, each upper arch "over against a
  // pier" below (Parah 3:6).
  arcade(
    ground,
    tier,
    tier - 3,
    shift: bay / 2,
    arches: arches == null ? null : 0,
  );
  // The string course between them.
  var x0 = end, x1 = from;
  for (var x = from; x < end; x += 1) {
    if (ground(x) < tier) {
      x0 = math.min(x0, x);
      x1 = math.max(x1, x + 1);
    }
  }
  if (x1 > x0) {
    block(b, V3(x0, tier - 1, z0 - .6), V3(x1, tier, z1 + .6), cell: cell);
  }
  // The deck: paved, with a low parapet each side.
  b.rect(V3.up, V3(from, deck, z0), V3(end, deck, z1), cell: cell);
  for (final (a, c) in [(z0, z0 + 1), (z1 - 1, z1)]) {
    block(b, V3(from, deck, a), V3(end, deck + 1.5, c), cell: cell);
  }
}

/// [poly] clipped to y ≥ [y] ([above]) or y ≤ [y].
List<(double, double)> _clipY(
  List<(double, double)> poly,
  double y,
  bool above,
) {
  bool inside((double, double) p) => above ? p.$2 >= y : p.$2 <= y;
  final out = <(double, double)>[];
  for (var i = 0; i < poly.length; i++) {
    final p = poly[i], q = poly[(i + 1) % poly.length];
    if (inside(p)) out.add(p);
    if (inside(p) != inside(q)) {
      final t = (y - p.$2) / (q.$2 - p.$2);
      out.add((p.$1 + (q.$1 - p.$1) * t, y));
    }
  }
  return out;
}

// --- The cloisters -------------------------------------------------------------

/// A pillar of the cloisters: one stone of white marble (War 5.5.2).
void _column(MeshBuilder b, V3 foot, double height, double r) {
  b.scoped(() {
    b
      ..tex = Tex.marble
      ..color = TempleColor.white
      ..maxSegments = 8;
    b.box(
      foot + V3(-r * 1.3, 0, -r * 1.3),
      foot + V3(r * 1.3, .8, r * 1.3),
      open: {'bottom'},
      cell: 9,
    );
    b.cylinder(
      foot + const V3(0, .8, 0),
      foot + V3(0, height - 1.2, 0),
      r,
      segments: 8,
      caps: false,
      piece: 9,
    );
    b.box(
      foot + V3(-r * 1.4, height - 1.2, -r * 1.4),
      foot + V3(r * 1.4, height, r * 1.4),
      cell: 9,
    );
  });
}

/// A double cloister thirty cubits broad (War 5.5.2) against the wall
/// whose inner face runs from [a] to [c] at the court's level, the court
/// lying toward [inward].
void _doubleCloister(
  MeshBuilder b,
  V3 a,
  V3 c,
  V3 inward, {
  double? from,
  double? to,
  double low = _roofLow,
  double top = _roofTop,
}) {
  final along = (c - a).unit, length = (c - a).length;
  final r = low < _roofLow ? .9 : 1.25;
  for (var d = 7.0; d < length; d += 14) {
    for (final out in [15.0, 30.0]) {
      _column(b, a + along * d + inward * out, low, r);
    }
  }
  // The roof of cedar: coffered beneath, flat above, its edge to the court.
  final edge = a + inward * 31.5, edgeEnd = c + inward * 31.5;
  V3 lo(V3 p, V3 q) => V3(math.min(p.x, q.x), p.y, math.min(p.z, q.z));
  V3 hi(V3 p, V3 q) => V3(math.max(p.x, q.x), p.y, math.max(p.z, q.z));
  b.scoped(() {
    b
      ..tex = Tex.coffer
      ..color = TempleColor.white;
    b.rect(
      const V3(0, -1, 0),
      lo(a, edgeEnd) + V3(0, low, 0),
      hi(a, edgeEnd) + V3(0, low, 0),
      cell: 14,
    );
    b
      ..tex = Tex.wood
      ..color = 0xFFD9C7A8;
    b.rect(
      V3.up,
      lo(a, edgeEnd) + V3(0, top, 0),
      hi(a, edgeEnd) + V3(0, top, 0),
      cell: 14,
    );
    final s = from ?? 0, e = to ?? length;
    b.rect(
      inward,
      lo(edge + along * s, edge + along * e) + V3(0, low, 0),
      hi(edge + along * s, edge + along * e) + V3(0, top, 0),
      cell: 14,
    );
  });
}

void _cloisters(MeshBuilder b) {
  // Their floors: the north the whole breadth, the west down to the royal
  // cloister.
  _floor(
    b,
    const V3(-_px + _pw, 0, _pzN + _pw),
    const V3(_px - _pw, 0, _courtN),
  );
  _floor(b, const V3(-_px + _pw, 0, _courtN), const V3(_courtW, 0, _courtS));
  // North, the whole breadth; its edge leaves the corners to the others.
  _doubleCloister(
    b,
    const V3(-_px + _pw, 0, _pzN + _pw),
    const V3(_px - _pw, 0, _pzN + _pw),
    const V3(0, 0, 1),
    from: 31.5,
    to: 2 * (_px - _pw) - 31.5,
  );
  // West, from the north cloister to the royal cloister.
  _doubleCloister(
    b,
    const V3(-_px + _pw, 0, _pzN + _pw + 31.5),
    const V3(-_px + _pw, 0, _row1 - 1.5),
    const V3(1, 0, 0),
  );
}

/// The square of five hundred cubits (Middot 2:1) as Ritmeyer traces it: its
/// south-east corner at the bend in the east wall, seventy-three metres
/// north of the mount's; its north side on the raised platform's north
/// wall; its west side at the step at the platform's north-west.
const squareN = _squareS - 500, _squareS = _pzS - 73 / cubitMetres;

/// The west side at the step where OpenStreetMap has it ("ashlar stones from
/// ancient wall"): the drawn mount is a few parts in a hundred narrower than
/// the real, so five hundred cubits from the east wall falls short of it.
const squareW = -194.0, squareS = _squareS;

/// The seam in the east wall, thirty-two metres north of the south-east
/// corner, where Herod's extension met the Hasmoneans'.
const eastSeamZ = _pzS - 32 / cubitMetres;

/// Solomon's porch: as Ritmeyer has it, the older colonnade standing on the
/// square's east wall, lower than Herod's, its columns about six metres.
const _porchLow = 6 / cubitMetres, _porchTop = _porchLow + 2;

void _eastCloister(MeshBuilder b) {
  _floor(b, const V3(_courtE, 0, _courtN), const V3(_px - _pw, 0, _courtS));
  _doubleCloister(
    b,
    const V3(_px - _pw, 0, squareN),
    const V3(_px - _pw, 0, squareS),
    const V3(-1, 0, 0),
    low: _porchLow,
    top: _porchTop,
  );
}

/// Herod's cloister on the east wall north and south of Solomon's porch,
/// the ends of its roofs standing over the porch's.
void _eastHerodCloister(MeshBuilder b) {
  for (final (a, c) in const [
    (_pzN + _pw + 31.5, squareN),
    (squareS, _row1 - 1.5),
  ]) {
    _doubleCloister(
      b,
      V3(_px - _pw, 0, a),
      V3(_px - _pw, 0, c),
      const V3(-1, 0, 0),
    );
  }
  b.scoped(() {
    b
      ..tex = Tex.ashlar
      ..color = _white;
    for (final (z, n) in const [(squareN, 1.0), (squareS, -1.0)]) {
      b.rect(
        V3(0, 0, n),
        V3(_px - _pw - 31.5, _porchTop, z),
        V3(_px - _pw, _roofTop, z),
        cell: 6,
      );
      // And within Herod's cloister, from the porch's ceiling to its own.
      b.rect(
        V3(0, 0, -n),
        V3(_px - _pw - 31.5, _porchLow, z),
        V3(_px - _pw, _roofLow, z),
        cell: 6,
      );
    }
  });
}

/// The royal cloister's 162 pillars: rows of 41, 40, 41 and 40 from the
/// court to the wall.
List<V3> royalStoaColumns() {
  const span = 2 * (_px - _pw);
  final out = <V3>[];
  for (final (z, n) in const [
    (_row1, 41),
    (_row2, 40),
    (_row3, 41),
    (_row4, 40),
  ]) {
    for (var i = 0; i < n; i++) {
      out.add(V3(-_px + _pw + (i + .5) * span / n, 0, z));
    }
  }
  return out;
}

void _royalStoa(MeshBuilder b) {
  _floor(
    b,
    const V3(-_px + _pw, 0, _courtS),
    const V3(_px - _pw, 0, _pzS - _pw),
  );
  for (final p in royalStoaColumns()) {
    _column(b, p, _columnTop, 1.55);
  }
  const x0 = -_px + _pw, x1 = _px - _pw;
  // The walls over the pillars: over the front row to the side walk's
  // roof, over the middle rows to the middle walk's.
  List<(V3, V3)> clerestory(double z) => [
    for (var x = x0 + 10; x < x1 - 8; x += 14) (V3(x, 37, z), V3(x + 4, 52, z)),
  ];
  void lattice(V3 a, V3 du, V3 dv, V3 n) => b.scoped(() {
    b
      ..tex = Tex.lattice
      ..color = TempleColor.white;
    b.quad(a + dv, a + du + dv, a + du, a, normal: n);
  });
  b
    ..tex = Tex.ashlar
    ..color = _white;
  const t = 1.5, top1 = _aisleRoof + 1.5, top2 = _naveRoof + 1.5;
  // The front row's wall.
  block(
    b,
    const V3(x0, _columnTop, _row1 - t),
    const V3(x1, top1, _row1 + t),
    open: {'top', '-x', '+x'},
    cell: 10,
  );
  // The middle rows' walls: below the side roofs within, above them
  // without, with the windows of the middle walk.
  block(
    b,
    const V3(x0, _columnTop, _row2 - t),
    const V3(x1, top2, _row2 + t),
    open: {'top', '-x', '+x', '-z'},
    cell: 10,
  );
  b.rect(
    const V3(0, 0, -1),
    const V3(x0, _columnTop, _row2 - t),
    const V3(x1, _aisleRoof, _row2 - t),
    cell: 10,
  );
  b.rect(
    const V3(0, 0, -1),
    const V3(x0, top1, _row2 - t),
    const V3(x1, top2, _row2 - t),
    cell: 10,
    holes: clerestory(_row2 - t),
    depth: 1.5,
    back: (a, du, dv) => lattice(a, du, dv, const V3(0, 0, -1)),
  );
  block(
    b,
    const V3(x0, _columnTop, _row3 - t),
    const V3(x1, top2, _row3 + t),
    open: {'top', '-x', '+x', '+z'},
    cell: 10,
  );
  b.rect(
    const V3(0, 0, 1),
    const V3(x0, _columnTop, _row3 + t),
    const V3(x1, _aisleRoof, _row3 + t),
    cell: 10,
  );
  b.rect(
    const V3(0, 0, 1),
    const V3(x0, top1, _row3 + t),
    const V3(x1, top2, _row3 + t),
    cell: 10,
    holes: clerestory(_row3 + t),
    depth: 1.5,
    back: (a, du, dv) => lattice(a, du, dv, const V3(0, 0, 1)),
  );
  // The undersides of the walls between the pillars.
  for (final z in [_row1, _row2, _row3]) {
    b.rect(
      const V3(0, -1, 0),
      V3(x0, _columnTop, z - t),
      V3(x1, _columnTop, z + t),
      cell: 10,
    );
  }
  // Roofs: coffered beneath (Antiquities 15.11.5), flat above.
  void roof(double z0, double z1, double under, double over, {double? west}) {
    final xw = west ?? x0;
    b.scoped(() {
      b
        ..tex = Tex.coffer
        ..color = TempleColor.white;
      b.rect(
        const V3(0, -1, 0),
        V3(xw, under, z0),
        V3(x1, under, z1),
        cell: 14,
      );
      b
        ..tex = Tex.wood
        ..color = 0xFFD9C7A8;
      b.rect(V3.up, V3(xw, over, z0), V3(x1, over, z1), cell: 14);
    });
  }

  roof(_row1 + t, _row2 - t, _aisleRoof, top1);
  roof(_row2 + t, _row3 - t, _naveRoof, top2);
  // The south walk's stops at the well of the stair to the place of
  // trumpeting, which comes up through it.
  roof(_row3 + t, _pzS - _pw, _aisleRoof, top1, west: _stairX1 + _stairWall);
  // Over the walls' tops at the side roofs.
  b.rect(
    V3.up,
    const V3(x0, top1, _row1 - t),
    const V3(x1, top1, _row1 + t),
    cell: 14,
  );
  for (final z in [_row2, _row3]) {
    b.rect(V3.up, V3(x0, top2, z - t), V3(x1, top2, z + t), cell: 14);
  }
}

/// The pinnacle at a south corner of the mount ([side] −1 west, 1 east):
/// the corner of the wall's top over the royal cloister's roof, about
/// fifteen metres above the court (Ritmeyer), with a parapet on its two
/// outer sides. [stone] leaves the corner itself for the trumpeting stone.
const _towerSide = 17.0, _towerFloor = 32.0;
const _parapetHigh = 1.0 / cubitMetres, _parapetDeep = .95 / cubitMetres;

void _cornerTower(MeshBuilder b, double side, {bool stone = false}) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFF1E9DA;
  final xo = side * _px, xi = side * (_px - _towerSide);
  final x0 = math.min(xo, xi), x1 = math.max(xo, xi);
  const z0 = _pzS - _towerSide, top = _towerFloor + _parapetHigh;
  // The walk on the wall's top round the corner.
  b.rect(V3.up, V3(x0, _towerFloor, _pzS - _pw), V3(x1, _towerFloor, _pzS));
  // The parapet along the wall's two faces.
  final gap = stone ? _stoneLong : 0.0, gapW = stone ? _stoneArm : 0.0;
  final wx = side < 0 ? xo : xo - _parapetDeep;
  b.box(
    V3(wx, _towerFloor, z0),
    V3(wx + _parapetDeep, top, _pzS - (stone ? gapW : _parapetDeep)),
    open: {'bottom'},
    cell: 3,
  );
  b.box(
    V3(side < 0 ? x0 + gap : x0, _towerFloor, _pzS - _parapetDeep),
    V3(side < 0 ? x1 : x1 - gap, top, _pzS),
    open: {'bottom'},
    cell: 3,
  );
}

/// The trumpeting stone: the parapet's corner stone, about 2.4 metres
/// long and a metre high, a niche cut in its inner side on the south and
/// the writing over the niche.
const _stoneLong = 2.4 / cubitMetres, _stoneArm = 1.9 / cubitMetres;

void _trumpetingStone(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFF4EEDF;
  const x0 = -_px, x1 = -_px + _stoneLong;
  const zi = _pzS - _parapetDeep, y0 = _towerFloor, y1 = y0 + _parapetHigh;
  // The niche: a metre wide, in the inner face.
  const n0 = x0 + _parapetDeep + .25, n1 = n0 + 1 / cubitMetres;
  const nTop = y1 - .55, nBack = zi + _parapetDeep * .55;
  b
    ..box(const V3(x0, y0, zi), const V3(n0, y1, _pzS), open: {'bottom'})
    ..box(const V3(n1, y0, zi), const V3(x1, y1, _pzS), open: {'bottom'})
    ..box(const V3(n0, y0, nBack), const V3(n1, y1, _pzS), open: {'bottom'})
    ..box(const V3(n0, nTop, zi), const V3(n1, y1, nBack))
    // Its arm along the west wall.
    ..box(
      const V3(x0, y0, _pzS - _stoneArm),
      const V3(x0 + _parapetDeep, y1, zi),
      open: {'bottom'},
    );
  // The writing over the niche, לבית התקיעה להכ, as cut strokes.
  b
    ..tex = Tex.solid
    ..color = 0xFF6B5A44;
  const letters = 13;
  for (var i = 0; i < letters; i++) {
    // After the fourth and the tenth letter, the space between words.
    final at = i + (i > 3 ? .8 : 0) + (i > 9 ? .8 : 0);
    final x = n1 - .08 - at * (n1 - n0 - .2) / (letters + 1.6);
    final tall = i.isEven ? .22 : .17;
    b.quad(
      V3(x, nTop + .14, zi - .01),
      V3(x - .07, nTop + .14, zi - .01),
      V3(x - .07, nTop + .14 + tall, zi - .01),
      V3(x, nTop + .14 + tall, zi - .01),
      normal: const V3(0, 0, -1),
    );
  }
  // The priest in his place, a trumpet to his mouth, toward the city.
  b.scoped(() {
    b
      ..origin = const V3((n0 + n1) / 2, y0, zi - .9)
      ..yaw = math.pi * .75
      ..tex = Tex.solid;
    priestSon(b);
    b.color = PriestColor.gold;
    b.cylinder(
      const V3(.2, 2.72, 0),
      const V3(1.35, 2.95, 0),
      .03,
      r2: .1,
      segments: 8,
      caps: false,
    );
  });
}

/// The priest's way up to the place of trumpeting, which no source gives:
/// a stair turning about a spine wall in the west end of the royal
/// cloister's south walk, between the mount's west wall and the first
/// pillar, from the court to the wall's top at the corner. Five flights of
/// twelve steps, a landing at each end, its door on the walk.
const _stairX0 = -_px + _pw, _stairX1 = _stairX0 + 4.8;
const _stairZ0 = _row3 + 1.9, _stairZ1 = _pzS - _pw;
const _stairLanding = 2.6, _stairFlights = 5, _stairSteps = 12;
const _stairHead = _towerFloor + 2;

/// The stairwell's wall toward the walk, and the door in it.
const _stairWall = .4,
    _stairDoorZ0 = _stairZ0 + .3,
    _stairDoorZ1 = _stairZ0 + 2.4;
const _stairDoorHigh = 4.5;

void _trumpetStair(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = _white;
  const mid = (_stairX0 + _stairX1) / 2, spine = .15;
  const f0 = _stairZ0 + _stairLanding, f1 = _stairZ1 - _stairLanding;
  const rise = _towerFloor / (_stairFlights * _stairSteps);
  const run = (f1 - f0) / _stairSteps, slab = .4;
  const up = _towerFloor / _stairFlights;
  for (var i = 0; i < _stairFlights; i++) {
    final south = i.isEven;
    final x0 = south ? _stairX0 : mid + spine;
    final x1 = south ? mid - spine : _stairX1;
    final from = south ? f0 : f1, to = south ? f1 : f0;
    final y = i * up;
    stairs(
      b,
      V3((x0 + x1) / 2, y, from),
      V3(0, 0, south ? 1 : -1),
      x1 - x0,
      _stairSteps,
      rise: rise,
      run: run,
      sides: false,
      end: i == 0,
    );
    // Its underside, over the flight two below.
    if (i > 0) {
      b.quad(
        V3(x0, y - slab, from),
        V3(x1, y - slab, from),
        V3(x1, y + up - slab, to),
        V3(x0, y + up - slab, to),
        normal: V3(0, -run, (south ? 1 : -1) * rise),
      );
    }
    // The landing it comes up to, across both flights.
    b.box(
      V3(_stairX0, y + up - slab, south ? f1 : _stairZ0),
      V3(_stairX1, y + up, south ? _stairZ1 : f0),
    );
  }
  // The spine between the flights, a breast wall beside the last of them.
  b.box(
    const V3(mid - spine, 0, f0),
    const V3(mid + spine, _stairHead, f1),
    open: {'bottom'},
    cell: 4,
  );
  // At the head, the open well's edge.
  b.box(
    const V3(mid + spine, _towerFloor, f1 - .3),
    const V3(_stairX1, _stairHead, f1),
    open: {'bottom'},
  );
  // The well's walls toward the walk, with the door, and to the north;
  // they stand up through the roof about its opening.
  const wx = _stairX1 + _stairWall;
  for (final (lo, hi) in const [
    (V3(_stairX1, 0, _stairZ0 - _stairWall), V3(wx, _stairHead, _stairDoorZ0)),
    (V3(_stairX1, 0, _stairDoorZ1), V3(wx, _stairHead, _stairZ1)),
    (
      V3(_stairX1, _stairDoorHigh, _stairDoorZ0),
      V3(wx, _stairHead, _stairDoorZ1),
    ),
    (
      V3(_stairX0, 0, _stairZ0 - _stairWall),
      V3(_stairX1, _stairHead, _stairZ0),
    ),
  ]) {
    b.box(lo, hi, open: lo.y == 0 ? {'bottom'} : const {}, cell: 4);
  }
  // The south wall's face where the roof would have met it.
  b.rect(
    const V3(0, 0, -1),
    const V3(_stairX0, _aisleRoof, _stairZ1),
    const V3(wx, _aisleRoof + 1.5, _stairZ1),
  );
}

// --- Antonia ---------------------------------------------------------------------

/// Antonia on the rock scarp north of the mount's north-west, where the
/// Umariyya school is: Ritmeyer's plateau, 120 metres east and west by 45.
const _antoniaE = -_px + 120 / cubitMetres, _antoniaN = _pzN - 45 / cubitMetres;

void _antoniaRock(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = 0xFFE4DAC6;
  block(
    b,
    const V3(-_px, _ground, _antoniaN),
    const V3(_antoniaE, 0, _pzN),
    open: {'+z', 'top'},
    cell: 12,
  );
}

void _antonia(MeshBuilder b) {
  const x0 = -_px, x1 = _antoniaE, z0 = _antoniaN, z1 = _pzN;
  b
    ..tex = Tex.ashlar
    ..color = _white;
  block(
    b,
    const V3(x0, 0, z0),
    const V3(x1, 40, z1),
    open: {'top'},
    from: {'+z': _roofTop},
    holes: {
      '+z': [(const V3(-200, _roofTop, z1), const V3(-190, 36, z1))],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF2A241C;
      b.quad(a + dv, a + du + dv, a + du, a, normal: const V3(0, 0, 1));
    }),
    cell: 10,
  );
  // Within, a court open to the sky with a cloister round it (it had
  // "courts, and places for bathing, and broad spaces for camps"): the
  // roof round it, its walls, its paving and columns.
  const cx0 = x0 + 34, cx1 = x1 - 34, cz0 = z0 + 24, cz1 = z1 - 24;
  b
    ..tex = Tex.plaster
    ..color = _white;
  b
    ..rect(V3.up, const V3(x0, 40, z0), const V3(x1, 40, cz0), cell: 12)
    ..rect(V3.up, const V3(x0, 40, cz1), const V3(x1, 40, z1), cell: 12)
    ..rect(V3.up, const V3(x0, 40, cz0), const V3(cx0, 40, cz1), cell: 12)
    ..rect(V3.up, const V3(cx1, 40, cz0), const V3(x1, 40, cz1), cell: 12);
  b
    ..tex = Tex.ashlar
    ..color = _white;
  b
    ..rect(
      const V3(0, 0, 1),
      const V3(cx0, 0, cz0),
      const V3(cx1, 40, cz0),
      cell: 10,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(cx0, 0, cz1),
      const V3(cx1, 40, cz1),
      cell: 10,
    )
    ..rect(
      const V3(1, 0, 0),
      const V3(cx0, 0, cz0),
      const V3(cx0, 40, cz1),
      cell: 10,
    )
    ..rect(
      const V3(-1, 0, 0),
      const V3(cx1, 0, cz0),
      const V3(cx1, 40, cz1),
      cell: 10,
    );
  b
    ..tex = Tex.paving
    ..color = _white;
  b.rect(V3.up, const V3(cx0, .1, cz0), const V3(cx1, .1, cz1), cell: 8);
  for (var i = 0; i <= 18; i++) {
    final x = cx0 + 7 + (cx1 - cx0 - 14) * i / 18;
    _plainColumn(b, V3(x, 0, cz0 + 7), 12);
    _plainColumn(b, V3(x, 0, cz1 - 7), 12);
  }
  b
    ..tex = Tex.ashlar
    ..color = _white;
  b
    ..box(const V3(cx0, 12, cz0), const V3(cx1, 13.5, cz0 + 8.2), cell: 10)
    ..box(const V3(cx0, 12, cz1 - 8.2), const V3(cx1, 13.5, cz1), cell: 10);
  // The breastwork round the roof, three cubits.
  b
    ..box(const V3(x0, 40, z0), const V3(x1, 43, z0 + 1.5), cell: 8)
    ..box(const V3(x0, 40, z1 - 1.5), const V3(x1, 43, z1), cell: 8)
    ..box(const V3(x0, 40, z0), const V3(x0 + 1.5, 43, z1), cell: 8)
    ..box(const V3(x1 - 1.5, 40, z0), const V3(x1, 43, z1), cell: 8);
  // Four towers, the south-east one seventy cubits, each under its
  // battlements.
  for (final (x, z, h) in const [
    (x0, z0, 50.0),
    (x1 - 16, z0, 50.0),
    (x0, z1 - 16, 50.0),
    (x1 - 16, z1 - 16, 70.0),
  ]) {
    block(b, V3(x, 40, z), V3(x + 16, h - 3, z + 16), cell: 8);
    block(b, V3(x - 1, h - 3, z - 1), V3(x + 17, h, z + 17), cell: 8);
  }
  // The stairs down from the north cloister's roof into the court (Acts
  // 21:35, 40).
  stairs(
    b,
    const V3(-195, 0, _pzN + _pw + 31.5 + 54),
    const V3(0, 0, -1),
    8,
    54,
  );
}

// --- The partition and the courts' walls --------------------------------------

/// The gates through the inner courts' north and south walls: three of the
/// inner court's and one of the women's on each side.
const _sideGates = [-80.0, -40.0, 0.0, 149.5];

void _soreg(MeshBuilder b) {
  const h = 3.0, t = .8;
  const z = _chelHalf + _stepsOut + 2, xw = _chelW - _stepsOut - 2;
  const xe = _chelE + _stepsOut + 2;
  const gap = 6.0;
  b
    ..tex = Tex.ashlar
    ..color = _white;
  final stelae = <(V3, V3)>[];
  // North and south, broken before each gate.
  for (final s in [-1.0, 1.0]) {
    final zs = s < 0 ? -z - t : z;
    var x = xw;
    for (final g in [..._sideGates, xe + gap]) {
      final end = g - gap;
      if (end > x) {
        block(b, V3(x, 0, zs), V3(end, h, zs + t), cell: 8);
        stelae.add((V3(end - 1.2, 0, zs), V3(0, 0, s)));
        if (x > xw) stelae.add((V3(x + 1.2, 0, zs), V3(0, 0, s)));
      }
      x = g + gap;
    }
  }
  // West whole, east broken before its gate.
  block(b, const V3(xw - t, 0, -z - t), const V3(xw, h, z + t), cell: 8);
  for (final (z0, z1) in const [(-z, -gap), (gap, z)]) {
    block(b, V3(xe, 0, z0), V3(xe + t, h, z1), cell: 8);
  }
  stelae.add((const V3(xe, 0, -gap - 1.2), const V3(1, 0, 0)));
  stelae.add((const V3(xe, 0, gap + 1.2), const V3(1, 0, 0)));
  // Pillars along it, every forty cubits, and by every opening, with the
  // warning toward the outer court.
  for (var x = xw + 20; x < xe - 20; x += 40) {
    if (_sideGates.any((g) => (x - g).abs() < 14)) continue;
    stelae.add((V3(x, 0, -z - t), const V3(0, 0, -1)));
    stelae.add((V3(x, 0, z), const V3(0, 0, 1)));
  }
  for (final (at, out) in stelae) {
    _stele(b, at, out);
  }
}

/// A pillar on the partition bearing the warning (War 5.5.2).
void _stele(MeshBuilder b, V3 at, V3 out) {
  final across = out.cross(V3.up);
  final c = at + out * .4;
  final lo = c - across * .8 - out * .5, hi = c + across * .8 + out * .5;
  final min = V3(math.min(lo.x, hi.x), 0, math.min(lo.z, hi.z));
  final max = V3(math.max(lo.x, hi.x), 5.5, math.max(lo.z, hi.z));
  final face = switch ((out.x, out.z)) {
    (1, 0) => '+x',
    (-1, 0) => '-x',
    (0, 1) => '+z',
    _ => '-z',
  };
  final p = out.x != 0
      ? (out.x > 0 ? max.x : min.x)
      : (out.z > 0 ? max.z : min.z);
  V3 onFace(double u, double y) =>
      out.x != 0 ? V3(p, y, c.z + u) : V3(c.x + u, y, p);
  block(
    b,
    min,
    max,
    cell: 6,
    holes: {
      face: [(onFace(-.7, 1.6), onFace(.7, 5.2))],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.inscription
        ..color = TempleColor.white;
      b.quad(a + dv, a + du + dv, a + du, a, normal: out);
    }),
  );
}

/// A run of court wall in plan [min]–[max], its faces starting at [from]
/// (the court or terrace before each), [top] high.
void _courtWall(
  V3 min,
  V3 max,
  MeshBuilder b,
  double top,
  Map<String, double> from, {
  Set<String> open = const {},
  Map<String, List<(V3, V3)>> holes = const {},
}) {
  b.scoped(() {
    b
      ..tex = Tex.ashlar
      ..color = _white;
    block(
      b,
      V3(min.x, 0, min.z),
      V3(max.x, top, max.z),
      from: from,
      open: open,
      holes: holes,
      // A doorway is closed dark within.
      back: holes.isEmpty
          ? null
          : (a, du, dv) => b.scoped(() {
              b
                ..tex = Tex.solid
                ..color = 0xFF3A3128;
              b.quad(a + dv, a + du + dv, a + du, a, normal: const V3(1, 0, 0));
            }),
      cell: 8,
    );
  });
}

/// Runs of wall along x at [z0]…[z1], from [x0] to [x1], broken by gates
/// thirty wide at [gates].
void _wallAlongX(
  MeshBuilder b,
  double x0,
  double x1,
  double z0,
  double z1,
  double top,
  Map<String, double> from,
  List<double> gates, {
  Set<String> openEnds = const {},
}) {
  var x = x0;
  final cuts = [...gates.where((g) => g > x0 && g < x1), x1 + 15];
  for (var i = 0; i < cuts.length; i++) {
    final end = math.min(cuts[i] - 15, x1);
    if (end > x) {
      _courtWall(
        V3(x, 0, z0),
        V3(end, 0, z1),
        b,
        top,
        from,
        open: {
          if (x > x0 || openEnds.contains('-x')) '-x',
          if (end < x1 || openEnds.contains('+x')) '+x',
        },
      );
    }
    x = cuts[i] + 15;
  }
}

const _innerTop = innerCourt + 25, _womenTop = womenCourt + 25;

void _innerWalls(MeshBuilder b) {
  for (final s in [-1.0, 1.0]) {
    final zIn = s * _half, zOut = s * (_half + _wall);
    final outer = s < 0 ? '-z' : '+z', inner = s < 0 ? '+z' : '-z';
    _wallAlongX(
      b,
      _innerW - _wall,
      _innerE + _wall,
      math.min(zIn, zOut),
      math.max(zIn, zOut),
      _innerTop,
      {outer: terrace, inner: innerCourt, '-x': terrace, '+x': _womenTop},
      _sideGates,
    );
  }
  // West, whole.
  _courtWall(
    const V3(_innerW - _wall, 0, -_half),
    const V3(_innerW, 0, _half),
    b,
    _innerTop,
    {'-x': terrace, '+x': innerCourt},
    open: {'-z', '+z'},
  );
  // East, either side of the Corinthian gate, the women's court before it;
  // in it the doors of the chambers under the court of Israel, opening to
  // the women's court, where the Levites kept their instruments (Middot
  // 2:6), either side of the steps.
  for (final (z0, z1) in const [(-_half, -20.0), (20.0, _half)]) {
    final d = z0 < 0 ? -33.0 : 33.0;
    _courtWall(
      V3(_innerE, 0, z0),
      V3(_innerE + _wall, 0, z1),
      b,
      _innerTop,
      {'-x': innerCourt, '+x': womenCourt},
      open: {'-z', '+z'},
      holes: {
        '+x': [
          (
            V3(_innerE + _wall, womenCourt, d - 3),
            V3(_innerE + _wall, womenCourt + 4.5, d + 3),
          ),
        ],
      },
    );
  }
}

void _womenWalls(MeshBuilder b) {
  for (final s in [-1.0, 1.0]) {
    final zIn = s * _half, zOut = s * (_half + _wall);
    final outer = s < 0 ? '-z' : '+z', inner = s < 0 ? '+z' : '-z';
    _wallAlongX(
      b,
      _innerE + _wall,
      _womenE + _wall,
      math.min(zIn, zOut),
      math.max(zIn, zOut),
      _womenTop,
      {outer: womenCourt, inner: womenCourt, '+x': womenCourt},
      _sideGates,
      openEnds: {'-x'},
    );
  }
  for (final (z0, z1) in const [(-_half, -15.0), (15.0, _half)]) {
    _courtWall(
      V3(_womenE, 0, z0),
      V3(_womenE + _wall, 0, z1),
      b,
      _womenTop,
      {'+x': womenCourt, '-x': womenCourt},
      open: {'-z', '+z'},
    );
  }
}

/// A gate house thirty cubits along its wall and twenty through, built as
/// for the south wall: the wall from z 0 (the court's side) to 6, the
/// court toward −z. Doors thirty high and fifteen broad (War 5.5.3), open,
/// their sill on the ground before them, [out]: the terrace, or for the
/// women's court the outer court.
void _gatehouse(
  MeshBuilder b, {
  required double courtY,
  required double wallTop,
  required double out,
}) {
  const hw = 15.0, inner = -8.0, outer = 12.0, half = 7.5;
  final sill = out, doorTop = sill + 30;
  final top = courtY + 40;
  b
    ..tex = Tex.ashlar
    ..color = _white;
  b.rect(
    const V3(0, 0, 1),
    V3(-hw, out, outer),
    V3(hw, top, outer),
    cell: 8,
    holes: [(V3(-half, sill, outer), V3(half, doorTop, outer))],
    depth: 0,
    through: true,
  );
  b.rect(
    const V3(0, 0, -1),
    V3(-hw, courtY, inner),
    V3(hw, top, inner),
    cell: 8,
    holes: [(V3(-half, courtY, inner), V3(half, doorTop, inner))],
    depth: 0,
    through: true,
  );
  for (final s in [-1.0, 1.0]) {
    final n = V3(s, 0, 0);
    b.rect(n, V3(s * hw, out, _wall), V3(s * hw, top, outer), cell: 8);
    b.rect(n, V3(s * hw, courtY, inner), V3(s * hw, top, 0), cell: 8);
    b.rect(n, V3(s * hw, wallTop, 0), V3(s * hw, top, _wall), cell: 8);
    // The way through.
    b.rect(
      -n,
      V3(s * half, sill, inner),
      V3(s * half, doorTop, outer),
      cell: 8,
    );
  }
  b.rect(V3.up, V3(-hw, top, inner), V3(hw, top, outer), cell: 8);
  b.rect(
    const V3(0, -1, 0),
    V3(-half, doorTop, inner),
    V3(half, doorTop, outer),
    cell: 8,
  );
  if (courtY > sill) {
    final count = ((courtY - sill) / .5).round();
    stairs(
      b,
      V3(0, sill, outer),
      const V3(0, 0, -1),
      half * 2,
      count,
      run: (outer - inner) / count,
      sides: false,
    );
  } else {
    b.rect(V3.up, V3(-half, sill, inner), V3(half, sill, outer), cell: 8);
  }
  // Two doors plated with gold and silver, standing open.
  b.scoped(() {
    b
      ..tex = Tex.bronzeDoor
      ..color = 0xFFF0E2B6
      ..doubleSided = true;
    for (final s in [-1.0, 1.0]) {
      final hinge = V3(s * half, sill, outer - 1);
      final leaf = V3(-s * .34, 0, -.94) * half;
      b.quad(
        hinge + const V3(0, 30, 0),
        hinge + leaf + const V3(0, 30, 0),
        hinge + leaf,
        hinge,
      );
    }
  });
}

void _gates(MeshBuilder b) {
  // [b.origin] is the sanctuary's; each gate house is set and turned on it.
  final o = b.origin;
  for (final x in _sideGates) {
    final women = x > _innerE;
    final courtY = women ? womenCourt : innerCourt;
    final out = women ? womenCourt : terrace;
    final wallTop = women ? _womenTop : _innerTop;
    b.scoped(() {
      b.origin = o + V3(x, 0, _half);
      _gatehouse(b, courtY: courtY, wallTop: wallTop, out: out);
    });
    b.scoped(() {
      b
        ..origin = o + V3(x, 0, -_half)
        ..turns = 2;
      _gatehouse(b, courtY: courtY, wallTop: wallTop, out: out);
    });
  }
  // The women's court's great gate on the east.
  b.scoped(() {
    b
      ..origin = o + const V3(_womenE, 0, 0)
      ..turns = 3;
    _gatehouse(b, courtY: womenCourt, wallTop: _womenTop, out: womenCourt);
  });
}

void _corinthianGate(MeshBuilder b) {
  const x0 = _innerE - 6, x1 = _innerE + _wall, hz = 20.0, door = 10.0;
  const top = innerCourt + 50, doorTop = innerCourt + 40;
  b
    ..tex = Tex.ashlar
    ..color = _white;
  final way = [(const V3(x1, innerCourt, -door), const V3(x1, doorTop, door))];
  block(
    b,
    const V3(x0, 0, -hz),
    const V3(x1, top, hz),
    from: {'+x': womenCourt, '-x': innerCourt},
    open: {'-z', '+z'},
    holes: {
      '+x': way,
      '-x': [(const V3(x0, innerCourt, -door), const V3(x0, doorTop, door))],
    },
    cell: 8,
  );
  // Its sides: within the inner court, and above the wall it stands in.
  for (final s in [-1.0, 1.0]) {
    final n = V3(0, 0, s);
    b.rect(n, V3(x0, innerCourt, s * hz), V3(_innerE, top, s * hz), cell: 8);
    b.rect(n, V3(_innerE, _innerTop, s * hz), V3(x1, top, s * hz), cell: 8);
  }
  // Fifteen steps up from the women's court (War 5.5.3), semicircular,
  // where the Levites sang the fifteen songs of degrees (Middot 2:5).
  _roundSteps(b, const V3(x1, innerCourt, 0), 15, 12);
  // Its doors of Corinthian bronze, forty cubits high, standing open.
  b.scoped(() {
    b
      ..tex = Tex.bronzeDoor
      ..color = 0xFFD49A5A
      ..doubleSided = true;
    for (final s in [-1.0, 1.0]) {
      final hinge = V3(x1 - 1, innerCourt, s * door);
      final leaf = V3(-.94, 0, -s * .34) * door;
      b.quad(
        hinge + const V3(0, 40, 0),
        hinge + leaf + const V3(0, 40, 0),
        hinge + leaf,
        hinge,
      );
    }
  });
}

/// The layer of the fires lit in the courts by night: past the last of
/// [HerodLayer], in no menu, and left out by day.
final herodTorchLayer = HerodLayer.values.length;

/// The layer of the lamps in the city's windows by night: past that, in
/// no menu, and left out by day or when the city is.
final herodLampLayer = HerodLayer.values.length + 1;

/// Bowls of fire on posts: four about the altar, clear of its ascent, and
/// four in the court of the women.
void _torches(MeshBuilder b) {
  for (final (x, y, z) in [
    for (final sx in [-24.0, 24.0])
      for (final sz in [-24.0, 24.0]) (altarAt.x + sx, innerCourt, sz),
    for (final x in [112.0, 187.0])
      for (final z in [-18.0, 18.0]) (x, womenCourt, z),
  ]) {
    _fireBowl(b, V3(x, y, z), detail: 7);
  }
}

/// The layers of the lights lit by night, each with what it stands by:
/// past the last of [HerodLayer], in no menu, left out by day and when
/// the reader lifts away what they stand on. [herodTorchLayer] is the
/// courts'; then the lamps in the city's windows; then these.
final herodFireLayers = <HerodLayer, int>{
  HerodLayer.courts: herodTorchLayer,
  for (final (i, l) in const [
    HerodLayer.cloisters,
    HerodLayer.mount,
    HerodLayer.below,
    HerodLayer.city,
    HerodLayer.antonia,
    HerodLayer.ground,
    HerodLayer.causeway,
    HerodLayer.house,
  ].indexed)
    l: HerodLayer.values.length + 2 + i,
};

/// How a light by night is made: a bowl of fire on a post, as in the
/// courts; a brazier of coals on the ground (John 18:18); an oil lamp on a
/// stand; a torch in a bracket on a wall (John 18:3).
enum HerodFire { bowl, brazier, lamp, torch }

/// A light by night at ([x], [z]): on the floor there unless [y] is given;
/// a torch five cubits up the wall it stands [out] from.
class HerodLight {
  const HerodLight(
    this.x,
    this.z, {
    this.y,
    this.kind = HerodFire.bowl,
    this.out = V3.zero,
  });
  const HerodLight.torch(this.x, this.z, this.out, {this.y})
    : kind = HerodFire.torch;
  final double x, z;
  final double? y;
  final HerodFire kind;
  final V3 out;

  /// Where it stands, or where on the wall its bracket is.
  V3 get at => kind == HerodFire.torch
      ? V3(x, y ?? herodFloorAt(x + out.x * .8, z + out.z * .8) + 5, z)
      : V3(x, y ?? herodFloorAt(x, z), z);

  /// The floor under it.
  V3 get floor => kind == HerodFire.torch
      ? V3(x + out.x * .8, at.y - 5, z + out.z * .8)
      : at;
}

/// The floor the eye walks on at ([x], [z]): a passage's, the mount's
/// court, or the land.
double herodFloorAt(double x, double z) =>
    _bethesdaFloor(x, z) ??
    passageFloor(x, z) ??
    _eastDoorFloor(x, z) ??
    (x.abs() <= _px &&
            z >= _antoniaN &&
            z <= _pzS &&
            (z >= _pzN || x <= _antoniaE)
        ? 0
        : herodSite.surface(x, z));

const _east = V3(1, 0, 0), _west = V3(-1, 0, 0);

/// The lights by night beyond the courts' own, by the layer of what each
/// stands on: none is told of, and they are set where the guided way
/// stops, to see it by.
final Map<HerodLayer, List<HerodLight>> herodLights = {
  HerodLayer.cloisters: [
    // The court without: before the cloisters on its four sides, and
    // about the partition.
    for (var z = -380.0; z <= 380; z += 95) ...[
      HerodLight(_courtW + 5, z, y: 0),
      HerodLight(_courtE - 5, z, y: 0),
    ],
    for (var x = -200.0; x <= 200; x += 100) ...[
      HerodLight(x, _courtN + 5, y: 0),
      HerodLight(x, _courtS - 5, y: 0),
    ],
    for (final (x, z) in const [
      (-145.0, -104.0),
      (-145.0, -2.0),
      (-145.0, 100.0),
      (-20.0, -106.0),
      (-20.0, 102.0),
      (104.0, -108.0),
      (104.0, 104.0),
    ])
      HerodLight(x, z, y: 0),
    // Where the way from the double gate comes up into the court.
    const HerodLight(-64, 300, y: 0),
    const HerodLight(-18, 300, y: 0),
    // The royal cloister's middle walk, by its pillars.
    for (var x = -210.0; x <= 210; x += 70)
      for (final z in const [_row2 + 3.4, _row3 - 3.4]) HerodLight(x, z),
    // The Sanhedrin's apse.
    const HerodLight(254, _row2 + 4, kind: HerodFire.lamp),
    const HerodLight(254, _row3 - 4, kind: HerodFire.lamp),
    // The stair to the place of trumpeting: by its door, and at each
    // landing within.
    const HerodLight.torch(
      _stairX1 + _stairWall,
      _stairDoorZ1 + 1.4,
      _east,
      y: 4.4,
    ),
    for (var i = 1; i < _stairFlights; i++)
      HerodLight.torch(
        _stairX0,
        i.isOdd ? _stairZ1 - 1.3 : _stairZ0 + 1.3,
        _east,
        y: i * _towerFloor / _stairFlights + 3.6,
      ),
    // The pinnacles.
    for (final s in const [-1.0, 1.0])
      HerodLight(
        s * (_px - 14.5),
        _pzS - 2.6,
        y: _towerFloor,
        kind: HerodFire.brazier,
      ),
    // The foot of the stairs from Antonia.
    const HerodLight(-204, -352),
    const HerodLight(-186, -352),
  ],
  HerodLayer.mount: [
    // Within the double gate, and up its passage.
    for (final z in const [448.0, 412.0, 376.0, 340.0]) ...[
      HerodLight.torch(-54, z, _east),
      HerodLight.torch(-28, z, _west),
    ],
    // The east gate, on its tower's face.
    for (final s in const [-1.0, 1.0])
      HerodLight.torch(_gateOut, _eastZ + s * 8.5, _east, y: 9),
    // The bridge on the west.
    for (final x in const [-300.0, -345.0, -390.0])
      for (final s in const [-1.0, 1.0])
        HerodLight(x, _bridgeZ + s * 5.4, y: 0),
  ],
  HerodLayer.below: [
    // The south gates: at the foot of the steps and before the doorways.
    for (final x in const [-66.0, -14.0, 40.0])
      HerodLight(x, _stepsFoot + 4, y: _ground),
    for (final x in const [-60.0, -22.0, 76.0, 116.0])
      HerodLight(x, _plazaZ - 4.5, y: _sill),
    // The street under the west wall, before its shops, and the corner.
    for (final z in const [393.5, 348.5, 303.5, 258.5, 213.5, 114.5, 60.5])
      HerodLight(-303.8, z, y: _ground),
    const HerodLight(-289, 455, y: _ground),
    HerodLight(-318, _stepsFoot + 6, y: _ground),
    // Barclay's gate, at the head of its stair.
    const HerodLight.torch(-_px, 291.5, _west, y: -33),
    // The stair at the south-east, and the immersion pools.
    const HerodLight(300, 473),
    const HerodLight(318, 420),
    const HerodLight(318, 380),
  ],
  HerodLayer.city: [
    const HerodLight(95, 526),
    const HerodLight(128, 528),
    const HerodLight(45, 512),
    const HerodLight(24, 512),
    // Siloam: its plaza, and the pool's corners.
    for (final x in const [-140.0, -86.0, -31.0]) HerodLight(x, _plazaZ0 + 5),
    const HerodLight(-389, 1596),
    const HerodLight(-233, 1596),
    const HerodLight(-229, 1688),
    const HerodLight(-392, 1688),
    // The upper market place.
    for (final x in const [_agoraX0 + 14, _agoraX1 - 14])
      for (final z in const [_agoraZ0 + 14, 350.0, _agoraZ1 - 14])
        HerodLight(x, z),
    // Herod's palace, along its front toward the city.
    for (var z = _palaceZ0 + 25; z < _palaceZ1; z += 100)
      HerodLight(_palaceX1 + 10, z, kind: HerodFire.brazier),
    // The great house and the burnt house, in the lane by each.
    for (final h in [herodMansion, herodBurntHouse])
      HerodLight(h.foot.x + h.halfX + 4, h.foot.z + h.halfZ + 4),
    // The sepulchres of David.
    const HerodLight(_tombX + 7, _tombZ + 9, kind: HerodFire.brazier),
    const HerodLight(_tombX - 8, _tombZ + 9, kind: HerodFire.brazier),
    // The tombs in the Kidron.
    for (final z in const [_absalomZ - 14, _hezirZ - 20, _zechZ + 16])
      HerodLight(_cliffX - 19, z, kind: HerodFire.brazier),
    // The pool against the north wall, Bethesda and the Struthion.
    for (final x in const [100.0, 180.0, 262.0]) HerodLight(x, _israelZ0 - 7),
    for (final (x, z) in const [
      (_bethX0 - 9, _bethZ1 + 9),
      (_bethX1 + 9, _bethZ1 + 9),
      (_bethX1 + 9, bethesdaDamCentreZ),
      (_bethX0 - 9, bethesdaDamCentreZ),
      (_bethX1 + 9, _bethZ0 - 9),
      (_bethX0 - 9, _bethZ0 - 9),
    ])
      HerodLight(x, z),
    const HerodLight(_struthionX1 + 5, _struthionZ1 + 4),
    const HerodLight(_struthionX1 + 5, _struthionZ0 - 4),
  ],
  HerodLayer.antonia: [
    // Antonia's towers.
    for (final (x, z, h) in const [
      (-_px, _antoniaN, 50.0),
      (_antoniaE - 16, _antoniaN, 50.0),
      (-_px, _pzN - 16, 50.0),
      (_antoniaE - 16, _pzN - 16, 70.0),
    ])
      HerodLight(x + 8, z + 8, y: h, kind: HerodFire.brazier),
  ],
  HerodLayer.ground: [
    // The garden across the Kidron (John 18:3).
    const HerodLight(332, -128, kind: HerodFire.brazier),
    const HerodLight(318, -92, kind: HerodFire.brazier),
  ],
  HerodLayer.causeway: [
    for (final x in const [330.0, 420.0, 510.0, 600.0])
      HerodLight(x, _eastZ + 16),
  ],
  HerodLayer.house: [
    // The porch, before the doors.
    for (final s in const [-1.0, 1.0])
      HerodLight(_ox - 9, _oz + s * 12, y: houseFloor),
  ],
};

/// The great street as [_streetUp] laid it, for the lights along it.
Paved? _streetRun;

/// Bowls of fire along the great street up the valley, one every hundred
/// and twenty cubits, on one side and the other by turns.
void _streetLights(MeshBuilder b) {
  final run = _streetRun;
  if (run == null) return;
  var side = 1.0;
  for (var s = 70.0; s < run.length - 40; s += 120, side = -side) {
    final out = run.dir(s).cross(V3.up).unit * side;
    b.scoped(() => _fireBowl(b, run.at(s) + out * (_streetHalf - 1.4)));
  }
}

const _iron = 0xFF3B342D;

/// A bowl of fire on a post [high], standing at [foot].
void _fireBowl(MeshBuilder b, V3 foot, {double high = 5, int detail = 5}) {
  final V3(:x, :y, :z) = foot;
  b
    ..tex = Tex.solid
    ..color = TempleColor.bronze;
  b.box(
    V3(x - .15, y, z - .15),
    V3(x + .15, y + high, z + .15),
    open: {'bottom'},
  );
  b.box(V3(x - .6, y + high, z - .6), V3(x + .6, y + high + .4, z + .6));
  hearthFire(
    b,
    V3(x, y + high + .45, z),
    halfX: .5,
    halfZ: .5,
    size: .9,
    count: 4,
    detail: detail,
  );
}

/// A brazier of coals on three legs, standing at [foot].
void _brazier(MeshBuilder b, V3 foot) {
  b
    ..tex = Tex.solid
    ..color = _iron
    ..maxSegments = 8;
  for (var k = 0; k < 3; k++) {
    final a = k * math.pi * 2 / 3 + .4;
    final out = V3(math.cos(a), 0, math.sin(a));
    b.cylinder(
      foot + out * .85,
      foot + out * .55 + const V3(0, 1.15, 0),
      .06,
      segments: 5,
      caps: false,
    );
  }
  b.cylinder(
    foot + const V3(0, 1.1, 0),
    foot + const V3(0, 1.55, 0),
    .6,
    r2: .95,
    segments: 8,
  );
  hearthFire(
    b,
    foot + const V3(0, 1.6, 0),
    halfX: .75,
    halfZ: .75,
    size: 1.05,
    count: 5,
    seed: 11,
    detail: 5,
  );
}

/// An oil lamp on a stand of a man's shoulder height, standing at [foot].
void _lampStand(MeshBuilder b, V3 foot) {
  b
    ..tex = Tex.solid
    ..color = TempleColor.bronze
    ..maxSegments = 8;
  b.cylinder(foot, foot + const V3(0, .12, 0), .38, segments: 8);
  b.cylinder(
    foot + const V3(0, .12, 0),
    foot + const V3(0, 2.9, 0),
    .07,
    segments: 6,
    caps: false,
  );
  b.cylinder(
    foot + const V3(0, 2.9, 0),
    foot + const V3(0, 3.05, 0),
    .16,
    r2: .34,
    segments: 8,
  );
  for (final (dx, h) in const [(-.12, .75), (.12, .6)]) {
    flameTongue(
      b,
      foot + V3(dx, 3.05, 0),
      height: h,
      width: .24,
      sway: .1,
      phase: dx * 9,
      detail: 5,
    );
  }
}

/// A torch in an iron bracket on a wall at [at], which faces [out].
void _wallTorch(MeshBuilder b, V3 at, V3 out) {
  b
    ..tex = Tex.solid
    ..color = _iron
    ..maxSegments = 8;
  final side = V3.up.cross(out) * .09;
  // The bracket: an arm out from the wall, and the ring that holds it.
  b.frameBox(at + out * .3, out * .3, const V3(0, .05, 0), side);
  final lo = at + out * .5 - const V3(0, .7, 0);
  final hi = at + out * .78 + const V3(0, .75, 0);
  b
    ..color = TempleColor.cedar
    ..cylinder(lo, hi, .06, r2: .13, segments: 6);
  b
    ..emissive = true
    ..color = 0xFFD8401A
    ..sphere(hi, .19, segments: 6);
  b.emissive = false;
  for (final (k, h) in const [(0, 1.7), (1, 1.25), (2, 1.0)]) {
    final a = k * 2.1;
    flameTongue(
      b,
      hi + V3(math.cos(a) * .07, .02, math.sin(a) * .07),
      height: h,
      width: .46 - k * .06,
      lean: out * .1,
      sway: .14,
      phase: k * 1.9 + at.z,
      detail: 5,
    );
  }
}

/// The lights of [herodLights] that stand by [layer].
void _nightLights(MeshBuilder b, HerodLayer layer) {
  for (final l in herodLights[layer] ?? const <HerodLight>[]) {
    b.scoped(
      () => switch (l.kind) {
        HerodFire.bowl => _fireBowl(b, l.at),
        HerodFire.brazier => _brazier(b, l.at),
        HerodFire.lamp => _lampStand(b, l.at),
        HerodFire.torch => _wallTorch(b, l.at, l.out),
      },
    );
  }
}

// --- The altar ---------------------------------------------------------------------

/// The altar's middle, before the house: twenty-two cubits from the porch
/// to its foot (Middot 5:1), its sixteen across.
const altarAt = V3(38, innerCourt, 0);

void _altar(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFEAE2D2;
  const x = 38.0, y = innerCourt;
  // Thirty-two square at its foot, going in a cubit at a height of one, a
  // cubit more at six, and a cubit for the horns at nine (Middot 3:1), of
  // unhewn stone (War 5.5.6).
  const tiers = [(16.0, 0.0, 1.0), (15.0, 1.0, 6.0), (14.0, 6.0, 9.0)];
  for (final (h, y0, y1) in tiers) {
    block(b, V3(x - h, y + y0, -h), V3(x + h, y + y1, h), cell: 8);
  }
  const top = y + 9;
  // The horns, a cubit square at the corners.
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      final cx = x + sx * 13.5, cz = sz * 13.5;
      b.box(
        V3(cx - .5, top, cz - .5),
        V3(cx + .5, top + 1, cz + .5),
        open: {'bottom'},
      );
    }
  }
  // The ascent, on the south: thirty-two long and sixteen broad (Middot
  // 3:3), gone up to by a gentle slope without steps (War 5.5.6).
  const x0 = x - 8, x1 = x + 8, z0 = 14.0, z1 = 46.0;
  final slope = const V3(0, z1 - z0, top - y).unit;
  b.quad(
    const V3(x0, top, z0),
    const V3(x0, y, z1),
    const V3(x1, y, z1),
    const V3(x1, top, z0),
    normal: slope,
  );
  b.tri(
    const V3(x0, y, z0),
    const V3(x0, y, z1),
    const V3(x0, top, z0),
    normal: const V3(-1, 0, 0),
  );
  b.tri(
    const V3(x1, y, z0),
    const V3(x1, top, z0),
    const V3(x1, y, z1),
    normal: const V3(1, 0, 0),
  );
  // The fire.
  hearthFire(
    b,
    const V3(x, top, 0),
    halfX: 9,
    halfZ: 9,
    size: 3,
    count: 14,
    seed: 9,
  );
  // The low wall between the priests and the people, a cubit high (War
  // 5.5.6): eleven cubits east of the altar, eleven before the court's
  // east wall (Middot 2:6; 5:1).
  b.color = _white;
  for (final (z0, z1) in const [(-_half, -4.0), (4.0, _half)]) {
    b.box(
      V3(x + 16 + 11, y, z0),
      V3(x + 16 + 11.6, y + 1, z1),
      open: {'bottom'},
      cell: 8,
    );
  }
}

// --- The holy house ---------------------------------------------------------------

const _frontTop = houseFloor + 100, _lowerTop = houseFloor + 60;

void _house(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFFBF8F1;
  // The porch's block: a hundred broad and a hundred high (War 5.5.4).
  for (final s in [-1.0, 1.0]) {
    b.rect(
      V3(0, 0, s),
      V3(-31, houseFloor, s * 50),
      V3(0, _frontTop, s * 50),
      cell: 8,
    );
    // Its back, beside the narrower house behind.
    b.rect(
      const V3(-1, 0, 0),
      V3(-31, houseFloor, s < 0 ? -50 : 30),
      V3(-31, _lowerTop, s < 0 ? -30 : 50),
      cell: 8,
    );
    b.rect(
      const V3(-1, 0, 0),
      V3(-31, _lowerTop, s < 0 ? -50 : 16),
      V3(-31, _frontTop, s < 0 ? -16 : 50),
      cell: 8,
    );
    // The house behind: sixty broad below, its upper part narrower.
    b.rect(
      V3(0, 0, s),
      V3(-100, houseFloor, s * 30),
      V3(-31, _lowerTop, s * 30),
      cell: 8,
    );
    b.rect(
      V3(0, 0, s),
      V3(-100, _lowerTop, s * 16),
      V3(-31, _frontTop, s * 16),
      cell: 8,
    );
    b.rect(
      V3.up,
      V3(-100, _lowerTop, s < 0 ? -30 : 16),
      V3(-31, _lowerTop, s < 0 ? -16 : 30),
      cell: 8,
    );
  }
  b.rect(
    const V3(-1, 0, 0),
    const V3(-100, houseFloor, -30),
    const V3(-100, _lowerTop, 30),
    cell: 8,
  );
  b.rect(
    const V3(-1, 0, 0),
    const V3(-100, _lowerTop, -16),
    const V3(-100, _frontTop, 16),
    cell: 8,
  );
  b.rect(
    V3.up,
    const V3(-31, _frontTop, -50),
    const V3(0, _frontTop, 50),
    cell: 8,
  );
  b.rect(
    V3.up,
    const V3(-100, _frontTop, -16),
    const V3(-31, _frontTop, 16),
    cell: 8,
  );
  // The front, plated with gold (War 5.5.4, 6), its gate seventy high and
  // twenty-five broad, without doors, through to the porch.
  b
    ..tex = Tex.goldPlates
    ..color = TempleColor.white;
  b.rect(
    const V3(1, 0, 0),
    const V3(0, houseFloor, -50),
    const V3(0, _frontTop, 50),
    cell: 8,
    holes: [
      (const V3(0, houseFloor, -12.5), const V3(0, houseFloor + 70, 12.5)),
    ],
    depth: 5,
    through: true,
  );
  // Spikes of gold on its top (5.5.6).
  b
    ..tex = Tex.solid
    ..color = TempleColor.gold
    ..maxSegments = 4;
  for (var z = -49.0; z <= 49; z += 2) {
    b.cylinder(
      V3(-1, _frontTop, z),
      V3(-1, _frontTop + 1.6, z),
      .22,
      r2: 0,
      caps: false,
    );
  }
  for (var x = -29.0; x <= -3; x += 2) {
    for (final s in [-1.0, 1.0]) {
      b.cylinder(
        V3(x, _frontTop, s * 49),
        V3(x, _frontTop + 1.6, s * 49),
        .22,
        r2: 0,
        caps: false,
      );
    }
  }
}

/// Within the porch: ninety high, fifty long and twenty through (War
/// 5.5.4), gilded; the doors of the house in its back.
void _porch(MeshBuilder b) {
  const top = houseFloor + 90;
  b
    ..tex = Tex.goldPlates
    ..color = 0xFFF4E2B0;
  for (final s in [-1.0, 1.0]) {
    b.rect(
      V3(0, 0, -s),
      V3(-25, houseFloor, s * 25),
      V3(-5, top, s * 25),
      cell: 8,
    );
  }
  b.rect(
    const V3(-1, 0, 0),
    const V3(-5, houseFloor, -25),
    const V3(-5, top, 25),
    cell: 8,
    holes: [
      (const V3(-5, houseFloor, -12.5), const V3(-5, houseFloor + 70, 12.5)),
    ],
    depth: 0,
    through: true,
  );
  b.rect(
    const V3(0, -1, 0),
    const V3(-25, top, -25),
    const V3(-5, top, 25),
    cell: 8,
  );
  // The back, with the doorway (55 by 16) and the vine above it.
  b.rect(
    const V3(1, 0, 0),
    const V3(-25, houseFloor, -25),
    const V3(-25, top, 25),
    cell: 8,
    holes: [
      (const V3(-25, houseFloor, -8), const V3(-25, houseFloor + 55, 8)),
      (const V3(-25, houseFloor + 58, -14), const V3(-25, houseFloor + 72, 14)),
    ],
    depth: 6,
    back: (a, du, dv) {
      // The doorway goes through to the holy place; the vine's recess is
      // shallow.
      if (dv.y > 50) return;
      b.scoped(() {
        b
          ..tex = Tex.vine
          ..color = TempleColor.white;
        final shallow = const V3(5.6, 0, 0);
        b.quad(
          a + dv + shallow,
          a + du + dv + shallow,
          a + du + shallow,
          a + shallow,
          normal: const V3(1, 0, 0),
        );
      });
    },
  );
}

void _vine(MeshBuilder b) {
  // Clusters hanging from the vine, as tall as a man (War 5.5.4).
  b
    ..color = TempleColor.gold
    ..maxSegments = 6;
  for (var z = -12.0; z <= 12; z += 4) {
    final top = V3(-24.6, houseFloor + 64, z);
    b.cylinder(top, top - const V3(0, 3.4, 0), .9, r2: .25);
  }
}

void _curtain(MeshBuilder b) {
  b
    ..tex = Tex.heavens
    ..color = TempleColor.white
    ..doubleSided = true;
  b.grid(
    const V3(-25.6, houseFloor + 55, 8),
    const V3(0, 0, -16),
    const V3(0, -55, 0),
    1,
    3,
    normal: const V3(1, 0, 0),
  );
}

void _holyPlace(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = 0xFFF3E6C4
    ..ground = true;
  b.rect(
    V3.up,
    const V3(-71, houseFloor + .02, -10),
    const V3(-31, houseFloor + .02, 10),
    cell: 5,
  );
  b
    ..ground = false
    ..tex = Tex.goldPlates
    ..color = TempleColor.white;
  for (final s in [-1.0, 1.0]) {
    b.rect(
      V3(0, 0, -s),
      V3(-71, houseFloor, s * 10),
      V3(-31, _lowerTop, s * 10),
      cell: 6,
    );
  }
  b.rect(
    const V3(-1, 0, 0),
    const V3(-31, houseFloor, -10),
    const V3(-31, _lowerTop, 10),
    cell: 6,
    holes: [(const V3(-31, houseFloor, -8), const V3(-31, houseFloor + 55, 8))],
    depth: 0,
    through: true,
  );
  b.rect(
    const V3(0, -1, 0),
    const V3(-71, _lowerTop, -10),
    const V3(-31, _lowerTop, 10),
    cell: 6,
  );
}

/// The golden doors, standing open within against the walls.
void _doors(MeshBuilder b) {
  b
    ..tex = Tex.goldCarved
    ..color = TempleColor.white
    ..doubleSided = true;
  for (final s in [-1.0, 1.0]) {
    final hinge = V3(-31, houseFloor, s * 8);
    final leaf = V3(-.97, 0, s * .24) * 8;
    b.quad(
      hinge + const V3(0, 55, 0),
      hinge + leaf + const V3(0, 55, 0),
      hinge + leaf,
      hinge,
    );
  }
}

void _holyOfHolies(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = 0xFFE9DCC0
    ..ground = true;
  b.rect(
    V3.up,
    const V3(-91, houseFloor + .02, -10),
    const V3(-71, houseFloor + .02, 10),
    cell: 5,
  );
  b.ground = false;
  _foundationStone(b);
  b
    ..tex = Tex.goldPlates
    ..color = 0xFFD8CCB0;
  for (final s in [-1.0, 1.0]) {
    b.rect(
      V3(0, 0, -s),
      V3(-91, houseFloor, s * 10),
      V3(-71, _lowerTop, s * 10),
      cell: 6,
    );
  }
  b.rect(
    const V3(1, 0, 0),
    const V3(-91, houseFloor, -10),
    const V3(-91, _lowerTop, 10),
    cell: 6,
  );
  b.rect(
    const V3(0, -1, 0),
    const V3(-91, _lowerTop, -10),
    const V3(-71, _lowerTop, 10),
    cell: 6,
  );
}

void _veil(MeshBuilder b) {
  b
    ..tex = Tex.screen
    ..color = TempleColor.white
    ..doubleSided = true;
  b.grid(
    const V3(-71, _lowerTop, 10),
    const V3(0, 0, -20),
    const V3(0, -60, 0),
    2,
    4,
    normal: const V3(1, 0, 0),
  );
}

// --- Shared with the mount as it is today ---------------------------------------

const kidronTombEye = V3(_cliffX - 122, _cliffY + 95, _hezirZ - 48);
const kidronTombTarget = V3(_cliffX - 8, _cliffY + 10, _hezirZ - 35);

/// Terraces in front of the tombs on the east bank of the Kidron.
const kidronTombFlats = [
  Flat(
    _cliffX - 22,
    _hezirZ - 20,
    _cliffX,
    _zechZ + 24,
    y: _cliffY,
    margin: 24,
    blend: 42,
  ),
  Flat(
    _cliffX - 22,
    _absalomZ - 12,
    _cliffX + 2,
    _absalomZ + 12,
    y: _absalomY,
    margin: 24,
    blend: 42,
  ),
];

/// The tombs in the Kidron, on the floors of [kidronTombFlats].
void addKidronTombs(MeshBuilder b) => _kidronTombs(b);

/// Where Absalom's pillar stands, and the foot of the cliff south of it.
const kidronPillarAt = V3(_cliffX - 10, _absalomY, _absalomZ);
const kidronCliffAt = V3(_cliffX, _cliffY, (_hezirZ + _zechZ) / 2);

/// The great pool of Siloam, its corners going round from the north-west,
/// the north edge of the plaza before it, and their level.
const siloamPool = _bigPool;
const siloamPlazaZ0 = _plazaZ0, siloamY = _siloamY;

/// The pool at the outlet of Hezekiah's tunnel: its west, north, east and
/// south sides.
const tunnelPoolAt = (_tunnelX0, _tunnelZ0, _tunnelX1, _tunnelZ1);

/// The pools of Bethesda: their west and east sides, the north pool's
/// north side, the dam's two faces, the south pool's south side, and the
/// level of their rim.
const bethesdaX0 = _bethX0, bethesdaX1 = _bethX1;
const bethesdaZ0 = _bethZ0, bethesdaZ1 = _bethZ1;
const bethesdaDamN = bethesdaDamCentreZ - _bethDam / 2;
const bethesdaDamS = bethesdaDamCentreZ + _bethDam / 2;
const bethesdaRim = _ground;

/// The houses dug in the upper city: each its middle and its half-sizes,
/// and the great house's court as a part of its breadth.
const dugMansion = (_mansionX, _mansionZ, 23.0, 23.5);
const dugMansionCourt = .33;
const dugBurntHouse = (_burntX, _burntZ, 12.0, 11.0);

/// The mount's walls: their outer faces at x ±[mountX], z [mountNorth] and
/// [mountSouth], [mountWall] thick, the ground at their foot at [mountFoot].
const mountX = _px, mountNorth = _pzN, mountSouth = _pzS, mountWall = _pw;
const mountFoot = _ground;

/// Robinson's arch along the west wall, and the bridge's middle and half
/// breadth.
const robinsonZ0 = _robinsonZ0, robinsonZ1 = _robinsonZ1;
const bridgeZ = _bridgeZ, bridgeHalf = _bridgeHalf;

/// The south gates' doorways in the wall's face, and the street and steps
/// before them, which remain.
List<(V3, V3)> get southDoorways => [
  for (final p in _southPassages) ...p.doorways,
];
void addSouthSteps(MeshBuilder b) => _southGates(b);

/// Steps going down from [top] (the middle of the top step's back, on the
/// wall's face looking +x) in half-rings, [count] of them each a cubit
/// deep, the highest [r0] out from the middle, to the women's court.
void _roundSteps(MeshBuilder b, V3 top, int count, double r0) {
  final rise = (innerCourt - womenCourt) / count;
  const segs = 24;
  V3 at(double r, int i, double y) {
    final t = -math.pi / 2 + math.pi * i / segs;
    return top + V3(math.cos(t) * r, y - top.y, math.sin(t) * r);
  }

  b
    ..tex = Tex.marble
    ..color = _white;
  // The landing before the gate, at the court's level.
  for (var i = 0; i < segs; i++) {
    b.tri(top, at(r0, i + 1, top.y), at(r0, i, top.y), normal: V3.up);
  }
  for (var k = 0; k < count; k++) {
    final y = top.y - k * rise, ra = r0 + k, rb = r0 + k + 1;
    for (var i = 0; i < segs; i++) {
      // The tread, and the riser at its outer edge, facing out.
      b.quad(
        at(ra, i, y),
        at(ra, i + 1, y),
        at(rb, i + 1, y),
        at(rb, i, y),
        normal: V3.up,
      );
      final t = -math.pi / 2 + math.pi * (i + .5) / segs;
      b.quad(
        at(rb, i, y - rise),
        at(rb, i, y),
        at(rb, i + 1, y),
        at(rb, i + 1, y - rise),
        normal: V3(math.cos(t), 0, math.sin(t)),
      );
    }
  }
}

/// The top of the rock in the holy of holies, the stone of foundation
/// (אֶבֶן שְׁתִיָּה), three fingers above the floor (Yoma 5:2), empty: there
/// was no ark in the second house. In it the flat cut, a cubit and a half
/// by two and a half, its length along the house, which Ritmeyer takes for
/// where the ark had stood, in the middle of the room.
void _foundationStone(MeshBuilder b) => b.scoped(() {
  const c = V3(-81, houseFloor, 0), h = .15;
  const hx = 1.25, hz = .75;
  b
    ..tex = Tex.rock
    ..color = 0xFFCFC2A6;
  const n = 20;
  // Its edge, uneven, mostly within the room's walls.
  final rim = [
    for (var i = 0; i < n; i++)
      () {
        final t = i * math.pi * 2 / n;
        final r = 6.5 + 1.6 * math.sin(3 * t + 1) + .9 * math.cos(5 * t);
        return c + V3(math.cos(t) * r * 1.2, h, math.sin(t) * r);
      }(),
  ];
  // The cut, by the same rays to its rectangle.
  V3 cut(int i) {
    final t = i * math.pi * 2 / n;
    final dx = math.cos(t), dz = math.sin(t);
    final k = math.min(
      hx / dx.abs().clamp(1e-9, 1),
      hz / dz.abs().clamp(1e-9, 1),
    );
    return c + V3(dx * k, h, dz * k);
  }

  for (var i = 0; i < n; i++) {
    final j = (i + 1) % n;
    b.quad(cut(i), rim[i], rim[j], cut(j), normal: V3.up);
    final out = V3(rim[i].x - c.x, 0, rim[i].z - c.z).unit;
    b.quad(
      rim[i] - const V3(0, h, 0),
      rim[j] - const V3(0, h, 0),
      rim[j],
      rim[i],
      normal: out,
    );
  }
  // The cut's floor, a little down, darker.
  b.color = 0xFFA89A80;
  b.rect(
    V3.up,
    c + const V3(-hx, .03, -hz),
    c + const V3(hx, .03, hz),
    cell: 3,
  );
});

/// The apse at the east end of the royal cloister's middle walk, where
/// Ritmeyer sets the Sanhedrin after it left the chamber of hewn stone:
/// its curved wall and three rows of seats in a half circle, "that they
/// might see one another" (Sanhedrin 4:3).
void _sanhedrinApse(MeshBuilder b) => b.scoped(() {
  const z0 = _row2 + 1.5, z1 = _row3 - 1.5, r = (z1 - z0) / 2;
  const c = V3(_px - _pw - r, 0, (z0 + z1) / 2);
  const segs = 16;
  V3 at(double radius, int i, double y) {
    final t = -math.pi / 2 + math.pi * i / segs;
    return c + V3(math.cos(t) * radius, y, math.sin(t) * radius);
  }

  b
    ..tex = Tex.ashlar
    ..color = _white;
  for (var i = 0; i < segs; i++) {
    final t = -math.pi / 2 + math.pi * (i + .5) / segs;
    final inward = V3(-math.cos(t), 0, -math.sin(t));
    for (var y = 0.0; y < _naveRoof; y += 6) {
      final y1 = math.min(y + 6, _naveRoof);
      b.quad(
        at(r, i, y),
        at(r, i + 1, y),
        at(r, i + 1, y1),
        at(r, i, y1),
        normal: inward,
      );
      // And its back, in the corners behind it.
      b.quad(
        at(r, i + 1, y),
        at(r, i, y),
        at(r, i, y1),
        at(r, i + 1, y1),
        normal: -inward,
      );
    }
  }
  // The seats, the highest at the back.
  b
    ..tex = Tex.marble
    ..color = 0xFFEFE9DC;
  for (var k = 0; k < 3; k++) {
    final ro = r - k, ri = r - k - 1, y = 1.5 - .5 * k;
    for (var i = 0; i < segs; i++) {
      final t = -math.pi / 2 + math.pi * (i + .5) / segs;
      b.quad(
        at(ri, i, y),
        at(ri, i + 1, y),
        at(ro, i + 1, y),
        at(ro, i, y),
        normal: V3.up,
      );
      b.quad(
        at(ri, i + 1, y - .5),
        at(ri, i, y - .5),
        at(ri, i, y),
        at(ri, i + 1, y),
        normal: V3(-math.cos(t), 0, -math.sin(t)),
      );
    }
  }
});

/// The pool of Israel (Birket Israel) against the north wall's east end.
void _poolOfIsrael(MeshBuilder b) => b.scoped(() {
  const x0 = _israelX0, x1 = _px, z0 = _israelZ0;
  const z1 = _pzN, rim = _ground, water = _ground - 20;
  b
    ..tex = Tex.ashlar
    ..color = 0xFFD9CDB6;
  b
    ..rect(
      const V3(1, 0, 0),
      const V3(x0, water, z0),
      const V3(x0, rim, z1),
      cell: 8,
    )
    ..rect(
      const V3(-1, 0, 0),
      const V3(x1, water, z0),
      const V3(x1, rim, z1),
      cell: 8,
    )
    ..rect(
      const V3(0, 0, 1),
      const V3(x0, water, z0),
      const V3(x1, rim, z0),
      cell: 8,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(x0, water, z1),
      const V3(x1, rim, z1),
      cell: 8,
    );
  b.pool(TempleColor.water, () {
    b.rect(V3.up, const V3(x0, water, z0), const V3(x1, water, z1), cell: 20);
  });
});

/// The straight joint in the east wall's outer face at [eastSeamZ], from
/// the foot to [top]: Herod's stones on its south, the Hasmoneans' on its
/// north, as Ritmeyer reads it.
void eastSeam(MeshBuilder b, double top) => b.scoped(() {
  b
    ..tex = Tex.solid
    ..color = 0xFF8A7C66;
  b.rect(
    const V3(1, 0, 0),
    const V3(_px + .15, _ground, eastSeamZ - .3),
    V3(_px + .15, top, eastSeamZ + .3),
    cell: 4,
  );
});

/// The floor within the double doorway over the eastern arch: its deck,
/// in the wall's thickness, though the mount's top is above.
double? _eastDoorFloor(double x, double z) =>
    x >= _px - _pw && x <= _px && z >= _eastArchZ0 && z <= _eastArchZ1
    ? _eastArchDeck
    : null;

/// The sides of a stair on vaults going down toward +z from [z1], its middle
/// at [x], ten cubits broad, [count] half-cubit steps of [run]: built in
/// courses of six steps sloping under the steps, here filled up to each
/// step where the slope runs under it.
void _stairSideSteps(
  MeshBuilder b,
  double x,
  double z1,
  int count,
  double run,
) {
  for (var j = 0; j < count; j++) {
    final k = j - j % 6, kc = math.min(count, k + 6);
    final za = z1 + (count - k) * run, zc = z1 + (count - kc) * run;
    final ya = _ground + (k + 1) * .5, yc = _ground + kc * .5;
    double line(double z) => ya + (yc - ya) * (za - z) / (za - zc);
    final s0 = z1 + (count - j) * run, s1 = s0 - run;
    final top = _ground + (j + 1) * .5;
    final l0 = line(s0), l1 = line(s1);
    if (top - math.min(l0, l1) < 1e-3) continue;
    for (final side in [-1.0, 1.0]) {
      final sx = x + side * 5;
      b.quad(
        V3(sx, math.min(l0, top), s0),
        V3(sx, math.min(l1, top), s1),
        V3(sx, top, s1),
        V3(sx, top, s0),
        normal: V3(side, 0, 0),
      );
    }
  }
}
