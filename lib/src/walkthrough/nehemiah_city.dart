// Jerusalem rebuilt after the exile: the house of God that Zerubbabel and
// Jeshua built on the old foundations (Ezra 3–6), its altar and courts, and
// the wall Nehemiah raised in fifty-two days, gate by gate in the order
// Nehemiah 3 names them; the ruins of the old walls lie outside it.
//
// It stands on the land of the other Jerusalem models (jerusalem.dart),
// placed as Solomon's temple is: x east and z south in cubits, 0 at the
// middle of the great court.

import 'dart:math' as math;

import 'jerusalem.dart';
import 'scene.dart';
import 'solomon_temple.dart'
    show buildGreatCourt, buildInnerCourt, floor, solomonGround;
import 'tabernacle_model.dart' show HolyVessels;
import 'temple_common.dart';
import 'walk_model.dart';

enum NehemiahLayer implements WalkLayer {
  ground('Ground'),
  wall('Walls and gates'),
  city('Houses, booths and ruins'),
  courts('Courts and gates'),
  house('Walls and roof of the house'),

  /// The inside of the house: drawn behind all else from within.
  hekhal('The holy place', menu: false),
  altar('The altar'),
  trees('Trees');

  const NehemiahLayer(this.label, {this.menu = true});
  @override
  final String label;
  @override
  final bool menu;
  @override
  int get bit => 1 << index;
}

const _neh = ScripturePassage.nehemiah, _ezra = ScripturePassage.ezra;
const _jer = ScripturePassage.jeremiah, _c2 = ScripturePassage.chronicles2;

