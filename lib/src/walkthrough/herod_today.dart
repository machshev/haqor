// The temple mount as it is today, on the same ground and in the same
// cubits as Herod's temple, so the reader can move between them and see
// what was where: the walls Herod built, still standing; the Dome of the
// Rock over the rock where the holy of holies stood; the al-Aqsa mosque
// over the passage of the double gate; the golden gate walled up on the
// east; the Western Wall's plaza; the excavations at the south-west corner
// and the steps before the south gates; and the old city in Suleiman's
// walls. Places are from OpenStreetMap's outline of the Haram, each set on
// the drawn mount by its fraction along the walls (see doc/temples.md).

import 'dart:math' as math;

import 'herod_temple.dart';
import 'jerusalem.dart';
import 'scene.dart';
import 'temple_common.dart';
import 'today_city.dart';
import 'today_gates.dart';
import 'walk_model.dart';

const _top = 0.0, _foot = mountFoot;
const _px = mountX, _pzN = mountNorth, _pzS = mountSouth, _pw = mountWall;

/// The middle of the Dome of the Rock, over the rock, and the top of the
/// raised platform it stands on, four metres up.
const rockAt = V3(-78, 0, -2);
const _platform = 7.6;

/// The raised platform: x −188…88, z −192…120.
const _upperW = -188.0, _upperE = 88.0, _upperN = -192.0, _upperS = 120.0;

/// The al-Aqsa mosque: its hall from the north front to the south wall.
const _aqsaW = -134.7, _aqsaE = -25.1, _aqsaN = 309.0;

/// The golden gate's hall, against the east wall.
const _goldenX0 = 239.0, _goldenZ0 = -174.4, _goldenZ1 = -142.0;

/// The prayer plaza before the Western Wall, eight metres over the street
/// of Herod's day, and the plaza's south end.
const _wilsonW = -_px - 26, _wilsonN = _plazaN - 32;
const _plazaY = -30.0, _plazaW = todayPlazaW, _plazaN = 196.0, _plazaS = 325.0;

const _mt = ScripturePassage.matthew;

const herodTodayParts = <WalkPart>[
  WalkPart(
    id: 'haram',
    name: 'The mount today',
    hebrew: 'הַר הַבַּיִת',
    transliteration: 'har habbayit',
    text:
        'The walls round the mount are Herod’s, standing on the rock: their '
        'great drafted stones still show at the foot, with later building '
        'on top. Within, the platform he built is open, paved and planted, '
        'the Haram al-Sharif. "There shall not be left here one stone upon '
        'another" was said of the buildings of the temple (Matthew 24:1–2); '
        'the walls of the court round it stand.',
    passages: [ScripturePassage(_mt, 24, 1, 2)],
    sources: ['OpenStreetMap'],
    notStated:
        'The mount is drawn square-cornered, as in Herod’s day; its walls '
        'are not quite. What stands within is set at its fraction along '
        'them.',
  ),
  WalkPart(
    id: 'domeOfTheRock',
    name: 'The Dome of the Rock',
    hebrew: 'قبة الصخرة',
    transliteration: 'qubbat aṣ-ṣakhrah',
    text:
        'An eight-sided shrine built over the rock by the caliph Abd '
        'al-Malik, finished in AD 691, its dome about twenty metres across, '
        'gilded. Five of the seven bays on each side have window screens. '
        'Within, two rings of piers and columns go round the rock, '
        'the top of the hill. Haqor’s model of Herod’s temple stands its '
        'holy of holies on the rock’s western part.',
    passages: [ScripturePassage(ScripturePassage.chronicles2, 3, 1)],
    sources: [
      'OpenStreetMap',
      'Ritmeyer, The Quest (2006)',
      'Kenyon College, Baly Gallery A.006',
      'Enjoy Jerusalem, Qubbat al-Sakhra',
    ],
    notStated:
        'Whether the holy of holies stood on the rock: others put the '
        'altar on it, or the temple north or south of it. The tile '
        'pattern is illustrative.',
  ),
  WalkPart(
    id: 'rock',
    name: 'The rock',
    hebrew: 'אֶבֶן הַשְּׁתִיָּה',
    transliteration: 'ʾeven hashshetiyyah',
    text:
        'The top of mount Moriah, bare rock, with a cave beneath it. '
        'Solomon built "in mount Moriah, where Yahweh appeared unto David '
        'his father, in the place that David had prepared in the '
        'threshingfloor of Ornan" (2 Chronicles 3:1). The Mishnah names a '
        'stone in the holy of holies, three fingers high, the foundation '
        'stone (Yoma 5:2).',
    passages: [
      ScripturePassage(ScripturePassage.chronicles2, 3, 1),
      ScripturePassage(ScripturePassage.samuel2, 24, 18, 25),
    ],
    sources: ['Mishnah, Yoma 5:2'],
    notStated: 'Its shape: drawn as a low mound; the cave is not drawn.',
  ),
  WalkPart(
    id: 'domeOfTheChain',
    name: 'The Dome of the Chain',
    hebrew: 'قبة السلسلة',
    transliteration: 'qubbat as-silsilah',
    text:
        'A small open dome on columns, east of the Dome of the Rock, of the '
        'same age.',
    passages: [],
    sources: ['OpenStreetMap'],
  ),
  WalkPart(
    id: 'upperPlatform',
    name: 'The raised platform',
    hebrew: 'صحن الصخرة',
    transliteration: 'ṣaḥn aṣ-ṣakhrah',
    text:
        'The Dome of the Rock stands on a platform about four metres above '
        'the rest of the mount, gone up to by stairs with arcades at their '
        'heads.',
    passages: [],
    sources: ['OpenStreetMap'],
    notStated:
        'Its stairs and arcades: drawn two on the south, west and north and '
        'one on the east.',
  ),
  WalkPart(
    id: 'aqsa',
    name: 'The al-Aqsa mosque',
    hebrew: 'المسجد الأقصى',
    transliteration: 'al-masjid al-aqṣā',
    text:
        'The mosque on the south of the mount, first built about AD 705 and '
        'rebuilt after earthquakes, its present form mostly of 1035: seven '
        'aisles on arcades of columns, forty-five of them, the nave between '
        'twice as broad and higher, and before the mihrab in the south wall a '
        'dome on a drum, its mosaics gold and green. Seven doors open from '
        'its porch, and coloured glass lights it. It stands where the royal '
        'cloister stood, on Herod’s vaults; Herod’s passage from the double '
        'gate runs on under its eastern aisles.',
    passages: [],
    sources: [
      'OpenStreetMap',
      'Wikipedia, “Al-Aqsa Mosque”',
      'Madain Project, “Al-Aqsa Mosque”',
    ],
    notStated:
        'Eighty metres by fifty-five, as drawn (some give eighty-three by '
        'fifty-six); the bays between the columns, drawn even; the minbar, '
        'a copy since 2007 of Saladin’s, burnt in 1969, drawn plainly.',
  ),
  WalkPart(
    id: 'marwani',
    name: 'Solomon’s Stables, the Marwani mosque',
    hebrew: 'المصلى المرواني',
    transliteration: 'al-muṣallā al-marwānī',
    text:
        'Under the mount’s south-east corner, twelve and a half metres '
        'below it, a hall of vaults on twelve rows of piers, eighty-eight '
        'of them, some 3,750 square metres. Under the court it carries, '
        'Herod’s mount was built up on vaults here; Ritmeyer takes them '
        'for his storerooms, for the wine, flour and incense of the '
        'temple, reached from the triple gate’s passages, which the '
        'priests used, and by a stair up to a doorway in the east wall. '
        'The vaults now standing were rebuilt in the early Islamic '
        'centuries. The Crusaders kept their horses here, and named it '
        'Solomon’s Stables; the rings they tied them to are cut in the '
        'piers. Since 1996 it has been a mosque, gone down to by the great '
        'stair dug north of it in 1999.',
    passages: [],
    sources: [
      'OpenStreetMap',
      'Wikipedia, “Solomon’s Stables”',
      'Leen Ritmeyer, “Reconstructing Herod’s Temple Mount”, BAR 15:6 '
          '(1989)',
    ],
    notStated:
        'Its plan: the sources give its rows and its area, not its bays; '
        'drawn as thirteen galleries north from the south wall, each '
        'under a barrel vault, eight bays long. The triple gate’s passages '
        'and the chamber called the cradle of Jesus are not drawn.',
  ),
  WalkPart(
    id: 'womensMosque',
    name: 'The women’s mosque',
    hebrew: 'جامع النساء',
    transliteration: 'jāmiʿ an-nisāʾ',
    text:
        'A long vaulted hall against the south wall west of al-Aqsa, built '
        'by the Templars in the twelfth century and used since as a place '
        'of prayer for women; part of it holds the Islamic museum’s '
        'stores. Under it, the double gate’s western doorway and the '
        'tower against it.',
    passages: [],
    sources: ['OpenStreetMap'],
    notStated: 'Its height and front: drawn plainly.',
  ),
  WalkPart(
    id: 'islamicMuseum',
    name: 'The Islamic museum',
    hebrew: 'المتحف الإسلامي',
    transliteration: 'al-matḥaf al-islāmī',
    text:
        'In the mount’s south-west corner, in the halls of the mosque of '
        'the Maghribis and its neighbours, an L along the west and south '
        'walls; the Fakhriyya minaret rises at its corner.',
    passages: [],
    sources: ['OpenStreetMap'],
    notStated: 'Its height and front: drawn plainly.',
  ),
  WalkPart(
    id: 'mosqueOfOmar',
    name: 'The mosque of Omar',
    hebrew: 'جامع عمر',
    transliteration: 'jāmiʿ ʿumar',
    text:
        'Against al-Aqsa’s south-east, along the south wall: the halls '
        'named for the caliph Omar, who prayed here when he took the city '
        'in 638, with the prayer niche of Zechariah and the mosque of the '
        'forty martyrs beside them.',
    passages: [],
    sources: ['OpenStreetMap'],
    notStated: 'Its rooms and dome: drawn plainly.',
  ),
  WalkPart(
    id: 'alKas',
    name: 'The fountain al-Kas',
    hebrew: 'الكأس',
    transliteration: 'al-kās',
    text:
        '"The cup": a round basin between al-Aqsa and the raised '
        'platform, with seats about it, where those who pray wash first.',
    passages: [],
    sources: ['OpenStreetMap'],
    notStated: 'Its taps and the grille over it: drawn plainly.',
  ),
  WalkPart(
    id: 'domeOfYusuf',
    name: 'The Dome of Yusuf',
    hebrew: 'قبة يوسف',
    transliteration: 'qubbat yūsuf',
    text: 'A small domed shrine west of al-Aqsa, of Saladin’s day.',
    passages: [],
    sources: ['OpenStreetMap'],
  ),
  WalkPart(
    id: 'aqsaQadima',
    name: 'Al-Aqsa al-Qadima, the old passage',
    hebrew: 'الأقصى القديم',
    transliteration: 'al-aqṣā al-qadīm',
    text:
        'Herod’s passage in from the double gate, under the mosque: the '
        'hall within the gate, its four domes on a column, and beyond it the '
        'passage of two aisles, eighty-two metres long and thirteen broad, '
        'whose steps went up to the temple’s court. The gate is walled up, '
        'a mihrab in its eastern doorway, and hall and passage are a place '
        'of prayer. The western aisle and its steps were walled off; the '
        'eastern was lengthened and goes on up under the mosque, to a stair '
        'that comes out on the mount before its north front.',
    passages: [],
    sources: [
      'Madain Project, “Double Huldah Gate (al-Aqsa al-Qadimi)”',
      'Wikipedia, “The Double Gate”',
    ],
    notStated:
        'When the western aisle was closed (when the mosque was built, or '
        'about 1700: the accounts differ); the floor, raised in 1996, drawn '
        'with Herod’s steps; the stair out, its place before the front not '
        'given, drawn east of the porch.',
  ),
  WalkPart(
    id: 'goldenGate',
    name: 'The golden gate',
    hebrew: 'باب الرحمة',
    transliteration: 'bab ar-raḥmah',
    text:
        'The one gate in the east wall, its two doorways walled up without '
        'since about 1541, but open from within the mount. A broad stair '
        'goes down into a sunken court before its west front; two doors '
        'lead into a hall of two aisles running east to the walled '
        'doorways, under six shallow domes on two columns between them, '
        'with a room above under the two domes of its roof. Since 2019 '
        'the hall has been a place of prayer. Leen Ritmeyer, who measured '
        'it within in the 1970s, found two great single-stone gateposts '
        'in its east corners, in the line of the east wall, the north '
        'one’s top a course below the mount’s level: the posts of an older '
        'gate, the Mishnah’s Shushan gate (Middot 1:3), of Hezekiah’s day. '
        'The arch seen beneath it without in 1969 he takes for Herod’s '
        'stair down from it to the Miphkad gate (Nehemiah 3:31), by which '
        'the red heifer went out to the mount of Olives.',
    passages: [
      ScripturePassage(ScripturePassage.ezekiel, 44, 1, 2),
      ScripturePassage(ScripturePassage.nehemiah, 3, 31),
    ],
    sources: [
      'OpenStreetMap',
      'Mishnah, Middot 1:3',
      'Wikipedia, “Golden Gate (Jerusalem)”',
      'Leen Ritmeyer, “The Golden Gate of the Temple Mount” (2019)',
    ],
    notStated:
        'When it was built: in the sixth or seventh century. How far its '
        'floor lies below the mount, and its heights within: drawn seven '
        'cubits down, the domes fourteen above the floor. The room above '
        'is not drawn within.',
  ),
  WalkPart(
    id: 'square',
    name: 'The square of five hundred cubits',
    hebrew: 'הַר הַבַּיִת',
    transliteration: 'har habbayit',
    text:
        '"The mount of the house was five hundred cubits by five hundred" '
        '(Middot 2:1). Leen Ritmeyer traces it on the mount: the lowest '
        'step of the stair at the raised platform’s north-west, a course '
        'of old drafted stones, is its west wall, exactly five hundred '
        'cubits of 52.5 centimetres from the east wall; its north side runs '
        'along the platform’s north wall; its south-east corner is the bend '
        'in the east wall, where a column juts out, seventy-three metres '
        'north of the mount’s corner. He takes it for Hezekiah’s work. The '
        'Hasmoneans added to its south, to the straight joint in the east '
        'wall thirty-two metres from the corner, just north of the spring of '
        'an arch and a walled-up double doorway over it, where a stair went '
        'up to the vaults; Herod enlarged it on the north, west and south. '
        'The temple stood on the rock within it, with the most room on the '
        'south, then the east, then the north, the least on the west, as '
        'the Mishnah says.',
    passages: [ScripturePassage(ScripturePassage.isaiah, 2, 2, 3)],
    sources: [
      'Mishnah, Middot 2:1',
      'Leen Ritmeyer, “Locating the Original Temple Mount”, BAR 18:2 (1992)',
      'Leen Ritmeyer, The Quest (2006)',
    ],
    notStated:
        'Drawn as a low line on the paving where it runs in the open; the '
        'drawn mount is a rectangle, so the line is placed by Ritmeyer’s '
        'distances, not surveyed. Other scholars read the remains '
        'differently.',
  ),
  WalkPart(
    id: 'westernWall',
    name: 'The Western Wall',
    hebrew: 'הַכֹּתֶל הַמַּעֲרָבִי',
    transliteration: 'hakkotel hammaʿaravi',
    text:
        'The open stretch of the mount’s west wall, about sixty metres, and '
        'the plaza before it, cleared in 1967. Seven courses of Herod’s '
        'stones show above the plaza, seventeen more below it, down to the '
        'street of his day.',
    passages: [],
    sources: ['OpenStreetMap'],
    notStated: 'The plaza is drawn level.',
  ),
  WalkPart(
    id: 'wilsonsArchToday',
    name: 'Wilson’s arch',
    hebrew: 'קֶשֶׁת וִילְסוֹן',
    transliteration: 'qeshet vilson',
    text:
        'The first arch of the bridge on the west, whole, at the north end '
        'of the plaza, under the street of the chain; within it a hall of '
        'prayer.',
    passages: [],
    sources: [
      'OpenStreetMap',
      'Israel Antiquities Authority, Hadashot Arkheologiyot 131 (2019), Wilson’s Arch, report 25662',
    ],
    notStated:
        'The arch spans thirteen metres and rises seven metres above the prayer floor. The two entrances '
        'and arrangement of the ark and benches are approximate.',
  ),
  WalkPart(
    id: 'mughrabiBridge',
    name: 'The Mughrabi bridge',
    hebrew: 'גֶּשֶׁר הַמּוּגְרַבִּים',
    transliteration: 'gesher hammugrabim',
    text:
        'A wooden way up from the plaza to the Mughrabi gate, the gate into '
        'the mount for those who are not Muslims; below it, Barclay’s gate.',
    passages: [],
    sources: ['OpenStreetMap'],
  ),
  WalkPart(
    id: 'archaeologicalPark',
    name: 'The excavations at the south-west corner',
    hebrew: 'הַגַּן הָאַרְכֵאוֹלוֹגִי',
    transliteration: 'haggan haʾarkheʾologi',
    text:
        'Dug down to the street of Herod’s day since 1968, by the Davidson '
        'centre: the springing of Robinson’s arch on the wall, the foot of '
        'its pier, and on the street the great stones thrown down from the '
        'walls when the city fell in AD 70, where they landed (Matthew '
        '24:2). One of them, from the corner above, is cut "to the place of '
        'trumpeting".',
    passages: [ScripturePassage(_mt, 24, 1, 2)],
    sources: ['OpenStreetMap', 'The excavations (Mazar; Reich and Shukron)'],
    notStated: 'The fallen stones are drawn as a heap; their number is not.',
  ),
  WalkPart(
    id: 'southernSteps',
    name: 'The southern steps',
    hebrew: 'מַעֲלוֹת הַחֻלְדָּה',
    transliteration: 'maʿalot hachuldah',
    text:
        'The broad steps up to the double gate, part found and part '
        'restored, and the double and triple gates walled up in the south '
        'wall, the double gate half hidden by a tower built against it. '
        'Under al-Aqsa the double gate’s hall and passage remain.',
    passages: [],
    sources: ['The south wall and the steps (Mazar’s excavations)'],
  ),
  WalkPart(
    id: 'minarets',
    name: 'The minarets',
    hebrew: 'مآذن',
    transliteration: 'maʾādhin',
    text:
        'Four towers on the mount’s west and north sides, of the thirteenth '
        'and fourteenth centuries.',
    passages: [],
    sources: ['OpenStreetMap'],
    notStated: 'Their heights and shapes: drawn alike.',
  ),
  WalkPart(
    id: 'arcades',
    name: 'The arcades',
    hebrew: 'أروقة',
    transliteration: 'arwiqah',
    text:
        'Arcades along the mount’s west and north walls, where Herod’s '
        'cloisters stood.',
    passages: [],
    sources: ['OpenStreetMap'],
    notStated: 'Drawn as one plain run along each wall.',
  ),
  WalkPart(
    id: 'oldCity',
    name: 'The old city',
    hebrew: 'הָעִיר הָעַתִּיקָה',
    transliteration: 'haʿir haʿattiqah',
    text:
        'The old city in the walls Suleiman built in 1537–41, which meet the '
        'mount at its south and north-east: houses built close, of stone, '
        'flat-roofed or with a small dome, in four quarters about two '
        'streets that cross, as the Roman city’s did. Its ground lies '
        'well above that of Herod’s day; north of the mount it is as '
        'high as the court, and the houses stand against the walls.',
    passages: [],
    sources: ['OpenStreetMap'],
    notStated:
        'The walls are placed from OpenStreetMap; the houses are drawn in '
        'rows, and only the greatest streets are left between them. The '
        'churches and the markets are not drawn.',
  ),
  WalkPart(
    id: 'cemetery',
    name: 'The graves before the east wall',
    hebrew: 'مقبرة باب الرحمة',
    transliteration: 'maqbarat bab ar-raḥmah',
    text: 'Graves along the outside of the east wall, before the golden gate.',
    passages: [],
    sources: ['OpenStreetMap'],
  ),
  WalkPart(
    id: 'olives',
    name: 'The mount of Olives',
    hebrew: 'הַר הַזֵּיתִים',
    transliteration: 'har hazzeitim',
    text:
        'East of the mount across the Kidron, its slope toward the city '
        'covered with graves.',
    passages: [ScripturePassage(ScripturePassage.zechariah, 14, 4)],
  ),
  WalkPart(
    id: 'kidron',
    name: 'The Kidron',
    hebrew: 'נַחַל קִדְרוֹן',
    transliteration: 'nachal qidron',
    text: 'The valley between the mount and the mount of Olives.',
    passages: [ScripturePassage(_jn, 18, 1)],
  ),
  WalkPart(
    id: 'hinnom',
    name: 'The valley of the son of Hinnom',
    hebrew: 'גֵּי בֶן־הִנֹּם',
    transliteration: 'gei ven-hinnom',
    text: 'The valley west and south of the old city.',
    passages: [ScripturePassage(ScripturePassage.joshua, 15, 8)],
  ),
  WalkPart(
    id: 'cityGround',
    name: 'The ground of the city',
    hebrew: 'הָעִיר',
    transliteration: 'haʿir',
    text: 'The hills the old city stands on.',
    passages: [],
    sources: ['The ground as it is today'],
  ),
  ...todayCityParts,
  ...todayGateParts,
];

