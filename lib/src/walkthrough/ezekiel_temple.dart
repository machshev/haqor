// The house Ezekiel was shown "upon a very high mountain, by which was as
// the frame of a city on the south" (Ezekiel 40–48): its wall and gates,
// the outer and inner courts, the altar, the house with its side chambers,
// the priests' chambers, the frame of five hundred reeds round about, and
// the living waters going out east down the cleft mount of Olives to the
// salt sea and west to the great sea (Zechariah 14:4, 8). Measured in
// cubits "of a cubit and an handbreadth" (40:5). See doc/temples.md for the
// readings chosen.
//
// Layout, x east, z south, the altar at the middle of the inner court:
// the outer wall runs ±250 (chapter 40's measures fill 500 cubits: gate
// 50, court 100, gate 50, court 100 each way from the middle); the inner
// court runs x −50…50, z −50…50; the house's porch faces east at x −50,
// its most holy place over the rock on the temple hill, its back wall at
// x −149; the building at the west fills x −244…−170. The land is
// ezekiel_land.dart's.

import 'dart:math' as math;

import 'ezekiel_land.dart';
import 'fire.dart';
import 'ezekiel_land_data.dart';
import 'scene.dart';
import 'temple_common.dart';
import 'walk_model.dart';

/// The levels, in cubits above the ground about the wall.
abstract final class Ezk {
  /// The outer court, up seven steps (40:22, 26).
  static const outer = 3.5;

  /// The inner court, up eight more (40:31, 34, 37).
  static const inner = 7.5;

  /// The house, on its foundation of "a full reed of six great cubits"
  /// (41:8).
  static const house = 13.5;

  /// How high the house stands within: not given.
  static const ceiling = house + 30;
  static const roof = house + 32;

  /// The side chambers' top: three storeys (41:6).
  static const chambersTop = house + 18;

  /// A gate: fifty long, twenty-five broad (40:15, 13, 21).
  static const gateLength = 50.0, gateBreadth = 25.0;

  /// A gate's height, which is not given.
  static const gateHeight = 20.0;

  /// The posts of sixty cubits (40:14).
  static const postHeight = 60.0;

  /// The wall: a reed thick and a reed high (40:5), from the outer court.
  static const wallTop = outer + 6;

  /// The house's inside, east to west, as 41:1–4 and 40:48–49 give it:
  /// the porch's front wall 5 and its length 11, the temple's wall 6, the
  /// temple 40, the partition 2, the most holy place 20, the wall 6, the
  /// side chambers 4 and their outer wall 5.
  static const houseLengths = [5.0, 11, 6, 40, 2, 20, 6, 4, 5];
}

enum EzekielLayer implements WalkLayer {
  ground('Ground'),
  wall('Outer wall and gates'),
  outerCourt('Pavement, chambers and kitchens'),
  innerCourt('Inner court and its gates'),
  altar('Altar and tables'),
  priests('Chambers of the priests'),
  house('Walls and roof of the house'),

  /// The inside of the temple and of the most holy place: drawn behind all
  /// else from within.
  hekhal('The temple', menu: false),
  holiest('The most holy place', menu: false),
  river('The waters'),
  glory('The glory of the God of Israel'),
  city('The city and its frame');

  const EzekielLayer(this.label, {this.menu = true});
  @override
  final String label;
  @override
  final bool menu;
  @override
  int get bit => 1 << index;
}

const _e = ScripturePassage.ezekiel;