const nehemiahParts = <WalkPart>[
  WalkPart(
    id: 'temple',
    name: 'The house of God',
    hebrew: 'בֵּית הָאֱלֹהִים',
    transliteration: 'beit haʾelohim',
    text:
        'Cyrus decreed it: "the height thereof threescore cubits, and the '
        'breadth thereof threescore cubits; with three rows of great stones, '
        'and a row of new timber" (Ezra 6:3–4). The old men who had seen the '
        'first house wept when its foundation was laid (3:12). "Is it not in '
        'your eyes in comparison of it as nothing?" (Haggai 2:3); yet "the '
        'glory of this latter house shall be greater than of the former" '
        '(2:9). It was finished in the sixth year of Darius (Ezra 6:15).',
    passages: [
      ScripturePassage(_ezra, 6, 3, 5),
      ScripturePassage(_ezra, 3, 10, 13),
      ScripturePassage(_ezra, 6, 14, 18),
      ScripturePassage(ScripturePassage.haggai, 2, 3, 9),
    ],
    seeAlso: [ScripturePassage(_ezra, 5, 8)],
    notStated:
        'Its length and plan are not given. It is drawn on the first house’s '
        'foundations (Ezra 3:3; 6:7, "in his place"): the first house’s '
        'length, sixty broad across its side chambers and sixty high, the '
        'front as high as the rest, with a course of timber over every three '
        'courses of stone.',
  ),
  WalkPart(
    id: 'holyPlace',
    name: 'The holy place',
    hebrew: 'הַקֹּדֶשׁ',
    transliteration: 'haqqodesh',
    text:
        'Cyrus gave back the vessels of gold and silver Nebuchadnezzar had '
        'taken, 5,400 of them (Ezra 1:7–11; 5:14–15), and Artaxerxes sent '
        'more (7:19). The ark is not among them: "they shall say no more, The '
        'ark of the covenant of Yahweh" (Jeremiah 3:16).',
    passages: [
      ScripturePassage(_ezra, 1, 7, 11),
      ScripturePassage(_ezra, 7, 19),
      ScripturePassage(_jer, 3, 16),
    ],
    sources: [
      'Hecataeus, quoted by Josephus, Against Apion 1.22: a golden altar and '
          'lampstand, a light never put out, and no image',
      '1 Maccabees 1:21–22: the golden altar, the lampstand, the table and '
          'the veil',
    ],
    notStated:
        'The inside is not measured: drawn as the first house’s, forty '
        'cubits and then twenty, with one lampstand, the table and the '
        'golden altar, and a plain veil before the most holy place, '
        'which is empty.',
  ),
  WalkPart(
    id: 'altar',
    name: 'The altar',
    hebrew: 'מִזְבַּח אֱלֹהֵי יִשְׂרָאֵל',
    transliteration: 'mizbaḥ ʾelohei yisraʾel',
    text:
        'In the seventh month of the return Jeshua and Zerubbabel "builded '
        'the altar of the God of Israel... And they set the altar upon his '
        'bases" and offered morning and evening before the house’s '
        'foundation was laid (Ezra 3:2–6).',
    passages: [ScripturePassage(_ezra, 3, 1, 6)],
    seeAlso: [ScripturePassage(ScripturePassage.exodus, 20, 25, 26)],
    sources: [
      'Hecataeus, quoted by Josephus, Against Apion 1.22: of unhewn white '
          'stones, twenty cubits square and ten high',
    ],
    notStated:
        'Drawn at Hecataeus’s measures, which are those of Solomon’s bronze '
        'altar (2 Chronicles 4:1), of unhewn stone, going up by a slope on '
        'the south rather than steps (Exodus 20:25–26).',
  ),
  WalkPart(
    id: 'courts',
    name: 'The courts of the house of God',
    hebrew: 'חַצְרוֹת בֵּית הָאֱלֹהִים',
    transliteration: 'ḥatsrot beit haʾelohim',
    text:
        'The people made booths "in the courts of the house of God" '
        '(Nehemiah 8:16). Eliashib the priest had made Tobiah "a great '
        'chamber" in the courts, where the offerings were laid up, and '
        'Nehemiah cast out his stuff and had the chambers cleansed '
        '(13:4–9).',
    passages: [
      ScripturePassage(_neh, 8, 16),
      ScripturePassage(_neh, 13, 4, 9),
      ScripturePassage(_neh, 10, 38, 40),
    ],
    notStated:
        'Their sizes are not given: drawn on the first house’s lines (see '
        'the temple of Solomon).',
  ),
  WalkPart(
    id: 'birah',
    name: 'The palace of the house',
    hebrew: 'הַבִּירָה',
    transliteration: 'habbirah',
    text:
        'Nehemiah asked Artaxerxes for timber "to make beams for the gates of '
        'the palace which appertained to the house" (Nehemiah 2:8), and set '
        'Hananiah "the ruler of the palace" over Jerusalem (7:2).',
    passages: [ScripturePassage(_neh, 2, 8), ScripturePassage(_neh, 7, 2)],
    notStated:
        'Where it stood is not given. Drawn as a fort on the north-west of '
        'the courts, where the later Baris and Antonia stood.',
    sources: ['Josephus, Antiquities 15.11.4 (the Baris)'],
  ),
  WalkPart(
    id: 'wall',
    name: 'The wall',
    hebrew: 'חוֹמַת יְרוּשָׁלִַם',
    transliteration: 'ḥomat yerushalaim',
    text:
        '"Come, and let us build up the wall of Jerusalem, that we be no more '
        'a reproach" (Nehemiah 2:17). They built with one hand and held a '
        'weapon with the other (4:17), "so the wall was finished in the '
        'twenty and fifth day of the month Elul, in fifty and two days" '
        '(6:15). At its dedication two companies of thanksgiving went round '
        'on it opposite ways and met in the house of God, "so that the joy '
        'of Jerusalem was heard even afar off" (12:31–43).',
    passages: [
      ScripturePassage(_neh, 2, 17, 18),
      ScripturePassage(_neh, 4, 10, 12),
      ScripturePassage(_neh, 6, 15, 16),
      ScripturePassage(_neh, 12, 27, 43),
    ],
    notStated:
        'Its line is not given. Drawn round the temple hill and the city of '
        'David only, its east side on the ridge’s crest above the old wall. '
        'The western hill is left outside (3:8, '
        '"unto the broad wall"). Some draw it round the western hill too. '
        'The gates are set round it in Nehemiah 3’s order; their places are '
        'the model’s. The date of the excavated walls is disputed.',
    sources: [
      'Kenyon, the wall on the crest of the eastern slope',
      'Finkelstein, Jerusalem in the Persian (and Early Hellenistic) Period and the Wall of Nehemiah (2008)',
    ],
  ),
  WalkPart(
    id: 'sheepGate',
    name: 'The sheep gate',
    hebrew: 'שַׁעַר הַצֹּאן',
    transliteration: 'shaʿar hatstsoʾn',
    text:
        '"Eliashib the high priest rose up with his brethren the priests, '
        'and they builded the sheep gate; they sanctified it, and set up the '
        'doors of it" (Nehemiah 3:1). The goldsmiths and merchants built from '
        'the going up of the corner to it (3:32). The thanksgiving company '
        'came to it, "and they stood still in the prison gate" (12:39).',
    passages: [
      ScripturePassage(_neh, 3, 1),
      ScripturePassage(_neh, 3, 32),
      ScripturePassage(_neh, 12, 39),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.john, 5, 2)],
    notStated: 'Drawn in the north wall near its eastern corner.',
  ),
  WalkPart(
    id: 'meah',
    name: 'The tower of Meah',
    hebrew: 'מִגְדַּל הַמֵּאָה',
    transliteration: 'migdal hammeʾah',
    text:
        'The priests sanctified the wall from the sheep gate "even unto the '
        'tower of Meah... unto the tower of Hananeel" (Nehemiah 3:1; 12:39). '
        'The name is "the hundred".',
    passages: [ScripturePassage(_neh, 3, 1), ScripturePassage(_neh, 12, 39)],
    notStated: 'Drawn in the north wall, west of the sheep gate.',
  ),
  WalkPart(
    id: 'hananeel',
    name: 'The tower of Hananeel',
    hebrew: 'מִגְדַּל חֲנַנְאֵל',
    transliteration: 'migdal ḥananʾel',
    text:
        'Next on the north wall (Nehemiah 3:1; 12:39). "The city shall be '
        'built to Yahweh from the tower of Hananeel unto the gate of the '
        'corner" (Jeremiah 31:38); "from the tower of Hananeel unto the '
        'king’s winepresses" (Zechariah 14:10).',
    passages: [
      ScripturePassage(_neh, 3, 1),
      ScripturePassage(_jer, 31, 38),
      ScripturePassage(ScripturePassage.zechariah, 14, 10),
    ],
    notStated: 'Drawn in the north wall beside the palace of the house.',
  ),
  WalkPart(
    id: 'fishGate',
    name: 'The fish gate',
    hebrew: 'שַׁעַר הַדָּגִים',
    transliteration: 'shaʿar haddagim',
    text:
        'The sons of Hassenaah built it, "who also laid the beams thereof, '
        'and set up the doors thereof, the locks thereof, and the bars '
        'thereof" (Nehemiah 3:3). Men of Tyre dwelt in the city and sold fish '
        'on the sabbath (13:16). Manasseh had walled the city of David to it '
        '(2 Chronicles 33:14); "the noise of a cry from the fish gate" '
        '(Zephaniah 1:10).',
    passages: [
      ScripturePassage(_neh, 3, 3),
      ScripturePassage(_neh, 13, 16),
      ScripturePassage(_c2, 33, 14),
      ScripturePassage(22, 1, 10),
    ],
    notStated: 'Drawn at the north-west, where the north wall turns south.',
  ),
  WalkPart(
    id: 'oldGate',
    name: 'The old gate',
    hebrew: 'שַׁעַר הַיְשָׁנָה',
    transliteration: 'shaʿar hayshanah',
    text:
        '"The old gate repaired Jehoiada the son of Paseah, and Meshullam the '
        'son of Besodeiah" (Nehemiah 3:6). The second company passed over it, '
        'and over the gate of Ephraim, which Nehemiah 3 does not name (12:39; '
        '8:16).',
    passages: [ScripturePassage(_neh, 3, 6), ScripturePassage(_neh, 12, 39)],
    seeAlso: [ScripturePassage(_neh, 8, 16)],
    notStated:
        'Drawn in the west wall, over against the western hill. The gate of '
        'Ephraim is not drawn; some take it for this gate or the fish gate.',
  ),
  WalkPart(
    id: 'furnaces',
    name: 'The tower of the furnaces',
    hebrew: 'מִגְדַּל הַתַּנּוּרִים',
    transliteration: 'migdal hattannurim',
    text:
        'Malchijah and Hashub "repaired the other piece, and the tower of the '
        'furnaces" (Nehemiah 3:11), past where "they fortified Jerusalem unto '
        'the broad wall" (3:8). The second company went "from beyond the '
        'tower of the furnaces even unto the broad wall" (12:38).',
    passages: [
      ScripturePassage(_neh, 3, 8, 11),
      ScripturePassage(_neh, 12, 38),
    ],
    notStated:
        'Drawn in the west wall over the Tyropoeon. The broad wall’s ruin '
        'runs off from the wall north of it, across the western hill.',
  ),
  WalkPart(
    id: 'valleyGate',
    name: 'The valley gate',
    hebrew: 'שַׁעַר הַגַּיְא',
    transliteration: 'shaʿar haggai',
    text:
        '"I went out by night by the gate of the valley... and viewed the '
        'walls of Jerusalem, which were broken down, and the gates thereof '
        'were consumed with fire" (Nehemiah 2:13–15). Hanun and the people of '
        'Zanoah built it, "and a thousand cubits on the wall unto the dung '
        'gate" (3:13). Uzziah had built towers at it (2 Chronicles 26:9).',
    passages: [
      ScripturePassage(_neh, 2, 13, 15),
      ScripturePassage(_neh, 3, 13),
      ScripturePassage(_c2, 26, 9),
    ],
    notStated:
        'Drawn on the city of David’s west side, where a gate was found '
        'above the Tyropoeon, a thousand cubits by the wall from the dung '
        'gate.',
    sources: ['Crowfoot and Fitzgerald, the gate in the west wall (1927)'],
  ),
  WalkPart(
    id: 'dungGate',
    name: 'The dung gate',
    hebrew: 'שַׁעַר הָאַשְׁפֹּת',
    transliteration: 'shaʿar haʾashpot',
    text:
        'Malchiah the son of Rechab repaired it (Nehemiah 3:14). Nehemiah '
        'rode out to it by night (2:13), and the first company of '
        'thanksgiving went "on the right hand upon the wall toward the dung '
        'gate" (12:31).',
    passages: [
      ScripturePassage(_neh, 3, 14),
      ScripturePassage(_neh, 2, 13),
      ScripturePassage(_neh, 12, 31),
    ],
    notStated: 'Drawn near the city’s southern end, toward the Hinnom.',
  ),
  WalkPart(
    id: 'fountainGate',
    name: 'The fountain gate',
    hebrew: 'שַׁעַר הָעַיִן',
    transliteration: 'shaʿar haʿayin',
    text:
        'Shallun built it, "and covered it, and set up the doors thereof" '
        '(Nehemiah 3:15). By night Nehemiah came to it "and to the king’s '
        'pool: but there was no place for the beast that was under me to '
        'pass" (2:14). There the first company went up by the stairs of the '
        'city of David (12:37).',
    passages: [
      ScripturePassage(_neh, 3, 15),
      ScripturePassage(_neh, 2, 14),
      ScripturePassage(_neh, 12, 37),
    ],
    notStated: 'Drawn at the city’s south-east, toward the king’s garden.',
  ),
  WalkPart(
    id: 'poolOfShelah',
    name: 'The pool of Siloah and the king’s garden',
    hebrew: 'בְּרֵכַת הַשֶּׁלַח',
    transliteration: 'berekhat hashshelaḥ',
    text:
        'Shallun built "the wall of the pool of Siloah by the king’s garden, '
        'and unto the stairs that go down from the city of David" (Nehemiah '
        '3:15). By the king’s garden Zedekiah had fled "by the way of the '
        'gate between two walls" (2 Kings 25:4).',
    passages: [
      ScripturePassage(_neh, 3, 15),
      ScripturePassage(ScripturePassage.kings2, 25, 4),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.isaiah, 22, 11)],
    notStated:
        'The dam at Siloam dates to about 800 BC. The size and shape of '
        'the reservoir in Nehemiah’s day are uncertain. A basin is shown '
        'inside the southern wall with the garden below it.',
    sources: [
      'Radiocarbon dating of Jerusalem’s Siloam Dam (PNAS, 2025, doi:10.1073/pnas.2510396122)',
    ],
  ),
  WalkPart(
    id: 'stairs',
    name: 'The stairs of the city of David',
    hebrew: 'הַמַּעֲלוֹת הַיּוֹרְדוֹת מֵעִיר דָּוִיד',
    transliteration: 'hammaʿalot hayyordot meʿir david',
    text:
        '"The stairs that go down from the city of David" (Nehemiah 3:15). '
        'At the fountain gate the first company "went up by the stairs of the '
        'city of David, at the going up of the wall, above the house of '
        'David, even unto the water gate eastward" (12:37).',
    passages: [ScripturePassage(_neh, 3, 15), ScripturePassage(_neh, 12, 37)],
    notStated:
        'Drawn as a stepped way up the ridge inside the east wall, from the '
        'fountain gate northward.',
  ),
  WalkPart(
    id: 'sepulchres',
    name: 'The sepulchres of David',
    hebrew: 'קִבְרֵי דָוִיד',
    transliteration: 'qivrei david',
    text:
        'Nehemiah son of Azbuk built "unto the place over against the '
        'sepulchres of David, and to the pool that was made, and unto the '
        'house of the mighty" (Nehemiah 3:16). David was buried in the city '
        'of David (1 Kings 2:10); "his sepulchre is with us unto this day" '
        '(Acts 2:29).',
    passages: [
      ScripturePassage(_neh, 3, 16),
      ScripturePassage(ScripturePassage.kings1, 2, 10),
      ScripturePassage(ScripturePassage.acts, 2, 29),
    ],
    seeAlso: [ScripturePassage(_neh, 2, 3, 5)],
    notStated:
        'Drawn as rock-cut chambers in the south of the city of David, where '
        'long tunnel tombs were found; whose they were is not known.',
    sources: ['Weill, the tunnel tombs (1913–14)'],
  ),
  WalkPart(
    id: 'waterGate',
    name: 'The water gate',
    hebrew: 'שַׁעַר הַמַּיִם',
    transliteration: 'shaʿar hammayim',
    text:
        '"The Nethinims dwelt in Ophel, unto the place over against the water '
        'gate toward the east, and the tower that lieth out" (Nehemiah 3:26). '
        'The first company came up to it (12:37).',
    passages: [
      ScripturePassage(_neh, 3, 25, 27),
      ScripturePassage(_neh, 12, 37),
    ],
    notStated: 'Drawn in the east wall above Gihon, on the way down to it.',
  ),
  WalkPart(
    id: 'broadPlace',
    name: 'The street before the water gate',
    hebrew: 'הָרְחוֹב אֲשֶׁר לִפְנֵי שַׁעַר־הַמַּיִם',
    transliteration: 'haraḥov ʾasher lifnei shaʿar-hammayim',
    text:
        'In the seventh month "all the people gathered themselves together as '
        'one man into the street that was before the water gate", and Ezra '
        '"stood upon a pulpit of wood, which they had made for the purpose", '
        'and read the law from morning until midday (Nehemiah 8:1–4). Then '
        'they fetched olive, pine, myrtle and palm branches and made booths, '
        'on their roofs, in the courts of the house of God, "and in the '
        'street of the water gate" (8:15–16).',
    passages: [
      ScripturePassage(_neh, 8, 1, 8),
      ScripturePassage(_neh, 8, 13, 17),
    ],
    notStated:
        'Drawn as an open place inside the gate, with the pulpit of wood and '
        'booths of branches.',
  ),
  WalkPart(
    id: 'horseGate',
    name: 'The horse gate',
    hebrew: 'שַׁעַר הַסּוּסִים',
    transliteration: 'shaʿar hassusim',
    text:
        '"From above the horse gate repaired the priests, every one over '
        'against his house" (Nehemiah 3:28). Athaliah was slain at its '
        'entering by the king’s house (2 Chronicles 23:15); Jeremiah saw the '
        'city holy "unto the corner of the horse gate toward the east" '
        '(31:40).',
    passages: [
      ScripturePassage(_neh, 3, 28),
      ScripturePassage(_c2, 23, 15),
      ScripturePassage(_jer, 31, 40),
    ],
    notStated: 'Drawn in the east wall south of the courts.',
  ),
  WalkPart(
    id: 'eastGate',
    name: 'The east gate',
    hebrew: 'שַׁעַר הַמִּזְרָח',
    transliteration: 'shaʿar hammizraḥ',
    text:
        'Shemaiah the son of Shechaniah was "the keeper of the east gate" '
        '(Nehemiah 3:29).',
    passages: [ScripturePassage(_neh, 3, 29)],
    notStated: 'Drawn in the east wall on the line of the house.',
  ),
  WalkPart(
    id: 'miphkadGate',
    name: 'The gate Miphkad',
    hebrew: 'שַׁעַר הַמִּפְקָד',
    transliteration: 'shaʿar hammifqad',
    text:
        'Malchiah the goldsmith repaired "over against the gate Miphkad, and '
        'to the going up of the corner" (Nehemiah 3:31). The name is "the '
        'muster" or "the appointed place".',
    passages: [ScripturePassage(_neh, 3, 31, 32)],
    notStated: 'Drawn in the east wall north of the east gate.',
  ),
  WalkPart(
    id: 'ruins',
    name: 'The old walls',
    hebrew: 'חוֹמוֹת יְרוּשָׁלִַם הַמְפֹרָצִים',
    transliteration: 'ḥomot yerushalaim hamforatsim',
    text:
        'The Chaldeans "brake down the walls of Jerusalem round about" (2 '
        'Kings 25:10). "Ye see the distress that we are in, how Jerusalem '
        'lieth waste" (Nehemiah 2:17); "will they revive the stones out of '
        'the heaps of the rubbish which are burned?" (4:2). "The city was '
        'large and great: but the people were few therein, and the houses '
        'were not builded" (7:4).',
    passages: [
      ScripturePassage(ScripturePassage.kings2, 25, 9, 10),
      ScripturePassage(_neh, 2, 13, 17),
      ScripturePassage(_neh, 3, 34),
      ScripturePassage(_neh, 7, 4),
    ],
    notStated:
        'Drawn as broken stubs and rubble along the line of the wall over '
        'the western hill, left outside, and of the old wall low on the '
        'eastern slope, below the new one on the crest. The houses within are '
        'few.',
  ),
  WalkPart(
    id: 'olives',
    name: 'The mount of Olives',
    hebrew: 'הַר הַזֵּיתִים',
    transliteration: 'har hazzeitim',
    text:
        '"Go forth unto the mount, and fetch olive branches, and pine '
        'branches, and myrtle branches, and palm branches, and branches of '
        'thick trees, to make booths" (Nehemiah 8:15).',
    passages: [
      ScripturePassage(_neh, 8, 15),
      ScripturePassage(ScripturePassage.zechariah, 14, 4),
    ],
    notStated:
        'That "the mount" of 8:15 is Olives is not said. Drawn from the '
        'ground as it is today, smoothed.',
  ),
  WalkPart(
    id: 'kidron',
    name: 'The brook',
    hebrew: 'הַנַּחַל',
    transliteration: 'hannaḥal',
    text:
        '"Then went I up in the night by the brook, and viewed the wall, and '
        'turned back, and entered by the gate of the valley" (Nehemiah '
        '2:15).',
    passages: [ScripturePassage(_neh, 2, 15)],
    notStated:
        'Taken as the Kidron. Drawn from the ground as it is today, '
        'smoothed.',
  ),
];