const _jn = ScripturePassage.john;

final herodTodayStations = <WalkStation>[
  WalkStation(
    title: 'The temple mount today',
    parts: ['haram', 'domeOfTheRock'],
    eye: V3(430, 330, 640),
    target: V3(-40, 0, -40),
    intro:
        'The same walls, the same place: move to "In the days of Christ" to '
        'see what stood here, from where you stand.',
  ),
  WalkStation(
    title: 'The southern steps',
    parts: ['southernSteps', 'aqsa'],
    eye: V3(-10, mountFoot + 14, 600),
    target: V3(-10, -26, 465),
  ),
  WalkStation(
    title: 'The excavations at the corner',
    parts: ['archaeologicalPark'],
    eye: V3(-296, mountFoot + 6, 345),
    target: V3(-300, -22, 440),
  ),
  WalkStation(
    title: 'The Western Wall',
    parts: ['westernWall', 'wilsonsArchToday', 'mughrabiBridge'],
    eye: V3(-400, _plazaY + 20, 290),
    target: V3(-285, -18, 230),
  ),
  WalkStation(
    title: 'Under Wilson’s arch',
    parts: ['wilsonsArchToday', 'westernWall'],
    eye: V3(-299, _plazaY + 3.24, 216),
    target: V3(-300, _plazaY + 5, 196),
  ),
  WalkStation(
    title: 'The square of five hundred cubits',
    parts: ['square'],
    eye: V3(-420, 230, 520),
    target: V3(40, 0, 70),
    intro:
        'The old mount within Herod’s, as Leen Ritmeyer traces it: from the '
        'step at the platform’s north-west to the bend in the east wall.',
  ),
  WalkStation(
    title: 'The step',
    parts: ['square'],
    eye: V3(-232, 4, -140),
    target: V3(-215, 0, -165),
  ),
  WalkStation(
    title: 'The al-Aqsa mosque',
    parts: ['aqsa'],
    eye: V3(-80, 26, 200),
    target: V3(-80, 12, 330),
  ),
  WalkStation(
    title: 'Down to Solomon’s Stables',
    parts: ['marwani'],
    eye: V3(255, 8, 246),
    target: V3(255, -20, 352),
  ),
  WalkStation(
    title: 'Solomon’s Stables',
    parts: ['marwani'],
    eye: V3(236, _stFloor + eyeHeight, 368),
    target: V3(140, _stFloor + 8, 440),
    intro:
        'The vaults under the mount’s south-east corner, now the Marwani '
        'mosque.',
  ),
  WalkStation(
    title: 'Beside al-Aqsa',
    parts: [
      'womensMosque',
      'islamicMuseum',
      'mosqueOfOmar',
      'alKas',
      'domeOfYusuf',
      'aqsa',
    ],
    eye: V3(-20, 40, 170),
    target: V3(-100, 4, 380),
    intro:
        'The fountain al-Kas before the mosque; west of it the women’s '
        'mosque and the Islamic museum, east of it the mosque of Omar.',
  ),
  WalkStation(
    title: 'Within al-Aqsa',
    parts: ['aqsa'],
    eye: V3(-80, 3.24, 318),
    target: V3(-80, 9, 460),
    intro:
        'Down the nave to the dome and the mihrab, under it Herod’s passage '
        'from the double gate.',
  ),
  WalkStation(
    title: 'Down to al-Aqsa al-Qadima',
    parts: ['aqsaQadima'],
    eye: V3(-31, 6, 280),
    target: V3(-31, -6, 312),
  ),
  WalkStation(
    title: 'The old steps under al-Aqsa',
    parts: ['aqsaQadima'],
    eye: V3(-34.5, -4.76, 318),
    target: V3(-34.5, -30, 440),
    intro:
        'Looking back down Herod’s steps in the eastern aisle, toward the '
        'double gate, whose steps went up to the court.',
  ),
  WalkStation(
    title: 'Within the double gate today',
    parts: ['aqsaQadima'],
    eye: V3(-41, -30.76, 438),
    target: V3(-36, -27, 461),
    intro:
        'The hall within the gate, its four domes on the column, the '
        'doorways walled up, a mihrab in the eastern.',
  ),
  WalkStation(
    title: 'The Dome of the Rock',
    parts: ['domeOfTheRock', 'upperPlatform', 'domeOfTheChain'],
    eye: V3(43, 31, 72),
    target: V3(-70, 30, -2),
  ),
  WalkStation(
    title: 'The rock',
    parts: ['rock'],
    eye: V3(-78, _platform + eyeHeight, 30),
    target: V3(-78, _platform + 2, -2),
    intro:
        'Here, in Herod’s day, the holy of holies: "Nothing at all was in '
        'it" (Josephus, War 5.5.5).',
  ),
  WalkStation(
    title: 'The golden gate',
    parts: ['goldenGate', 'arcades'],
    eye: V3(180, eyeHeight + 2, -120),
    target: V3(262, 8, -158),
    intro: 'Walled up without, but open from within the mount.',
  ),
  WalkStation(
    title: 'Down into the golden gate',
    parts: ['goldenGate'],
    eye: V3(188, eyeHeight + 1, -158),
    target: V3(240, -6, -158),
  ),
  WalkStation(
    title: 'Within the golden gate',
    parts: ['goldenGate'],
    eye: V3(250, _goldenFloor + eyeHeight, -156),
    target: V3(283, _goldenFloor + 4, -158.2),
    intro:
        'The two aisles under their domes, to the walled-up doorways; in '
        'the corners, the great gateposts of an older gate.',
  ),
  WalkStation(
    title: 'The golden gate from without',
    parts: ['goldenGate', 'cemetery'],
    eye: V3(380, 10, -110),
    target: V3(285, 0, -158),
  ),
  WalkStation(
    title: 'The minarets and the arcades',
    parts: ['minarets', 'arcades'],
    eye: V3(-150, 30, -300),
    target: V3(-280, 30, -440),
  ),
  WalkStation(
    title: 'The old city',
    parts: ['oldCity', 'cityGround', 'hinnom'],
    eye: V3(-1560, 330, 760),
    target: V3(-420, 0, -60),
  ),
  ...todayCityStations,
  ...todayGateStations,
  WalkStation(
    title: 'From the mount of Olives',
    parts: ['olives', 'kidron'],
    eye: V3(1238, 62, -343),
    target: V3(-75, 10, -100),
  ),
];

final herodTodayModel = HerodTodayModel._();

class HerodTodayModel extends WalkModel {
  HerodTodayModel._();