const ezekielParts = <WalkPart>[
  WalkPart(
    id: 'wall',
    name: 'The wall round about',
    hebrew: 'חוֹמָה מִחוּץ לַבַּיִת סָבִיב',
    transliteration: 'chomah michuts labbayit saviv',
    text:
        '"Behold a wall on the outside of the house round about, and in the '
        'man’s hand a measuring reed of six cubits long by the cubit and an '
        'handbreadth: so he measured the breadth of the building, one reed; '
        'and the height, one reed" (40:5).',
    passages: [ScripturePassage(_e, 40, 5)],
    notStated:
        'Its length. The measures of chapter 40 fill 500 cubits from wall '
        'to wall each way (gate 50, court 100, gate 50, court 100 from the '
        'middle; the house 100 and the building with the separate place 100 '
        'on the west, 41:13), so it is drawn 500 cubits square, its height a '
        'reed above the outer court. The reed is six cubits of a cubit and a '
        'handbreadth: the long cubit, drawn as about 52.5 cm. The 500 reeds '
        'of 42:15–20 are drawn as the frame round about (see "The frame of a '
        'city").',
    seeAlso: [ScripturePassage(_e, 42, 15, 20), ScripturePassage(_e, 45, 2)],
  ),
  WalkPart(
    id: 'eastGate',
    name: 'The gate that looks toward the east',
    hebrew: 'הַשַּׁעַר אֲשֶׁר פָּנָיו דֶּרֶךְ הַקָּדִימָה',
    transliteration: 'hashsha‘ar asher panav derekh haqqadimah',
    text:
        'The first gate measured, up its steps (40:6–16). The glory of the '
        'God of Israel came into the house by it (43:1–4), and then: "This '
        'gate shall be shut, it shall not be opened, and no man shall enter '
        'in by it; because Yahweh, the God of Israel, hath entered in by it, '
        'therefore it shall be shut. It is for the prince; the prince, he '
        'shall sit in it to eat bread before Yahweh; he shall enter by the '
        'way of the porch of that gate, and shall go out by the way of the '
        'same" (44:1–3).',
    passages: [
      ScripturePassage(_e, 40, 6, 16),
      ScripturePassage(_e, 43, 1, 4),
      ScripturePassage(_e, 44, 1, 3),
    ],
    notStated:
        'Its doors and how they close. It is drawn with two leaves shut '
        'across the way in. The number of its steps is not given for this '
        'gate; it is drawn with seven, as the north and south gates have '
        '(40:22, 26).',
  ),
  WalkPart(
    id: 'outerGates',
    name: 'The gates of the outer court',
    hebrew: 'שַׁעֲרֵי הֶחָצֵר הַחִיצוֹנָה',
    transliteration: 'sha‘arei hechatser hachitsonah',
    text:
        'Toward the north and toward the south, each after the measure of '
        'the east gate: fifty long and twenty-five broad, with its chambers, '
        'posts, arches and narrow windows, palm trees on its posts, and '
        'seven steps up to it (40:20–27). There is no gate on the west. '
        'Whoever comes in by the north gate to worship goes out by the '
        'south, and whoever comes in by the south goes out by the north: '
        '"he shall not return by the way of the gate whereby he came in" '
        '(46:9).',
    passages: [
      ScripturePassage(_e, 40, 20, 27),
      ScripturePassage(_e, 46, 9, 10),
    ],
    notStated:
        'How high the gates stand. They are drawn twenty cubits above the '
        'way through, the passage open above between its chambers’ roofs '
        '(40:13).',
  ),
  WalkPart(
    id: 'guardChambers',
    name: 'The little chambers of the gates',
    hebrew: 'תָּאֵי הַשַּׁעַר',
    transliteration: 'ta’ei hashsha‘ar',
    text:
        'In each gate, three on this side and three on that, of one '
        'measure: a reed long and a reed broad, with five cubits between '
        'them (40:7, 10). Before them a border of one cubit on each side '
        '(40:12). A threshold of one reed at the outer end and another by '
        'the porch within (40:6–7); the opening ten cubits, the way through '
        'thirteen (40:11); from the roof of one chamber to the roof of the '
        'other, twenty-five (40:13). Narrow windows to the chambers and '
        'their posts round about (40:16).',
    passages: [
      ScripturePassage(_e, 40, 6, 13),
      ScripturePassage(_e, 40, 16),
      ScripturePassage(_e, 40, 29, 30),
    ],
    notStated:
        'How high the chambers are and what the windows look like. The '
        'chambers are drawn ten cubits high, open to the way through behind '
        'their border, and the windows as slits in the outer walls. The '
        'measures along a gate (threshold 6, chambers 3 × 6 with 2 × 5 '
        'between, threshold 6, porch 8, posts 2) make its fifty cubits; '
        '13 and two chambers of 6 make its twenty-five.',
  ),
  WalkPart(
    id: 'posts',
    name: 'The posts and the palm trees',
    hebrew: 'אֵילִים וְתִמֹרִים',
    transliteration: 'eilim vetimorim',
    text:
        '"He made also posts of threescore cubits" (40:14). The porch of '
        'the gate eight cubits and its posts two (40:9). "And upon each '
        'post were palm trees" (40:16), on this side and on that (40:26, '
        '31, 34, 37).',
    passages: [
      ScripturePassage(_e, 40, 9),
      ScripturePassage(_e, 40, 14),
      ScripturePassage(_e, 40, 16),
      ScripturePassage(_e, 40, 26),
    ],
    notStated:
        'What the sixty cubits measure. It is drawn as the height of the '
        'posts at the porch end of each gate, rising over the gate; some '
        'read it as a sum of the posts’ measures, or amend the text.',
  ),
  WalkPart(
    id: 'pavement',
    name: 'The pavement',
    hebrew: 'הָרִצְפָה הַתַּחְתּוֹנָה',
    transliteration: 'haritspah hattachtonah',
    text:
        '"Lo, there were chambers, and a pavement made for the court round '
        'about." The pavement ran by the side of the gates, over against '
        'the length of the gates: "the lower pavement" (40:17–18).',
    passages: [ScripturePassage(_e, 40, 17, 18)],
    notStated:
        'Its stone. It is drawn fifty cubits broad, as long as the gates '
        'are, along the inside of the wall all round.',
  ),
  WalkPart(
    id: 'chambers',
    name: 'The thirty chambers',
    hebrew: 'שְׁלֹשִׁים לְשָׁכוֹת',
    transliteration: 'sheloshim leshakhot',
    text:
        '"Thirty chambers were upon the pavement" (40:17). Levites are '
        'given chambers for their portion (45:5).',
    passages: [ScripturePassage(_e, 40, 17), ScripturePassage(_e, 45, 5)],
    notStated:
        'Their size and places. They are drawn ten to each side that has a '
        'gate, five on either side of it, 24 by 14 cubits and 10 high.',
  ),
  WalkPart(
    id: 'kitchens',
    name: 'The kitchens of the outer court',
    hebrew: 'בֵּית הַמְבַשְּׁלִים',
    transliteration: 'beit hamevashshelim',
    text:
        'In the four corners of the outer court, a court in every corner, '
        'forty long and thirty broad, all of one measure, with a row of '
        'building round about them, "made with boiling places under the '
        'rows round about": "these are the places of them that boil, where '
        'the ministers of the house shall boil the sacrifice of the people" '
        '(46:21–24).',
    passages: [ScripturePassage(_e, 46, 21, 24)],
    notStated:
        'How the rows and hearths were laid. Each court is drawn walled on '
        'its two inner sides, with a ledge of stone along the wall and fire '
        'places under it.',
  ),
  WalkPart(
    id: 'innerGates',
    name: 'The gates of the inner court',
    hebrew: 'שַׁעֲרֵי הֶחָצֵר הַפְּנִימִי',
    transliteration: 'sha‘arei hechatser happenimi',
    text:
        'South, east and north, a hundred cubits from the outer gates, '
        'each fifty long and twenty-five broad like them, but with their '
        'porches toward the outer court and eight steps up (40:19, 23, 27, '
        '28–37). "The gate of the inner court that looketh toward the east '
        'shall be shut the six working days; but on the sabbath it shall be '
        'opened, and in the day of the new moon." The prince stands by its '
        'post while the priests offer, and worships at its threshold '
        '(46:1–3, 12).',
    passages: [
      ScripturePassage(_e, 40, 19),
      ScripturePassage(_e, 40, 23),
      ScripturePassage(_e, 40, 27, 37),
      ScripturePassage(_e, 46, 1, 3),
      ScripturePassage(_e, 46, 12),
    ],
    notStated:
        'Their doors. None are drawn, the inner east gate being shown as on '
        'a sabbath.',
  ),
  WalkPart(
    id: 'tables',
    name: 'The tables of the offerings',
    hebrew: 'שֻׁלְחָנוֹת',
    transliteration: 'shulchanot',
    text:
        'A chamber with its door by the posts of the gates, where they '
        'washed the burnt offering (40:38). In the porch of the gate two '
        'tables on this side and two on that, to slay the burnt offering, '
        'the sin offering and the trespass offering; outside, as one goes '
        'up to the entry of the north gate, two tables, and two on the '
        'other side: eight tables. Four more of hewn stone for the burnt '
        'offering, a cubit and a half long, a cubit and a half broad and '
        'one high, whereon they laid the instruments; and hooks, an hand '
        'broad, fastened round about within (40:38–43).',
    passages: [ScripturePassage(_e, 40, 38, 43)],
    notStated:
        'Which gate the chamber is by, and the size of the eight tables. '
        'All are drawn at the north gate of the inner court (40:40): the '
        'eight tables two and a half by one and a half, the hewn tables '
        'beside the steps, and the chamber against the gate’s east side. '
        'The hooks are not drawn.',
  ),
  WalkPart(
    id: 'innerCourt',
    name: 'The inner court',
    hebrew: 'הֶחָצֵר הַפְּנִימִית',
    transliteration: 'hechatser happenimit',
    text:
        '"He measured the court, an hundred cubits long, and an hundred '
        'cubits broad, foursquare; and the altar that was before the house" '
        '(40:47). The priests minister in it in linen garments, and put '
        'them off before they go out to the people (44:17–19).',
    passages: [ScripturePassage(_e, 40, 47), ScripturePassage(_e, 44, 17, 19)],
    notStated:
        'Its wall. It is drawn as a parapet three cubits high on the edge '
        'of the raised court, which takes in the house and the separate '
        'place on its north and south.',
  ),
  WalkPart(
    id: 'priestCells',
    name: 'The chambers of the singers',
    hebrew: 'לִשְׁכוֹת שָׁרִים',
    transliteration: 'lishkhot sharim',
    text:
        'Without the inner gate, in the inner court, the chambers of the '
        'singers: one at the side of the north gate, its prospect toward '
        'the south, for the priests the keepers of the charge of the house; '
        'one at the side of the east gate, its prospect toward the north, '
        'for the priests the keepers of the charge of the altar, the sons of '
        'Zadok (40:44–46).',
    passages: [ScripturePassage(_e, 40, 44, 46)],
    notStated:
        'Their size. Each is drawn 20 by 10 cubits against the court’s wall, '
        'its door facing as the text says. The Greek reads "the south gate" '
        'for the second; the Hebrew’s east gate is drawn.',
  ),
  WalkPart(
    id: 'altar',
    name: 'The altar',
    hebrew: 'הַמִּזְבֵּחַ',
    transliteration: 'hammizbeach',
    text:
        'From the bottom upon the ground a cubit, with a border of half a '
        'cubit on its edge; from the bottom to the lower settle two cubits, '
        'and the breadth one; from the lesser settle to the greater four '
        'cubits, and the breadth one. The altar hearth (הַהַרְאֵל, '
        'hahar’el) four cubits, and from the hearth upward four horns. The '
        'hearth twelve long and twelve broad, square; the settle fourteen '
        'square; "and his stairs shall look toward the east" (43:13–17). It '
        'is cleansed seven days, and from the eighth day the priests offer '
        'upon it (43:18–27).',
    passages: [ScripturePassage(_e, 40, 47), ScripturePassage(_e, 43, 13, 27)],
    notStated:
        'The height of each horn. Each is drawn a cubit; the base is drawn '
        'eighteen square, a cubit wider round than the lower settle.',
  ),
  WalkPart(
    id: 'houseBase',
    name: 'The foundation and the place left',
    hebrew: 'מוּסְדוֹת הַצְּלָעוֹת וְהַמֻּנָּח',
    transliteration: 'musedot hatstsela‘ot vehammunnach',
    text:
        '"I saw also the height of the house round about: the foundations '
        'of the side chambers were a full reed of six great cubits" (41:8). '
        'The place that was left, five cubits round about, with the doors of '
        'the side chambers toward it (41:9, 11).',
    passages: [ScripturePassage(_e, 41, 8, 11)],
    notStated:
        'Whether the six cubits are a platform under the whole house. It '
        'is drawn so, the place left a walk on it.',
  ),
  WalkPart(
    id: 'porch',
    name: 'The porch of the house',
    hebrew: 'אֻלָם הַבַּיִת',
    transliteration: 'ulam habbayit',
    text:
        'Each post of the porch five cubits on this side and five on that; '
        'the breadth of the gate fourteen, its sides three cubits on this '
        'side and three on that. The length twenty cubits and the breadth '
        'eleven, and he brought me by the steps whereby they went up to it '
        '(40:48–49). "Thick planks upon the face of the porch without" '
        '(41:25–26).',
    passages: [
      ScripturePassage(_e, 40, 48, 49),
      ScripturePassage(_e, 41, 25, 26),
    ],
    notStated:
        'The number of the steps and the porch’s height. The Greek reads '
        'ten steps; ten are drawn, of six cubits’ rise. The porch is drawn '
        'as high as the house and its gate twenty-five high. The Greek reads '
        'twelve for the eleven; the Hebrew’s eleven is drawn, which leaves '
        'the house a cubit short of 41:13’s hundred.',
  ),
  WalkPart(
    id: 'pillars',
    name: 'The pillars by the posts',
    hebrew: 'עַמֻּדִים אֶל הָאֵילִים',
    transliteration: '‘ammudim el ha’eilim',
    text:
        '"And there were pillars by the posts, one on this side, and '
        'another on that side" (40:49).',
    passages: [ScripturePassage(_e, 40, 49)],
    notStated:
        'Their size and capitals. They are drawn twenty-two cubits high, '
        'beside the steps.',
  ),
  WalkPart(
    id: 'doors',
    name: 'The doors',
    hebrew: 'דְּלָתוֹת',
    transliteration: 'delatot',
    text:
        '"The temple and the sanctuary had two doors. And the doors had two '
        'leaves apiece, two turning leaves; two leaves for the one door, and '
        'two leaves for the other door." On them cherubim and palm trees, '
        'like as were made upon the walls (41:23–25). The temple’s door '
        'ten cubits, the sanctuary’s six (41:2–3).',
    passages: [
      ScripturePassage(_e, 41, 2, 3),
      ScripturePassage(_e, 41, 23, 25),
    ],
    notStated:
        'Their height. The temple’s are drawn sixteen cubits and the '
        'sanctuary’s twelve, each door’s two leaves folded back on '
        'each other.',
  ),
  WalkPart(
    id: 'hekhal',
    name: 'The temple',
    hebrew: 'הַהֵיכָל',
    transliteration: 'hahekhal',
    text:
        'Forty cubits long and twenty broad, its posts six cubits broad on '
        'each side (41:1–2). Ceiled with wood round about from the ground '
        'up to the windows, and the windows were covered (41:16). "It was '
        'made with cherubims and palm trees, so that a palm tree was between '
        'a cherub and a cherub; and every cherub had two faces; so that the '
        'face of a man was toward the palm tree on the one side, and the '
        'face of a young lion toward the palm tree on the other side": from '
        'the ground unto above the door, through all the house round about '
        '(41:17–20). Its posts squared (41:21).',
    passages: [
      ScripturePassage(_e, 41, 1, 2),
      ScripturePassage(_e, 41, 15, 21),
    ],
    notStated:
        'Its height, and that of the most holy place. Both are drawn thirty '
        'cubits within. No lampstand is named; the light is the covered '
        'windows’.',
  ),
  WalkPart(
    id: 'table',
    name: 'The table that is before Yahweh',
    hebrew: 'הַשֻּׁלְחָן אֲשֶׁר לִפְנֵי יְהוָה',
    transliteration: 'hashshulchan asher lifnei Yahweh',
    text:
        '"The altar of wood was three cubits high, and the length thereof '
        'two cubits; and the corners thereof, and the length thereof, and '
        'the walls thereof, were of wood: and he said unto me, This is the '
        'table that is before Yahweh" (41:22). The priests "shall come near '
        'to my table, to minister unto me" (44:16).',
    passages: [ScripturePassage(_e, 41, 22), ScripturePassage(_e, 44, 16)],
    notStated:
        'Its breadth (the Greek adds two cubits) and where it stands. It is '
        'drawn two square before the most holy place, its corners raised a '
        'little.',
  ),
  WalkPart(
    id: 'holiest',
    name: 'The most holy place',
    hebrew: 'קֹדֶשׁ הַקֳּדָשִׁים',
    transliteration: 'qodesh haqqodashim',
    text:
        'The post of the door two cubits, the door six, the breadth of the '
        'door seven on each side. "He measured the length thereof, twenty '
        'cubits; and the breadth, twenty cubits, before the temple: and he '
        'said unto me, This is the most holy place" (41:3–4). "The place of '
        'my throne, and the place of the soles of my feet, where I will '
        'dwell in the midst of the children of Israel for ever" (43:7).',
    passages: [ScripturePassage(_e, 41, 3, 4), ScripturePassage(_e, 43, 7)],
    notStated: 'Anything within it. No ark is named, and none is drawn.',
    seeAlso: [ScripturePassage(ScripturePassage.jeremiah, 3, 16, 17)],
  ),
  WalkPart(
    id: 'sideChambers',
    name: 'The side chambers',
    hebrew: 'הַצְּלָעוֹת',
    transliteration: 'hatstsela‘ot',
    text:
        'The wall of the house six cubits, and the side chambers four '
        'cubits round about the house on every side (41:5). Three storeys, '
        'thirty in order, not fastened in the wall of the house; they grew '
        'broader as they went up, with a winding about still upward, the '
        'house stepping in at each storey (41:6–7). Their outer wall five '
        'cubits; one door toward the north and another toward the south, on '
        'the place that was left (41:9–11).',
    passages: [ScripturePassage(_e, 41, 5, 11)],
    notStated:
        'Their height and the winding stair’s place. The storeys are drawn '
        'six cubits each, the house wall stepping in a cubit at each; the '
        'stair is not drawn. The thirty are counted to a storey.',
  ),
  WalkPart(
    id: 'gizrah',
    name: 'The separate place',
    hebrew: 'הַגִּזְרָה',
    transliteration: 'haggizrah',
    text:
        '"Between the chambers was the wideness of twenty cubits round '
        'about the house on every side" (41:10). The house an hundred '
        'cubits long, and the separate place and the building with its '
        'walls an hundred; the breadth of the face of the house and of the '
        'separate place toward the east an hundred (41:13–15).',
    passages: [ScripturePassage(_e, 41, 10), ScripturePassage(_e, 41, 12, 15)],
    notStated:
        'Its paving. It is drawn as a band of paler paving twenty cubits '
        'broad on the north, south and west of the house.',
  ),
  WalkPart(
    id: 'binyan',
    name: 'The building at the west',
    hebrew: 'הַבִּנְיָן',
    transliteration: 'habbinyan',
    text:
        '"The building that was before the separate place at the end toward '
        'the west was seventy cubits broad; and the wall of the building was '
        'five cubits thick round about, and the length thereof ninety '
        'cubits" (41:12).',
    passages: [ScripturePassage(_e, 41, 12, 15)],
    notStated:
        'Its height, doors and use. It is drawn fifteen cubits high and '
        'shut, its back against the outer wall, which serves for its west '
        'wall; with its east wall it fills the hundred cubits of 41:13 with '
        'the separate place.',
  ),
  WalkPart(
    id: 'priestsChambers',
    name: 'The holy chambers',
    hebrew: 'לִשְׁכוֹת הַקֹּדֶשׁ',
    transliteration: 'lishkhot haqqodesh',
    text:
        'On the north and the south, over against the separate place: an '
        'hundred cubits long before the house and fifty broad; over against '
        'the twenty cubits of the inner court and the pavement of the outer, '
        'gallery against gallery in three storeys. Before them a walk of ten '
        'cubits inward. The upper chambers were shorter, for the galleries '
        'took from them; they had no pillars as the courts had. A wall '
        'without, fifty long, over against them toward the outer court; the '
        'entry on the east (42:1–12). There the priests eat the most holy '
        'things and lay their garments (42:13–14; 44:19).',
    passages: [ScripturePassage(_e, 42, 1, 14), ScripturePassage(_e, 44, 19)],
    notStated:
        'How the two rows lie. Each side is drawn as a row a hundred long '
        'by the separate place and a row fifty long beyond the walk, the '
        'wall of fifty beside it, each row twenty deep, the upper storeys '
        'stepped back from the walk.',
  ),
  WalkPart(
    id: 'priestsKitchens',
    name: 'The place where the priests boil',
    hebrew: 'הַמָּקוֹם אֲשֶׁר יְבַשְּׁלוּ שָׁם הַכֹּהֲנִים',
    transliteration: 'hammaqom asher yevashshelu sham hakkohanim',
    text:
        'Behind the holy chambers, at the end toward the west, a place on '
        'either side "where the priests shall boil the trespass offering and '
        'the sin offering, where they shall bake the meat offering; that '
        'they bear them not out into the utter court, to sanctify the '
        'people" (46:19–20).',
    passages: [ScripturePassage(_e, 46, 19, 20)],
    notStated:
        'Its size. Each is drawn as a walled yard 14 by 44 cubits with '
        'hearths along its west side.',
  ),
  WalkPart(
    id: 'migrash',
    name: 'The open land round about',
    hebrew: 'מִגְרָשׁ',
    transliteration: 'migrash',
    text:
        '"Of this there shall be for the sanctuary five hundred in length, '
        'with five hundred in breadth, square round about; and fifty cubits '
        'round about for the suburbs thereof" (45:2), in the midst of the '
        'holy portion of the land (45:1–4; 48:8–10).',
    passages: [ScripturePassage(_e, 45, 1, 4), ScripturePassage(_e, 48, 8, 10)],
    notStated:
        'Its ground. It is drawn as a paler band fifty cubits broad round '
        'the wall, the ground about the house held level on the temple hill.',
  ),
  WalkPart(
    id: 'cityFrame',
    name: 'The frame of a city',
    hebrew: 'כְּמִבְנֵה עִיר מִנֶּגֶב',
    transliteration: 'kemivneh ‘ir minnegev',
    text:
        '"In the visions of God brought he me into the land of Israel, and '
        'set me upon a very high mountain, by which was as the frame of a '
        'city on the south" (40:2). When he had made an end of measuring the '
        'inner house, he measured it by the four sides: "it had a wall round '
        'about, five hundred reeds long, and five hundred broad, to make a '
        'separation between the sanctuary and the profane place" (42:15–20).',
    passages: [ScripturePassage(_e, 40, 2), ScripturePassage(_e, 42, 15, 20)],
    notStated:
        'What the frame of a city is, and the wall’s height. The Hebrew of '
        '42:16–19 reads reeds (the Greek, cubits): five hundred reeds is '
        '3,000 cubits, about 1.6 km a side, near the size of Jerusalem at '
        'its greatest. So the wall of five hundred reeds is drawn as the '
        'frame of the city, Jerusalem as it was, round the house, following '
        'the ground, a reed thick and a reed high as the house’s wall is '
        '(40:5), open where the waters pass. Henry Sulley’s model (1887) '
        'also takes the reeds as written, for a far greater house. Ezekiel '
        'gives the city of 48:15–35 as 4,500 measures a side with twelve '
        'gates; that is not drawn.',
    seeAlso: [
      ScripturePassage(_e, 45, 1, 6),
      ScripturePassage(_e, 48, 15, 20),
      ScripturePassage(_e, 48, 30, 35),
    ],
  ),
  WalkPart(
    id: 'city',
    name: 'The city',
    hebrew: 'הָעִיר',
    transliteration: 'ha‘ir',
    text:
        '"And the name of the city from that day shall be, Yahweh is there" '
        '(48:35). "Jerusalem shall be lifted up, and inhabited in her place '
        '... and men shall dwell in it, and there shall be no more utter '
        'destruction; but Jerusalem shall be safely inhabited" (Zechariah '
        '14:10–11).',
    passages: [
      ScripturePassage(_e, 48, 35),
      ScripturePassage(ScripturePassage.zechariah, 14, 10, 11),
    ],
    notStated:
        'Its houses and streets. They are drawn as a scatter of houses '
        'within the frame on the land as it is, not a plan.',
  ),
  WalkPart(
    id: 'olives',
    name: 'The mount of Olives cleft',
    hebrew: 'הַר הַזֵּיתִים',
    transliteration: 'har hazzeitim',
    text:
        '"His feet shall stand in that day upon the mount of Olives, which '
        'is before Jerusalem on the east, and the mount of Olives shall '
        'cleave in the midst thereof toward the east and toward the west, '
        'and there shall be a very great valley; and half of the mountain '
        'shall remove toward the north, and half of it toward the south. And '
        'ye shall flee to the valley of the mountains" (Zechariah 14:4–5). '
        'The glory went up from the midst of the city and stood upon the '
        'mountain on the east side of the city (Ezekiel 11:23); it came '
        'again from the way of the east (43:2).',
    passages: [
      ScripturePassage(ScripturePassage.zechariah, 14, 4, 5),
      ScripturePassage(_e, 11, 23),
      ScripturePassage(_e, 43, 2),
    ],
    notStated:
        'Where the cleft runs and how great the valley is. It is drawn on '
        'the house’s axis, east from the Kidron, each half moved 600 cubits '
        'away, the valley’s floor falling east; the eastern river runs '
        'down it. Azal is not placed.',
    seeAlso: [ScripturePassage(ScripturePassage.acts, 1, 11, 12)],
  ),
  WalkPart(
    id: 'glory',
    name: 'The glory of the God of Israel',
    hebrew: 'כְּבוֹד אֱלֹהֵי יִשְׂרָאֵל',
    transliteration: 'kevod Elohei Yisra’el',
    text:
        '"Behold, the glory of the God of Israel came from the way of the '
        'east: and his voice was like a noise of many waters: and the earth '
        'shined with his glory." It came into the house by the way of the '
        'gate whose prospect is toward the east, "and, behold, the glory of '
        'Yahweh filled the house" (43:1–5). The name of the city from that '
        'day: Yahweh is there (48:35).',
    passages: [
      ScripturePassage(_e, 43, 1, 7),
      ScripturePassage(_e, 44, 4),
      ScripturePassage(_e, 48, 35),
    ],
    notStated:
        'How it appeared. It is drawn as light over the house and along the '
        'way it came from the east, over the cleft; the house is not drawn '
        'filled.',
    seeAlso: [
      ScripturePassage(_e, 10, 18, 19),
      ScripturePassage(_e, 11, 22, 23),
    ],
  ),
  WalkPart(
    id: 'river',
    name: 'The waters from under the threshold',
    hebrew: 'מַיִם יֹצְאִים מִתַּחַת מִפְתַּן הַבַּיִת',
    transliteration: 'mayim yotse’im mittachat miftan habbayit',
    text:
        '"Waters issued out from under the threshold of the house eastward '
        '... from the right side of the house, at the south side of the '
        'altar"; they ran out on the right side of the outer east gate. A '
        'thousand cubits east, to the ankles; a thousand more, to the '
        'knees; a thousand, to the loins; a thousand, "a river that I could '
        'not pass over: for the waters were risen, waters to swim in". '
        '"These waters issue out toward the east country, and go down into '
        'the desert, and go into the sea" (47:1–8). "Living waters shall go '
        'out from Jerusalem; half of them toward the former sea" (Zechariah '
        '14:8).',
    passages: [
      ScripturePassage(_e, 47, 1, 8),
      ScripturePassage(ScripturePassage.zechariah, 14, 8),
    ],
    notStated:
        'Its breadth and its way. It is drawn a trickle within the courts '
        '(the Hebrew of 47:2 has the waters trickling), widening to the '
        'measures of its depth, stones marking each thousand cubits from the '
        'outer gate; then down the cleft of Olives, and on by the way water '
        'finds down the land to the salt sea, its bed cut where today’s '
        'ground stands higher than its water.',
    seeAlso: [
      ScripturePassage(ScripturePassage.joel, 4, 18),
      ScripturePassage(ScripturePassage.revelation, 22, 1, 2),
    ],
  ),
  WalkPart(
    id: 'westRiver',
    name: 'Toward the hinder sea',
    hebrew: 'אֶל הַיָּם הָאַחֲרוֹן',
    transliteration: 'el hayyam ha’acharon',
    text:
        '"And it shall be in that day, that living waters shall go out from '
        'Jerusalem; half of them toward the former sea, and half of them '
        'toward the hinder sea: in summer and in winter shall it be" '
        '(Zechariah 14:8).',
    passages: [ScripturePassage(ScripturePassage.zechariah, 14, 8)],
    notStated:
        'Where the waters part, and the western river’s way. Ezekiel tells '
        'only of the eastern. The western is drawn leaving the house with '
        'the eastern, turning along the south side of the house and out '
        'under the west wall; then west through the city and the valley of '
        'Hinnom over the watershed to the head of the valley of Rephaim, its '
        'bed cut through the higher ground (at most about 40 m), and on by '
        'the way water finds, down the valley of Sorek to the sea.',
    seeAlso: [ScripturePassage(ScripturePassage.joshua, 15, 8, 10)],
  ),
  WalkPart(
    id: 'saltSea',
    name: 'The sea healed',
    hebrew: 'וְנִרְפְּאוּ הַמָּיִם',
    transliteration: 'venirpe’u hammayim',
    text:
        '"Being brought forth into the sea, the waters shall be healed. And '
        'it shall come to pass, that every thing that liveth, which moveth, '
        'whithersoever the rivers shall come, shall live: and there shall be '
        'a very great multitude of fish." Fishers shall stand upon it from '
        'En-gedi even unto En-eglaim, a place to spread forth nets; their '
        'fish as the fish of the great sea. "But the miry places thereof and '
        'the marishes thereof shall not be healed; they shall be given to '
        'salt" (47:8–11).',
    passages: [ScripturePassage(_e, 47, 8, 11)],
    notStated:
        'En-eglaim’s place. The sea is drawn at its present level, its '
        'water coloured as healed and its shallow edges white with salt; '
        'nets are spread on the shore below En-gedi.',
  ),
  WalkPart(
    id: 'greatSea',
    name: 'The great sea',
    hebrew: 'הַיָּם הַגָּדוֹל',
    transliteration: 'hayyam haggadol',
    text:
        '"Their fish shall be according to their kinds, as the fish of the '
        'great sea, exceeding many" (47:10). "The west side also shall be '
        'the great sea from the border" (47:20).',
    passages: [ScripturePassage(_e, 47, 10), ScripturePassage(_e, 47, 20)],
  ),
  WalkPart(
    id: 'trees',
    name: 'The trees by the river',
    hebrew: 'כָּל עֵץ מַאֲכָל',
    transliteration: 'kol ‘ets ma’akhal',
    text:
        '"At the bank of the river were very many trees on the one side and '
        'on the other" (47:7). "By the river upon the bank thereof, on this '
        'side and on that side, shall grow all trees for meat, whose leaf '
        'shall not fade, neither shall the fruit thereof be consumed: it '
        'shall bring forth new fruit according to his months, because their '
        'waters they issued out of the sanctuary: and the fruit thereof '
        'shall be for meat, and the leaf thereof for medicine" (47:12).',
    passages: [ScripturePassage(_e, 47, 7), ScripturePassage(_e, 47, 12)],
    notStated:
        'Their kinds. They are drawn as one kind of fruit tree along both '
        'rivers near the city, and as green banks beyond.',
    seeAlso: [ScripturePassage(ScripturePassage.revelation, 22, 2)],
  ),
];