/// A place [above] cubits over the ground at [mx], [mz] metres east and
/// south of the middle of Herod's later mount.
V3 _on(double mx, double mz, double above) {
  final (x, z) = nehemiahSite.model(mx, mz);
  return V3(x, nehemiahSite.height(x, z) + above, z);
}

const _f = floor;

final nehemiahStations = <WalkStation>[
  WalkStation(
    title: 'Jerusalem rebuilt',
    parts: ['wall', 'ruins'],
    eye: _on(447, 750, 170),
    target: _on(-62, 315, 0),
    intro:
        '"So the wall was finished... in fifty and two days" (Nehemiah 6:15). '
        'The wall takes in the temple hill and the city of David; the old '
        'walls lie broken outside. Measures are in cubits, drawn as royal '
        'cubits of about 52.5 cm.',
  ),
  WalkStation(
    title: 'The valley gate by night',
    parts: ['valleyGate'],
    night: true,
    eye: _on(-215, 372, 5),
    target: _on(-150, 345, 8),
    intro:
        '"And I went out by night by the gate of the valley... and viewed '
        'the walls of Jerusalem" (Nehemiah 2:13).',
  ),
  WalkStation(
    title: 'The dung gate',
    parts: ['dungGate'],
    eye: _on(-236, 905, 8),
    target: _on(-182, 859, 6),
  ),
  WalkStation(
    title: 'The fountain gate and the pool',
    parts: ['fountainGate', 'poolOfShelah'],
    eye: _on(-82, 916, 89),
    target: _on(-137, 857, 2),
  ),
  WalkStation(
    title: 'The stairs of the city of David',
    parts: ['stairs', 'sepulchres'],
    eye: _on(-119, 867, 16),
    target: _on(-115, 807, 1),
  ),
  WalkStation(
    title: 'The street before the water gate',
    parts: ['broadPlace', 'waterGate'],
    eye: _on(-82, 467, 14),
    target: _on(-44, 454, 4),
    intro:
        '"And Ezra opened the book in the sight of all the people... and when '
        'he opened it, all the people stood up" (Nehemiah 8:5).',
  ),
  WalkStation(
    title: 'The horse gate and the east gate',
    parts: ['horseGate', 'eastGate'],
    eye: _on(235, 50, 230),
    target: _on(148, 20, 0),
  ),
  WalkStation(
    title: 'The gate Miphkad and the sheep gate',
    parts: ['miphkadGate', 'sheepGate'],
    eye: _on(235, -255, 220),
    target: _on(130, -165, 0),
  ),
  WalkStation(
    title: 'The towers of Meah and Hananeel',
    parts: ['meah', 'hananeel', 'birah'],
    eye: _on(-60, -265, 22),
    target: _on(-115, -190, 12),
  ),
  WalkStation(
    title: 'The fish gate and the old gate',
    parts: ['fishGate', 'oldGate'],
    eye: _on(-290, -60, 70),
    target: _on(-200, -70, 0),
  ),
  WalkStation(
    title: 'The tower of the furnaces',
    parts: ['furnaces', 'ruins'],
    eye: _on(-287, 230, 70),
    target: _on(-170, 160, 0),
  ),
  const WalkStation(
    title: 'The house of God',
    parts: ['temple', 'courts'],
    eye: V3(190, 110, 170),
    target: V3(-10, 30, 0),
    intro:
        '"Who is left among you that saw this house in her first glory? and '
        'how do ye see it now?" (Haggai 2:3).',
  ),
  const WalkStation(
    title: 'The altar',
    parts: ['altar'],
    eye: V3(96, _f + 10, 34),
    target: V3(50, _f + 6, 0),
  ),
  const WalkStation(
    title: 'The holy place',
    parts: ['holyPlace'],
    eye: V3(-3, _f + eyeHeight, 2),
    target: V3(-40, _f + 5, 0),
  ),
  const WalkStation(
    title: 'The mount of Olives',
    parts: ['olives', 'kidron'],
    eye: V3(1266, 58, -341),
    target: V3(-30, 10, 0),
  ),
];