  @override
  String get id => 'herodToday';
  @override
  String get title => 'The temple mount today';
  @override
  String get indexTitle => 'The temple mount today';
  @override
  String get siteName => 'Today';
  @override
  String? get frame => 'herodMount';
  @override
  List<WalkModel> get sites => [herodModel, this];
  @override
  String get summary =>
      'The mount as it stands: Herod’s walls, the Dome of the Rock over '
      'the rock, al-Aqsa, the golden gate, the Western Wall, the '
      'excavations and the steps.';
  @override
  List<WalkPart> get parts => herodTodayParts;
  @override
  List<WalkStation> get stations => herodTodayStations;
  @override
  List<WalkLayer> get layers => HerodLayer.values;
  @override
  double get extent => 2800;
  @override
  double get ceiling => 900;
  @override
  double floorAt(double x, double z) {
    final under =
        aqsaQadimaFloor(x, z) ??
        _qadimaStairFloor(x, z) ??
        _goldenFloorAt(x, z) ??
        _stablesFloorAt(x, z);
    if (under != null) return under;
    final dug = todayDugFloor(x, z);
    if (dug != null) return dug;
    if (x.abs() <= _px && z >= _pzN && z <= _pzS) {
      if (x >= _upperW && x <= _upperE && z >= _upperN && z <= _upperS) {
        return _platform;
      }
      return _top;
    }
    if (x >= _plazaW && x < -_px && z >= _plazaN && z <= _plazaS) {
      return _plazaY;
    }
    if (x >= _wilsonW && x < -_px && z >= _wilsonN && z < _plazaN) {
      return _plazaY;
    }
    return todaySite.surface(x, z);
  }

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
    // The lamps in the city's windows are lit by night, where it is shown.
    if (!night || hidden & HerodLayer.oldCity.bit != 0) {
      mask |= 1 << herodLampLayer;
    }
    return RenderOptions(
      hiddenLayers: mask,
      highlightPart: highlightPart,
      dark: night,
      hideIndoor: !insideAqsa(eye),
      groundHides: eye.y > -1 && mask & HerodLayer.ground.bit == 0,
      landHides: mask & HerodLayer.ground.bit == 0,
    );
  }

  @override
  String get about =>
      'The temple mount as it is today, drawn on the same ground and in '
      'the same cubits as the temple of Herod: move between them with '
      '"Where it stands", and the eye stays where it is.\n\n'
      'What remains of Herod’s work is drawn where it is seen: the walls of '
      'the mount, the steps and gates on the south, the arches and gates '
      'on the west, the street at the south-west corner with the stones '
      'thrown down in AD 70. The buildings on the mount are placed from '
      'OpenStreetMap and drawn plainly.\n\n'
      'Tap a part to see what it is.';
}

// --- Building ---------------------------------------------------------------

Mesh _build(WalkModel model) {
  final b = MeshBuilder();
  void part(String id, HerodLayer layer, void Function() build) {
    b.scoped(() {
      b.part = model.partIndex(id);
      b.layer = layer.index;
      build();
    });
  }

  b.scoped(() {
    b.layer = HerodLayer.ground.index;
    todaySite.land(
      b,
      (land) => switch (land) {
        Land.olives => model.partIndex('olives'),
        Land.kidron => model.partIndex('kidron'),
        Land.hinnom => model.partIndex('hinnom'),
        _ => model.partIndex('cityGround'),
      },
      // Between the houses the ground is trodden bare.
      trodden: todayTrodden,
    );
  });
  part('olives', HerodLayer.ground, () {
    todaySite.olives(
      b,
      const (500, -1500, 1150, 900),
      spacing: 90,
      keep: .3,
      where: (l) => l == Land.olives,
    );
    _graves(
      b,
      const (330.0, -700.0, 720.0, 300.0),
      seed: 3,
      spacing: 14,
      where: (l) => l == Land.olives,
    );
  });
  part('cemetery', HerodLayer.ground, () {
    _graves(b, const (155.0, -230.0, 175.0, 240.0), seed: 5, spacing: 8);
  });
  part('haram', HerodLayer.ground, () => _paving(b));
  part('haram', HerodLayer.mount, () => _walls(b));
  part('southernSteps', HerodLayer.below, () => _south(b));
  part('archaeologicalPark', HerodLayer.below, () => _park(b));
  part('square', HerodLayer.excavations, () => _square(b));
  part('westernWall', HerodLayer.excavations, () => _plaza(b));
  part('wilsonsArchToday', HerodLayer.excavations, () => _wilson(b));
  part('mughrabiBridge', HerodLayer.excavations, () => _bridge(b));
  part('upperPlatform', HerodLayer.esplanade, () => _upper(b));
  part('arcades', HerodLayer.esplanade, () => _arcades(b));
  part('haram', HerodLayer.esplanade, () => _trees(b));
  part('domeOfTheRock', HerodLayer.shrines, () => _domeOfTheRock(b));
  part('rock', HerodLayer.shrines, () => _rock(b));
  part('domeOfTheChain', HerodLayer.shrines, () => _domeOfTheChain(b));
  part('aqsa', HerodLayer.shrines, () => _aqsa(b));
  part('aqsaQadima', HerodLayer.mount, () => _qadima(b));
  part('marwani', HerodLayer.shrines, () => _stables(b));
  part('womensMosque', HerodLayer.shrines, () => _womensMosque(b));
  part('islamicMuseum', HerodLayer.shrines, () => _islamicMuseum(b));
  part('mosqueOfOmar', HerodLayer.shrines, () => _mosqueOfOmar(b));
  part('alKas', HerodLayer.esplanade, () => _alKas(b));
  part('domeOfYusuf', HerodLayer.esplanade, () => _domeOfYusuf(b));
  part('goldenGate', HerodLayer.mount, () => _goldenGate(b));
  part('minarets', HerodLayer.shrines, () => _minarets(b));
  addTodayCity(b, part);
  addTodayGates(b, part);
  return b.build();
}

/// Graves, small white slabs, over [within] (metres X0, Z0, X1, Z1) about
/// [spacing] metres apart, where [where] says.
void _graves(
  MeshBuilder b,
  (double, double, double, double) within, {
  required int seed,
  double spacing = 10,
  bool Function(Land)? where,
}) {
  final (x0, z0, x1, z1) = within;
  final rnd = math.Random(seed);
  b
    ..tex = Tex.solid
    ..color = 0xFFEDE9E0;
  for (var mx = x0; mx < x1; mx += spacing) {
    for (var mz = z0; mz < z1; mz += spacing) {
      final jx = mx + rnd.nextDouble() * spacing * .6;
      final jz = mz + rnd.nextDouble() * spacing * .6;
      final (x, z) = todaySite.model(jx, jz);
      if (where != null && !where(todaySite.landOf(x, z))) continue;
      if (todaySite.held(x, z) && where != null) continue;
      final y = todaySite.surface(x, z);
      b.box(
        V3(x - 1.8, y - .5, z - .9),
        V3(x + 1.8, y + 1.2, z + .9),
        open: {'bottom'},
        cell: 6,
      );
    }
  }
}

void _paving(MeshBuilder b) {
  b
    ..ground = true
    ..tex = Tex.paving
    ..color = 0xFFEDE6D6;
  b.rect(
    V3.up,
    const V3(-_px + _pw, _top, _pzN + _pw),
    const V3(_px - _pw, _top, _pzS - _pw),
    cell: 22,
    holes: const [
      (V3(_stairX0, _top, _stairN), V3(_stairX1, _top, _aqsaN)),
      // The golden gate's sunken court and stair, and its hall.
      (V3(_gStairX0, _top, _gCourtN), V3(_goldenX0, _top, _gCourtS)),
      (V3(_gIn0, _top, _gInN), V3(_gIn1, _top, _gInS)),
      // The stair down to Solomon's Stables.
      (V3(_stStairX0, _top, _stStairN), V3(_stStairX1, _top, _stWall)),
      // Under al-Aqsa, its carpets.
      (
        V3(_aqsaW + _aqsaWall, _top, _aqsaN + _aqsaWall),
        V3(_aqsaE - _aqsaWall, _top, _pzS - _pw - .3),
      ),
    ],
    depth: 0,
  );
}

/// The walls of the mount: Herod's great stones to about the court's
/// level, later building above, to a parapet six cubits over the platform.
void _walls(MeshBuilder b) {
  const top = 6.0, herodTop = -14.0;
  void face(
    V3 n,
    V3 lo,
    V3 hi, {
    List<(V3, V3)> hidden = const [],
    List<(V3, V3)> blocked = const [],
  }) {
    b.scoped(() {
      b
        ..tex = Tex.herodian
        ..color = 0xFFE9E0CC;
      // Gates walled up in Herod's courses are cut out of the face and
      // filled flush, so their stones sort as the wall's own.
      final flush = [
        for (final g in blocked)
          if (g.$2.y <= herodTop) g,
      ];
      b.rect(
        n,
        lo,
        V3(hi.x, herodTop, hi.z),
        cell: 10,
        holes: [...flush, ...hidden],
        depth: 0,
      );
      b
        ..tex = Tex.ashlar
        ..color = 0xFFDCD2BE;
      b.rect(n, V3(lo.x, herodTop, lo.z), hi, cell: 6);
      // Gates walled up: their stones a shade apart.
      b
        ..tex = Tex.ashlar
        ..color = 0xFFCFC3AA;
      for (final (a, c) in blocked) {
        final o = flush.contains((a, c)) ? V3.zero : n * .1;
        b.rect(n, a + o, c + o, cell: 4);
      }
    });
  }

  face(
    const V3(0, 0, 1),
    const V3(-_px, _foot, _pzS),
    const V3(_px, top, _pzS),
    blocked: southDoorways,
  );
  face(
    const V3(0, 0, -1),
    const V3(-_px, _foot, _pzN),
    const V3(_px, top, _pzN),
  );
  face(
    const V3(-1, 0, 0),
    const V3(-_px, _foot, _pzN),
    const V3(-_px, top, _wilsonN),
  );
  // Omit masonry behind the vault so it cannot sort in front of the soffit.
  face(
    const V3(-1, 0, 0),
    const V3(-_px, _foot, _wilsonN),
    const V3(-_px, top, _plazaN),
    hidden: [
      (
        const V3(-_px, _plazaY + 3, _wilsonN),
        const V3(-_px, herodTop, _plazaN),
      ),
    ],
  );
  face(
    const V3(-1, 0, 0),
    const V3(-_px, _foot, _plazaN),
    const V3(-_px, top, _pzS),
    blocked: [
      // Barclay's gate, under the Mughrabi gate.
      (const V3(-_px, -45, 294.6), const V3(-_px, -22.5, 305.3)),
    ],
  );
  face(
    const V3(1, 0, 0),
    const V3(_px, _foot, _pzN),
    const V3(_px, top, _pzS),
    blocked: eastArchDoorways,
  );
  // The parapet's inner faces and its top.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFDCD2BE;
  // Al-Aqsa stands against the south one.
  b.rect(
    const V3(0, 0, -1),
    const V3(-_px, 0, _pzS - _pw),
    const V3(_px, top, _pzS - _pw),
    cell: 6,
    holes: const [(V3(_aqsaW, 0, _pzS - _pw), V3(_aqsaE, top, _pzS - _pw))],
    depth: 0,
  );
  for (final (n, lo, hi) in const [
    (V3(0, 0, 1), V3(-_px, 0, _pzN + _pw), V3(_px, top, _pzN + _pw)),
    (V3(1, 0, 0), V3(-_px + _pw, 0, _pzN), V3(-_px + _pw, top, _pzS)),
  ]) {
    b.rect(n, lo, hi, cell: 6);
  }
  // The east one gives way to the golden gate's hall.
  b.rect(
    const V3(-1, 0, 0),
    const V3(_px - _pw, 0, _pzN),
    const V3(_px - _pw, top, _pzS),
    cell: 6,
    holes: const [(V3(_px - _pw, 0, _goldenZ0), V3(_px - _pw, top, _goldenZ1))],
    depth: 0,
  );
  for (final (lo, hi) in const [
    (V3(-_px, top, _pzS - _pw), V3(_px, top, _pzS)),
    (V3(-_px, top, _pzN), V3(_px, top, _pzN + _pw)),
    (V3(-_px, top, _pzN + _pw), V3(-_px + _pw, top, _pzS - _pw)),
    (V3(_px - _pw, top, _pzN + _pw), V3(_px, top, _pzS - _pw)),
  ]) {
    b.rect(V3.up, lo, hi, cell: 10);
  }
}

/// The steps before the south gates, and the tower built against the
/// double gate's western half.
void _south(MeshBuilder b) {
  addSouthSteps(b);
  b
    ..tex = Tex.ashlar
    ..color = 0xFFD8CCB2;
  block(
    b,
    const V3(-66, _foot, _pzS),
    const V3(-41, 2, _pzS + 14),
    open: {'-z'},
    cell: 6,
  );
}

/// The excavated corner: Herod's street at the foot of the walls, the
/// springing of Robinson's arch and the foot of its pier, the stones thrown
/// down in AD 70, and the Davidson centre.
void _park(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = 0xFFE3DAC6
    ..ground = true;
  const y = _foot + .05;
  b.rect(V3.up, const V3(-305, y, 300), const V3(-_px, y, 525), cell: 6);
  b.rect(V3.up, const V3(-305, y, 512), const V3(-60, y, 525), cell: 6);
  b.ground = false;
  b
    ..tex = Tex.herodian
    ..color = 0xFFE9E0CC;
  // The springing: three courses standing out from the wall.
  block(
    b,
    const V3(-_px - 2.5, -27, robinsonZ0),
    const V3(-_px, -20, robinsonZ1),
    open: {'+x'},
    cell: 6,
  );
  // The pier's foot.
  block(
    b,
    const V3(-320.5, _foot, robinsonZ0),
    const V3(-313.6, _foot + 5, robinsonZ1),
    cell: 6,
  );
  // The fallen stones, in a heap along the street.
  final rnd = math.Random(70);
  for (var i = 0; i < 90; i++) {
    final z = 360 + rnd.nextDouble() * 110;
    final x = -_px - 2 - rnd.nextDouble() * 16 * rnd.nextDouble();
    final l = 3 + rnd.nextDouble() * 6, h = 1.6 + rnd.nextDouble() * 1.4;
    final w = 2 + rnd.nextDouble() * 2;
    final yy = _foot + (rnd.nextDouble() < .3 ? h : 0);
    b.scoped(() {
      b.yaw = rnd.nextDouble() * math.pi;
      b.origin = V3(x, yy, z);
      b.box(V3(-l / 2, 0, -w / 2), V3(l / 2, h, w / 2), cell: 6);
    });
  }
  // The Davidson centre.
  b
    ..tex = Tex.solid
    ..color = 0xFFB9B4AA;
  todaySite.groundedBox(
    b,
    const V3(-335, 0, 594),
    const V3(38, 0, 0),
    const V3(0, 0, 23),
    _foot + 10,
  );
}