// --- Where things stand -----------------------------------------------------

const _o = Ezk.outer, _i = Ezk.inner, _h = Ezk.house;

/// The land: the house's ground held level 300 cubits each way from the
/// altar (its wall and the open land), easing into the hill beyond.
final ezekielLand = EzekielLand(level: 738, held: 300, blend: 260);

/// Half the frame of five hundred reeds (42:16–19): 1,500 cubits.
const frameHalf = 1500.0;

/// The thirty chambers on the pavement: (min, max) of each, in the order
/// north, east, south.
List<(V3, V3)> pavementChambers() => [
  for (final turns in [0, 1, 2])
    for (final s in [-1.0, 1.0])
      for (var k = 0; k < 5; k++)
        _turned(
          turns,
          V3(s * (30 + 36 * k) - 12, _o, -244),
          V3(s * (30 + 36 * k) + 12, _o + 10, -230),
        ),
];

(V3, V3) _turned(int turns, V3 a, V3 c) {
  V3 t(V3 p) => switch (turns % 4) {
    1 => V3(-p.z, p.y, p.x),
    2 => V3(-p.x, p.y, -p.z),
    3 => V3(p.z, p.y, -p.x),
    _ => p,
  };
  final p = t(a), q = t(c);
  return (
    V3(math.min(p.x, q.x), p.y, math.min(p.z, q.z)),
    V3(math.max(p.x, q.x), q.y, math.max(p.z, q.z)),
  );
}

/// The tables at the north inner gate (40:39–42): where each stands and
/// whether it is one of the four of hewn stone.
List<(V3 at, bool hewn)> offeringTables() => [
  // In the porch, two on this side and two on that.
  for (final x in [-5.0, 5.0])
    for (final z in [-96.0, -92.0]) (V3(x, _i, z), false),
  // Without, as one goes up to the entry: two and two.
  for (final x in [-9.5, 9.5])
    for (final z in [-106.0, -102.0]) (V3(x, _o, z), false),
  // Four of hewn stone.
  for (final x in [-16.0, 16.0])
    for (final z in [-107.0, -103.0]) (V3(x, _o, z), true),
];

/// Whether [p] is inside the temple.
bool insideTemple(V3 p) =>
    p.x > -112 && p.x < -72 && p.z.abs() < 10 && p.y > _h && p.y < Ezk.ceiling;