/// Whether [p] is inside the house.
bool _inside(V3 p) =>
    p.x > -60 && p.x < 0 && p.z.abs() < 10 && p.y > _f && p.y < _f + 30;

/// Whether [p] is within the courts, below where their walls stop hiding
/// what lies below.
bool _inCourts(V3 p) => p.x > -150 && p.x < 220 && p.z.abs() < 110 && p.y < 40;

final nehemiahModel = NehemiahCityModel._();

class NehemiahCityModel extends WalkModel {
  NehemiahCityModel._();

  @override
  String get id => 'nehemiah';
  @override
  String get title => 'Jerusalem rebuilt';
  @override
  String get indexTitle => 'Jerusalem in Nehemiah’s day';
  @override
  String get summary =>
      'The house of God rebuilt on the old foundations (Ezra 3–6) and the '
      'wall Nehemiah raised in fifty-two days, gate by gate as Nehemiah 3 '
      'names them, with the old walls in ruins outside.';
  @override
  List<WalkPart> get parts => nehemiahParts;
  @override
  List<WalkStation> get stations => nehemiahStations;
  @override
  List<WalkLayer> get layers => NehemiahLayer.values;
  @override
  double get extent => 2800;
  @override
  double get ceiling => 900;
  @override
  double floorAt(double x, double z) =>
      nehemiahSite.surface(x, z) - (_siloah.contains(x, z) ? 2.4 : 0);
  @override
  Mesh buildMesh() => _build(this);

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) {
    var mask = hidden;
    final inside = _inside(eye);
    if (_inCourts(eye)) mask |= NehemiahLayer.city.bit;
    if (inside) {
      // Within, nothing outside shows.
      for (final l in NehemiahLayer.values) {
        if (l != NehemiahLayer.ground && l != NehemiahLayer.hekhal) {
          mask |= l.bit;
        }
      }
    }
    return RenderOptions(
      hiddenLayers: mask,
      highlightPart: highlightPart,
      lamp: inside ? const V3(-30, _f + 6, 0) : null,
      dark: night,
      hideIndoor: !inside && mask & NehemiahLayer.house.bit == 0,
      backdropLayers: inside ? NehemiahLayer.hekhal.bit : 0,
      landHides: mask & NehemiahLayer.ground.bit == 0,
      // From the courts their paving hides what lies lower beyond them.
      groundHides: _inCourts(eye) && mask & NehemiahLayer.ground.bit == 0,
    );
  }

  @override
  String get about =>
      'Jerusalem after the return, from Ezra 3–6 and Nehemiah 2–13, in '
      'cubits, drawn as royal cubits of about 52.5 cm.\n\n'
      'Readings chosen where the text leaves room:\n'
      '• The house is sixty cubits broad and sixty high (Ezra 6:3), on the '
      'first house’s foundations and of its length; the courts follow the '
      'first house’s lines.\n'
      '• The altar has the measures Hecataeus gives (quoted by Josephus), '
      'which are those of Solomon’s.\n'
      '• The wall goes round the temple hill and the city of David only, '
      'its east side provisionally placed on the crest. The gates follow '
      'Nehemiah 3 round from the sheep gate; their places are the model’s, '
      'the valley gate’s and the thousand cubits to the dung gate excepted.\n'
      '• The houses are few (7:4), and the old walls lie broken outside.\n\n'
      'Tap a part to see what the text says and what it leaves open.';
}