/// The prayer plaza before the Western Wall.
void _plaza(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = 0xFFF1EBDD;
  block(
    b,
    const V3(_plazaW, _foot, _plazaN),
    const V3(-_px, _plazaY, _plazaS),
    open: {'+x'},
    cell: 8,
  );
  // The partition between the men's part and the women's.
  b.color = 0xFFC9BFA8;
  block(
    b,
    const V3(-312, _plazaY, 250),
    const V3(-_px, _plazaY + 2.5, 251),
    cell: 4,
  );
  // The part before the wall, set off by a low wall.
  block(
    b,
    const V3(-313, _plazaY, _plazaN),
    const V3(-312, _plazaY + 1.6, 292),
    cell: 4,
  );
}

/// Wilson's arch at the plaza's north end, under the street of the chain.
void _wilson(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFDCD2BE;
  const w = _wilsonW, n = _wilsonN, s = _plazaN, f = _plazaY;
  const r = 13.0, cx = w + r, spring = f + 3, rise = 11.0, inside = s - 2;
  // Leave the mount's own masonry exposed along the east side.
  block(
    b,
    const V3(-460, _foot, 144),
    const V3(-_px, 4, s),
    open: {'+x', '+z'},
    cell: 8,
  );
  const front = V3(0, 0, 1);
  // Recessed windows in the upper storeys facing the plaza.
  b.rect(
    front,
    const V3(-460, f + 15, s),
    const V3(-_px, 4, s),
    cell: 4,
    holes: [
      for (final x in [-311.0, -301.0, -291.0])
        for (final y in [f + 18, f + 25])
          (V3(x - 1, y, s), V3(x + 1, y + 3.6, s)),
    ],
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF363534;
      b.quad(a + dv, a + du + dv, a + du, a, normal: front);
    }),
  );
  // Two low passages through the plaza façade lead to the larger
  // bridge vault. Each opening has its own rise and stone surround.
  const doors = [(-306.0, 3.6, 3.9), (-295.0, 5.0, 6.0)];
  const sill = f + .7;
  for (final (z, sign) in const [(s, 1.0), (inside, -1.0)]) {
    b.rect(
      V3(0, 0, sign),
      V3(-460, _foot, z),
      V3(-_px, f + 15, z),
      holes: [
        for (final (x, radius, h) in doors)
          (V3(x - radius, f, z), V3(x + radius, f + h + 1, z)),
      ],
      depth: 0,
      cell: 4,
    );
  }
  for (final (x, radius, h) in doors) {
    b
      ..tex = Tex.ashlar
      ..color = 0xFFAF9A79;
    for (final d in [-1.0, 1.0]) {
      final side = x + d * radius;
      b.rect(V3(-d, 0, 0), V3(side, f, inside), V3(side, sill, s));
    }
    const segments = 14;
    V3 at(int k, double z) {
      final t = math.pi * k / segments;
      return V3(x + radius * math.cos(t), sill + (h - .7) * math.sin(t), z);
    }

    for (var k = 0; k < segments; k++) {
      final a = at(k, s),
          c = at(k + 1, s),
          u = at(k, inside),
          v = at(k + 1, inside);
      final t = math.pi * (k + .5) / segments;
      b
        ..tex = Tex.ashlar
        ..color = 0xFF998568;
      b.quad(
        u,
        v,
        c,
        a,
        normal: V3(-(h - .7) * math.cos(t), -radius * math.sin(t), 0).unit,
      );
      final top = f + h + 1;
      b.quad(
        v,
        V3(v.x, top, inside),
        V3(u.x, top, inside),
        u,
        normal: const V3(0, 0, -1),
      );
      const lift = V3(0, .9, 0);
      b.color = 0xFFDCD2BE;
      b.quad(
        a + lift,
        V3(a.x, top, s),
        V3(c.x, top, s),
        c + lift,
        normal: front,
      );
      b
        ..tex = Tex.solid
        ..color = k.isEven ? 0xFFC1A981 : 0xFFD2BC97;
      b.quad(a, a + lift, c + lift, c, normal: front);
    }
  }
  b
    ..tex = Tex.ashlar
    ..color = 0xFFDCD2BE;
  block(
    b,
    const V3(-302.4, f, s),
    const V3(-300, f + 16, s + 2),
    open: {'-z'},
    cell: 2,
  );
  b.color = 0xFF776B59;
  b.rect(const V3(1, 0, 0), const V3(w, f, n), const V3(w, spring, inside));
  b.rect(front, const V3(w, f, n), const V3(-_px, spring + rise, n));

  // The excavated vault spans 13 m and runs 15 m north from the entrances.
  const count = 24;
  V3 edge(int i, double z) {
    final t = math.pi * i / count;
    return V3(cx + r * math.cos(t), spring + rise * math.sin(t), z);
  }

  for (var i = 0; i < count; i++) {
    final t = math.pi * (i + .5) / count;
    b.color = 0xFF99886A;
    for (var z = n; z < inside; z += 3) {
      b.quad(
        edge(i, z),
        edge(i + 1, z),
        edge(i + 1, z + 3),
        edge(i, z + 3),
        normal: V3(-rise * math.cos(t), -r * math.sin(t), 0).unit,
      );
    }
  }
  b
    ..tex = Tex.paving
    ..color = 0xFF877D6C;
  b.rect(V3.up, const V3(w, f, n), const V3(-_px, f, s));

  // Leave a clear aisle from the plaza between the east-facing benches.
  b
    ..tex = Tex.wood
    ..color = 0xFF795034;
  for (final z in [178.0, 185.4]) {
    block(b, V3(-288, f, z), V3(-286, f + 6, z + .6), cell: 1);
  }
  block(b, const V3(-288, f, 178.6), const V3(-286, f + .5, 185.4), cell: 1);
  block(
    b,
    const V3(-288.4, f + 6, 177.6),
    const V3(-286, f + 6.5, 186.4),
    cell: 1,
  );
  for (final x in [-309.0, -303.0, -292.0]) {
    for (final z in [168.0, 176.0, 184.0]) {
      block(b, V3(x, f, z), V3(x + 1, f + .9, z + 5));
      block(b, V3(x, f + .9, z), V3(x + .18, f + 1.7, z + 5));
    }
  }
  b
    ..tex = Tex.solid
    ..color = 0xFF293751;
  const west = V3(-1, 0, 0);
  b.rect(
    west,
    const V3(-287.8, f + .5, 178.6),
    const V3(-287.8, f + 5, 185.4),
    cell: 1,
  );
  b.color = 0xFFD5AC58;
  b.rect(
    west,
    const V3(-287.8, f + 5, 178.6),
    const V3(-287.8, f + 6, 185.4),
    cell: 1,
  );
}

/// The wooden way from the plaza's south end up to the Mughrabi gate.
void _bridge(MeshBuilder b) {
  const path = [
    (-391.0, 425.0),
    (-374.6, 329.3),
    (-370.1, 313.0),
    (-343.3, 298.5),
    (-332.0, 293.4),
    (-311.3, 292.8),
    (-294.4, 292.2),
    (-293.9, 312.7),
    (-285.0, 313.5),
  ];
  var total = 0.0;
  final lengths = <double>[0];
  for (var i = 1; i < path.length; i++) {
    final dx = path[i].$1 - path[i - 1].$1, dz = path[i].$2 - path[i - 1].$2;
    total += math.sqrt(dx * dx + dz * dz);
    lengths.add(total);
  }
  double yAt(double s) => -34 + 34 * s / total;
  b
    ..tex = Tex.wood
    ..color = 0xFF8A6A4A
    ..doubleSided = true;
  for (var i = 1; i < path.length; i++) {
    final a = V3(path[i - 1].$1, yAt(lengths[i - 1]), path[i - 1].$2);
    final c = V3(path[i].$1, yAt(lengths[i]), path[i].$2);
    final d = c - a;
    final side = V3(-d.z, 0, d.x).unit * 3;
    // The deck, the sides, and the roof.
    b.quad(a - side, a + side, c + side, c - side, normal: V3.up);
    for (final s in [-1.0, 1.0]) {
      final o = side * s;
      b.quad(
        a + o,
        c + o,
        c + o + const V3(0, 6, 0),
        a + o + const V3(0, 6, 0),
        normal: o.unit,
      );
    }
    b.quad(
      a - side + const V3(0, 6.5, 0),
      a + side + const V3(0, 6.5, 0),
      c + side + const V3(0, 6.5, 0),
      c - side + const V3(0, 6.5, 0),
      normal: V3.up,
    );
    // Its posts.
    final ground = a.z > _plazaN && a.z < _plazaS && a.x < -_px
        ? _plazaY
        : _foot;
    for (final s in [-1.0, 1.0]) {
      final p = a + side * s;
      b.box(
        V3(p.x - .4, ground, p.z - .4),
        V3(p.x + .4, p.y, p.z + .4),
        open: {'top', 'bottom'},
        cell: 6,
      );
    }
  }
}

/// The raised platform round the Dome of the Rock, its stairs, and the
/// arcades at their heads.
void _upper(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE4DCCB;
  block(
    b,
    const V3(_upperW, 0, _upperN),
    const V3(_upperE, _platform, _upperS),
    open: {'top'},
    cell: 8,
  );
  b
    ..ground = true
    ..tex = Tex.paving
    ..color = 0xFFF3EEE2;
  b.rect(
    V3.up,
    const V3(_upperW, _platform, _upperN),
    const V3(_upperE, _platform, _upperS),
    cell: 16,
  );
  b.ground = false;
  final steps = (_platform / .5).round();
  // (foot's middle, the way up, breadth)
  const flights = [
    (V3(-120, 0, _upperS + 15.2), V3(0, 0, -1), 24.0),
    (V3(-30, 0, _upperS + 15.2), V3(0, 0, -1), 24.0),
    (V3(_upperW - 15.2, 0, -100), V3(1, 0, 0), 20.0),
    (V3(_upperW - 15.2, 0, 60), V3(1, 0, 0), 20.0),
    (V3(-120, 0, _upperN - 15.2), V3(0, 0, 1), 20.0),
    (V3(-10, 0, _upperN - 15.2), V3(0, 0, 1), 20.0),
    (V3(_upperE + 15.2, 0, -60), V3(-1, 0, 0), 20.0),
  ];
  for (final (foot, dir, width) in flights) {
    b
      ..tex = Tex.ashlar
      ..color = 0xFFE4DCCB;
    stairs(b, foot, dir, width, steps, run: 15.2 / steps);
    // The arcade at its head: four arches on slender piers.
    final head = foot + dir * 15.2 + const V3(0, _platform, 0);
    final across = dir.cross(V3.up).unit;
    b.color = 0xFFF0EADC;
    for (var i = 0; i <= 4; i++) {
      final p = head + across * (-width / 2 + width * i / 4) + dir * 1;
      b.cylinder(p, p + const V3(0, 9, 0), .55, segments: 8);
    }
    final a = head + across * (-width / 2) + dir * .4;
    final c = head + across * (width / 2) + dir * 1.6;
    b.box(
      V3(math.min(a.x, c.x), _platform + 9, math.min(a.z, c.z)),
      V3(math.max(a.x, c.x), _platform + 11.5, math.max(a.z, c.z)),
      cell: 4,
    );
  }
}

/// The arcades along the west and north walls.
void _arcades(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE0D7C4;
  const depth = 10.0, height = 12.0;
  // West, from the north wall to the Mughrabi gate.
  for (var z = _pzN + _pw; z < 290; z += 8) {
    final x = -_px + _pw + depth;
    b.box(V3(x - 1.2, 0, z), V3(x, height - 2, z + 1.2), open: {'bottom'});
  }
  b.box(
    const V3(-_px + _pw, height - 2, _pzN + _pw),
    const V3(-_px + _pw + depth, height, 290),
    cell: 8,
  );
  // North, the whole breadth.
  for (var x = -_px + _pw + depth; x < _px - _pw; x += 8) {
    final z = _pzN + _pw + depth;
    b.box(V3(x, 0, z - 1.2), V3(x + 1.2, height - 2, z), open: {'bottom'});
  }
  b.box(
    const V3(-_px + _pw, height - 2, _pzN + _pw),
    const V3(_px - _pw, height, _pzN + _pw + depth),
    cell: 8,
  );
}

/// Trees over the open ground of the mount: olives and cypresses, most of
/// them in the north and east.
void _trees(MeshBuilder b) {
  final rnd = math.Random(19);
  b.scoped(() {
    // [todaySite.olive] stands a tree on the ground at the walls' foot; it
    // is raised to the platform.
    b.origin = const V3(0, -_foot, 0);
    for (var i = 0; i < 260; i++) {
      final x = -250 + rnd.nextDouble() * 520;
      final z = -420 + rnd.nextDouble() * 860;
      final upper =
          x > _upperW - 25 &&
          x < _upperE + 25 &&
          z > _upperN - 25 &&
          z < _upperS + 25;
      final aqsa = x > _aqsaW - 12 && x < _aqsaE + 12 && z > _aqsaN - 25;
      final north = z < -250, east = x > 120;
      if (upper || aqsa) continue;
      if (!north && !east && rnd.nextDouble() < .75) continue;
      todaySite.olive(b, x, z, size: 9 + rnd.nextDouble() * 5);
    }
  });
}