/// Whether [p] is inside the most holy place.
bool insideHoliest(V3 p) =>
    p.x > -134 && p.x < -112 && p.z.abs() < 10 && p.y > _h && p.y < Ezk.ceiling;

/// Whether [p] is within the porch, under its roof.
bool inPorch(V3 p) =>
    p.x > -66 && p.x < -50 && p.z.abs() < 10 && p.y > _h && p.y < Ezk.ceiling;

/// The light within: the covered windows.
const _templeLight = V3(-92, _h + 22, 0);

/// The level the eye walks on at ([x], [z]).
double ezekielFloor(double x, double z) {
  if (x.abs() > 250 || z.abs() > 250) return ezekielLand.surface(x, z);
  if (x > -149 && x < -50 && z.abs() < 30) return _h;
  if (x > -152 && x < 50 && z.abs() < 50) return _i;
  // The inner gates, at the inner court's level.
  if (x.abs() < 12.5 && z.abs() >= 50 && z.abs() < 100) return _i;
  if (z.abs() < 12.5 && x >= 50 && x < 100) return _i;
  return _o;
}

// --- Stations ---------------------------------------------------------------

V3 _east(double d, double side, double up) =>
    ezekielLand.alongRiver('east', d, side: side, up: up);

V3 _over(String place, double dx, double dz, double up) {
  final p = ezekielLand.place(place);
  final x = p.x + dx, z = p.z + dz;
  return V3(x, ezekielLand.surface(x, z) + up, z);
}

final ezekielStations = <WalkStation>[
  WalkStation(
    title: 'Upon a very high mountain',
    parts: ['wall', 'cityFrame'],
    eye: V3(480, ezekielLand.surface(480, -2250) + 770, -2250),
    target: const V3(-60, 0, 0),
    intro:
        '"In the visions of God brought he me into the land of Israel, and '
        'set me upon a very high mountain, by which was as the frame of a '
        'city on the south" (40:2). Measures are in cubits of a cubit and a '
        'handbreadth, drawn as royal cubits of about 52.5 cm.',
  ),
  WalkStation(
    title: 'The frame of a city',
    parts: ['cityFrame', 'city', 'migrash'],
    eye: V3(-2900, ezekielLand.surface(-2900, 2700) + 520, 2700),
    target: const V3(0, -30, 0),
    intro:
        '"He measured it by the four sides: it had a wall round about, five '
        'hundred reeds long, and five hundred broad" (42:20).',
  ),
  const WalkStation(
    title: 'The gate that looks toward the east',
    parts: ['eastGate', 'wall'],
    eye: V3(298, eyeHeight, 34),
    target: V3(250, 12, 0),
    intro:
        '"This gate shall be shut, it shall not be opened ... because '
        'Yahweh, the God of Israel, hath entered in by it" (44:2).',
  ),
  const WalkStation(
    title: 'Within the north gate',
    parts: ['guardChambers', 'outerGates'],
    eye: V3(2, _o + eyeHeight, -205),
    target: V3(0, _o + 4, -250),
  ),
  const WalkStation(
    title: 'The posts of sixty cubits',
    parts: ['posts'],
    eye: V3(28, _o + eyeHeight, -168),
    target: V3(0, _o + 30, -200),
  ),
  const WalkStation(
    title: 'The pavement and its chambers',
    parts: ['pavement', 'chambers'],
    eye: V3(150, _o + 9, -160),
    target: V3(60, _o + 3, -236),
  ),
  const WalkStation(
    title: 'A kitchen in the corner',
    parts: ['kitchens'],
    eye: V3(186, _o + 16, -196),
    target: V3(226, _o + 1, -230),
  ),
  const WalkStation(
    title: 'The inner gates',
    parts: ['innerGates'],
    eye: V3(30, _o + eyeHeight, -150),
    target: V3(0, _i + 3, -100),
  ),
  const WalkStation(
    title: 'The tables of the offerings',
    parts: ['tables'],
    eye: V3(-16, _o + 7, -118),
    target: V3(0, _o + 2, -100),
  ),
  const WalkStation(
    title: 'The inner court',
    parts: ['innerCourt', 'priestCells'],
    eye: V3(44, _i + eyeHeight, -28),
    target: V3(-40, _i + 10, 12),
  ),
  const WalkStation(
    title: 'The altar',
    parts: ['altar'],
    eye: V3(36, _i + 9, 26),
    target: V3(0, _i + 5, 0),
  ),
  const WalkStation(
    title: 'The porch of the house',
    parts: ['porch', 'pillars', 'houseBase'],
    eye: V3(-20, _i + 5, 20),
    target: V3(-50, _h + 14, 0),
  ),
  const WalkStation(
    title: 'The doors of the temple',
    parts: ['doors'],
    eye: V3(-56, _h + eyeHeight, 5),
    target: V3(-66, _h + 7, 0),
  ),
  const WalkStation(
    title: 'The temple',
    parts: ['hekhal', 'table'],
    eye: V3(-74, _h + eyeHeight, 2),
    target: V3(-112, _h + 6, 0),
  ),
  const WalkStation(
    title: 'The most holy place',
    parts: ['holiest'],
    eye: V3(-115, _h + eyeHeight, 7),
    target: V3(-132, _h + 7, -4),
    intro: '"This is the most holy place" (41:4).',
  ),
  const WalkStation(
    title: 'The side chambers',
    parts: ['sideChambers', 'gizrah'],
    eye: V3(-30, _i + 26, 50),
    target: V3(-100, _h + 10, 22),
  ),
  const WalkStation(
    title: 'The holy chambers',
    parts: ['priestsChambers', 'priestsKitchens'],
    eye: V3(-24, _o + 16, -128),
    target: V3(-110, _o + 6, -78),
  ),
  const WalkStation(
    title: 'The building at the west',
    parts: ['binyan'],
    eye: V3(-120, _o + 34, 160),
    target: V3(-207, _o + 6, 10),
  ),
  const WalkStation(
    title: 'The plan of the house',
    parts: ['sideChambers', 'hekhal', 'holiest'],
    eye: V3(-30, 125, 95),
    target: V3(-100, _h, 0),
    hidden: {EzekielLayer.house},
    intro:
        'The walls and roof lifted away: the porch, the temple and the most '
        'holy place, on the foundation the side chambers stood on.',
  ),
  const WalkStation(
    title: 'Waters from under the threshold',
    parts: ['river', 'westRiver'],
    eye: V3(-8, _i + eyeHeight + 2, 26),
    target: V3(-50, _i + 2, 8),
  ),
  WalkStation(
    title: 'The mount of Olives cleft',
    parts: ['olives'],
    eye: V3(4300, ezekielLand.surface(4300, 260) + 45, 260),
    target: V3(600, ezekielLand.surface(600, 0) + 20, 0),
    intro:
        '"The mount of Olives shall cleave in the midst thereof toward the '
        'east and toward the west, and there shall be a very great valley" '
        '(Zechariah 14:4).',
  ),
  WalkStation(
    title: 'From the mount of Olives',
    parts: ['glory', 'olives'],
    eye: ezekielLand.place('olivesNorth', 90),
    target: const V3(-60, 25, 0),
    shown: {EzekielLayer.glory},
    intro:
        '"The glory of Yahweh came into the house by the way of the gate '
        'whose prospect is toward the east" (43:4).',
  ),
  WalkStation(
    title: 'Waters to the ankles',
    parts: ['river'],
    eye: _east(940, 22, 8),
    target: _east(1100, 0, 0),
    intro:
        '"When the man that had the line in his hand went forth eastward, he '
        'measured a thousand cubits, and he brought me through the waters; '
        'the waters were to the ankles" (47:3).',
  ),
  WalkStation(
    title: 'Waters to swim in',
    parts: ['river', 'trees'],
    eye: _east(3800, 90, 30),
    target: _east(4300, 0, 0),
    intro: '"Every thing shall live whither the river cometh" (47:9).',
  ),
  WalkStation(
    title: 'The sea healed',
    parts: ['saltSea'],
    eye: _over('eastMouth', -2200, -3800, 900),
    target: ezekielLand.place('engedi'),
    intro:
        '"Fishers shall stand upon it from En-gedi even unto En-eglaim" '
        '(47:10).',
  ),
  WalkStation(
    title: 'A place to spread forth nets',
    parts: ['saltSea'],
    eye: _nets(-90, 26, 40),
    target: _nets(60, 0, 0),
  ),
  WalkStation(
    title: 'Toward the hinder sea',
    parts: ['westRiver', 'greatSea'],
    eye: _over('westMouth', 9000, 6000, 1400),
    target: _over('westMouth', -2000, 0, 0),
    intro:
        '"Half of them toward the hinder sea: in summer and in winter shall '
        'it be" (Zechariah 14:8).',
  ),
  WalkStation(
    title: 'Living waters out of Jerusalem',
    parts: ['river', 'westRiver'],
    eye: const V3(-22000, 68000, 72000),
    target: const V3(-22000, -1500, -4000),
    intro:
        'From the south, high over the land: the waters going out from the '
        'house to the salt sea on the east and the great sea on the west.',
  ),
];

/// Where the salt sea's shore is below En-gedi: walking east from the
/// spring to the water's edge.
final V3 netsShore = () {
  final start = ezekielLand.place('engedi');
  var x = start.x;
  final z = start.z;
  for (var k = 0; k < 400; k++) {
    final salt =
        (ezekielSaltSea - EzekielLand.drop(x, z) - ezekielLand.level) /
        cubitMetres;
    if (ezekielLand.surface(x, z) <= salt + .5) break;
    x += 25;
  }
  return V3(x - 60, ezekielLand.surface(x - 60, z), z);
}();

V3 _nets(double dx, double dz, double up) {
  final x = netsShore.x + dx, z = netsShore.z + dz;
  return V3(x, ezekielLand.surface(x, z) + up, z);
}

// --- The model --------------------------------------------------------------

final ezekielModel = EzekielTempleModel();

class EzekielTempleModel extends WalkModel {
  @override
  String get id => 'ezekiel';
  @override
  String get title => 'Ezekiel’s temple';
  @override
  String get indexTitle => 'The temple of Ezekiel’s vision';
  @override
  String get summary =>
      'The house Ezekiel was shown on a very high mountain (Ezekiel '
      '40–48), on the temple hill within the frame of a city: its wall and '
      'six gates, the courts, the altar, the house with its side chambers, '
      'and the living waters going out east down the cleft mount of Olives '
      'to the salt sea and west to the great sea.';
  @override
  List<WalkPart> get parts => ezekielParts;
  @override
  List<WalkStation> get stations => ezekielStations;
  @override
  List<WalkLayer> get layers => EzekielLayer.values;
  @override
  int get defaultHidden => EzekielLayer.glory.bit;
  @override
  double get extent => 130000;
  @override
  double get ceiling => 60000;
  @override
  double floorAt(double x, double z) => ezekielFloor(x, z);
  @override
  Mesh buildMesh() => _buildMesh(this);

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) {
    var mask = hidden;
    bool shown(EzekielLayer l) => mask & l.bit == 0;
    final inTemple = insideTemple(eye), inHoliest = insideHoliest(eye);
    var backdrop = 0;
    var hideIndoor = false;
    if (inTemple || inHoliest) {
      // Within, nothing outside shows, nor the other room past the door.
      for (final l in [
        EzekielLayer.wall,
        EzekielLayer.outerCourt,
        EzekielLayer.innerCourt,
        EzekielLayer.altar,
        EzekielLayer.priests,
        EzekielLayer.house,
        EzekielLayer.river,
        EzekielLayer.glory,
        EzekielLayer.city,
      ]) {
        mask |= l.bit;
      }
      mask |= inTemple ? EzekielLayer.holiest.bit : EzekielLayer.hekhal.bit;
      backdrop = EzekielLayer.hekhal.bit | EzekielLayer.holiest.bit;
    } else if (inPorch(eye)) {
      // From the porch the temple shows through its door, the most holy
      // place hidden past the next.
      mask |= EzekielLayer.holiest.bit;
    } else {
      hideIndoor = shown(EzekielLayer.house);
    }
    // In the courts the haze is near; over the land it reaches the seas.
    final aloft = eye.y - ezekielLand.surface(eye.x, eye.z);
    final far = aloft > 150 || eye.x.abs() > 2000 || eye.z.abs() > 2000;
    return RenderOptions(
      hiddenLayers: mask,
      highlightPart: highlightPart,
      lamp: inTemple || inHoliest ? _templeLight : null,
      dark: night,
      hideIndoor: hideIndoor,
      backdropLayers: backdrop,
      fogStart: far ? 800 : 150,
      fogRange: far ? 160000 : 2400,
      fogMost: far ? .5 : .65,
      landHides: shown(EzekielLayer.ground),
      // Within the wall the courts stand over the ground about them: their
      // paving hides what lies lower beyond their edges.
      groundHides:
          shown(EzekielLayer.ground) && eye.x.abs() < 250 && eye.z.abs() < 250,
    );
  }

  @override
  String get about =>
      'Built from the measures of Ezekiel 40–48, in cubits "of a cubit and '
      'an handbreadth" (40:5), drawn as royal cubits of about 52.5 cm; the '
      'house’s wall is then about 260 m on each side.\n\n'
      'Readings chosen where the text leaves room:\n'
      '• The house stands on the temple hill, its most holy place over the '
      'rock, its ground held level.\n'
      '• The wall of 500 reeds (42:15–20, as the Hebrew reads) is drawn as '
      'the frame of the city (40:2), Jerusalem, about 1.6 km a side round '
      'the house; the house’s own wall is 500 cubits, the size chapter 40’s '
      'measures fill.\n'
      '• The mount of Olives is cleft on the house’s axis (Zechariah '
      '14:4); the eastern river runs down the valley and on to the salt '
      'sea, the western over the watershed and down the valley of Sorek to '
      'the great sea (Zechariah 14:8), their beds cut where today’s ground '
      'is higher.\n'
      '• The posts of sixty cubits (40:14) are drawn as tall posts at the '
      'porch of each gate.\n'
      '• The heights of the gates, the house and the chambers are not '
      'given: the gates are drawn 20 cubits, the house 30 within, the side '
      'chambers three storeys of six.\n'
      '• The porch is the Hebrew’s eleven cubits deep, up the Greek’s '
      'ten steps.\n'
      '• The eight tables and the washing chamber are drawn at the north '
      'inner gate (40:40).\n\n'
      'The land is the SRTM survey’s, smoothed, from the coast to beyond '
      'the salt sea. Tap a part to see what the text says and what it leaves '
      'open.';
}