// --- Building ---------------------------------------------------------------

// Keep the reconstructed basin between the Dung and Fountain gates.
// Its rim is independent of the later stepped pool in Herod's model.
const _siloah = Flat(
  -164 / cubitMetres - solomonDx,
  835 / cubitMetres - solomonDz,
  -131 / cubitMetres - solomonDx,
  879 / cubitMetres - solomonDz,
  margin: 34,
  blend: 60,
);
const _ascent = [
  (-113.0, 870.0),
  (-118.0, 845.0),
  (-111.0, 789.0),
  (-107.0, 747.0),
  (-105.0, 691.0),
];

/// Placed as Solomon's temple is, the courts and the street before the
/// water gate kept level.
final nehemiahSite = JerusalemSite(
  dx: solomonDx,
  dz: solomonDz,
  gridX: solomonGridX,
  gridZ: solomonGridZ,
  level: 740,
  fine: const (-475, 715, 65, 1850),
  holes: [_siloah.outline],
  flats: const [
    _siloah,
    Flat(-150, -110, 220, 110, y: 0),
    Flat(-124, 819, -39, 914, margin: 34, blend: 50),
  ],
);

enum _Kind { tower, gate }

/// A point on the wall, in metres, and the part drawn there.
class _Pt {
  const _Pt(this.x, this.z, this.kind, [this.part = 'wall']);
  final double x, z;
  final _Kind kind;
  final String part;
}

/// The wall round, from the north-east corner west along the north, south
/// down the west side, round the south and back up the east (Nehemiah 3
/// goes this way round from the sheep gate).
const _ring = [
  _Pt(140, -190, _Kind.tower),
  _Pt(100, -190, _Kind.gate, 'sheepGate'),
  _Pt(10, -200, _Kind.tower, 'meah'),
  _Pt(-120, -200, _Kind.tower, 'hananeel'),
  _Pt(-200, -190, _Kind.tower),
  _Pt(-200, -120, _Kind.gate, 'fishGate'),
  _Pt(-200, -20, _Kind.gate, 'oldGate'),
  _Pt(-200, 40, _Kind.tower),
  _Pt(-165, 180, _Kind.tower, 'furnaces'),
  _Pt(-158, 270, _Kind.tower),
  _Pt(-150, 345, _Kind.gate, 'valleyGate'),
  _Pt(-150, 520, _Kind.tower),
  _Pt(-160, 700, _Kind.tower),
  _Pt(-182, 859, _Kind.gate, 'dungGate'),
  _Pt(-199, 918, _Kind.tower),
  _Pt(-155, 910, _Kind.tower),
  _Pt(-107, 870, _Kind.gate, 'fountainGate'),
  _Pt(-96, 775, _Kind.tower),
  _Pt(-90, 677, _Kind.tower),
  _Pt(-81, 592, _Kind.tower),
  _Pt(-56, 530, _Kind.tower),
  _Pt(-27, 454, _Kind.gate, 'waterGate'),
  _Pt(10, 366, _Kind.tower),
  _Pt(140, 120, _Kind.gate, 'horseGate'),
  _Pt(155, -50, _Kind.gate, 'eastGate'),
  _Pt(150, -140, _Kind.gate, 'miphkadGate'),
];