/// The Dome of the Rock: eight sides, two rings within about the rock, the
/// drum and the gilded dome.
void _domeOfTheRock(MeshBuilder b) => b.scoped(() {
  b.origin = rockAt + const V3(0, _platform, 0);
  const r = 51.3, wallTop = 21.0, drumR = 21.0, drumTop = 38.0;
  final corners = [
    for (var i = 0; i < 8; i++)
      V3(
        r * math.cos((i + .5) * math.pi / 4),
        0,
        r * math.sin((i + .5) * math.pi / 4),
      ),
  ];
  // The outer walls: marble below, tiles above, a door in the middle of
  // the four facing the quarters.
  b.doubleSided = true;
  for (var i = 0; i < 8; i++) {
    final a = corners[i], c = corners[(i + 1) % 8];
    final mid = (a + c) * .5;
    final n = V3(mid.x, 0, mid.z).unit;
    // The faces toward the quarters are the odd ones.
    final door = i.isOdd;
    // Below the windows, marble; the door's gap in it.
    b
      ..tex = Tex.marble
      ..color = 0xFFEDEAE3;
    final along = c - a;
    final len = along.length;
    final u = along * (1 / len);
    void panel(double s0, double s1, double y0, double y1) {
      final p = a + u * s0, q = a + u * s1;
      b.quad(
        p + V3(0, y0, 0),
        q + V3(0, y0, 0),
        q + V3(0, y1, 0),
        p + V3(0, y1, 0),
        normal: n,
      );
    }

    if (door) {
      panel(0, len / 2 - 4, 0, 10);
      panel(len / 2 + 4, len, 0, 10);
      panel(len / 2 - 4, len / 2 + 4, 8, 10);
    } else {
      panel(0, len, 0, 10);
    }
    // Paint the windows into the wall to keep them from sorting behind it.
    b.color = 0xFFFFFFFF;
    for (var k = 0; k < 7; k++) {
      b.tex = k == 0 || k == 6 ? Tex.blindBay : Tex.tiledBay;
      panel(len * k / 7, len * (k + 1) / 7, wallTop, 10);
    }
    b.tex = Tex.solid;
    // The parapet.
    b.color = 0xFF2F64A8;
    panel(0, len, wallTop, wallTop + 1.5);
    // The sloping roof to the drum.
    b.color = 0xFF8C929B;
    final da = V3(a.x, 0, a.z).unit * drumR, dc = V3(c.x, 0, c.z).unit * drumR;
    b.quad(
      a + const V3(0, wallTop, 0),
      c + const V3(0, wallTop, 0),
      dc + const V3(0, wallTop + 4, 0),
      da + const V3(0, wallTop + 4, 0),
      normal: (n + V3.up * 2).unit,
    );
  }
  // The porches before the four doors.
  b
    ..tex = Tex.marble
    ..color = 0xFFEDEAE3;
  for (var i = 1; i < 8; i += 2) {
    final mid = (corners[i] + corners[(i + 1) % 8]) * .5;
    final n = V3(mid.x, 0, mid.z).unit, s = n.cross(V3.up);
    for (final k in [-1.0, 1.0]) {
      final p = mid + n * 5 + s * (k * 5);
      b.cylinder(p, p + const V3(0, 11, 0), .6, segments: 8);
    }
    final lo = mid + s * -6, hi = mid + n * 6 + s * 6;
    b.box(
      V3(math.min(lo.x, hi.x), 11, math.min(lo.z, hi.z)),
      V3(math.max(lo.x, hi.x), 12.5, math.max(lo.z, hi.z)),
      cell: 4,
    );
  }
  // Within: the octagonal arcade and the round one about the rock.
  b.color = 0xFFE6E0D4;
  // Eight corner piers with two columns on each straight side.
  for (var i = 0; i < 8; i++) {
    final a = corners[i].unit * 35, c = corners[(i + 1) % 8].unit * 35;
    for (var j = 0; j < 3; j++) {
      final p = lerp3(a, c, j / 3);
      b.cylinder(p, p + const V3(0, 14, 0), j == 0 ? 1.6 : .9, segments: 8);
    }
  }
  for (var i = 0; i < 16; i++) {
    final t = (i + .5) * math.pi * 2 / 16;
    final p = V3(math.cos(t), 0, math.sin(t)) * drumR;
    b.cylinder(
      p,
      p + const V3(0, wallTop + 4, 0),
      i % 4 == 0 ? 2 : 1,
      segments: 8,
    );
  }
  b
    ..tex = Tex.paving
    ..color = 0xFFE8E2D4;
  b.annulus(const V3(0, .02, 0), drumR, r, segments: 8);
  // The drum, its windows, and the dome.
  // Wrap each screen over two facets so the drum meets the dome exactly.
  b
    ..tex = Tex.tiledBay
    ..color = 0xFFFFFFFF;
  V3 rim(int k) {
    final t = k * math.pi / 16;
    return V3(math.cos(t), 0, math.sin(t)) * drumR;
  }

  for (var k = 0; k < 32; k++) {
    final a = rim(k), c = rim(k + 1), n = (a + c).unit;
    final u = k.isEven ? 0.0 : .5;
    const top = V3(0, drumTop, 0), bottom = V3(0, wallTop + 4, 0);
    b.tri(
      a + top,
      c + top,
      c + bottom,
      normal: n,
      ua: (u, 0),
      ub: (u + .5, 0),
      uc: (u + .5, 1),
    );
    b.tri(
      a + top,
      c + bottom,
      a + bottom,
      normal: n,
      ua: (u, 0),
      ub: (u + .5, 1),
      uc: (u, 1),
    );
  }
  b
    ..tex = Tex.goldPlates
    ..color = 0xFFF2C24A;
  const rings = 10, segs = 32;
  V3 dome(int i, int j) {
    final phi = math.pi / 2 * j / rings;
    final t = math.pi * 2 * i / segs;
    // Pointed a little toward its top.
    final rr = drumR * math.cos(phi) * (1 - .06 * math.sin(phi));
    return V3(
      rr * math.cos(t),
      drumTop + drumR * 1.15 * math.sin(phi),
      rr * math.sin(t),
    );
  }

  for (var i = 0; i < segs; i++) {
    for (var j = 0; j < rings; j++) {
      final a = dome(i, j), c = dome(i + 1, j + 1);
      final n = ((a + c) * .5 - const V3(0, drumTop, 0)).unit;
      b.quad(a, dome(i + 1, j), c, dome(i, j + 1), normal: n);
    }
  }
  b.cylinder(
    V3(0, drumTop + drumR * 1.15, 0),
    V3(0, drumTop + drumR * 1.15 + 5, 0),
    .5,
    segments: 6,
  );
});

/// The rock within the dome, the hill's top.
void _rock(MeshBuilder b) {
  b
    ..tex = Tex.rock
    ..color = 0xFFC8BCA4;
  // Its top where the holy of holies' floor was, three fingers below.
  b.sphere(const V3(-78, houseFloor - 6, -2), 15, segments: 14, squash: .4);
  // The rail round it.
  b
    ..tex = Tex.wood
    ..color = 0xFF6B4E32;
  for (var i = 0; i < 24; i++) {
    final t0 = i * math.pi * 2 / 24, t1 = (i + 1) * math.pi * 2 / 24;
    final a = V3(-78 + 17 * math.cos(t0), _platform, -2 + 17 * math.sin(t0));
    final c = V3(-78 + 17 * math.cos(t1), _platform, -2 + 17 * math.sin(t1));
    b.scoped(() {
      b.doubleSided = true;
      b.quad(a, c, c + const V3(0, 1.4, 0), a + const V3(0, 1.4, 0));
    });
  }
}

/// The Dome of the Chain: an open dome on columns, east of the Dome of the
/// Rock.
void _domeOfTheChain(MeshBuilder b) => b.scoped(() {
  b.origin = const V3(2.6, _platform, -4.3);
  b
    ..tex = Tex.marble
    ..color = 0xFFECE7DC;
  for (var i = 0; i < 11; i++) {
    final t = i * math.pi * 2 / 11;
    final p = V3(math.cos(t), 0, math.sin(t)) * 12;
    b.cylinder(p, p + const V3(0, 9, 0), .55, segments: 8);
  }
  for (var i = 0; i < 6; i++) {
    final t = i * math.pi * 2 / 6;
    final p = V3(math.cos(t), 0, math.sin(t)) * 5;
    b.cylinder(p, p + const V3(0, 11, 0), .55, segments: 8);
  }
  b
    ..tex = Tex.solid
    ..color = 0xFF8C929B
    ..doubleSided = true;
  b.annulus(const V3(0, 9.5, 0), 0, 13, segments: 11);
  b.cylinder(
    const V3(0, 9.5, 0),
    const V3(0, 13, 0),
    6,
    segments: 6,
    caps: false,
  );
  b.sphere(const V3(0, 13, 0), 6, segments: 12, squash: 1);
});