// --- Building ---------------------------------------------------------------

Mesh _buildMesh(WalkModel model) {
  final b = MeshBuilder();
  void part(String id, EzekielLayer layer, void Function() build) {
    b.scoped(() {
      b.part = model.partIndex(id);
      b.layer = layer.index;
      build();
    });
  }

  b.scoped(() {
    b.layer = EzekielLayer.ground.index;
    ezekielLand.build(
      b,
      seaPart: model.partIndex('greatSea'),
      saltPart: model.partIndex('saltSea'),
      cleftPart: model.partIndex('olives'),
    );
  });
  part('river', EzekielLayer.river, () => ezekielLand.river(b, 'east'));
  part('westRiver', EzekielLayer.river, () => ezekielLand.river(b, 'west'));
  part('migrash', EzekielLayer.ground, () => _migrash(b));
  part('cityFrame', EzekielLayer.city, () => _frame(b));
  part('city', EzekielLayer.city, () => _city(b));
  part('saltSea', EzekielLayer.river, () => _netsOnShore(b));
  part('wall', EzekielLayer.wall, () => _wall(b));
  _gates(b, model);
  part('pavement', EzekielLayer.outerCourt, () => _paving(b));
  part('chambers', EzekielLayer.outerCourt, () => _chambers(b));
  part('kitchens', EzekielLayer.outerCourt, () {
    for (var turns = 0; turns < 4; turns++) {
      b.scoped(() {
        b.turns = turns;
        _boilingCourt(b, 204, -244, 244, -214, hearthSide: '-z');
      });
    }
  });
  part('innerCourt', EzekielLayer.innerCourt, () => _innerCourt(b));
  part('priestCells', EzekielLayer.innerCourt, () => _singers(b));
  part('gizrah', EzekielLayer.innerCourt, () => _gizrah(b));
  part('binyan', EzekielLayer.priests, () => _binyan(b));
  part('priestsChambers', EzekielLayer.priests, () {
    _holyChambers(b, -1);
    _holyChambers(b, 1);
  });
  part('priestsKitchens', EzekielLayer.priests, () {
    _boilingCourt(b, -168, -100, -154, -56, hearthSide: '-x');
    _boilingCourt(b, -168, 56, -154, 100, hearthSide: '-x');
  });
  part('altar', EzekielLayer.altar, () => _altar(b));
  part('tables', EzekielLayer.altar, () => _tables(b));
  part('houseBase', EzekielLayer.house, () => _houseBase(b));
  part('pillars', EzekielLayer.house, () => _pillars(b));
  part('porch', EzekielLayer.house, () => _porch(b));
  part('sideChambers', EzekielLayer.house, () => _sideChambers(b));
  part('hekhal', EzekielLayer.house, () => _upperWalls(b));
  part('doors', EzekielLayer.house, () => _templeDoors(b));
  part('river', EzekielLayer.river, () => _waters(b));
  part('westRiver', EzekielLayer.river, () => _westWaters(b));
  part('trees', EzekielLayer.river, () => _trees(b));
  part('glory', EzekielLayer.glory, () => _glory(b));
  b.indoor = true;
  part('hekhal', EzekielLayer.hekhal, () => _temple(b));
  part('doors', EzekielLayer.hekhal, () => _sanctuaryDoors(b));
  part('table', EzekielLayer.hekhal, () => _table(b));
  part('holiest', EzekielLayer.holiest, () => _holiest(b));
  return b.build();
}

// --- The land about the house -----------------------------------------------

/// Whether ([x], [z]) is within [within] cubits of either river's water.
bool _byRiver(double x, double z, double within) {
  final (d, w) = ezekielLand.nearestRiver(x, z);
  return d < w / 2 + within;
}

/// The fifty cubits of open land round the wall (45:2), paler, the waters
/// left showing where they run out.
void _migrash(MeshBuilder b) {
  b
    ..ground = true
    ..tex = Tex.earth
    ..color = 0xFFE6D9B8;
  const y = .03, cell = 10.0;
  for (var x = -300.0; x < 300; x += cell) {
    for (var z = -300.0; z < 300; z += cell) {
      if (x >= -250 && x < 250 && z >= -250 && z < 250) continue;
      if (_byRiver(x + cell / 2, z + cell / 2, 6)) continue;
      b.rect(V3.up, V3(x, y, z), V3(x + cell, y, z + cell), cell: cell);
    }
  }
}

/// The frame of five hundred reeds round about (42:15–20): a wall a reed
/// thick and a reed high on the ground, open where the waters pass.
void _frame(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE2D6BC;
  const h = frameHalf, piece = 50.0, t = 3.0;
  for (final (x0, z0, x1, z1) in const [
    (-h, -h, h, -h),
    (h, -h, h, h),
    (h, h, -h, h),
    (-h, h, -h, -h),
  ]) {
    final len = math.sqrt((x1 - x0) * (x1 - x0) + (z1 - z0) * (z1 - z0));
    final n = (len / piece).round();
    final dx = (x1 - x0) / n, dz = (z1 - z0) / n;
    for (var k = 0; k < n; k++) {
      final ax = x0 + dx * k, az = z0 + dz * k;
      final mx = ax + dx / 2, mz = az + dz / 2;
      if (_byRiver(mx, mz, 4)) continue;
      final ya = ezekielLand.surface(ax, az);
      final yb = ezekielLand.surface(ax + dx, az + dz);
      final lo = math.min(ya, yb) - 3, hi = math.max(ya, yb) + 6;
      final along = V3(dx / 2, 0, dz / 2);
      final across = along.cross(V3.up).unit * t;
      b.frameBox(
        V3(mx, (lo + hi) / 2, mz),
        along,
        V3(0, (hi - lo) / 2, 0),
        across,
        cell: 60,
        open: const {'bottom'},
      );
    }
  }
}

/// The city's houses within the frame: a scatter on the land as it is,
/// not on its steep slopes, nor by the waters or about the house.
void _city(MeshBuilder b) {
  b.tex = Tex.ashlar;
  const cell = 64.0;
  var k = 0;
  for (var x = -frameHalf + 40; x < frameHalf - 40; x += cell) {
    for (var z = -frameHalf + 40; z < frameHalf - 40; z += cell) {
      k++;
      final r = _hash(k, 3);
      if (r > .42) continue;
      final px = x + (_hash(k, 5) - .5) * 30, pz = z + (_hash(k, 7) - .5) * 30;
      if (px.abs() < 340 && pz.abs() < 340) continue;
      // The city as it was lay west of the Kidron.
      if (px > 420) continue;
      if (_byRiver(px, pz, 30)) continue;
      // Not in the cleft, nor on ground too steep to build on.
      final y = ezekielLand.surface(px, pz);
      final slope =
          (ezekielLand.surface(px + 12, pz) - ezekielLand.surface(px - 12, pz))
              .abs() +
          (ezekielLand.surface(px, pz + 12) - ezekielLand.surface(px, pz - 12))
              .abs();
      if (slope > 14) continue;
      final hx = 7 + _hash(k, 11) * 8, hz = 6 + _hash(k, 13) * 7;
      final height = 8 + _hash(k, 17) * 8;
      b.color = _hash(k, 19) < .5 ? 0xFFE4D8C0 : 0xFFD9CBB0;
      b.box(
        V3(px - hx, y - 4, pz - hz),
        V3(px + hx, y + height, pz + hz),
        cell: 40,
        open: const {'bottom'},
      );
    }
  }
}

double _hash(int i, int j) {
  var h = i * 374761393 + j * 668265263;
  h = (h ^ (h >> 13)) * 1274126177;
  h ^= h >> 16;
  return (h & 0xFFFFFF) / 0x1000000;
}

/// Nets spread to dry on the shore below En-gedi (47:10).
void _netsOnShore(MeshBuilder b) {
  for (var k = 0; k < 6; k++) {
    final p = _nets(-20 + (k % 3) * 18.0, (k ~/ 3) * 22.0 - 11, 0);
    b
      ..tex = Tex.wood
      ..color = 0xFF7A5A3A;
    for (final s in [-1.0, 1.0]) {
      b.cylinder(
        p + V3(0, 0, s * 6),
        p + V3(0, 6, s * 6),
        .25,
        segments: 4,
        caps: false,
      );
    }
    b.scoped(() {
      b
        ..tex = Tex.bronzeNet
        ..color = 0xFFB9A57E
        ..doubleSided = true;
      b.quad(
        p + const V3(0, 6, -6),
        p + const V3(0, 6, 6),
        p + const V3(-2.5, 1, 6),
        p + const V3(-2.5, 1, -6),
      );
    });
  }
}

// --- The wall and the gates -------------------------------------------------

void _wall(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  const t = Ezk.wallTop, g = Ezk.gateBreadth / 2;
  // North and south, corner to corner, either side of their gates.
  for (final (z0, z1, inner) in [
    (-250.0, -244.0, '+z'),
    (244.0, 250.0, '-z'),
  ]) {
    block(b, V3(-250, 0, z0), V3(-g, t, z1), from: {inner: _o}, open: {'+x'});
    block(b, V3(g, 0, z0), V3(250, t, z1), from: {inner: _o}, open: {'-x'});
  }
  // The west, whole: the building stands against it.
  block(
    b,
    const V3(-250, 0, -244),
    const V3(-244, t, 244),
    from: {'+x': _o},
    open: {'-z', '+z'},
    holes: {
      '+x': [(const V3(-244, _o, 52.3), const V3(-244, _o + 1.4, 53.7))],
      '-x': [(const V3(-250, _o, 52.3), const V3(-250, _o + 1.4, 53.7))],
    },
  );
  // The east, either side of its gate, the water let out under it south
  // of the gate.
  block(
    b,
    const V3(244, 0, -244),
    const V3(250, t, -g),
    from: {'-x': _o},
    open: {'-z', '+z'},
  );
  block(
    b,
    const V3(244, 0, g),
    const V3(250, t, 244),
    from: {'-x': _o},
    open: {'-z', '+z'},
    holes: {
      '+x': [(const V3(250, _o, 13.1), const V3(250, _o + 1.4, 14.9))],
      '-x': [(const V3(244, _o, 13.1), const V3(244, _o + 1.4, 14.9))],
    },
  );
}

/// Builds the six gates, each in its own frame: x inward from its outer
/// end, z across.
void _gates(MeshBuilder b, WalkModel model) {
  final guard = model.partIndex('guardChambers');
  final posts = model.partIndex('posts');
  for (final (id, origin, turns, inner, shut) in [
    ('eastGate', const V3(250, 0, 0), 2, false, true),
    ('outerGates', const V3(0, 0, -250), 1, false, false),
    ('outerGates', const V3(0, 0, 250), 3, false, false),
    ('innerGates', const V3(100, 0, 0), 2, true, false),
    ('innerGates', const V3(0, 0, -100), 1, true, false),
    ('innerGates', const V3(0, 0, 100), 3, true, false),
  ]) {
    b.scoped(() {
      b
        ..part = model.partIndex(id)
        ..layer = (inner ? EzekielLayer.innerCourt : EzekielLayer.wall).index
        ..origin = origin
        ..turns = turns;
      _gate(b, inner: inner, shut: shut, guardPart: guard, postsPart: posts);
    });
  }
}