/// The old walls' lines, broken: over the western hill (from the old line
/// north of the furnaces round to the south), and low on the east slope.
const _westRuin = [
  (-200.0, -30.0),
  (-270.0, 105.0),
  (-374.0, 196.0),
  (-408.0, 140.0),
  (-760.0, 48.0),
  (-830.0, 150.0),
  (-780.0, 600.0),
  (-620.0, 900.0),
  (-320.0, 1010.0),
  (-201.0, 948.0),
];
const _eastRuin = [
  (127.0, 251.0),
  (-11.0, 545.0),
  (-19.0, 592.0),
  (-67.0, 775.0),
  (-123.0, 895.0),
];

Mesh _build(WalkModel model) {
  final b = MeshBuilder();
  void part(String id, NehemiahLayer layer, void Function() build) {
    b.scoped(() {
      b.part = model.partIndex(id);
      b.layer = layer.index;
      build();
    });
  }

  solomonGround(b, model, nehemiahSite);
  part('olives', NehemiahLayer.trees, () {
    nehemiahSite.olives(b, const (
      380,
      -1500,
      1150,
      900,
    ), where: (l) => l == Land.olives);
  });
  part('poolOfShelah', NehemiahLayer.trees, () {
    nehemiahSite.olives(
      b,
      const (-175, 933, -52, 1030),
      spacing: 22,
      keep: .7,
      seed: 23,
    );
  });
  part('poolOfShelah', NehemiahLayer.city, () => _pool(b));
  part('ruins', NehemiahLayer.city, () => _ruins(b));
  part('ruins', NehemiahLayer.city, () => _houses(b));
  _walls(b, model);
  part('birah', NehemiahLayer.wall, () => _birah(b));
  part('stairs', NehemiahLayer.city, () {
    b
      ..tex = Tex.paving
      ..color = 0xFFE6DCC8;
    nehemiahSite.road(b, _ascent, width: 7, tread: 1, rise: .5, landing: 1.5);
  });
  part('sepulchres', NehemiahLayer.city, () => _sepulchres(b));
  part('broadPlace', NehemiahLayer.city, () => _broadPlace(b));
  part('courts', NehemiahLayer.courts, () {
    buildGreatCourt(b);
    buildInnerCourt(b);
    // Booths in the courts of the house of God (Nehemiah 8:16).
    for (final (x, z) in const [
      (150.0, 70.0),
      (165.0, 82.0),
      (180.0, 66.0),
      (150.0, -72.0),
      (172.0, -84.0),
    ]) {
      _booth(b, V3(x, 0, z));
    }
  });
  part('altar', NehemiahLayer.altar, () => _altar(b));
  part('temple', NehemiahLayer.house, () => _house(b));
  b.indoor = true;
  part('holyPlace', NehemiahLayer.hekhal, () => _holyPlace(b));
  return b.build();
}

void _walls(MeshBuilder b, WalkModel model) {
  const thick = 5.5, height = 14.0, gapHalf = 4.0, towerHalf = 4.5;
  final site = nehemiahSite;
  V3 at(_Pt p) {
    final (x, z) = site.model(p.x, p.z);
    return V3(x, 0, z);
  }

  void scoped(String part, void Function() build) => b.scoped(() {
    b
      ..part = model.partIndex(part)
      ..layer = NehemiahLayer.wall.index
      ..tex = Tex.ashlar
      ..color = 0xFFE2D6BC;
    build();
  });

  final n = _ring.length;
  scoped('wall', () {
    for (var i = 0; i < n; i++) {
      final a = _ring[i], c = _ring[(i + 1) % n];
      final pa = at(a), pc = at(c), dir = (pc - pa).unit;
      final s = pa + dir * (a.kind == _Kind.gate ? gapHalf + towerHalf : 0);
      final e = pc - dir * (c.kind == _Kind.gate ? gapHalf + towerHalf : 0);
      site.wall(
        b,
        [site.metres(s.x, s.z), site.metres(e.x, e.z)],
        height: height,
        thickness: thick,
        towers: false,
      );
    }
  });
  for (var i = 0; i < n; i++) {
    final p = _ring[i];
    final c = at(p);
    final y = site.surface(c.x, c.z);
    scoped(p.part, () {
      if (p.kind == _Kind.tower) {
        b.box(
          V3(c.x - towerHalf * 1.4, y - 3, c.z - towerHalf * 1.4),
          V3(c.x + towerHalf * 1.4, y + height + 7, c.z + towerHalf * 1.4),
          cell: 12,
          open: const {'bottom'},
        );
        return;
      }
      // A gate: a tower each side of the way through, and the wall carried
      // over it.
      final prev = at(_ring[(i + n - 1) % n]), next = at(_ring[(i + 1) % n]);
      final dir = (next - prev).unit;
      final across = dir.cross(V3.up).unit;
      for (final s in [-1.0, 1.0]) {
        final t = c + dir * (s * (gapHalf + towerHalf));
        final ty = site.surface(t.x, t.z);
        final lo = math.min(ty, y) - 3, hi = math.max(ty, y) + height + 8;
        b.frameBox(
          V3(t.x, (lo + hi) / 2, t.z),
          dir * towerHalf,
          V3(0, (hi - lo) / 2, 0),
          across * (thick / 2 + 3),
          cell: 12,
          open: const {'bottom'},
        );
      }
      const clear = 11.0;
      b.frameBox(
        V3(c.x, y + (clear + height + 2) / 2, c.z),
        dir * gapHalf,
        V3(0, (height + 2 - clear) / 2, 0),
        across * (thick / 2),
        cell: 12,
      );
      // The doors, set up and standing open (Nehemiah 3:3).
      b
        ..tex = Tex.wood
        ..color = TempleColor.cedar;
      for (final s in [-1.0, 1.0]) {
        final hinge = c + dir * (s * gapHalf) - across * (thick / 2 - .3);
        final leaf = across * -.25 + dir * 0;
        b.frameBox(
          hinge + V3(0, y + clear / 2, 0) - across * 2.2 + leaf,
          dir * .2,
          V3(0, clear / 2, 0),
          across * 2.2,
          cell: 12,
        );
      }
    });
  }
}

void _houses(MeshBuilder b) {
  final outline = [for (final p in _ring) (p.x, p.z)];
  b.tex = Tex.ashlar;
  final houses = nehemiahSite.houses(
    outline,
    spacing: 40,
    seed: 17,
    skip: (x, z) =>
        nehemiahSite.near(x, z, outline, 20) ||
        nehemiahSite.near(x, z, _ascent, 20) ||
        _siloah.distance(x, z) < 20 ||
        nehemiahSite.held(x, z) ||
        nehemiahSite.metres(x, z).$2 < 0,
  );
  // "The people were few therein, and the houses were not builded" (7:4).
  for (var i = 0; i < houses.length; i++) {
    if (i % 5 < 2) nehemiahSite.groundedHouse(b, houses[i]);
  }
}