/// The al-Aqsa mosque: seven aisles to the south wall on arcades of
/// columns, the nave between them twice as broad and higher under a
/// painted ceiling, and before the mihrab a dome on a drum; a porch of
/// seven arches on the north, a door behind each.
void _aqsa(MeshBuilder b) {
  const x0 = _aqsaW, x1 = _aqsaE, z0 = _aqsaN, z1 = _pzS - _pw;
  const xa = x0 + _aqsaWall, xb = x1 - _aqsaWall, za = z0 + _aqsaWall;
  // The inner face of the south wall, a little before the mount's.
  const zb = z1 - .3;
  const mid = (x0 + x1) / 2, naveW = mid - _aqsaUnit, naveE = mid + _aqsaUnit;
  const eaves = 20.0, naveEaves = 30.0, ridge = 36.0;
  // The dome's bay, square, before the mihrab.
  const bayN = z1 - 2 * _aqsaUnit, domeZ = z1 - _aqsaUnit;
  const domeR = 11.0, drumTop = 38.0;
  final doorways = [
    for (var i = 0; i < 7; i++) (x0 + 13 + i * 12.8, x0 + 20 + i * 12.8),
  ];

  // Without: the walls, the aisles' roofs, the nave's clerestory and its
  // gable, and the dome's bay roofed flat under the drum.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE3DACA;
  b.rect(
    const V3(0, 0, -1),
    const V3(x0, 0, z0),
    const V3(x1, eaves, z0),
    cell: 8,
    holes: [for (final (d0, d1) in doorways) (V3(d0, 0, z0), V3(d1, 9, z0))],
    depth: _aqsaWall,
    through: true,
  );
  b
    ..rect(
      const V3(-1, 0, 0),
      const V3(x0, 0, z0),
      const V3(x0, eaves, z1),
      cell: 8,
    )
    ..rect(
      const V3(1, 0, 0),
      const V3(x1, 0, z0),
      const V3(x1, eaves, z1),
      cell: 8,
    )
    ..rect(
      const V3(0, 0, 1),
      const V3(x0, 6, z1),
      const V3(x1, eaves, z1),
      cell: 8,
    )
    ..rect(V3.up, const V3(x0, eaves, z0), const V3(naveW, eaves, z1), cell: 10)
    ..rect(V3.up, const V3(naveE, eaves, z0), const V3(x1, eaves, z1), cell: 10)
    ..rect(
      const V3(-1, 0, 0),
      const V3(naveW - .6, eaves, z0),
      const V3(naveW - .6, naveEaves, z1),
      cell: 8,
    )
    ..rect(
      const V3(1, 0, 0),
      const V3(naveE + .6, eaves, z0),
      const V3(naveE + .6, naveEaves, z1),
      cell: 8,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(naveW, eaves, z0),
      const V3(naveE, naveEaves, z0),
      cell: 8,
    )
    ..rect(
      const V3(0, 0, 1),
      const V3(naveW, eaves, z1),
      const V3(naveE, naveEaves, z1),
      cell: 8,
    )
    ..rect(
      V3.up,
      const V3(naveW, naveEaves, bayN),
      const V3(naveE, naveEaves, z1),
      cell: 10,
    );
  b
    ..tex = Tex.solid
    ..color = 0xFF8C929B;
  for (final s in [-1.0, 1.0]) {
    b.quad(
      V3(mid + s * _aqsaUnit, naveEaves, z0),
      V3(mid + s * _aqsaUnit, naveEaves, bayN),
      const V3(mid, ridge, bayN),
      const V3(mid, ridge, z0),
      normal: V3(s * (ridge - naveEaves), _aqsaUnit, 0).unit,
    );
  }
  for (final (z, n) in const [(z0, -1.0), (bayN, 1.0)]) {
    b.tri(
      V3(mid - n * _aqsaUnit, naveEaves, z),
      V3(mid + n * _aqsaUnit, naveEaves, z),
      V3(mid, ridge, z),
      normal: V3(0, 0, n),
    );
  }
  // The drum and the dome, lead over it.
  b
    ..tex = Tex.solid
    ..color = 0xFFDAD2C2;
  b.cylinder(
    const V3(mid, naveEaves, domeZ),
    const V3(mid, drumTop, domeZ),
    domeR + .5,
    segments: 24,
    caps: false,
  );
  b.color = 0xFF9CA3AD;
  V3 lead(int i, int j) {
    final phi = math.pi / 2 * j / 8, t = math.pi * 2 * i / 24;
    const r = domeR + .5;
    return V3(
      mid + r * math.cos(phi) * math.cos(t),
      drumTop + r * .9 * math.sin(phi),
      domeZ + r * math.cos(phi) * math.sin(t),
    );
  }

  for (var i = 0; i < 24; i++) {
    for (var j = 0; j < 8; j++) {
      final a = lead(i, j), c = lead(i + 1, j + 1);
      final n = ((a + c) * .5 - const V3(mid, drumTop, domeZ)).unit;
      b.quad(a, lead(i + 1, j), c, lead(i, j + 1), normal: n);
    }
  }

  // The porch of seven arches on the north: its walls two thick, the
  // arches open through them, its inner faces and its ceiling.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE9E1D1;
  const px0 = x0 + 10, px1 = x1 - 10, pz = z0 - 12, pt = 2.0;
  final arches = [
    for (final (d0, d1) in doorways) (V3(d0, 0, pz), V3(d1, 10, pz)),
  ];
  block(
    b,
    const V3(px0, 0, pz),
    const V3(px1, 15, z0),
    open: {'+z', '-z'},
    cell: 6,
  );
  b.rect(
    const V3(0, 0, -1),
    const V3(px0, 0, pz),
    const V3(px1, 15, pz),
    cell: 6,
    holes: arches,
    depth: pt,
    through: true,
  );
  b
    ..rect(
      const V3(0, 0, 1),
      const V3(px0 + pt, 0, pz + pt),
      const V3(px1 - pt, 13, pz + pt),
      cell: 6,
      holes: [
        for (final (a, c) in arches)
          (V3(a.x, 0, pz + pt), V3(c.x, c.y, pz + pt)),
      ],
      depth: 0,
    )
    ..rect(
      const V3(1, 0, 0),
      const V3(px0 + pt, 0, pz + pt),
      const V3(px0 + pt, 13, z0),
      cell: 6,
    )
    ..rect(
      const V3(-1, 0, 0),
      const V3(px1 - pt, 0, pz + pt),
      const V3(px1 - pt, 13, z0),
      cell: 6,
    )
    ..rect(
      const V3(0, -1, 0),
      const V3(px0 + pt, 13, pz + pt),
      const V3(px1 - pt, 13, z0),
      cell: 6,
    );

  // Within: the walls' inner faces, whitewashed, their windows and the
  // mihrab set in openings left in them.
  final sideWindows = [
    for (var z = za + 8; z < zb - 4; z += 12) (z - 1.2, z + 1.2),
  ];
  final southWindows = [
    for (var x = xa + _aqsaUnit / 2; x < xb; x += _aqsaUnit) (x - 1.2, x + 1.2),
  ];
  const niche = V3(mid, 0, zb);
  b
    ..tex = Tex.ashlar
    ..color = 0xFFF1ECE2;
  b.rect(
    const V3(0, 0, 1),
    const V3(xa, 0, za),
    const V3(xb, _aqsaCeiling, za),
    cell: 6,
    holes: [for (final (d0, d1) in doorways) (V3(d0, 0, za), V3(d1, 9, za))],
    depth: 0,
  );
  b
    ..rect(
      const V3(1, 0, 0),
      const V3(xa, 0, za),
      const V3(xa, _aqsaCeiling, zb),
      cell: 6,
      holes: [
        for (final (a, c) in sideWindows) (V3(xa, 11, a), V3(xa, 15.5, c)),
      ],
      depth: 0,
    )
    ..rect(
      const V3(-1, 0, 0),
      const V3(xb, 0, za),
      const V3(xb, _aqsaCeiling, zb),
      cell: 6,
      holes: [
        for (final (a, c) in sideWindows) (V3(xb, 11, a), V3(xb, 15.5, c)),
      ],
      depth: 0,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(xa, 0, zb),
      const V3(xb, _aqsaCeiling, zb),
      cell: 6,
      holes: [
        for (final (a, c) in southWindows) (V3(a, 11, zb), V3(c, 15.5, zb)),
        mihrabHole(niche, 5, 10),
      ],
      depth: 0,
    )
    ..rect(
      const V3(0, 0, 1),
      const V3(naveW, _aqsaCeiling, za),
      const V3(naveE, _naveCeiling, za),
      cell: 6,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(naveW, _aqsaCeiling, zb),
      const V3(naveE, _naveCeiling, zb),
      cell: 6,
    );
  // The carpets, the floor in place of the paving, hiding what lies under.
  b.scoped(() {
    b
      ..tex = Tex.carpet
      ..color = 0xFFFFFFFF
      ..ground = true;
    b.rect(V3.up, const V3(xa, 0, za), const V3(xb, 0, zb), cell: 9);
  });
  // The ceilings: the aisles' of wood, the nave's painted.
  b
    ..tex = Tex.wood
    ..color = 0xFF9A7652;
  b
    ..rect(
      const V3(0, -1, 0),
      const V3(xa, _aqsaCeiling, za),
      const V3(naveW, _aqsaCeiling, zb),
      cell: 4,
    )
    ..rect(
      const V3(0, -1, 0),
      const V3(naveE, _aqsaCeiling, za),
      const V3(xb, _aqsaCeiling, zb),
      cell: 4,
    );
  b
    ..tex = Tex.coffer
    ..color = 0xFFC9A970;
  b.rect(
    const V3(0, -1, 0),
    const V3(naveW, _naveCeiling, za),
    const V3(naveE, _naveCeiling, bayN),
    cell: 8,
  );
  // The dome's bay: from its square to the drum's round, the drum, and the
  // dome within, their mosaics gold and green.
  b
    ..tex = Tex.goldPlates
    ..color = 0xFFCBB46A;
  const segs = 32;
  V3 square(double t) {
    final c = math.cos(t), s = math.sin(t);
    final k = _aqsaUnit / math.max(c.abs(), s.abs());
    return V3(mid + c * k, _naveCeiling, domeZ + s * k);
  }

  V3 round(double t) =>
      V3(mid + math.cos(t) * domeR, _naveCeiling, domeZ + math.sin(t) * domeR);
  for (var i = 0; i < segs; i++) {
    final t0 = math.pi * 2 * i / segs, t1 = math.pi * 2 * (i + 1) / segs;
    b.quad(
      square(t0),
      round(t0),
      round(t1),
      square(t1),
      normal: const V3(0, -1, 0),
    );
  }
  b.cylinder(
    const V3(mid, _naveCeiling, domeZ),
    const V3(mid, drumTop, domeZ),
    domeR,
    segments: 24,
    caps: false,
    inward: true,
  );
  b.color = 0xFFB8A35C;
  const rings = 8;
  V3 dome(int i, int j) {
    final phi = math.pi / 2 * j / rings, t = math.pi * 2 * i / 24;
    return V3(
      mid + domeR * math.cos(phi) * math.cos(t),
      drumTop + domeR * .9 * math.sin(phi),
      domeZ + domeR * math.cos(phi) * math.sin(t),
    );
  }

  for (var i = 0; i < 24; i++) {
    for (var j = 0; j < rings; j++) {
      final a = dome(i, j), c = dome(i + 1, j + 1);
      final n = (const V3(mid, drumTop, domeZ) - (a + c) * .5).unit;
      b.quad(a, dome(i, j + 1), c, dome(i + 1, j), normal: n);
    }
  }
  // The drum's windows, and the walls', of coloured glass, the light
  // through them.
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..emissive = true;
    const glass = [0xFF3E7CC0, 0xFFC0463E, 0xFF4E9A5A, 0xFFE0B04A];
    for (var k = 0; k < 12; k++) {
      final t = (k + .5) * math.pi * 2 / 12;
      final n = V3(math.cos(t), 0, math.sin(t));
      final p = const V3(mid, 0, domeZ) + n * (domeR - .1);
      final s = n.cross(V3.up) * 1.2;
      b.color = glass[k % glass.length];
      b.quad(
        p + s + const V3(0, 31, 0),
        p - s + const V3(0, 31, 0),
        p - s + const V3(0, 36, 0),
        p + s + const V3(0, 36, 0),
        normal: -n,
      );
    }
    var k = 0;
    for (final (a, c) in sideWindows) {
      for (final (x, n) in const [(xa, 1.0), (xb, -1.0)]) {
        b.color = glass[k++ % glass.length];
        b.rect(V3(n, 0, 0), V3(x, 11, a), V3(x, 15.5, c), cell: 5);
      }
    }
    for (final (a, c) in southWindows) {
      b.color = glass[k++ % glass.length];
      b.rect(const V3(0, 0, -1), V3(a, 11, zb), V3(c, 15.5, zb), cell: 5);
    }
  });

  // The arcades: six rows of columns north and south, the nave's two
  // stopping at the dome's bay and rising above the aisles' ceilings. They
  // are drawn only from within, where nothing without sorts against them.
  b.indoor = true;
  for (var k = 1; k < 8; k++) {
    if (k == 4) continue;
    final x = xa + k * _aqsaUnit;
    final nave = k == 3 || k == 5;
    final end = nave ? bayN : zb;
    final top = nave ? _naveCeiling : _aqsaCeiling;
    final bays = math.max(1, ((end - za) / 11).round());
    final edges = [for (var i = 0; i <= bays; i++) za + (end - za) * i / bays];
    _arcadeRow(b, x, edges, top);
    if (nave) _arcadeRow(b, x, [bayN, zb], top, pier: 1.6);
  }
  b.indoor = false;
  // The mihrab, and the minbar west of it, its stair rising south.
  mihrab(b, niche, 5, 10);
  b
    ..tex = Tex.wood
    ..color = 0xFF7A5634;
  stairs(b, const V3(mid - 7, 0, zb - 14), const V3(0, 0, 1), 2.4, 12, run: .8);
  b.box(
    const V3(mid - 8.2, 0, zb - 4.4),
    const V3(mid - 5.8, 6, zb - 1),
    cell: 3,
  );
  for (final dx in [-8.0, -6.0]) {
    for (final dz in [-4.2, -1.2]) {
      final p = V3(mid + dx, 6, zb + dz);
      b.cylinder(p, p + const V3(0, 4, 0), .15, segments: 6);
    }
  }
  b.cylinder(
    const V3(mid - 7, 10, zb - 2.7),
    const V3(mid - 7, 13, zb - 2.7),
    1.8,
    r2: .1,
    segments: 8,
  );
}

/// The mosque's wall, and its aisles' breadth: seven aisles to its eighty
/// metres by fifty-five, the nave twice the others.
const _aqsaWall = 2.5, _aqsaUnit = (_aqsaE - _aqsaW - 2 * _aqsaWall) / 8;
const _aqsaCeiling = 18.0, _naveCeiling = 28.0;

/// A row of arches along z at [x], on columns at [edges] (the first and
/// last standing against the walls), the wall over them to [top].
void _arcadeRow(
  MeshBuilder b,
  double x,
  List<double> edges,
  double top, {
  double pier = .7,
}) => b.scoped(() {
  const spring = 9.8;
  b
    ..tex = Tex.marble
    ..color = 0xFFF2EEE6;
  for (final (i, z) in edges.indexed) {
    if (i == 0 || i == edges.length - 1) continue;
    if (pier > 1) {
      b.box(
        V3(x - pier, 0, z - pier),
        V3(x + pier, spring, z + pier),
        open: {'bottom'},
      );
    } else {
      b.cylinder(V3(x, 0, z), V3(x, spring - .8, z), pier, segments: 10);
      b.box(V3(x - .9, spring - .8, z - .9), V3(x + .9, spring, z + .9));
    }
  }
  if (pier > 1) {
    for (final z in [edges.first, edges.last]) {
      b.box(
        V3(x - pier, 0, z - pier),
        V3(x + pier, spring, z + pier),
        open: {'bottom'},
      );
    }
  }
  b
    ..tex = Tex.ashlar
    ..color = 0xFFF1ECE2
    ..doubleSided = true;
  for (var i = 0; i + 1 < edges.length; i++) {
    final z0 = edges[i], z1 = edges[i + 1];
    // Broad bays' arches flattened to keep under the aisles' ceilings.
    final c = (z0 + z1) / 2, r = (z1 - z0) / 2 - .9;
    final rise = math.min(r, _aqsaCeiling - spring - .5);
    double arch(double z) {
      final d = (z - c) / r;
      return spring + rise * math.sqrt(math.max(0, 1 - d * d));
    }

    const segs = 12;
    for (var k = 0; k < segs; k++) {
      final za = z0 + (z1 - z0) * k / segs,
          zb = z0 + (z1 - z0) * (k + 1) / segs;
      b.quad(
        V3(x, arch(za), za),
        V3(x, arch(zb), zb),
        V3(x, top, zb),
        V3(x, top, za),
        normal: const V3(1, 0, 0),
      );
    }
  }
});

/// The stair down to al-Aqsa al-Qadima before the mosque's north front,
/// east of its porch.
const _stairX0 = -34.0, _stairX1 = -28.0, _stairN = _aqsaN - 18;

void _qadima(MeshBuilder b) {
  buildAqsaQadima(b, stair: (_stairX0 + 41, _stairX1 + 41));
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE6DDCB;
  stairs(
    b,
    const V3((_stairX0 + _stairX1) / 2, aqsaQadimaTop, aqsaQadimaEndZ),
    const V3(0, 0, -1),
    _stairX1 - _stairX0,
    18,
    rise: -aqsaQadimaTop / 18,
    sides: false,
    end: false,
  );
  b
    ..rect(
      const V3(1, 0, 0),
      const V3(_stairX0, aqsaQadimaTop, _stairN),
      const V3(_stairX0, 0, _aqsaN),
      cell: 4,
    )
    ..rect(
      const V3(-1, 0, 0),
      const V3(_stairX1, aqsaQadimaTop, _stairN),
      const V3(_stairX1, 0, _aqsaN),
      cell: 4,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(_stairX0, -1.5, _aqsaN),
      const V3(_stairX1, 0, _aqsaN),
      cell: 4,
    );
  // A low wall round it on the mount.
  block(
    b,
    const V3(_stairX0 - .8, 0, _stairN),
    const V3(_stairX0, 1.5, _aqsaN),
    cell: 4,
  );
  block(
    b,
    const V3(_stairX1, 0, _stairN),
    const V3(_stairX1 + .8, 1.5, _aqsaN),
    cell: 4,
  );
}

/// The floor of al-Aqsa al-Qadima's stair at ([x], [z]), if it is there.
double? _qadimaStairFloor(double x, double z) {
  if (x < _stairX0 || x > _stairX1 || z < _stairN || z > _aqsaN) return null;
  final step = math.min(18, (_aqsaN - z).floor() + 1);
  return aqsaQadimaTop * (1 - step / 18);
}