/// A gate in its own frame: its outer end at x = 0, going in along +x, its
/// middle at z = 0. An outer gate has its porch at the inner end; an inner
/// gate (40:31) has it toward the outer court, so its plan is turned end
/// for end.
void _gate(
  MeshBuilder b, {
  required bool inner,
  required bool shut,
  required int guardPart,
  required int postsPart,
}) {
  final f = inner ? _i : _o;
  final foot = inner ? _o : 0.0;
  const len = Ezk.gateLength, half = Ezk.gateBreadth / 2, way = 6.5;
  const top = Ezk.gateHeight;
  // Along the gate as an outer gate has it; an inner gate's is reversed.
  double u(double along) => inner ? len - along : along;
  (double, double) span(double a0, double a1) {
    final p = u(a0), q = u(a1);
    return (math.min(p, q), math.max(p, q));
  }

  // The face at the opening's end and the face at the porch's end.
  final outward = inner ? '+x' : '-x', inward = inner ? '-x' : '+x';
  // How low an outer side shows: above the wall where the gate is in it.
  final sideFrom = inner ? foot : _o;

  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;

  if (inner) {
    // The raised floor it stands on, over the outer court; its end at the
    // inner court is under that court's paving.
    block(b, V3(0, _o, -half), V3(len, f, half), open: {'top', outward});
  }
  // The floor of the way through.
  b.scoped(() {
    b
      ..ground = true
      ..tex = Tex.paving
      ..color = 0xFFF1EADB;
    if (inner) {
      b.rect(V3.up, V3(0, f, -half), V3(len, f, half), cell: 6);
    } else {
      b.rect(V3.up, V3(0, f, -way), V3(6, f, way), cell: 3);
    }
  });

  // The two flanks: the chambers' side, and the porch's walls.
  for (final s in [-1.0, 1.0]) {
    final zIn = s * way, zOut = s * half;
    final z0 = math.min(zIn, zOut), z1 = math.max(zIn, zOut);
    final sideOut = s < 0 ? '-z' : '+z', sideIn = s < 0 ? '+z' : '-z';
    // The front six cubits, in the wall's thickness for an outer gate.
    final (f0, f1) = span(0, 6);
    block(
      b,
      V3(f0, foot, z0),
      V3(f1, f + top, z1),
      from: {sideOut: inner ? foot : Ezk.wallTop, if (inner) outward: f},
      open: {sideIn, inward},
    );
    // The rest, to the posts, with its narrow windows.
    final (b0, b1) = span(6, 48);
    block(
      b,
      V3(b0, sideFrom, z0),
      V3(b1, f + top, z1),
      from: {outward: f + top},
      open: {sideIn, outward, inward},
      holes: {
        sideOut: [
          for (final c in const [9.0, 20.0, 31.0, 44.0])
            (V3(u(c) - .7, f + 12, zOut), V3(u(c) + .7, f + 16, zOut)),
        ],
      },
      back: (a, du, dv) => b.scoped(() {
        b
          ..tex = Tex.solid
          ..color = 0xFF2A2420;
        b.quad(a, a + du, a + du + dv, a + dv);
      }),
    );
    // The passage's wall, the little chambers opening off it behind their
    // border (40:7, 12).
    b.scoped(() {
      b.part = guardPart;
      final n = V3(0, 0, -s);
      final (w0, w1) = span(6, 48);
      b.rect(
        n,
        V3(w0, f, zIn),
        V3(w1, f + top, zIn),
        cell: 4,
        holes: [
          for (final c in const [6.0, 17.0, 28.0])
            (V3(u(c), f, zIn), V3(u(c + 6), f + 10, zIn)),
        ],
        depth: 5,
      );
      // The border before each chamber, a cubit.
      for (final c in const [6.0, 17.0, 28.0]) {
        final (k0, k1) = span(c, c + 6);
        block(
          b,
          V3(k0, f, math.min(zIn, s * (way - 1))),
          V3(k1, f + 1, math.max(zIn, s * (way - 1))),
          cell: 3,
        );
      }
    });
    // The posts of sixty cubits at the porch end, palm trees on them.
    b.scoped(() {
      b
        ..part = postsPart
        ..tex = Tex.palmStone
        ..color = TempleColor.white;
      final (p0, p1) = span(48, 50);
      block(
        b,
        V3(p0, sideFrom, z0),
        V3(p1, f + Ezk.postHeight, z1),
        from: {outward: f + top, sideIn: f},
        cell: 10,
      );
    });
    // The jambs of the opening, ten cubits (40:11).
    final (j0, j1) = span(0, 6);
    block(
      b,
      V3(j0, f, math.min(zIn, s * 5)),
      V3(j1, f + 13, math.max(zIn, s * 5)),
      open: {sideOut, 'top'},
      cell: 3,
    );
  }
  // Over the opening, between the flanks.
  final (l0, l1) = span(0, 6);
  block(
    b,
    V3(l0, f + 13, -way),
    V3(l1, f + top, way),
    open: {'-z', '+z'},
    cell: 3,
  );
  b.rect(const V3(0, -1, 0), V3(l0, f + 13, -5), V3(l1, f + 13, 5), cell: 3);
  // Seven steps up to an outer gate, eight to an inner (40:22, 31).
  final steps = inner ? 8 : 7;
  stairs(b, V3(-steps.toDouble(), foot, 0), const V3(1, 0, 0), 2 * way, steps);
  if (shut) {
    // The east gate, shut (44:1–2).
    b.scoped(() {
      b
        ..tex = Tex.bronzeDoor
        ..color = TempleColor.cedar;
      block(
        b,
        const V3(5.4, _o, -5),
        const V3(5.9, _o + 13, 5),
        open: {'-z', '+z', 'top'},
        cell: 3,
      );
    });
  }
}

// --- The outer court --------------------------------------------------------

void _paving(MeshBuilder b) {
  b
    ..ground = true
    ..tex = Tex.paving
    ..color = 0xFFF0E8D8;
  b.rect(V3.up, const V3(-244, _o, -244), const V3(244, _o, 244), cell: 16);
  // The lower pavement along the wall, fifty broad (40:17–18).
  b
    ..tex = Tex.marble
    ..color = 0xFFE4D9C2;
  const y = _o + .02;
  b.rect(V3.up, const V3(-244, y, -244), const V3(244, y, -194), cell: 12);
  b.rect(V3.up, const V3(-244, y, 194), const V3(244, y, 244), cell: 12);
  b.rect(V3.up, const V3(-244, y, -194), const V3(-194, y, 194), cell: 12);
  b.rect(V3.up, const V3(194, y, -194), const V3(244, y, 194), cell: 12);
}

void _chambers(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE9DFCB;
  for (final turns in [0, 1, 2]) {
    b.scoped(() {
      b.turns = turns;
      for (final s in [-1.0, 1.0]) {
        for (var k = 0; k < 5; k++) {
          final x = s * (30 + 36 * k);
          block(
            b,
            V3(x - 12, _o, -244),
            V3(x + 12, _o + 10, -230),
            open: {'-z'},
            holes: {
              '+z': [(V3(x - 1.5, _o, -230), V3(x + 1.5, _o + 6, -230))],
            },
            back: (a, du, dv) => b.scoped(() {
              b
                ..tex = Tex.wood
                ..color = TempleColor.cedar;
              b.quad(a, a + du, a + du + dv, a + dv);
            }),
          );
        }
      }
    });
  }
}

/// A walled court where offerings are boiled: walls a cubit thick round
/// the box (x0, z0)–(x1, z1), a way in on the side opposite [hearthSide],
/// and a row of stone along [hearthSide] with fires under it (46:23).
void _boilingCourt(
  MeshBuilder b,
  double x0,
  double z0,
  double x1,
  double z1, {
  required String hearthSide,
}) {
  const h = _o + 6;
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE2D6BE;
  final mx = (x0 + x1) / 2, mz = (z0 + z1) / 2;
  // The four walls, the way in a gap of four in the middle of one.
  final gap = switch (hearthSide) {
    '-z' => '+z',
    '+z' => '-z',
    '-x' => '+x',
    _ => '-x',
  };
  void run(String side) {
    final (a, c) = switch (side) {
      '-z' => (V3(x0, _o, z0), V3(x1, h, z0 + 1)),
      '+z' => (V3(x0, _o, z1 - 1), V3(x1, h, z1)),
      '-x' => (V3(x0, _o, z0 + 1), V3(x0 + 1, h, z1 - 1)),
      _ => (V3(x1 - 1, _o, z0 + 1), V3(x1, h, z1 - 1)),
    };
    if (side != gap) {
      block(b, a, c, cell: 4);
      return;
    }
    if (side.endsWith('z')) {
      block(b, a, V3(mx - 2, h, c.z), cell: 4);
      block(b, V3(mx + 2, _o, a.z), c, cell: 4);
    } else {
      block(b, a, V3(c.x, h, mz - 2), cell: 4);
      block(b, V3(a.x, _o, mz + 2), c, cell: 4);
    }
  }

  for (final side in ['-z', '+z', '-x', '+x']) {
    run(side);
  }
  // The row, with its boiling places under it.
  final along = hearthSide.endsWith('z');
  final (lo, hi, face) = switch (hearthSide) {
    '-z' => (V3(x0 + 1, _o, z0 + 1), V3(x1 - 1, _o + 2, z0 + 2.5), '+z'),
    '+z' => (V3(x0 + 1, _o, z1 - 2.5), V3(x1 - 1, _o + 2, z1 - 1), '-z'),
    '-x' => (V3(x0 + 1, _o, z0 + 1), V3(x0 + 2.5, _o + 2, z1 - 1), '+x'),
    _ => (V3(x1 - 2.5, _o, z0 + 1), V3(x1 - 1, _o + 2, z1 - 1), '-x'),
  };
  final length = along ? hi.x - lo.x : hi.z - lo.z;
  final count = (length / 6).floor();
  final fx = face == '+z' ? hi.z : lo.z, fz = face == '+x' ? hi.x : lo.x;
  block(
    b,
    lo,
    hi,
    cell: 3,
    holes: {
      face: [
        for (var k = 0; k < count; k++)
          if (along)
            (
              V3(lo.x + (k + .5) * length / count - 1, _o, fx),
              V3(lo.x + (k + .5) * length / count + 1, _o + 1.2, fx),
            )
          else
            (
              V3(fz, _o, lo.z + (k + .5) * length / count - 1),
              V3(fz, _o + 1.2, lo.z + (k + .5) * length / count + 1),
            ),
      ],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.solid
        ..emissive = true
        ..color = TempleColor.ember;
      b.quad(a, a + du, a + du + dv, a + dv);
    }),
  );
}

// --- The inner court --------------------------------------------------------

void _innerCourt(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  const top = _i + 3, g = Ezk.gateBreadth / 2;
  // North and south: the raised court's edge and its parapet.
  for (final (z0, z1, out, inn) in [
    (-50.0, -48.0, '-z', '+z'),
    (48.0, 50.0, '+z', '-z'),
  ]) {
    block(
      b,
      V3(-152, _o, z0),
      V3(-g, top, z1),
      from: {out: _o, inn: _i, '-x': _o},
      open: {'+x'},
    );
    block(
      b,
      V3(g, _o, z0),
      V3(50, top, z1),
      from: {out: _o, inn: _i},
      open: {'-x'},
    );
  }
  // West, behind the house.
  block(
    b,
    const V3(-152, _o, -48),
    const V3(-150, top, 48),
    from: {'-x': _o, '+x': _i},
    open: {'-z', '+z'},
    holes: {
      '+x': [(const V3(-150, _i, 39.3), const V3(-150, _i + .9, 40.7))],
      '-x': [(const V3(-152, _i, 39.3), const V3(-152, _i + .9, 40.7))],
    },
  );
  // East, either side of the gate; the water passes under it on the south.
  block(
    b,
    const V3(48, _o, -48),
    const V3(50, top, -g),
    from: {'+x': _o, '-x': _i},
    open: {'-z', '+z'},
  );
  block(
    b,
    const V3(48, _o, g),
    const V3(50, top, 48),
    from: {'+x': _o, '-x': _i},
    open: {'-z', '+z'},
    holes: {
      '+x': [(const V3(50, _i, 13.3), const V3(50, _i + .9, 14.7))],
      '-x': [(const V3(48, _i, 13.3), const V3(48, _i + .9, 14.7))],
    },
  );
  b
    ..ground = true
    ..tex = Tex.paving
    ..color = 0xFFF6F0E4;
  b.rect(V3.up, const V3(-150, _i, -48), const V3(48, _i, 48), cell: 10);
}