double _hash(int i, int j) {
  var h = i * 374761393 + j * 668265263 + 2246822519;
  h = (h ^ (h >> 13)) * 1274126177;
  h ^= h >> 16;
  return (h & 0xFFFFFF) / 0x1000000;
}

void _ruins(MeshBuilder b) {
  final site = nehemiahSite;
  b
    ..tex = Tex.ashlar
    ..color = 0xFFCDBFA2;
  var k = 0;
  for (final line in [_westRuin, _eastRuin]) {
    for (var i = 0; i + 1 < line.length; i++) {
      final (ax, az) = site.model(line[i].$1, line[i].$2);
      final (cx, cz) = site.model(line[i + 1].$1, line[i + 1].$2);
      final a = V3(ax, 0, az), along = V3(cx - ax, 0, cz - az);
      final pieces = math.max(1, (along.length / 26).ceil());
      final step = along * (1 / pieces);
      final across = along.cross(V3.up).unit * 4;
      for (var p = 0; p < pieces; p++, k++) {
        final r = _hash(k, 1);
        final mid = a + step * (p + .5);
        final y = site.surface(mid.x, mid.z);
        if (r < .35) {
          // Fallen: a heap of stones.
          final c = mid + across * (_hash(k, 2) - .5);
          b.box(
            V3(c.x - 4, y - 1, c.z - 3),
            V3(c.x + 3, y + 1.2, c.z + 4),
            cell: 8,
            open: const {'bottom'},
          );
          continue;
        }
        final h = 1.5 + _hash(k, 3) * 5;
        b.frameBox(
          V3(mid.x, y + (h - 2) / 2, mid.z),
          step * (.5 * (.55 + _hash(k, 4) * .45)),
          V3(0, (h + 2) / 2, 0),
          across,
          cell: 10,
          open: const {'bottom'},
        );
      }
    }
  }
}

void _birah(MeshBuilder b) {
  final (x0, z0) = nehemiahSite.model(-175, -188);
  final (x1, z1) = nehemiahSite.model(-120, -140);
  var lo = 1e9, hi = -1e9;
  for (final (x, z) in [(x0, z0), (x1, z0), (x0, z1), (x1, z1)]) {
    final y = nehemiahSite.surface(x, z);
    lo = math.min(lo, y);
    hi = math.max(hi, y);
  }
  b
    ..tex = Tex.ashlar
    ..color = 0xFFDCCDB0;
  block(
    b,
    V3(x0, lo - 3, z0),
    V3(x1, hi + 24, z1),
    holes: {
      '+z': [
        (V3((x0 + x1) / 2 - 4, hi, z1), V3((x0 + x1) / 2 + 4, hi + 10, z1)),
      ],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.wood
        ..color = TempleColor.cedar;
      b.quad(a, a + du, a + du + dv, a + dv, normal: const V3(0, 0, 1));
    }),
    cell: 12,
  );
  for (final (x, z) in [(x0, z0), (x1, z0), (x0, z1), (x1, z1)]) {
    b.box(
      V3(x - 6, hi + 20, z - 6),
      V3(x + 6, hi + 32, z + 6),
      cell: 12,
      open: const {'bottom'},
    );
  }
}

void _pool(MeshBuilder b) {
  final x0 = _siloah.x0, z0 = _siloah.z0, x1 = _siloah.x1, z1 = _siloah.z1;
  final y = nehemiahSite.surface((x0 + x1) / 2, (z0 + z1) / 2);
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
    cut: true,
    steps: 1,
    run: 1.5,
    rise: 2.4,
    water: TempleColor.water,
  );
}

void _sepulchres(MeshBuilder b) {
  final (x, z) = nehemiahSite.model(-121, 747);
  final y = nehemiahSite.surface(x, z);
  b
    ..tex = Tex.rock
    ..color = 0xFFC4AF89;
  block(
    b,
    V3(x - 14, y - 3, z - 8),
    V3(x, y + 9, z + 8),
    holes: {
      '+x': [
        (V3(x, y, z - 6), V3(x, y + 4, z - 2.5)),
        (V3(x, y, z + 2.5), V3(x, y + 4, z + 6)),
      ],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF1E1A15;
      b.quad(a, a + du, a + du + dv, a + dv, normal: const V3(1, 0, 0));
    }),
    cell: 8,
  );
}

/// A booth of branches with its four poles, its middle at [at] (y ignored).
void _booth(MeshBuilder b, V3 at, {double size = 3}) {
  final y = nehemiahSite.surface(at.x, at.z);
  final h = size * .9;
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF7A5C3E;
    for (final (sx, sz) in const [
      (-1.0, -1.0),
      (1.0, -1.0),
      (1.0, 1.0),
      (-1.0, 1.0),
    ]) {
      final p = V3(at.x + sx * size / 2, y, at.z + sz * size / 2);
      b.cylinder(p, p + V3(0, h, 0), .1, segments: 4, caps: false);
    }
    b.color = 0xFF6E8C48;
    b.box(
      V3(at.x - size / 2 - .3, y + h, at.z - size / 2 - .3),
      V3(at.x + size / 2 + .3, y + h + .5, at.z + size / 2 + .3),
      cell: 6,
    );
    // Branches across the back.
    b.color = 0xFF7C9A52;
    b.box(
      V3(at.x - size / 2, y, at.z + size / 2 - .1),
      V3(at.x + size / 2, y + h, at.z + size / 2 + .1),
      cell: 6,
    );
  });
}

void _broadPlace(MeshBuilder b) {
  // The pulpit of wood (Nehemiah 8:4), its stair on the west, and the
  // street's paving.
  final (px, pz) = nehemiahSite.model(-55, 454);
  final y = nehemiahSite.surface(px, pz);
  b.scoped(() {
    b
      ..ground = true
      ..tex = Tex.paving
      ..color = 0xFFEDE4D2;
    b.rect(V3.up, V3(-120, y + .05, 823), V3(-43, y + .05, 910), cell: 14);
  });
  b
    ..tex = Tex.wood
    ..color = TempleColor.cedar;
  b.box(
    V3(px - 3, y, pz - 5),
    V3(px + 3, y + 5, pz + 5),
    cell: 6,
    open: const {'bottom'},
  );
  stairs(b, V3(px - 13, y, pz), const V3(1, 0, 0), 3, 10);
  for (final (dx, dz) in const [
    (-30.0, -30.0),
    (-22.0, -36.0),
    (-12.0, -32.0),
    (-34.0, 22.0),
    (-24.0, 30.0),
    (-14.0, 26.0),
    (14.0, -30.0),
    (18.0, 28.0),
  ]) {
    _booth(b, V3(px + dx, 0, pz + dz));
  }
}