/// The golden gate's hall: within, below the mount's level, two aisles
/// running east to its two walled-up doorways under six shallow domes, on
/// two columns between them; the two great gateposts in its east corners;
/// gone down to from the west by a broad stair into a sunken court. Above,
/// a room under the two domes of its roof. Without, its front stands out
/// from the wall, its two arches walled up.
const _goldenFloor = -7.0;
const _gIn0 = 245.5, _gIn1 = 283.0, _gInN = -168.2, _gInS = -148.2;
const _gMid = (_gInN + _gInS) / 2;

/// The sunken court before its west front, and the stair down into it.
const _gCourtX0 = 215.0, _gStairX0 = 194.0, _gCourtN = -166.0;
const _gCourtS = -150.5;

/// The floor within the golden gate, its sunken court or its stair, at
/// ([x], [z]), if it is there.
double? _goldenFloorAt(double x, double z) {
  if (x >= _gIn0 && x <= _gIn1 && z >= _gInN && z <= _gInS) {
    return _goldenFloor;
  }
  if (z < _gCourtN || z > _gCourtS || x < _gStairX0 || x > _gIn0) {
    return null;
  }
  // The west doorways, through the wall.
  if (x >= _gCourtX0) return _goldenFloor;
  final run = (_gCourtX0 - _gStairX0) / 14;
  final step = math.min(14, ((_gCourtX0 - x) / run).floor() + 1);
  return _goldenFloor - _goldenFloor * step / 14;
}

void _goldenGate(MeshBuilder b) {
  const f = _goldenFloor, spring = f + 8, eaves = f + 12, crown = f + 14.5;
  const bay = (_gIn1 - _gIn0) / 3;
  final aisles = [(_gInN + _gMid) / 2, (_gMid + _gInS) / 2];
  // Without: the house above the mount, its roof's two domes.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE0D6C2;
  block(
    b,
    const V3(_goldenX0, 0, _goldenZ0),
    const V3(_px, 14, _goldenZ1),
    open: {'+x'},
    cell: 6,
  );
  b
    ..tex = Tex.solid
    ..color = 0xFF9CA3AD;
  for (final z in [_gMid - 8, _gMid + 8]) {
    final c = V3((_goldenX0 + _px - _pw) / 2, 14, z);
    b.cylinder(c, c + const V3(0, 2, 0), 6.5, segments: 16, caps: false);
    b.sphere(c + const V3(0, 2, 0), 6.5, segments: 14, squash: .6);
  }
  // The sunken court and its stair, walled round, a low wall on the mount.
  b
    ..tex = Tex.paving
    ..color = 0xFFE8E0CE;
  b.rect(
    V3.up,
    const V3(_gCourtX0, f, _gCourtN),
    const V3(_goldenX0, f, _gCourtS),
    cell: 8,
  );
  b.tex = Tex.ashlar;
  stairs(
    b,
    const V3(_gCourtX0, f, (_gCourtN + _gCourtS) / 2),
    const V3(-1, 0, 0),
    _gCourtS - _gCourtN,
    14,
    rise: -f / 14,
    run: (_gCourtX0 - _gStairX0) / 14,
    sides: false,
    end: false,
  );
  b
    ..color = 0xFFE0D6C2
    ..rect(
      const V3(0, 0, 1),
      const V3(_gStairX0, f, _gCourtN),
      const V3(_goldenX0, 0, _gCourtN),
      cell: 6,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(_gStairX0, f, _gCourtS),
      const V3(_goldenX0, 0, _gCourtS),
      cell: 6,
    );
  for (final (z0, z1) in const [
    (_gCourtN - .8, _gCourtN),
    (_gCourtS, _gCourtS + .8),
  ]) {
    block(b, V3(_gStairX0, 0, z0), V3(_goldenX0, 1.5, z1), cell: 6);
  }
  // Its west front below the mount, a doorway into each aisle, lined
  // through the wall.
  final doors = [
    for (final z in aisles)
      (V3(_goldenX0, f, z - 2.25), V3(_goldenX0, f + 7, z + 2.25)),
  ];
  b.rect(
    const V3(-1, 0, 0),
    const V3(_goldenX0, f, _gCourtN),
    const V3(_goldenX0, 0, _gCourtS),
    cell: 6,
    holes: doors,
    depth: _gIn0 - _goldenX0,
    through: true,
  );

  // Within: the floor, carpeted for prayer, and the walls' inner faces.
  b
    ..tex = Tex.carpet
    ..color = 0xFFFFFFFF;
  b.rect(V3.up, const V3(_gIn0, f, _gInN), const V3(_gIn1, f, _gInS), cell: 9);
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE6DDCB;
  b
    ..rect(
      const V3(1, 0, 0),
      const V3(_gIn0, f, _gInN),
      const V3(_gIn0, eaves, _gInS),
      cell: 5,
      holes: [
        for (final (a, c) in doors) (V3(_gIn0, a.y, a.z), V3(_gIn0, c.y, c.z)),
      ],
      depth: 0,
    )
    ..rect(
      const V3(0, 0, 1),
      const V3(_gIn0, f, _gInN),
      const V3(_gIn1, eaves, _gInN),
      cell: 5,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(_gIn0, f, _gInS),
      const V3(_gIn1, eaves, _gInS),
      cell: 5,
    );
  // The east wall within: the two doorways' arches, walled up, their
  // carved friezes round them.
  const ri = 3.7, ro = 4.7, archSpring = f + 5.8, holeTop = archSpring + ro + 1;
  b.rect(
    const V3(-1, 0, 0),
    const V3(_gIn1, f, _gInN),
    const V3(_gIn1, eaves, _gInS),
    cell: 5,
    holes: [
      for (final z in aisles)
        (V3(_gIn1, f, z - ro - .5), V3(_gIn1, holeTop, z + ro + .5)),
    ],
    depth: 0,
  );
  for (final c in aisles) {
    const strips = 14, w = 2 * (ro + .5);
    for (var k = 0; k < strips; k++) {
      final z0 = c - ro - .5 + w * k / strips;
      final z1 = c - ro - .5 + w * (k + 1) / strips;
      double arc(double r, double z) {
        final d = z - c;
        return d.abs() >= r
            ? archSpring
            : archSpring + math.sqrt(r * r - d * d);
      }

      void piece(double ya0, double ya1, double yb0, double yb1, int color) {
        if (ya1 - ya0 < 1e-6 && yb1 - yb0 < 1e-6) return;
        b
          ..color = color
          ..quad(
            V3(_gIn1, ya0, z1),
            V3(_gIn1, ya1, z1),
            V3(_gIn1, yb1, z0),
            V3(_gIn1, yb0, z0),
            normal: const V3(-1, 0, 0),
          );
      }

      final mid = ((z0 + z1) / 2 - c).abs();
      final i0 = arc(ri, z0), i1 = arc(ri, z1);
      final o0 = arc(ro, z0), o1 = arc(ro, z1);
      if (mid < ri) {
        // The walling up, the frieze, the wall above.
        piece(f, i1, f, i0, 0xFFD3C7AE);
        piece(i1, o1, i0, o0, 0xFFC9B48A);
        piece(o1, holeTop, o0, holeTop, 0xFFE6DDCB);
      } else if (mid < ro) {
        piece(f, archSpring, f, archSpring, 0xFFC9B48A);
        piece(archSpring, o1, archSpring, o0, 0xFFC9B48A);
        piece(o1, holeTop, o0, holeTop, 0xFFE6DDCB);
      } else {
        piece(f, holeTop, f, holeTop, 0xFFE6DDCB);
      }
    }
  }
  // The two gateposts, single great stones, in the east corners, in the
  // line of the east wall: the north one's top a course under the mount's
  // level, the south one's a course lower (Ritmeyer).
  b
    ..tex = Tex.herodian
    ..color = 0xFFD9CDB2;
  block(
    b,
    const V3(_gIn1 - 2.2, f, _gInN),
    const V3(_gIn1, -1.5, _gInN + 2.6),
    cell: 6,
  );
  block(
    b,
    const V3(_gIn1 - 2.2, f, _gInS - 2.6),
    const V3(_gIn1, -3, _gInS),
    cell: 6,
  );
  // The columns between the aisles and the pilasters at the ends.
  b
    ..tex = Tex.marble
    ..color = 0xFFEDE7DA;
  for (var i = 1; i < 3; i++) {
    final x = _gIn0 + i * bay;
    b.cylinder(V3(x, f, _gMid), V3(x, spring - .8, _gMid), .8, segments: 12);
    b.box(
      V3(x - 1.1, spring - .8, _gMid - 1.1),
      V3(x + 1.1, spring, _gMid + 1.1),
    );
  }
  for (final (x0, x1) in const [(_gIn0, _gIn0 + 1), (_gIn1 - 1, _gIn1)]) {
    block(b, V3(x0, f, _gMid - .9), V3(x1, spring, _gMid + .9), cell: 4);
  }
  // The arches: along between the aisles, and across each aisle at the
  // columns, flattened to keep under the domes.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE6DDCB
    ..doubleSided = true;
  void archWall(V3 a, V3 c) {
    final along = c - a, span = along.length, u = along * (1 / span);
    final r = span / 2 - .6, rise = math.min(r, eaves - spring - .4);
    const segs = 12;
    double y(double s) {
      final d = (s - span / 2) / r;
      return d.abs() >= 1 ? spring : spring + rise * math.sqrt(1 - d * d);
    }

    for (var k = 0; k < segs; k++) {
      final s0 = span * k / segs, s1 = span * (k + 1) / segs;
      b.quad(
        a + u * s0 + V3(0, y(s0), 0),
        a + u * s1 + V3(0, y(s1), 0),
        a + u * s1 + const V3(0, eaves, 0),
        a + u * s0 + const V3(0, eaves, 0),
      );
    }
  }

  for (var i = 0; i < 3; i++) {
    archWall(
      V3(_gIn0 + i * bay, 0, _gMid),
      V3(_gIn0 + (i + 1) * bay, 0, _gMid),
    );
  }
  for (var i = 1; i < 3; i++) {
    final x = _gIn0 + i * bay;
    archWall(V3(x, 0, _gInN), V3(x, 0, _gMid));
    archWall(V3(x, 0, _gMid), V3(x, 0, _gInS));
  }
  // The six domes, shallow, one over each bay of each aisle.
  b.color = 0xFFEAE2D2;
  const g = 6;
  for (var i = 0; i < 3; i++) {
    for (final (z0, z1) in const [(_gInN, _gMid), (_gMid, _gInS)]) {
      final x0 = _gIn0 + i * bay;
      V3 at(int p, int q) {
        final u = p / g * 2 - 1, v = q / g * 2 - 1;
        return V3(
          x0 + bay * p / g,
          eaves + (crown - eaves) * (1 - u * u) * (1 - v * v),
          z0 + (z1 - z0) * q / g,
        );
      }

      for (var p = 0; p < g; p++) {
        for (var q = 0; q < g; q++) {
          b.quad(
            at(p, q),
            at(p + 1, q),
            at(p + 1, q + 1),
            at(p, q + 1),
            normal: const V3(0, -1, 0),
          );
        }
      }
    }
  }
  b.doubleSided = false;

  // Without: the gate's front stands out from the wall, its two arches
  // walled up.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFDCD2BE;
  block(
    b,
    const V3(_px, _foot, _goldenZ0 + 1),
    const V3(_px + 3, 16, _goldenZ1 - 1),
    open: {'-x'},
    cell: 6,
  );
  b.color = 0xFFC7BB9F;
  for (final z in aisles) {
    const segs = 8;
    for (var k = 0; k < segs; k++) {
      final ta = math.pi * k / segs, tc = math.pi * (k + 1) / segs;
      final za = z + 6 * math.cos(ta), zc = z + 6 * math.cos(tc);
      final ya = 6 + 6 * math.sin(ta), yc = 6 + 6 * math.sin(tc);
      b.quad(
        V3(_px + 3.1, -6, za),
        V3(_px + 3.1, -6, zc),
        V3(_px + 3.1, yc, zc),
        V3(_px + 3.1, ya, za),
        normal: const V3(1, 0, 0),
      );
    }
  }
}

/// The four minarets: at the south-west, by the gate of the chain, at the
/// north-west corner, and by the gate of the tribes.
void _minarets(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE2D8C4;
  for (final (x, z) in const [
    (-244.0, 423.0),
    (-276.0, 104.0),
    (-274.0, -436.0),
    (180.0, -436.0),
  ]) {
    b.box(V3(x - 3, 0, z - 3), V3(x + 3, 50, z + 3), open: {'bottom'}, cell: 6);
    b.box(V3(x - 4.5, 50, z - 4.5), V3(x + 4.5, 51.5, z + 4.5), cell: 6);
    b.cylinder(V3(x, 51.5, z), V3(x, 62, z), 2.4, segments: 8);
    b.color = 0xFF9CA3AD;
    b.sphere(V3(x, 62, z), 2.6, segments: 8);
    b.color = 0xFFE2D8C4;
  }
}