/// The two chambers in the inner court (40:44–46).
void _singers(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFEDE3CF;
  void door(V3 a, V3 du, V3 dv) => b.scoped(() {
    b
      ..tex = Tex.wood
      ..color = TempleColor.cedar;
    b.quad(a, a + du, a + du + dv, a + dv);
  });
  // By the north gate, looking south.
  block(
    b,
    const V3(16, _i, -48),
    const V3(36, _i + 10, -38),
    open: {'-z'},
    holes: {
      '+z': [(const V3(24.5, _i, -38), const V3(27.5, _i + 6, -38))],
    },
    back: door,
  );
  // By the east gate, looking north.
  block(
    b,
    const V3(36, _i, 16),
    const V3(48, _i + 10, 36),
    open: {'+x'},
    holes: {
      '-z': [(const V3(40.5, _i, 16), const V3(43.5, _i + 6, 16))],
    },
    back: door,
  );
}

/// The separate place: twenty cubits about the house (41:10).
void _gizrah(MeshBuilder b) {
  b
    ..ground = true
    ..tex = Tex.paving
    ..color = 0xFFE3D9C4;
  b.rect(V3.up, const V3(-149, _i + .02, -48), const V3(-50, _i + .02, -30));
  b.rect(V3.up, const V3(-149, _i + .02, 30), const V3(-50, _i + .02, 48));
  b.rect(V3.up, const V3(-170, _o + .04, -48), const V3(-152, _o + .04, 48));
}

void _binyan(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE6DCC8;
  block(
    b,
    const V3(-244, _o, -50),
    const V3(-170, _o + 15, 50),
    open: {'-x'},
    cell: 8,
  );
}

/// The holy chambers on one side, [s] −1 north and 1 south (42:1–14).
void _holyChambers(MeshBuilder b, double s) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFEADFC9;
  void door(V3 a, V3 du, V3 dv) => b.scoped(() {
    b
      ..tex = Tex.wood
      ..color = TempleColor.cedar;
    b.quad(a, a + du, a + du + dv, a + dv);
  });
  (V3, V3) box(
    double x0,
    double x1,
    double near,
    double far,
    double y0,
    double y1,
  ) {
    final za = s * near, zb = s * far;
    return (V3(x0, y0, math.min(za, zb)), V3(x1, y1, math.max(za, zb)));
  }

  // Facing the walk: away from the house for the row by it, toward it for
  // the row beyond.
  final awayHouse = s < 0 ? '-z' : '+z', towardHouse = s < 0 ? '+z' : '-z';
  // A storey's roof where the one above steps back from it: the gallery.
  void gallery(double x0, double x1, double from, double to, double y) {
    final (a, c) = box(x0, x1, from, to, y, y);
    b.rect(V3.up, a, c, cell: 5);
  }

  // The row an hundred long by the separate place: three storeys, the
  // upper stepped back from the walk.
  for (var k = 0; k < 3; k++) {
    final y0 = _o + 6.0 * k, y1 = _o + 6.0 * (k + 1);
    final (a, c) = box(-150, -50, 52, 72 - 3.0 * k, y0, y1);
    final face = c.z.abs() > a.z.abs() ? c.z : a.z;
    if (k < 2) gallery(-150, -50, 69 - 3.0 * k, 72 - 3.0 * k, y1);
    block(
      b,
      a,
      c,
      cell: 5,
      open: {if (k < 2) 'top'},
      holes: k > 0
          ? const {}
          : {
              awayHouse: [
                for (var x = -142.0; x < -50; x += 12)
                  (V3(x, _o, face), V3(x + 2.5, _o + 4.5, face)),
              ],
            },
      back: door,
    );
  }
  // The row of fifty beyond the walk of ten, and the wall of fifty
  // beside it (42:7–8).
  for (var k = 0; k < 3; k++) {
    final y0 = _o + 6.0 * k, y1 = _o + 6.0 * (k + 1);
    final (a, c) = box(-150, -100, 82 + 3.0 * k, 102, y0, y1);
    final face = c.z.abs() < a.z.abs() ? c.z : a.z;
    if (k < 2) gallery(-150, -100, 82 + 3.0 * k, 85 + 3.0 * k, y1);
    block(
      b,
      a,
      c,
      cell: 5,
      open: {if (k < 2) 'top'},
      holes: k > 0
          ? const {}
          : {
              towardHouse: [
                for (var x = -144.0; x < -100; x += 12)
                  (V3(x, _o, face), V3(x + 2.5, _o + 4.5, face)),
              ],
            },
      back: door,
    );
  }
  final (wa, wc) = box(-100, -50, 100, 102, _o, _o + 6);
  block(b, wa, wc, cell: 5);
}

// --- The altar and the tables ----------------------------------------------

void _altar(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE8DCC4;
  void square(
    double half,
    double y0,
    double y1, {
    Set<String> open = const {},
  }) => block(b, V3(-half, y0, -half), V3(half, y1, half), cell: 4, open: open);
  // The bottom a cubit, eighteen square, with its border of half a cubit.
  square(9, _i, _i + 1);
  for (final (a, c) in [
    (const V3(-9, _i + 1, -9), const V3(9, _i + 1.5, -8.6)),
    (const V3(-9, _i + 1, 8.6), const V3(9, _i + 1.5, 9)),
    (const V3(-9, _i + 1, -8.6), const V3(-8.6, _i + 1.5, 8.6)),
    (const V3(8.6, _i + 1, -8.6), const V3(9, _i + 1.5, 8.6)),
  ]) {
    block(b, a, c, cell: 3);
  }
  // To the lower settle two cubits, sixteen square; to the greater four,
  // fourteen square; the hearth four, twelve square (43:14–16).
  square(8, _i + 1, _i + 3);
  square(7, _i + 3, _i + 7);
  square(6, _i + 7, _i + 11);
  // The four horns.
  for (final x in [-5.5, 5.5]) {
    for (final z in [-5.5, 5.5]) {
      block(
        b,
        V3(x - .5, _i + 11, z - .5),
        V3(x + .5, _i + 12, z + .5),
        cell: 1,
      );
    }
  }
  // The stairs, looking toward the east (43:17): up to the greater settle.
  stairs(b, const V3(21, _i, 0), const V3(-1, 0, 0), 5, 14, piece: 6);
  // Fire on the hearth.
  hearthFire(
    b,
    const V3(0, _i + 11, 0),
    halfX: 4.8,
    halfZ: 4.8,
    size: 2,
    count: 12,
    seed: 43,
  );
}

void _tables(MeshBuilder b) {
  for (final (at, hewn) in offeringTables()) {
    b.scoped(() {
      if (hewn) {
        // A cubit and a half square, a cubit high.
        b
          ..tex = Tex.ashlar
          ..color = 0xFFE0D2B6;
        block(
          b,
          at + const V3(-.75, 0, -.75),
          at + const V3(.75, 1, .75),
          cell: 2,
        );
      } else {
        b
          ..tex = Tex.wood
          ..color = 0xFFB98A5A;
        block(
          b,
          at + const V3(-.75, 1.3, -1.25),
          at + const V3(.75, 1.5, 1.25),
          cell: 2,
        );
        for (final dx in [-.6, .6]) {
          for (final dz in [-1.1, 1.1]) {
            b.cylinder(
              at + V3(dx, 0, dz),
              at + V3(dx, 1.3, dz),
              .08,
              segments: 4,
              caps: false,
            );
          }
        }
      }
    });
  }
  // The chamber where they washed the burnt offering (40:38), its door by
  // the gate's steps.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFEDE3CF;
  block(
    b,
    const V3(12.5, _o, -98),
    const V3(22, _o + 10, -86),
    open: {'-x'},
    holes: {
      '-z': [(const V3(15.8, _o, -98), const V3(18.8, _o + 6, -98))],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.wood
        ..color = TempleColor.cedar;
      b.quad(a, a + du, a + du + dv, a + dv);
    }),
  );
}

// --- The house, outside -----------------------------------------------------

void _houseBase(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  block(
    b,
    const V3(-149, _i, -30),
    const V3(-50, _h, 30),
    open: {'top'},
    cell: 5,
  );
  b
    ..ground = true
    ..tex = Tex.paving
    ..color = 0xFFF4EEE2;
  b.rect(V3.up, const V3(-149, _h, -30), const V3(-50, _h, 30), cell: 8);
  b.ground = false;
  // Up to the porch: the Greek's ten steps over the six cubits.
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  stairs(b, const V3(-40, _i, 0), const V3(-1, 0, 0), 14, 10, rise: .6);
}

void _pillars(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFF2EBDD;
  for (final z in [-11.0, 11.0]) {
    b.cylinder(V3(-46, _i, z), V3(-46, _h + 20, z), 1.4, segments: 12);
    block(b, V3(-47.8, _h + 20, z - 1.8), V3(-44.2, _h + 22, z + 1.8), cell: 2);
  }
}

void _porch(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  const top = Ezk.roof, open = _h + 25;
  // The front: posts five, sides three, the gate fourteen (40:48).
  b.rect(
    const V3(1, 0, 0),
    const V3(-50, _h, -15),
    const V3(-50, top, 15),
    cell: 5,
    holes: [(const V3(-50, _h, -7), const V3(-50, open, 7))],
    depth: 5,
    through: true,
  );
  for (final s in [-1.0, 1.0]) {
    // The porch's outer sides, and within.
    b.rect(V3(0, 0, s), V3(-66, _h, s * 15), V3(-50, top, s * 15), cell: 5);
    b.rect(
      V3(0, 0, -s),
      V3(-66, _h, s * 10),
      V3(-55, Ezk.ceiling, s * 10),
      cell: 5,
    );
    // The back of the front wall, either side of the gate.
    b.rect(
      const V3(-1, 0, 0),
      V3(-55, _h, s < 0 ? -10 : 7),
      V3(-55, open, s < 0 ? -7 : 10),
      cell: 3,
    );
  }
  b.rect(
    const V3(-1, 0, 0),
    const V3(-55, open, -10),
    const V3(-55, Ezk.ceiling, 10),
    cell: 4,
  );
  // The roof, and the porch's ceiling.
  b.rect(V3.up, const V3(-66, top, -15), const V3(-50, top, 15), cell: 5);
  b.rect(
    const V3(0, -1, 0),
    const V3(-66, Ezk.ceiling, -10),
    const V3(-55, Ezk.ceiling, 10),
    cell: 5,
  );
  // The temple's front wall within the porch, the door ten cubits.
  b.rect(
    const V3(1, 0, 0),
    const V3(-66, _h, -10),
    const V3(-66, Ezk.ceiling, 10),
    cell: 4,
    holes: [(const V3(-66, _h, -5), const V3(-66, _h + 16, 5))],
    depth: 6,
    through: true,
  );
  // Thick planks on the face of the porch without (41:25).
  b
    ..tex = Tex.wood
    ..color = 0xFFA87648;
  block(
    b,
    const V3(-50, _h + 26, -15),
    const V3(-48.6, _h + 27.4, 15),
    cell: 3,
  );
  b.rect(
    const V3(0, -1, 0),
    const V3(-50, _h + 26, -15),
    const V3(-48.6, _h + 26, 15),
    cell: 3,
  );
}

/// The side chambers' outer walls and roof round the house (41:5–11).
void _sideChambers(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  const t = Ezk.chambersTop;
  void door(V3 a, V3 du, V3 dv) => b.scoped(() {
    b
      ..tex = Tex.wood
      ..color = TempleColor.cedar;
    b.quad(a, a + du, a + du + dv, a + dv);
  });
  for (final s in [-1.0, 1.0]) {
    // One door north and one south, toward the place left (41:11).
    b.rect(
      V3(0, 0, s),
      V3(-149, _h, s * 25),
      V3(-66, t, s * 25),
      cell: 5,
      holes: [(V3(-104, _h, s * 25), V3(-100, _h + 7, s * 25))],
      depth: 1.2,
      back: door,
    );
    // Their east ends beside the porch.
    b.rect(
      const V3(1, 0, 0),
      V3(-66, _h, s < 0 ? -25 : 15),
      V3(-66, t, s < 0 ? -15 : 25),
      cell: 4,
    );
    // Their roof, along the side.
    b.rect(
      V3.up,
      V3(-137, t, s < 0 ? -25 : 13),
      V3(-66, t, s < 0 ? -13 : 25),
      cell: 5,
    );
  }
  b.rect(const V3(-1, 0, 0), const V3(-149, _h, -25), const V3(-149, t, 25));
  b.rect(V3.up, const V3(-149, t, -25), const V3(-137, t, 25), cell: 5);
}