void _altar(MeshBuilder b) {
  const c = V3(50, _f, 0);
  b
    ..tex = Tex.rock
    ..color = 0xFFE6DDCB;
  // Unhewn stones in rough courses, twenty square and ten high.
  for (var k = 0; k < 5; k++) {
    final w = 10 - k * .12, y0 = _f + k * 2.0;
    b.box(
      V3(c.x - w, y0, c.z - w),
      V3(c.x + w, y0 + 2, c.z + w),
      cell: 4,
      open: const {'bottom'},
    );
  }
  // The slope up on the south, without steps.
  const top = _f + 10, foot = 44.0, w = 4.0;
  b.quad(
    V3(c.x - w, _f, foot),
    V3(c.x + w, _f, foot),
    V3(c.x + w, top, c.z + 10),
    V3(c.x - w, top, c.z + 10),
    normal: const V3(0, 34, 10).unit,
  );
  for (final s in [-1.0, 1.0]) {
    b.tri(
      V3(c.x + s * w, _f, foot),
      V3(c.x + s * w, _f, c.z + 10),
      V3(c.x + s * w, top, c.z + 10),
      normal: V3(s, 0, 0),
    );
  }
  b.scoped(() {
    b
      ..emissive = true
      ..tex = Tex.solid
      ..color = TempleColor.ember;
    for (final (dx, dz) in const [(0.0, 0.0), (-3.0, 2.0), (2.5, -2.5)]) {
      b.cylinder(
        V3(c.x + dx, top, c.z + dz),
        V3(c.x + dx, top + 2.2, c.z + dz),
        1.2,
        r2: .1,
        segments: 6,
      );
    }
  });
}

/// The house: its body x −66…6 and porch x 6…18, sixty broad and sixty
/// high, the holy place x −40…0 and the most holy x −60…−40 within.
void _house(MeshBuilder b) {
  const h = _f + houseHeight, z0 = -houseBreadth / 2, z1 = houseBreadth / 2;
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  // The body, its walls and side chambers round the rooms within.
  block(
    b,
    const V3(-66, _f, z0),
    const V3(0, h, z1),
    cell: 10,
    open: const {'+x'},
  );
  // The east wall, behind the porch, with the doors of the house.
  block(
    b,
    const V3(0, _f, z0),
    const V3(6, h, z1),
    holes: {
      '+x': [(const V3(6, _f, -5), const V3(6, _f + 20, 5))],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.wood
        ..color = TempleColor.cedar;
      b.quad(a, a + du, a + du + dv, a + dv, normal: const V3(1, 0, 0));
    }),
    open: const {'-x'},
    cell: 10,
  );
  // The porch, open through its front.
  block(
    b,
    const V3(6, _f, z0),
    const V3(18, h, z1),
    holes: {
      '+x': [(const V3(18, _f, -7), const V3(18, _f + 26, 7))],
    },
    open: const {'-x'},
    cell: 10,
  );
  // A course of timber over every three of stone (Ezra 6:4), on the faces
  // that show.
  b
    ..tex = Tex.wood
    ..color = TempleColor.cedar;
  for (var y = _f + 4.5; y < h - 1; y += 6) {
    final t = y + 1.5;
    b
      ..rect(
        const V3(0, 0, 1),
        V3(-66, y, z1 + .12),
        V3(18, t, z1 + .12),
        cell: 12,
      )
      ..rect(
        const V3(0, 0, -1),
        V3(-66, y, z0 - .12),
        V3(18, t, z0 - .12),
        cell: 12,
      )
      ..rect(
        const V3(-1, 0, 0),
        V3(-66.12, y, z0),
        V3(-66.12, t, z1),
        cell: 12,
      );
    // The front, either side of the porch's opening and over it.
    if (t <= _f + 26) {
      b
        ..rect(const V3(1, 0, 0), V3(18.12, y, z0), V3(18.12, t, -7), cell: 12)
        ..rect(const V3(1, 0, 0), V3(18.12, y, 7), V3(18.12, t, z1), cell: 12);
    } else {
      b.rect(const V3(1, 0, 0), V3(18.12, y, z0), V3(18.12, t, z1), cell: 12);
    }
  }
}

void _holyPlace(MeshBuilder b) {
  const top = _f + 30;
  b
    ..tex = Tex.paving
    ..color = 0xFFF0E8D8;
  b.rect(
    V3.up,
    const V3(-60, _f + .02, -10),
    const V3(0, _f + .02, 10),
    cell: 6,
  );
  b
    ..tex = Tex.ashlar
    ..color = 0xFFEDE3CF;
  b
    ..rect(
      const V3(0, 0, 1),
      const V3(-60, _f, -10),
      const V3(0, top, -10),
      cell: 6,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(-60, _f, 10),
      const V3(0, top, 10),
      cell: 6,
    )
    ..rect(
      const V3(1, 0, 0),
      const V3(-60, _f, -10),
      const V3(-60, top, 10),
      cell: 6,
    );
  b
    ..tex = Tex.wood
    ..color = TempleColor.cedar;
  b
    ..rect(
      const V3(-1, 0, 0),
      const V3(0, _f, -10),
      const V3(0, top, 10),
      cell: 6,
    )
    ..rect(
      const V3(0, -1, 0),
      const V3(-60, top, -10),
      const V3(0, top, 10),
      cell: 6,
    );
  // The veil before the most holy place, seen from either side.
  b.scoped(() {
    b
      ..tex = Tex.linen
      ..color = 0xFF7A5E9A
      ..doubleSided = true;
    b.rect(
      const V3(1, 0, 0),
      const V3(-40, _f, -10),
      const V3(-40, top, 10),
      cell: 6,
    );
  });
  b.maxSegments = 8;
  HolyVessels.lampstand(b, const V3(-26, _f, 7));
  HolyVessels.table(b, const V3(-26, _f, -6));
  HolyVessels.incenseAltar(b, const V3(-35, _f, 0));
}

/// The length of wall in cubits from the gate or tower drawn as part [from]
/// to [to], going round as Nehemiah 3 does.
double wallCubits(String from, String to) {
  final n = _ring.length;
  var i = _ring.indexWhere((p) => p.part == from);
  final end = _ring.indexWhere((p) => p.part == to);
  if (i < 0 || end < 0) throw ArgumentError('$from or $to');
  var total = 0.0;
  while (i != end) {
    final a = _ring[i], c = _ring[(i + 1) % n];
    final dx = c.x - a.x, dz = c.z - a.z;
    total += math.sqrt(dx * dx + dz * dz) / cubitMetres;
    i = (i + 1) % n;
  }
  return total;
}

/// The parts drawn round the wall, in order from the sheep gate.
List<String> wallParts() {
  final start = _ring.indexWhere((p) => p.part == 'sheepGate');
  return [
    for (var k = 0; k < _ring.length; k++)
      if (_ring[(start + k) % _ring.length].part != 'wall')
        _ring[(start + k) % _ring.length].part,
  ];
}

/// The house's breadth and height outside (Ezra 6:3).
const houseBreadth = 60.0, houseHeight = 60.0;