/// The square of five hundred cubits as Ritmeyer traces it: a low line on
/// the paving and the platform where it runs in the open, the step at the
/// platform's north-west, the column at the bend, and the seam.
void _square(MeshBuilder b) {
  b
    ..tex = Tex.paving
    ..color = 0xFFB9A989;
  void line(V3 a, V3 c) => block(
    b,
    V3(math.min(a.x, c.x) - .5, a.y, math.min(a.z, c.z) - .5),
    V3(math.max(a.x, c.x) + .5, a.y + .3, math.max(a.z, c.z) + .5),
    cell: 10,
  );
  // West, south from the step.
  line(const V3(squareW, _top, squareN + 24), const V3(squareW, _top, squareS));
  // North: on the paving, over the platform, on to the golden gate's hall.
  line(const V3(squareW, _top, squareN), const V3(_upperW, _top, squareN));
  line(
    const V3(_upperW, _platform, squareN),
    const V3(_upperE, _platform, squareN),
  );
  line(const V3(_upperE, _top, squareN), const V3(_goldenX0, _top, squareN));
  // South, either side of al-Aqsa.
  line(const V3(squareW, _top, squareS), const V3(_aqsaW, _top, squareS));
  line(const V3(_aqsaE, _top, squareS), const V3(_stStairX0, _top, squareS));
  line(const V3(_stStairX1, _top, squareS), const V3(_px - _pw, _top, squareS));
  // The step: drafted stones with their bosses, at the north-west corner.
  b
    ..tex = Tex.herodian
    ..color = 0xFFE4DAC4;
  block(
    b,
    const V3(squareW - 2, _top, squareN),
    const V3(squareW + 2, _top + .8, squareN + 24),
    cell: 4,
  );
  // The column at the bend, jutting from the wall's top courses.
  b
    ..tex = Tex.marble
    ..color = 0xFFE9E4D8;
  b.cylinder(
    const V3(_px, 2, squareS),
    const V3(_px + 5, 2, squareS),
    .7,
    segments: 10,
  );
  eastSeam(b, _top);
  eastArchRemains(b);
}

/// A plain building from [lo] to [hi], its roof flat, with [doors] and
/// [windows] (rectangles on its faces, keyed as [block]'s) set dark into it.
void _house(
  MeshBuilder b,
  V3 lo,
  V3 hi, {
  Map<String, List<(V3, V3)>> openings = const {},
  int color = 0xFFE1D7C3,
}) {
  b
    ..tex = Tex.ashlar
    ..color = color;
  block(
    b,
    lo,
    hi,
    holes: openings,
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF4E463B;
      b.quad(a + dv, a + du + dv, a + du, a, normal: du.cross(dv).unit);
    }),
    cell: 6,
  );
}

/// The doors and windows along a face at [z] looking north, from [x0] to
/// [x1]: a door every [every] cubits, windows over and between.
List<(V3, V3)> _northFront(double x0, double x1, double z, double every) => [
  for (var x = x0 + every / 2; x < x1 - 3; x += every) ...[
    (V3(x - 2, 0, z), V3(x + 2, 8, z)),
    (V3(x - 1.2, 11, z), V3(x + 1.2, 14, z)),
  ],
];

/// Beside al-Aqsa, from OpenStreetMap: on the west along the south wall the
/// women's mosque, the Templars' hall; in the south-west corner the Islamic
/// museum, in the mosque of the Maghribis; on the east the mosque of Omar;
/// before the mosque the fountain al-Kas; and the Dome of Yusuf.
void _womensMosque(MeshBuilder b) {
  const x0 = -211.9, x1 = _aqsaW, z0 = 426.3, z1 = _pzS - _pw;
  _house(
    b,
    const V3(x0, 0, z0),
    const V3(x1, 18, z1),
    openings: {'-z': _northFront(x0, x1, z0, 13)},
  );
}

void _islamicMuseum(MeshBuilder b) {
  // The west wing along the wall, the corner, and the south range.
  _house(
    b,
    const V3(-271, 0, 325),
    const V3(-238.5, 18, 411),
    openings: {
      '+x': [
        for (var z = 335.0; z < 405; z += 14) ...[
          (V3(-238.5, 0, z - 2), V3(-238.5, 8, z + 2)),
          (V3(-238.5, 11, z - 1.2), V3(-238.5, 14, z + 1.2)),
        ],
      ],
    },
  );
  _house(b, const V3(-284, 0, 411), const V3(-238.5, 18, 426.5));
  _house(
    b,
    const V3(-284.6 + _pw, 0, 426.5),
    const V3(-211.9, 18, _pzS - _pw),
    openings: {'-z': _northFront(-238.5, -211.9, 426.5, 13)},
  );
}

void _mosqueOfOmar(MeshBuilder b) {
  const z1 = _pzS - _pw;
  _house(
    b,
    const V3(_aqsaE, 0, 413.6),
    const V3(-13.7, 16, z1),
    openings: {'-z': _northFront(_aqsaE, -13.7, 413.6, 11.4)},
  );
  _house(b, const V3(-13.7, 0, 425.7), const V3(-5.5, 16, z1));
  _house(
    b,
    const V3(-5.5, 0, 444),
    const V3(29.5, 14, z1),
    openings: {'-z': _northFront(-5.5, 29.5, 444, 11.6)},
  );
  b
    ..tex = Tex.solid
    ..color = 0xFF9CA3AD;
  b.cylinder(
    const V3(12, 14, 452.5),
    const V3(12, 16, 452.5),
    5,
    caps: false,
    segments: 14,
  );
  b.sphere(const V3(12, 16, 452.5), 5, segments: 14, squash: .6);
}

void _alKas(MeshBuilder b) {
  const c = V3(-76, 0, 226);
  // Stone seats round it for those who wash, then the basin.
  b
    ..tex = Tex.marble
    ..color = 0xFFE9E3D6;
  for (var i = 0; i < 16; i++) {
    final t = i * math.pi * 2 / 16;
    final p = c + V3(math.cos(t), 0, math.sin(t)) * 7.5;
    b.cylinder(p, p + const V3(0, .9, 0), .45, segments: 6);
  }
  b.cylinder(c, c + const V3(0, 1.4, 0), 5, segments: 24, caps: false);
  b.annulus(c + const V3(0, 1.4, 0), 4.4, 5, segments: 24);
  b.cylinder(
    c + const V3(0, 1, 0),
    c + const V3(0, 1.4, 0),
    4.4,
    segments: 24,
    caps: false,
    inward: true,
  );
  b
    ..tex = Tex.solid
    ..color = TempleColor.water;
  b.annulus(c + const V3(0, 1, 0), 0, 4.4, segments: 24);
  b
    ..tex = Tex.marble
    ..color = 0xFFE9E3D6;
  b.cylinder(c, c + const V3(0, 3.4, 0), .6, segments: 8);
}

void _domeOfYusuf(MeshBuilder b) {
  _house(b, const V3(-180, 0, 342), const V3(-170, 7, 354));
  b
    ..tex = Tex.solid
    ..color = 0xFFDAD2C2;
  b.sphere(const V3(-175, 7, 348), 4.2, segments: 12, squash: .8);
}

/// Whether [eye] is within al-Aqsa, or in its porch looking in.
bool insideAqsa(V3 eye) =>
    eye.x > _aqsaW &&
    eye.x < _aqsaE &&
    eye.z > _aqsaN - 12 &&
    eye.z < _pzS &&
    eye.y > -1 &&
    eye.y < 40;

/// Solomon's Stables, the Marwani mosque: the vaulted hall under the
/// mount's south-east corner, twelve rows of piers between thirteen
/// galleries running north from the south wall, each under a barrel vault,
/// its floor twelve and a half metres below the mount; gone down to by the
/// great stair dug in 1999 north of it by the east wall.
const _stX0 = 117.0, _stX1 = _px - _pw, _stN = 357.0, _stS = _pzS - _pw;
const _stFloor = -12.5 / cubitMetres;
const _stPierTop = _stFloor + 10, _stSpring = _stFloor + 15.5;
const _stGallery = (_stX1 - _stX0) / 13, _stBay = (_stS - _stN) / 8;

/// The great stair down to it, and the court at its foot.
const _stStairX0 = 246.0, _stStairX1 = 264.0, _stStairN = 258.0;
const _stStairS = 342.0, _stWall = _stN - 2;

/// The floor of Solomon's Stables or its stair at ([x], [z]), if there.
double? _stablesFloorAt(double x, double z) {
  if (x >= _stX0 && x <= _stX1 && z >= _stN && z <= _stS) return _stFloor;
  if (x < _stStairX0 || x > _stStairX1 || z < _stStairN || z > _stN) {
    return null;
  }
  if (z >= _stStairS) return _stFloor;
  const count = 48, run = (_stStairS - _stStairN) / count;
  final step = math.min(count, ((_stStairS - z) / run).floor() + 1);
  return _stFloor - _stFloor * step / count;
}

void _stables(MeshBuilder b) {
  const f = _stFloor, g = _stGallery;
  final doors = [
    for (final i in [10, 11])
      (_stX0 + (i + .5) * g - 2.5, _stX0 + (i + .5) * g + 2.5),
  ];
  // The floor, carpeted for prayer.
  b
    ..tex = Tex.carpet
    ..color = 0xFFFFFFFF;
  b.rect(V3.up, const V3(_stX0, f, _stN), const V3(_stX1, f, _stS), cell: 9);
  // The walls within, to the vaults' springing: the mount's south and east
  // walls, Herod's, and the hall's own west and north.
  b
    ..tex = Tex.herodian
    ..color = 0xFFE4DAC6;
  b
    ..rect(
      const V3(0, 0, -1),
      const V3(_stX0, f, _stS),
      const V3(_stX1, _stSpring, _stS),
      cell: 8,
    )
    ..rect(
      const V3(-1, 0, 0),
      const V3(_stX1, f, _stN),
      const V3(_stX1, _stSpring, _stS),
      cell: 8,
    );
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE6DDCB;
  b
    ..rect(
      const V3(1, 0, 0),
      const V3(_stX0, f, _stN),
      const V3(_stX0, _stSpring, _stS),
      cell: 6,
    )
    ..rect(
      const V3(0, 0, 1),
      const V3(_stX0, f, _stN),
      const V3(_stX1, _stSpring, _stN),
      cell: 6,
      holes: [for (final (a, c) in doors) (V3(a, f, _stN), V3(c, f + 9, _stN))],
      depth: 0,
    );
  // The vaults, one along each gallery, and their ends on the north and
  // south walls.
  const segs = 10, r = g / 2;
  b.scoped(() {
    b.doubleSided = true;
    for (var i = 0; i < 13; i++) {
      final xc = _stX0 + (i + .5) * g;
      V3 at(int k, double z) {
        final t = math.pi * k / segs;
        return V3(xc + r * math.cos(t), _stSpring + r * math.sin(t), z);
      }

      for (var k = 0; k < segs; k++) {
        for (var j = 0; j < 8; j++) {
          final z0 = _stN + j * _stBay, z1 = z0 + _stBay;
          final t = math.pi * (k + .5) / segs;
          b.quad(
            at(k, z0),
            at(k + 1, z0),
            at(k + 1, z1),
            at(k, z1),
            normal: V3(-math.cos(t), -math.sin(t), 0),
          );
        }
        for (final (z, n) in const [(_stN, 1.0), (_stS, -1.0)]) {
          b.tri(
            V3(xc, _stSpring, z),
            at(k, z),
            at(k + 1, z),
            normal: V3(0, 0, n),
          );
        }
      }
    }
  });
  // The piers, in twelve rows, and the arches from pier to pier along
  // each row, the wall over them to the vaults.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFDCD2BE;
  for (var k = 1; k < 13; k++) {
    final x = _stX0 + k * g;
    final edges = [for (var j = 0; j <= 8; j++) _stN + j * _stBay];
    for (final z in edges.sublist(1, 8)) {
      b.box(
        V3(x - 1.25, f, z - 1.25),
        V3(x + 1.25, _stPierTop, z + 1.25),
        open: {'bottom'},
        cell: 4,
      );
      // A ring cut through its corner, for a horse's halter.
      b.scoped(() {
        b
          ..tex = Tex.solid
          ..color = 0xFF5A5046;
        b.box(
          V3(x - .3, f + 3, z - 1.35),
          V3(x + .3, f + 3.5, z - 1.25),
          cell: 1,
        );
      });
    }
    b.scoped(() {
      b.doubleSided = true;
      for (var j = 0; j < 8; j++) {
        final z0 = edges[j] + (j == 0 ? 0 : 1.25);
        final z1 = edges[j + 1] - (j == 7 ? 0 : 1.25);
        final c = (z0 + z1) / 2, ra = (z1 - z0) / 2;
        final rise = math.min(ra, _stSpring - _stPierTop - .3);
        const n = 10;
        double y(double z) {
          final d = (z - c) / ra;
          return _stPierTop + rise * math.sqrt(math.max(0, 1 - d * d));
        }

        for (var s = 0; s < n; s++) {
          final za = z0 + (z1 - z0) * s / n, zb = z0 + (z1 - z0) * (s + 1) / n;
          b.quad(
            V3(x, y(za), za),
            V3(x, y(zb), zb),
            V3(x, _stSpring, zb),
            V3(x, _stSpring, za),
            normal: const V3(1, 0, 0),
          );
        }
      }
    });
  }
  // The great stair down from the mount, walled, and the court at its foot
  // before the two doorways.
  b
    ..tex = Tex.ashlar
    ..color = 0xFFE3DACA;
  stairs(
    b,
    const V3((_stStairX0 + _stStairX1) / 2, f, _stStairS),
    const V3(0, 0, -1),
    _stStairX1 - _stStairX0,
    48,
    run: (_stStairS - _stStairN) / 48,
    sides: false,
    end: false,
  );
  b
    ..rect(
      V3.up,
      const V3(_stStairX0, f, _stStairS),
      const V3(_stStairX1, f, _stWall),
      cell: 6,
    )
    ..rect(
      const V3(1, 0, 0),
      const V3(_stStairX0, f, _stStairN),
      const V3(_stStairX0, 0, _stWall),
      cell: 6,
    )
    ..rect(
      const V3(-1, 0, 0),
      const V3(_stStairX1, f, _stStairN),
      const V3(_stStairX1, 0, _stWall),
      cell: 6,
    )
    ..rect(
      const V3(0, 0, -1),
      const V3(_stStairX0, f, _stWall),
      const V3(_stStairX1, 0, _stWall),
      cell: 6,
      holes: [
        for (final (a, c) in doors) (V3(a, f, _stWall), V3(c, f + 9, _stWall)),
      ],
      depth: _stN - _stWall,
      through: true,
    );
  for (final (x0, x1) in const [
    (_stStairX0 - .8, _stStairX0),
    (_stStairX1, _stStairX1 + .8),
  ]) {
    block(b, V3(x0, 0, _stStairN), V3(x1, 1.5, _stWall), cell: 6);
  }
}