/// The narrow windows' places, above the side chambers (41:16, 26).
List<double> windowXs() => [for (var i = 0; i < 7; i++) -106.0 + i * 5.5];

List<(V3, V3)> _windows(double z) => [
  for (final x in windowXs()) (V3(x - .6, _h + 22, z), V3(x + .6, _h + 27, z)),
];

/// The house's walls above the side chambers, and its roof.
void _upperWalls(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  const t = Ezk.chambersTop, top = Ezk.roof;
  for (final s in [-1.0, 1.0]) {
    final n = V3(0, 0, s);
    b.rect(
      n,
      V3(-137, t, s * 13),
      V3(-66, top, s * 13),
      cell: 5,
      holes: _windows(s * 13),
      depth: 1,
      back: (a, du, dv) => b.scoped(() {
        b
          ..tex = Tex.lattice
          ..color = TempleColor.white;
        b.quad(a + dv, a + du + dv, a + du, a, normal: n);
      }),
    );
  }
  b.rect(
    const V3(-1, 0, 0),
    const V3(-137, t, -13),
    const V3(-137, top, 13),
    cell: 5,
  );
  b.rect(V3.up, const V3(-137, top, -13), const V3(-66, top, 13), cell: 6);
}

/// A door of two leaves folded back on each other (41:24), hinged at
/// [hinge] on the wall facing [out], opened along [along] (level, unit).
void _foldedDoor(
  MeshBuilder b,
  V3 hinge,
  V3 out,
  V3 along,
  double leaf,
  double h,
) {
  b
    ..tex = Tex.carvedWood
    ..color = TempleColor.white
    ..doubleSided = true;
  final o = hinge + along * .02;
  final a = o + out * leaf, c = a + along * .25, d = o + along * .25;
  for (final (p, q) in [(o, a), (d, c)]) {
    b.quad(p, q, q + V3(0, h, 0), p + V3(0, h, 0));
  }
  b.quad(a, c, c + V3(0, h, 0), a + V3(0, h, 0));
}

void _templeDoors(MeshBuilder b) {
  for (final s in [-1.0, 1.0]) {
    _foldedDoor(b, V3(-66, _h, s * 5), const V3(1, 0, 0), V3(0, 0, s), 2.5, 16);
  }
}

void _sanctuaryDoors(MeshBuilder b) {
  for (final s in [-1.0, 1.0]) {
    _foldedDoor(
      b,
      V3(-112, _h, s * 3),
      const V3(1, 0, 0),
      V3(0, 0, s),
      1.5,
      12,
    );
  }
}

// --- Within -----------------------------------------------------------------

/// Carved cherubim and palms from the floor to above the door, wood above
/// with the covered windows (41:16–20).
void _carvedWall(
  MeshBuilder b,
  V3 n,
  V3 min,
  V3 max, {
  List<(V3, V3)> windows = const [],
  List<(V3, V3)> doors = const [],
  double doorDepth = 0,
}) {
  const band = _h + 18;
  b.scoped(() {
    b
      ..tex = Tex.carvedWood
      ..color = TempleColor.white;
    b.rect(
      n,
      min,
      V3(max.x, band, max.z),
      cell: 9,
      holes: doors,
      depth: doorDepth,
      through: true,
    );
    b
      ..tex = Tex.wood
      ..color = 0xFFD2A878;
    b.rect(
      n,
      V3(min.x, band, min.z),
      max,
      cell: 5,
      holes: windows,
      depth: 1,
      back: (a, du, dv) => b.scoped(() {
        // Daylight through the covering.
        b
          ..tex = Tex.lattice
          ..emissive = true
          ..color = 0xFFFFF2D8;
        b.quad(a + dv, a + du + dv, a + du, a, normal: n);
      }),
    );
  });
}

void _temple(MeshBuilder b) {
  // Not ground, drawn under all: raised over what lies beyond the house,
  // it must sort with it, or that shows through it past the door.
  b
    ..tex = Tex.wood
    ..color = 0xFFC69A6A;
  b.rect(V3.up, const V3(-112, _h + .02, -10), const V3(-72, _h + .02, 10));
  const c = Ezk.ceiling;
  for (final s in [-1.0, 1.0]) {
    _carvedWall(
      b,
      V3(0, 0, -s),
      V3(-112, _h, s * 10),
      V3(-72, c, s * 10),
      windows: _windows(s * 10),
    );
  }
  // The front wall, its door ten (41:2); the partition, its door six
  // (41:3).
  _carvedWall(
    b,
    const V3(-1, 0, 0),
    const V3(-72, _h, -10),
    const V3(-72, c, 10),
    doors: [(const V3(-72, _h, -5), const V3(-72, _h + 16, 5))],
  );
  _carvedWall(
    b,
    const V3(1, 0, 0),
    const V3(-112, _h, -10),
    const V3(-112, c, 10),
    doors: [(const V3(-112, _h, -3), const V3(-112, _h + 12, 3))],
    doorDepth: 2,
  );
  b
    ..tex = Tex.wood
    ..color = 0xFFB88A5C;
  b.rect(const V3(0, -1, 0), const V3(-112, c, -10), const V3(-72, c, 10));
}

void _holiest(MeshBuilder b) {
  // Not ground, drawn under all: raised over what lies beyond the house,
  // it must sort with it, or that shows through it past the door.
  b
    ..tex = Tex.wood
    ..color = 0xFFC69A6A;
  b.rect(V3.up, const V3(-134, _h + .02, -10), const V3(-112, _h + .02, 10));
  const c = Ezk.ceiling;
  for (final s in [-1.0, 1.0]) {
    _carvedWall(b, V3(0, 0, -s), V3(-134, _h, s * 10), V3(-114, c, s * 10));
  }
  _carvedWall(
    b,
    const V3(1, 0, 0),
    const V3(-134, _h, -10),
    const V3(-134, c, 10),
  );
  _carvedWall(
    b,
    const V3(-1, 0, 0),
    const V3(-114, _h, -10),
    const V3(-114, c, 10),
    doors: [(const V3(-114, _h, -3), const V3(-114, _h + 12, 3))],
  );
  b
    ..tex = Tex.wood
    ..color = 0xFFB88A5C;
  b.rect(const V3(0, -1, 0), const V3(-134, c, -10), const V3(-114, c, 10));
}

/// The altar of wood, the table before Yahweh (41:22).
void _table(MeshBuilder b) {
  b
    ..tex = Tex.wood
    ..color = 0xFFB07A48;
  const at = V3(-106, _h, 0);
  block(b, at + const V3(-1, 0, -1), at + const V3(1, 3, 1), cell: 1);
  for (final dx in [-.85, .85]) {
    for (final dz in [-.85, .85]) {
      block(
        b,
        at + V3(dx - .15, 3, dz - .15),
        at + V3(dx + .15, 3.3, dz + .15),
        cell: 1,
      );
    }
  }
}

// --- The waters, the trees and the glory ------------------------------------

/// A strip of water [w] broad along [points] at height [y], laid as ground.
void _strip(MeshBuilder b, List<(double, double)> points, double y, double w) {
  b.scoped(() {
    b
      ..ground = true
      ..tex = Tex.solid
      ..color = 0xFF7FB0DE;
    for (var k = 0; k + 1 < points.length; k++) {
      final p = V3(points[k].$1, y, points[k].$2);
      final q = V3(points[k + 1].$1, y, points[k + 1].$2);
      final across = (q - p).cross(V3.up).unit * (w / 2);
      b.quad(p - across, q - across, q + across, p + across, normal: V3.up);
    }
  });
}

/// The waters' way within the courts: from under the threshold on the
/// south, past the altar's south side, under the court's wall and down,
/// across the outer court and out under the wall south of the gate.
void _waters(MeshBuilder b) {
  _strip(
    b,
    const [(-50, 9), (-36, 9), (-24, 10.5), (-12, 14), (50, 14)],
    _i + .05,
    1,
  );
  _strip(b, const [(50, 14), (250, 14)], _o + .06, 1.4);
  // Falling down the court's face and the wall's.
  b
    ..tex = Tex.solid
    ..color = 0xFF7FB0DE;
  b.rect(
    const V3(1, 0, 0),
    const V3(50.05, _o + .06, 13.5),
    const V3(50.05, _i + .05, 14.5),
    cell: 2,
  );
  b.rect(
    const V3(1, 0, 0),
    const V3(250.05, 0, 13.3),
    const V3(250.05, _o + .06, 14.7),
    cell: 2,
  );
  _strip(b, const [(250, 14), (262, 14)], .05, 1.5);
  // Stones at each thousand cubits from the gate (47:3–5).
  b
    ..tex = Tex.rock
    ..color = 0xFFD8C8A8;
  for (var k = 1; k <= 4; k++) {
    final d = 1000.0 * k;
    final p = ezekielLand.alongRiver(
      'east',
      d,
      side: -(EzekielLand.width(d) / 2 + 6),
    );
    block(b, p + const V3(-1, -.5, -1), p + const V3(1, 3, 1), cell: 2);
  }
}

/// The western waters within the courts (Zechariah 14:8): parting from the
/// eastern before the altar, along the south side of the house, under the
/// court's wall and down, and out under the west wall.
void _westWaters(MeshBuilder b) {
  _strip(b, const [(-36, 9), (-36, 40), (-152, 40)], _i + .05, 1);
  _strip(b, const [(-152, 40), (-160, 53), (-250, 53)], _o + .06, 1.4);
  b
    ..tex = Tex.solid
    ..color = 0xFF7FB0DE;
  b.rect(
    const V3(-1, 0, 0),
    const V3(-152.05, _o + .06, 39.5),
    const V3(-152.05, _i + .05, 40.5),
    cell: 2,
  );
  b.rect(
    const V3(-1, 0, 0),
    const V3(-250.05, 0, 52.3),
    const V3(-250.05, _o + .06, 53.7),
    cell: 2,
  );
  _strip(b, const [(-250, 53), (-262, 53)], .05, 1.5);
}

/// Fruit trees on both banks of both rivers near the city (47:7, 12).
void _trees(MeshBuilder b) {
  b.tex = Tex.solid;
  var seed = 7;
  double next() {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    return seed / 0x7fffffff;
  }

  for (final name in ['east', 'west']) {
    for (var d = 120.0; d < 18000; d += d < 6000 ? 70 : 160) {
      for (final s in [-1.0, 1.0]) {
        final off = s * (EzekielLand.width(d) / 2 + 5 + next() * 14);
        final p = ezekielLand.alongRiver(name, d, side: off);
        if (p.x.abs() < 320 && p.z.abs() < 320) continue;
        final size = 11 + next() * 6;
        b.color = 0xFF6B5640;
        b.cylinder(
          p - const V3(0, .5, 0),
          p + V3(0, size * .45, 0),
          size * .07,
          segments: 3,
          caps: false,
        );
        b.color = next() < .5 ? 0xFF557F43 : 0xFF6A9150;
        final c = p + V3(0, size * .66, 0);
        final r = size * .38;
        final top = c + V3(0, r * .8, 0), low = c - V3(0, r * .5, 0);
        const sides = [V3(1, 0, 0), V3(0, 0, 1), V3(-1, 0, 0), V3(0, 0, -1)];
        for (var i = 0; i < 4; i++) {
          final a = c + sides[i] * r, e = c + sides[(i + 1) % 4] * r;
          final out = sides[i] + sides[(i + 1) % 4];
          b.tri(top, e, a, normal: (out + V3.up).unit);
          b.tri(low, a, e, normal: (out - V3.up * .6).unit);
        }
      }
    }
  }
}

/// Light over the house and along the way it came from the east (43:2).
void _glory(MeshBuilder b) {
  b
    ..emissive = true
    ..tex = Tex.solid;
  final rnd = math.Random(432);
  b.color = 0x77FFEBB0;
  for (var k = 0; k < 12; k++) {
    b.sphere(
      V3(
        -110 + (rnd.nextDouble() - .5) * 50,
        Ezk.roof + 8 + rnd.nextDouble() * 18,
        (rnd.nextDouble() - .5) * 30,
      ),
      16 + rnd.nextDouble() * 10,
      segments: 10,
      squash: .7,
    );
  }
  b.color = 0x99FFFBE6;
  b.sphere(const V3(-124, Ezk.roof + 16, 0), 14, segments: 12, squash: .8);
  // The way from the east, over the gates.
  for (var k = 0; k < 9; k++) {
    final x = 420.0 - k * 50;
    b.color = 0x40FFF4C8 + ((0x10 * (k ~/ 2)) << 24);
    b.sphere(
      V3(x, 40 - k * 1.5 + (rnd.nextDouble() - .5) * 6, 0),
      7 + rnd.nextDouble() * 4,
      segments: 8,
      squash: .7,
    );
  }
}
