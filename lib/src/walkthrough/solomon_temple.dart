// The house Solomon built for Yahweh on mount Moriah (1 Kings 6–7; 2
// Chronicles 3–4), its courts and its vessels, in cubits, with each part's
// Hebrew name, its verses and what the text leaves open. See
// doc/temples.md for the readings chosen.
//
// Layout, x east, z south: the house's inside runs x −60…0 and z −10…10,
// the oracle being x −60…−40. The porch stands before it, x 6…16 inside.
// The inner court, raised [floor] above the great court, runs x −100…100
// and z −50…50: the tabernacle's court doubled, as the house doubles the
// mishkan.

import 'dart:math' as math;

import 'cherub.dart';
import 'jerusalem.dart';
import 'scene.dart';
import 'tabernacle_model.dart' show HolyVessels;
import 'temple_common.dart';
import 'walk_model.dart';

/// The inner court's height above the great court ("the higher court",
/// Jeremiah 36:10): the floor of the house and of everything in it.
const floor = 3.0;

enum SolomonLayer implements WalkLayer {
  ground('Ground'),
  courts('Courts and gates'),
  house('Walls and roof of the house'),
  pillars('Jachin and Boaz'),
  vessels('Altar, sea and stands'),

  /// The inside of the holy place and of the oracle: drawn behind all else
  /// from within.
  hekhal('The holy place', menu: false),
  oracle('The oracle', menu: false),
  holyVessels('Lampstands, tables, golden altar'),
  veil('Veil, doors and chains'),
  ark('Cherubim and ark'),
  city('The city'),

  // Hezekiah's Jerusalem only, on the same temple (hezekiah.dart).
  assyrians('The Assyrian camp'),
  tunnel('Hezekiah’s tunnel');

  const SolomonLayer(this.label, {this.menu = true});
  @override
  final String label;
  @override
  final bool menu;
  @override
  int get bit => 1 << index;
}

const _k = ScripturePassage.kings1, _ch = ScripturePassage.chronicles2;
const _jer = ScripturePassage.jeremiah;

const solomonParts = <WalkPart>[
  WalkPart(
    id: 'house',
    name: 'The house',
    hebrew: 'הַבַּיִת',
    transliteration: 'habbayit',
    text:
        'Sixty cubits long, twenty broad and thirty high (1 Kings 6:2), "after '
        'the first measure" (2 Chronicles 3:3). It was built of stone made '
        'ready at the quarry, so that no hammer, axe or iron tool was heard '
        'in the house while it was building (6:7), and roofed with beams and '
        'boards of cedar (6:9). It was begun in the 480th year after the '
        'exodus, the fourth of Solomon, and finished in seven years '
        '(6:1, 37–38), on mount Moriah at the threshing floor of Ornan (2 '
        'Chronicles 3:1).',
    passages: [
      ScripturePassage(_k, 6, 1, 10),
      ScripturePassage(_k, 6, 37, 38),
      ScripturePassage(_ch, 3, 1, 3),
    ],
    notStated:
        'The thickness of the walls. They are drawn six cubits at the foot, '
        'as Ezekiel measures the wall of the house he saw (Ezekiel 41:5), '
        'stepping in a cubit at each storey of the side chambers (6:6). The '
        'roof is drawn flat.',
    seeAlso: [ScripturePassage(ScripturePassage.chronicles1, 28, 11, 19)],
  ),
  WalkPart(
    id: 'greatCourt',
    name: 'The great court',
    hebrew: 'הֶחָצֵר הַגְּדוֹלָה',
    transliteration: 'hechatser haggedolah',
    text:
        'Round about with three rows of hewn stone and a row of cedar beams, '
        'like the inner court (1 Kings 7:12). Its doors were overlaid with '
        'bronze (2 Chronicles 4:9).',
    passages: [ScripturePassage(_k, 7, 12), ScripturePassage(_ch, 4, 9)],
    notStated:
        'Its size, its gates and how high the courses stood. It is drawn '
        '370 by 220 cubits with a gate on the east, north and south, each '
        'course a cubit and a half.',
  ),
  WalkPart(
    id: 'innerCourt',
    name: 'The inner court',
    hebrew: 'הֶחָצֵר הַפְּנִימִית',
    transliteration: 'hechatser happenimit',
    text:
        'Built with three rows of hewn stone and a row of cedar beams (1 '
        'Kings 6:36; 7:12): "the court of the priests" (2 Chronicles 4:9). '
        'Jeremiah calls it "the higher court" (Jeremiah 36:10). Its middle, '
        'before the house, was hallowed for the offerings when the altar was '
        'too small (1 Kings 8:64).',
    passages: [
      ScripturePassage(_k, 6, 36),
      ScripturePassage(_k, 7, 12),
      ScripturePassage(_ch, 4, 9),
      ScripturePassage(_jer, 36, 10),
    ],
    notStated:
        'Its size, and how much higher it stood. The house doubles the '
        'mishkan (60 × 20 × 30 for 30 × 10 × 10, the oracle 20 for 10), so '
        'the court is drawn as the tabernacle’s doubled, 200 by 100 '
        'cubits, with the house in its western half. It is drawn three '
        'cubits higher than the great court, up six steps at its east gate.',
    seeAlso: [ScripturePassage(ScripturePassage.exodus, 27, 18)],
  ),
  WalkPart(
    id: 'altar',
    name: 'The altar of bronze',
    hebrew: 'מִזְבַּח נְחֹשֶׁת',
    transliteration: 'mizbach nechoshet',
    text:
        'Twenty cubits long, twenty broad and ten high (2 Chronicles 4:1). '
        'At the dedication it was too small for all the offerings (1 Kings '
        '8:64). Men stood "between the porch and the altar" (Ezekiel 8:16; '
        'Joel 2:17).',
    passages: [
      ScripturePassage(_ch, 4, 1),
      ScripturePassage(_k, 8, 64),
      ScripturePassage(ScripturePassage.ezekiel, 8, 16),
    ],
    notStated:
        'Where it stood, its form and how the priests went up. It is drawn '
        'twenty-four cubits before the porch with horns, a ledge, and '
        'steps on the east, as Ezekiel’s altar has them (Ezekiel 43:17).',
  ),
  WalkPart(
    id: 'platform',
    name: 'The bronze platform',
    hebrew: 'כִּיּוֹר נְחֹשֶׁת',
    transliteration: 'kiyyor nechoshet',
    text:
        'Five cubits long, five broad and three high, set in the midst of '
        'the court. Solomon stood on it and knelt before all the '
        'congregation, and spread out his hands toward heaven (2 Chronicles '
        '6:12–13).',
    passages: [ScripturePassage(_ch, 6, 12, 13)],
    notStated: 'Where in the court it stood: drawn east of the altar.',
  ),
  WalkPart(
    id: 'sea',
    name: 'The molten sea',
    hebrew: 'הַיָּם מוּצָק',
    transliteration: 'hayyam mutsaq',
    text:
        'Ten cubits from brim to brim, round, five high, a line of thirty '
        'cubits compassing it; under the brim two rows of knops, ten in a '
        'cubit, cast with it. It stood on twelve oxen, three looking north, '
        'three west, three south and three east, their hinder parts '
        'inward. It was a handbreadth thick, its brim like the brim of a cup '
        'with flowers of lilies, and held two thousand baths (1 Kings '
        '7:23–26); three thousand in 2 Chronicles 4:5. It was for the '
        'priests to wash in (4:6), set on the right side of the house, '
        'eastward toward the south (7:39).',
    passages: [
      ScripturePassage(_k, 7, 23, 26),
      ScripturePassage(_k, 7, 39),
      ScripturePassage(_ch, 4, 2, 6),
      ScripturePassage(_ch, 4, 10),
    ],
    notStated:
        'Its profile, and the oxen’s size. The thirty cubits are taken '
        'round the body below the flared brim. The knops are drawn as two '
        'bands, not one by one. How the priests washed: on the '
        'oxen its brim stands some seven cubits up, so its water is drawn '
        'out, as the tabernacle’s laver is washed "from" (Exodus 30:19). '
        'Drawn here with a stair to a landing below the brim, a ewer, and '
        'a low dish at the stair’s foot to wash at.',
    seeAlso: [ScripturePassage(ScripturePassage.kings2, 25, 13)],
  ),
  WalkPart(
    id: 'stands',
    name: 'The ten stands and lavers',
    hebrew: 'הַמְּכֹנוֹת וְהַכִּיֹּרוֹת',
    transliteration: 'hammekhonot vehakkiyyorot',
    text:
        'Ten stands of bronze, each four cubits long, four broad and three '
        'high, with borders between the ledges bearing lions, oxen and '
        'cherubim; four wheels of a cubit and a half, like chariot wheels; '
        'a round mouth of a cubit and a half, and a band half a cubit high '
        'at the top (1 Kings 7:27–37). On each a laver of four cubits, '
        'holding forty baths (7:38), for washing the burnt offering (2 '
        'Chronicles 4:6). Five stood on the right side of the house and five '
        'on the left (7:39).',
    passages: [
      ScripturePassage(_k, 7, 27, 39),
      ScripturePassage(_ch, 4, 6),
      ScripturePassage(_ch, 4, 14),
    ],
    notStated:
        'Where along the sides they stood, and the laver’s shape: drawn '
        'as a basin four cubits across. How they were used: drawn '
        'with a low dish beside each to rinse in and a ewer to draw from '
        'the laver, whose brim is six cubits up.',
  ),
  WalkPart(
    id: 'jachin',
    name: 'Jachin',
    hebrew: 'יָכִין',
    transliteration: 'yakhin',
    text:
        'The right pillar, set up at the porch (1 Kings 7:21). Each pillar '
        'was of bronze, eighteen cubits high, a line of twelve cubits '
        'compassing it (7:15), hollow, four fingers thick (Jeremiah 52:21). '
        'On it a capital of five cubits (7:16), with nets of checker work and '
        'seven wreaths of chain work (7:17), two rows of pomegranates (7:18), '
        'two hundred in rows round about (7:20), and lily work of four '
        'cubits (7:19, 22).',
    passages: [
      ScripturePassage(_k, 7, 15, 22),
      ScripturePassage(_k, 7, 41, 42),
      ScripturePassage(_ch, 3, 15, 17),
      ScripturePassage(_jer, 52, 21, 23),
    ],
    notStated:
        'The form of the capital. It is drawn as a bowl (גֻּלָּה, 7:41) '
        'covered with the network and its pomegranates, under four cubits of '
        'lily work. 2 Kings 25:17 gives the capital three cubits; 2 '
        'Chronicles 3:15 gives the pillars thirty-five cubits, which is not '
        'drawn. Right is taken as south, for one in the house looking out.',
    seeAlso: [ScripturePassage(ScripturePassage.kings2, 25, 17)],
  ),
  WalkPart(
    id: 'boaz',
    name: 'Boaz',
    hebrew: 'בֹּעַז',
    transliteration: 'boʿaz',
    text:
        'The left pillar (1 Kings 7:21; 2 Chronicles 3:17), made as Jachin. '
        'The four hundred pomegranates were two rows on each of the two '
        'networks (7:42); Jeremiah counts ninety-six on the sides, a hundred '
        'on the network round about (Jeremiah 52:23).',
    passages: [
      ScripturePassage(_k, 7, 21),
      ScripturePassage(_k, 7, 42),
      ScripturePassage(_ch, 3, 17),
      ScripturePassage(_jer, 52, 23),
    ],
    notStated:
        'Whether the pillars bore the porch’s roof or stood free before '
        'it ("before the house", 2 Chronicles 3:15): drawn standing free.',
  ),
  WalkPart(
    id: 'porch',
    name: 'The porch',
    hebrew: 'הָאוּלָם',
    transliteration: 'haʾulam',
    text:
        'Twenty cubits long, across the breadth of the house, and ten deep '
        'before it (1 Kings 6:3). Its height was a hundred and twenty, and '
        'it was overlaid within with pure gold (2 Chronicles 3:4).',
    passages: [ScripturePassage(_k, 6, 3), ScripturePassage(_ch, 3, 4)],
    notStated:
        '1 Kings gives no height; the hundred and twenty is from 2 '
        'Chronicles 3:4, and some Greek and Syriac copies read twenty there. '
        'The way in is not measured: drawn fourteen cubits wide and thirty '
        'high, as Ezekiel’s porch is fourteen broad (Ezekiel 40:48).',
  ),
  WalkPart(
    id: 'chambers',
    name: 'The side chambers',
    hebrew: 'הַיָּצִיעַ',
    transliteration: 'hayyatsiaʿ',
    text:
        'Built against the walls of the house round about, both of the '
        'temple and of the oracle (1 Kings 6:5): the lowest storey five '
        'cubits broad, the middle six, the third seven, for the wall was '
        'narrowed by rests round about, that the beams should not be '
        'fastened into the walls (6:6). Each storey was five cubits high '
        '(6:10). The door of the middle chamber was in the right side of '
        'the house, and they went up by winding stairs (6:8).',
    passages: [
      ScripturePassage(_k, 6, 5, 6),
      ScripturePassage(_k, 6, 8),
      ScripturePassage(_k, 6, 10),
    ],
    notStated:
        'How many chambers, and the outer wall’s thickness. The outer '
        'wall is drawn five cubits, as Ezekiel’s (Ezekiel 41:9), which '
        'also has thirty chambers in each storey (41:6).',
    seeAlso: [ScripturePassage(ScripturePassage.ezekiel, 41, 5, 9)],
  ),
  WalkPart(
    id: 'windows',
    name: 'The windows',
    hebrew: 'חַלּוֹנֵי שְׁקֻפִים אֲטֻמִים',
    transliteration: 'challonei shequfim ʾatumim',
    text: 'Windows of fixed lattices, or narrow lights (1 Kings 6:4).',
    passages: [ScripturePassage(_k, 6, 4)],
    notStated:
        'How many, how large, and where. They are drawn along the holy '
        'place, above the side chambers, one to every five cubits.',
  ),
  WalkPart(
    id: 'hekhalDoors',
    name: 'The doors of the temple',
    hebrew: 'דַּלְתוֹת הַהֵיכָל',
    transliteration: 'daltot haheikhal',
    text:
        'Posts of olive wood, a fourth part of the wall; two doors of '
        'cypress, the two leaves of each folding (1 Kings 6:33–34), carved '
        'with cherubim, palm trees and open flowers and overlaid with gold '
        'fitted on the carving (6:35); their hinges of gold (7:50).',
    passages: [
      ScripturePassage(_k, 6, 33, 35),
      ScripturePassage(_k, 7, 50),
      ScripturePassage(_ch, 4, 22),
    ],
    notStated:
        '"A fourth part" is taken as a fourth of the twenty-cubit wall: an '
        'opening five cubits wide. Its height is not given: drawn ten.',
  ),
  WalkPart(
    id: 'hekhal',
    name: 'The holy place',
    hebrew: 'הַהֵיכָל',
    transliteration: 'haheikhal',
    text:
        'The house before the oracle, forty cubits long (1 Kings 6:17). Its '
        'walls were lined with cedar from the floor to the ceiling, carved '
        'with knops and open flowers, so that no stone was seen (6:15, 18), '
        'and carved round about with cherubim, palm trees and open flowers '
        '(6:29). The floor was of cypress (6:15). The whole house was '
        'overlaid with gold, the floor too (6:21–22, 30), and garnished with '
        'precious stones (2 Chronicles 3:5–7).',
    passages: [
      ScripturePassage(_k, 6, 15, 18),
      ScripturePassage(_k, 6, 21, 22),
      ScripturePassage(_k, 6, 29, 30),
      ScripturePassage(_ch, 3, 5, 7),
    ],
    notStated:
        'How the carvings were laid out: drawn as a cherub on each side of '
        'a palm, as Ezekiel saw them (Ezekiel 41:18), between rows of '
        'flowers.',
  ),
  WalkPart(
    id: 'lampstands',
    name: 'The ten lampstands',
    hebrew: 'הַמְּנֹרוֹת',
    transliteration: 'hammenorot',
    text:
        'Of pure gold, five on the right and five on the left before the '
        'oracle, with the flowers, the lamps and the tongs of gold (1 Kings '
        '7:49); made "according to their ordinance" (2 Chronicles 4:7, '
        '20).',
    passages: [
      ScripturePassage(_k, 7, 49),
      ScripturePassage(_ch, 4, 7),
      ScripturePassage(_ch, 4, 20, 21),
    ],
    notStated:
        'Their form and places. Each is drawn as the tabernacle’s '
        'lampstand, along the walls.',
    seeAlso: [ScripturePassage(ScripturePassage.exodus, 25, 31, 40)],
  ),
  WalkPart(
    id: 'tables',
    name: 'The tables',
    hebrew: 'הַשֻּׁלְחָנוֹת',
    transliteration: 'hashshulchanot',
    text:
        'The table of gold for the bread of the presence (1 Kings 7:48). '
        'Chronicles counts ten tables, five on the right and five on the '
        'left, and a hundred bowls of gold (2 Chronicles 4:8, 19).',
    passages: [
      ScripturePassage(_k, 7, 48),
      ScripturePassage(_ch, 4, 8),
      ScripturePassage(_ch, 4, 19),
    ],
    notStated:
        'Their form and places. Each is drawn as the tabernacle’s '
        'table, with the bread.',
  ),
  WalkPart(
    id: 'goldenAltar',
    name: 'The altar of gold',
    hebrew: 'מִזְבַּח הַזָּהָב',
    transliteration: 'mizbach hazzahav',
    text:
        'An altar of cedar, overlaid with gold, belonging to the oracle (1 '
        'Kings 6:20, 22); the altar of gold among the vessels (7:48).',
    passages: [
      ScripturePassage(_k, 6, 20, 22),
      ScripturePassage(_k, 7, 48),
      ScripturePassage(_ch, 4, 19),
    ],
    notStated: 'Its size: drawn as the tabernacle’s, before the veil.',
    seeAlso: [ScripturePassage(ScripturePassage.exodus, 30, 1, 6)],
  ),
  WalkPart(
    id: 'veil',
    name: 'The veil',
    hebrew: 'הַפָּרֹכֶת',
    transliteration: 'happarokhet',
    text:
        'Of blue, purple, crimson and fine linen, with cherubim wrought on '
        'it (2 Chronicles 3:14).',
    passages: [ScripturePassage(_ch, 3, 14)],
    notStated:
        'How it hung with the doors of the oracle: drawn within the '
        'doorway, the doors standing open.',
    seeAlso: [ScripturePassage(ScripturePassage.exodus, 26, 31, 33)],
  ),
  WalkPart(
    id: 'oracleDoors',
    name: 'The doors of the oracle',
    hebrew: 'דַּלְתוֹת הַדְּבִיר',
    transliteration: 'daltot haddevir',
    text:
        'Doors of olive wood; the lintel and posts a fifth part of the wall. '
        'On them cherubim, palm trees and open flowers, overlaid with gold '
        '(1 Kings 6:31–32); their hinges of gold (7:50).',
    passages: [ScripturePassage(_k, 6, 31, 32), ScripturePassage(_k, 7, 50)],
    notStated:
        '"A fifth part" is taken as a fifth of the twenty-cubit wall: an '
        'opening four cubits wide; some read it as a five-sided frame. Its '
        'height is not given: drawn eight.',
  ),
  WalkPart(
    id: 'chains',
    name: 'The chains of gold',
    hebrew: 'רַתּוּקוֹת זָהָב',
    transliteration: 'rattuqot zahav',
    text:
        'Solomon made a partition with chains of gold before the oracle (1 '
        'Kings 6:21).',
    passages: [ScripturePassage(_k, 6, 21)],
    notStated: 'How they hung: drawn in swags across the face of the oracle.',
  ),
  WalkPart(
    id: 'oracle',
    name: 'The oracle',
    hebrew: 'הַדְּבִיר',
    transliteration: 'haddevir',
    text:
        'Twenty cubits at the sides of the house, built with boards of cedar '
        'from the floor to the walls, "for the most holy place" (1 Kings '
        '6:16): twenty long, twenty broad and twenty high, overlaid with '
        'pure gold (6:20), six hundred talents of it (2 Chronicles 3:8); its '
        'upper chambers overlaid too (3:9). Yahweh said he would dwell in the '
        'thick darkness (1 Kings 8:12).',
    passages: [
      ScripturePassage(_k, 6, 16),
      ScripturePassage(_k, 6, 19, 20),
      ScripturePassage(_ch, 3, 8, 9),
      ScripturePassage(_k, 8, 12),
    ],
    notStated:
        'What filled the ten cubits between its ceiling and the house’s: '
        'drawn closed, as the upper chambers of 2 Chronicles 3:9.',
  ),
  WalkPart(
    id: 'cherubim',
    name: 'The cherubim',
    hebrew: 'הַכְּרוּבִים',
    transliteration: 'hakkeruvim',
    text:
        'Two cherubim of olive wood, each ten cubits high, each wing five '
        'cubits, ten from wing tip to wing tip (1 Kings 6:23–26); their '
        'wings touched the walls and one another in the midst of the house '
        '(6:27), overlaid with gold (6:28). They stood on their feet, their '
        'faces toward the house (2 Chronicles 3:13), and covered the ark and '
        'its poles (1 Kings 8:7).',
    passages: [
      ScripturePassage(_k, 6, 23, 28),
      ScripturePassage(_ch, 3, 10, 13),
      ScripturePassage(_k, 8, 6, 7),
    ],
    seeAlso: [
      ScripturePassage(ScripturePassage.ezekiel, 1, 10),
      ScripturePassage(ScripturePassage.ezekiel, 10, 20),
    ],
    notStated:
        'Their form beyond this: drawn as standing winged figures, each '
        'with a head of four faces as Ezekiel saw the cherubim, of a man, a '
        'lion on the right, an ox on the left and an eagle (Ezekiel 1:10; '
        '10:20), the man’s face toward the house.',
  ),
  WalkPart(
    id: 'ark',
    name: 'The ark of the covenant',
    hebrew: 'אֲרוֹן הַבְּרִית',
    transliteration: 'ʾaron habberit',
    text:
        'The priests brought it into the oracle, under the wings of the '
        'cherubim. Its poles were so long that their ends were seen from the '
        'holy place before the oracle, but not without. There was nothing in '
        'it but the two tables of stone (1 Kings 8:6–9).',
    passages: [ScripturePassage(_k, 8, 1, 11)],
    notStated:
        'Which way the poles ran: east to west, so that their ends could be '
        'seen from the holy place.',
    seeAlso: [ScripturePassage(ScripturePassage.exodus, 25, 10, 22)],
  ),
  WalkPart(
    id: 'cityOfDavid',
    name: 'The city of David',
    hebrew: 'עִיר דָּוִד',
    transliteration: 'ʿir david',
    text:
        '"David took the strong hold of Zion: the same is the city of David" '
        '(2 Samuel 5:7), and built round about from Millo inward (5:9). The '
        'ark was brought up out of it to the house (1 Kings 8:1), which stood '
        'above it on the north, on mount Moriah at the threshing floor of '
        'Ornan the Jebusite (2 Chronicles 3:1). Solomon finished "the wall '
        'of Jerusalem round about" (1 Kings 3:1; 9:15).',
    passages: [
      ScripturePassage(ScripturePassage.samuel2, 5, 6, 9),
      ScripturePassage(_k, 8, 1),
      ScripturePassage(_ch, 3, 1),
      ScripturePassage(_k, 3, 1),
      ScripturePassage(_k, 9, 15),
    ],
    notStated:
        'The wall’s line and the houses are not given: the wall is drawn '
        'round the ridge with the house’s hill inside it, the houses as a '
        'scatter. The land is drawn from the ground as it is today, smoothed.',
    seeAlso: [ScripturePassage(_k, 7, 1, 12)],
  ),
  WalkPart(
    id: 'olives',
    name: 'The mount of Olives',
    hebrew: 'הַר הַזֵּיתִים',
    transliteration: 'har hazzeitim',
    text:
        'The mount "which is before Jerusalem on the east" (Zechariah 14:4). '
        'David went up "by the ascent of mount Olivet" weeping as he fled '
        'from Absalom, and worshipped at its top (2 Samuel 15:30, 32). On '
        '"the hill that is before Jerusalem" Solomon built high places for '
        'Chemosh and Molech (1 Kings 11:7), which Josiah defiled, on the '
        'right hand of "the mount of corruption" (2 Kings 23:13). The glory '
        'of Yahweh went up from the city and "stood upon the mountain which '
        'is on the east side of the city" (Ezekiel 11:23).',
    passages: [
      ScripturePassage(ScripturePassage.zechariah, 14, 4),
      ScripturePassage(ScripturePassage.samuel2, 15, 30, 32),
      ScripturePassage(_k, 11, 7),
      ScripturePassage(ScripturePassage.kings2, 23, 13),
      ScripturePassage(ScripturePassage.ezekiel, 11, 23),
    ],
    notStated:
        'Drawn from the ground as it is today, smoothed: its ridge some 75 '
        'metres above the temple’s court and a kilometre east of it.',
  ),
  WalkPart(
    id: 'kidron',
    name: 'The brook Kidron',
    hebrew: 'נַחַל קִדְרוֹן',
    transliteration: 'naḥal qidron',
    text:
        'The valley between the city and the mount of Olives. David "passed '
        'over the brook Kidron" fleeing Absalom (2 Samuel 15:23), and Solomon '
        'bounded Shimei by it (1 Kings 2:37). There Asa burnt his mother’s '
        'idol (1 Kings 15:13), and Hezekiah’s Levites carried out into it the '
        'uncleanness the priests found in the house of Yahweh (2 Chronicles '
        '29:16). Gihon, where Solomon was anointed (1 Kings 1:33, 38), '
        'springs at its side below the city of David.',
    passages: [
      ScripturePassage(ScripturePassage.samuel2, 15, 23),
      ScripturePassage(_k, 2, 37),
      ScripturePassage(_k, 15, 13),
      ScripturePassage(_ch, 29, 16),
      ScripturePassage(_k, 1, 33, 38),
    ],
    notStated:
        'Drawn from the ground as it is today, smoothed; the valleys then lay '
        'deeper, before the city’s ruins filled them.',
    seeAlso: [
      ScripturePassage(ScripturePassage.kings2, 23, 4, 6),
      ScripturePassage(_jer, 31, 40),
      ScripturePassage(_ch, 32, 30),
    ],
  ),
  WalkPart(
    id: 'hinnom',
    name: 'The valley of the son of Hinnom',
    hebrew: 'גֵּי בֶן־הִנֹּם',
    transliteration: 'gei ven-hinnom',
    text:
        'Judah’s border "went up by the valley of the son of Hinnom unto the '
        'south side of the Jebusite; the same is Jerusalem" (Joshua 15:8). '
        'There Ahaz and Manasseh burnt their children in the fire (2 '
        'Chronicles 28:3; 33:6), at Tophet, which Josiah defiled (2 Kings '
        '23:10); Jeremiah called it "the valley of slaughter" (Jeremiah '
        '7:31–32).',
    passages: [
      ScripturePassage(ScripturePassage.joshua, 15, 8),
      ScripturePassage(_ch, 28, 3),
      ScripturePassage(_ch, 33, 6),
      ScripturePassage(ScripturePassage.kings2, 23, 10),
      ScripturePassage(_jer, 7, 31, 32),
    ],
    notStated: 'Drawn from the ground as it is today, smoothed.',
    seeAlso: [
      ScripturePassage(ScripturePassage.joshua, 18, 16),
      ScripturePassage(_jer, 19, 2, 6),
    ],
  ),
  WalkPart(
    id: 'kingsHouse',
    name: 'The king’s house',
    hebrew: 'בֵּית הַמֶּלֶךְ',
    transliteration: 'beit hammelekh',
    text:
        'Solomon was thirteen years building his own house (1 Kings 7:1). '
        'Beside the house of the forest of Lebanon stood the porch of '
        'pillars, fifty cubits long and thirty broad, with a porch before '
        'them (7:6); the porch of the throne where he judged, the porch of '
        'judgment, covered with cedar from floor to floor (7:7); his own '
        'house in another court, of like work; and a house like it for '
        'Pharaoh’s daughter (7:8), whom he brought up out of the city of '
        'David (9:24). All was of costly hewn stone, and the great court '
        'round about had three rows of hewn stone and a row of cedar beams '
        '(7:9–12). The queen of Sheba saw "his ascent by which he went up '
        'unto the house of Yahweh" (10:5).',
    passages: [
      ScripturePassage(_k, 7, 1),
      ScripturePassage(_k, 7, 6, 12),
      ScripturePassage(_k, 9, 24),
      ScripturePassage(_k, 10, 5),
    ],
    seeAlso: [ScripturePassage(_ch, 8, 11), ScripturePassage(_ch, 9, 4)],
    notStated:
        'Where it stood and how its buildings lay: drawn on the ridge between '
        'the city of David and the house, below the great court, in the order '
        'the text names them from the south. The sizes of the throne porch '
        'and of the two houses are not given. The ascent is drawn as a stair '
        'up to the great court’s south gate.',
  ),
  WalkPart(
    id: 'forestHouse',
    name: 'The house of the forest of Lebanon',
    hebrew: 'בֵּית יַעַר הַלְּבָנוֹן',
    transliteration: 'beit yaʿar hallevanon',
    text:
        'A hundred cubits long, fifty broad and thirty high, upon four rows '
        'of cedar pillars with cedar beams upon them, covered with cedar '
        'above the beams that lay on forty-five pillars, fifteen in a row; '
        'with windows in three rows, light against light in three ranks (1 '
        'Kings 7:2–5). In it Solomon put two hundred targets and three '
        'hundred shields of beaten gold (10:16–17), and all its vessels were '
        'of pure gold (10:21).',
    passages: [
      ScripturePassage(_k, 7, 2, 5),
      ScripturePassage(_k, 10, 16, 17),
      ScripturePassage(_k, 10, 21),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.isaiah, 22, 8)],
    notStated:
        'Which way it lay and how its pillars stood within: drawn east to '
        'west, the pillars hidden by its walls, the windows on its long '
        'sides.',
  ),
  WalkPart(
    id: 'gihon',
    name: 'Gihon',
    hebrew: 'גִּיחוֹן',
    transliteration: 'giḥon',
    text:
        'David had Solomon ride on his own mule down to Gihon, and there '
        'Zadok the priest and Nathan the prophet anointed him king; the '
        'people piped and rejoiced "so that the earth rent with the sound of '
        'them" (1 Kings 1:33–40, 45). Hezekiah later stopped its upper '
        'watercourse and brought it straight down to the west side of the '
        'city of David (2 Chronicles 32:30).',
    passages: [
      ScripturePassage(_k, 1, 33, 40),
      ScripturePassage(_k, 1, 45),
      ScripturePassage(_ch, 32, 30),
    ],
    seeAlso: [ScripturePassage(_ch, 33, 14)],
    notStated:
        'Drawn at the spring at the foot of the city of David’s eastern '
        'slope, above the Kidron: a pool before the mouth of a cave.',
  ),
];

const _overviewEye = V3(190, 120, 170);
const _overviewTarget = V3(-10, 10, 0);
const _f = floor;

const solomonStations = <WalkStation>[
  WalkStation(
    title: 'The house of Yahweh',
    parts: ['house'],
    eye: _overviewEye,
    target: _overviewTarget,
    intro:
        '"I have surely built you a house to dwell in, a settled place for '
        'you to abide in for ever" (1 Kings 8:13). Measures are in cubits; '
        'a cubit is drawn as a royal cubit of about 52.5 cm.',
  ),
  WalkStation(
    title: 'The great court',
    parts: ['greatCourt'],
    eye: V3(236, eyeHeight, 8),
    target: V3(100, 6, 0),
  ),
  WalkStation(
    title: 'The inner court',
    parts: ['innerCourt'],
    eye: V3(116, eyeHeight + 1, 6),
    target: V3(40, _f + 8, 0),
  ),
  WalkStation(
    title: 'The altar of bronze',
    parts: ['altar', 'platform'],
    eye: V3(92, _f + 9, 26),
    target: V3(54, _f + 6, 0),
  ),
  WalkStation(
    title: 'The molten sea',
    parts: ['sea'],
    eye: V3(48, _f + 6, 47),
    target: V3(30, _f + 5, 36),
  ),
  WalkStation(
    title: 'The stands and lavers',
    parts: ['stands'],
    eye: V3(-4, _f + 5, 47),
    target: V3(-38, _f + 2, 38),
  ),
  WalkStation(
    title: 'Jachin and Boaz',
    parts: ['jachin', 'boaz'],
    eye: V3(38, _f + 5, 20),
    target: V3(26, _f + 15, 0),
  ),
  WalkStation(
    title: 'The porch',
    parts: ['porch'],
    eye: V3(15, _f + eyeHeight, 4),
    target: V3(7, _f + 60, -2),
  ),
  WalkStation(
    title: 'The doors of the temple',
    parts: ['hekhalDoors'],
    eye: V3(15, _f + eyeHeight, 0),
    target: V3(6, _f + 5, 0),
  ),
  WalkStation(
    title: 'The side chambers',
    parts: ['chambers', 'windows'],
    eye: V3(12, _f + 22, 46),
    target: V3(-30, _f + 16, 20),
  ),
  WalkStation(
    title: 'The holy place',
    parts: ['hekhal', 'lampstands', 'tables'],
    eye: V3(-3, _f + eyeHeight, 0),
    target: V3(-40, _f + 5, 0),
  ),
  WalkStation(
    title: 'Before the oracle',
    parts: ['goldenAltar', 'veil', 'oracleDoors', 'chains'],
    eye: V3(-30, _f + eyeHeight, 3),
    target: V3(-40, _f + 4.5, 0),
  ),
  WalkStation(
    title: 'The oracle',
    parts: ['oracle', 'cherubim', 'ark'],
    eye: V3(-41.5, _f + 4.5, 7.5),
    target: V3(-52, _f + 5, -2),
    intro: 'Within the veil, a cube of twenty cubits (1 Kings 6:20).',
  ),
  WalkStation(
    title: 'The plan of the house',
    parts: ['house', 'hekhal', 'oracle'],
    eye: V3(22, 62, 52),
    target: V3(-32, _f, -2),
    hidden: {SolomonLayer.house},
    intro:
        'The walls and roof lifted away: the porch, the holy place and the '
        'oracle, with the side chambers’ three storeys round about.',
  ),
  WalkStation(
    title: 'The king’s house',
    parts: ['kingsHouse', 'forestHouse'],
    eye: V3(210, 15, 640),
    target: V3(40, -30, 420),
    intro:
        'Below the great court on the south: the house of the forest of '
        'Lebanon, the porches of pillars and of judgment, the king’s house '
        'and the ascent up to the house of Yahweh.',
  ),
  WalkStation(
    title: 'The city of David',
    parts: ['cityOfDavid', 'gihon', 'hinnom'],
    eye: V3(75, 120, 2400),
    target: V3(20, -40, 500),
    intro:
        'From the south, over the meeting of the Hinnom and the Kidron: the '
        'city of David on its ridge, and the house above it on the north.',
  ),
  WalkStation(
    title: 'The mount of Olives',
    parts: ['olives', 'kidron'],
    eye: V3(1313, 58, -243),
    target: V3(-30, 10, 0),
    intro:
        'The mount "which is before Jerusalem on the east" (Zechariah '
        '14:4), across the Kidron from the house.',
  ),
];

/// Whether [p] is within the great court, below the height its walls stop
/// hiding what lies below.
bool inCourts(V3 p) => p.x > -150 && p.x < 220 && p.z.abs() < 110 && p.y < 40;

/// Whether [p] is inside the holy place.
bool insideHekhal(V3 p) =>
    p.x > -39.6 && p.x < 0 && p.z.abs() < 10 && p.y > _f && p.y < _f + 30;

/// Whether [p] is inside the oracle.
bool insideOracle(V3 p) =>
    p.x > -60 && p.x < -40 && p.z.abs() < 10 && p.y > _f && p.y < _f + 20;

/// Where the light is inside: the ten lampstands.
const hekhalLight = V3(-20, _f + 6, 0);

final solomonModel = SolomonTempleModel();

class SolomonTempleModel extends WalkModel {
  SolomonTempleModel();

  @override
  String get id => 'solomon';
  @override
  String get title => 'Solomon’s temple';
  @override
  String get indexTitle => 'The temple of Solomon';
  @override
  String get summary =>
      'The house of Yahweh on mount Moriah from 1 Kings 6–7 and 2 '
      'Chronicles 3–4: its courts, the bronze pillars, sea and stands, the '
      'holy place and the oracle with its cherubim.';
  @override
  List<WalkPart> get parts => solomonParts;
  @override
  List<WalkStation> get stations => solomonStations;
  @override
  List<WalkLayer> get layers => SolomonLayer.values
      .takeWhile((l) => l != SolomonLayer.assyrians)
      .toList();
  @override
  double get extent => 2800;
  @override
  double get ceiling => 900;
  @override
  double floorAt(double x, double z) => solomonSite.surface(x, z);
  @override
  Mesh buildMesh() => buildSolomonMesh(this);

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) {
    var mask = hidden;
    bool shown(SolomonLayer l) => mask & l.bit == 0;
    final inHekhal = insideHekhal(eye), inOracle = insideOracle(eye);
    // From the courts what lies below them beyond their walls would show
    // through their paving; the walls hide it there anyway.
    if (inCourts(eye)) mask |= SolomonLayer.city.bit;
    var backdrop = 0;
    var hideIndoor = false;
    if (inHekhal || inOracle) {
      // Within, nothing outside shows, nor the other room past the veil.
      mask |=
          SolomonLayer.courts.bit |
          SolomonLayer.house.bit |
          SolomonLayer.pillars.bit |
          SolomonLayer.vessels.bit;
      mask |= inHekhal
          ? SolomonLayer.oracle.bit | SolomonLayer.ark.bit
          : SolomonLayer.hekhal.bit | SolomonLayer.holyVessels.bit;
      backdrop = SolomonLayer.hekhal.bit | SolomonLayer.oracle.bit;
    } else {
      // Outside a roofed house, its inside cannot be seen.
      hideIndoor = shown(SolomonLayer.house);
    }
    return RenderOptions(
      hiddenLayers: mask,
      highlightPart: highlightPart,
      lamp: inHekhal || inOracle ? hekhalLight : null,
      dark: night,
      hideIndoor: hideIndoor,
      backdropLayers: backdrop,
    );
  }

  @override
  String get about =>
      'Built from the measures of 1 Kings 6–7 and 2 Chronicles 3–4, in '
      'cubits, drawn as royal cubits of about 52.5 cm; the house is then '
      'about 31.5 m long inside.\n\n'
      'Readings chosen where the text leaves room:\n'
      '• The porch is drawn 120 cubits high (2 Chronicles 3:4); 1 Kings '
      'gives no height.\n'
      '• The walls are drawn six cubits thick and the side chambers’ '
      'outer wall five, as Ezekiel measures his (41:5, 9).\n'
      '• The courts’ sizes are not given: the inner court is drawn as '
      'the tabernacle’s court doubled, as the house doubles the '
      'mishkan, and raised three cubits ("the higher court", Jeremiah '
      '36:10).\n'
      '• The pillars stand free before the porch, Jachin on the south.\n'
      '• The lampstands and tables follow the tabernacle’s pattern.\n'
      '• The sea and the lavers are drawn from, not washed in directly: '
      'a stair and a ewer at the sea, a ewer and a low dish by each '
      'stand.\n\n'
      'Tap a part to see what the text says and what it leaves open.';
}

// --- Building ---------------------------------------------------------------

Mesh buildSolomonMesh(WalkModel model) {
  final b = MeshBuilder();
  void part(String id, SolomonLayer layer, void Function() build) {
    b.scoped(() {
      b.part = model.partIndex(id);
      b.layer = layer.index;
      build();
    });
  }

  solomonGround(b, model, solomonSite);
  part('olives', SolomonLayer.city, () {
    solomonSite.olives(b, const (
      380,
      -1500,
      1150,
      900,
    ), where: (l) => l == Land.olives);
  });
  part('cityOfDavid', SolomonLayer.city, () => _city(b));
  part('kingsHouse', SolomonLayer.city, () => _kingsHouse(b));
  part('forestHouse', SolomonLayer.city, () => _forestHouse(b));
  part('gihon', SolomonLayer.city, () => _gihon(b));
  buildSolomonTemple(b, model);
  return b.build();
}

/// The house as Solomon built it, its courts and its vessels, each drawn as
/// the part of [model] that [partFor] names for it (its own id if null).
void buildSolomonTemple(
  MeshBuilder b,
  WalkModel model, {
  String Function(String id)? partFor,
}) {
  void part(String id, SolomonLayer layer, void Function() build) {
    b.scoped(() {
      b.part = model.partIndex(partFor?.call(id) ?? id);
      b.layer = layer.index;
      build();
    });
  }

  part('greatCourt', SolomonLayer.courts, () => _greatCourt(b));
  part('innerCourt', SolomonLayer.courts, () => _innerCourt(b));
  part('altar', SolomonLayer.vessels, () => _altar(b));
  part('platform', SolomonLayer.vessels, () => _platform(b));
  part('sea', SolomonLayer.vessels, () => _sea(b));
  part('stands', SolomonLayer.vessels, () => _stands(b));
  part('jachin', SolomonLayer.pillars, () => _pillar(b, 1));
  part('boaz', SolomonLayer.pillars, () => _pillar(b, -1));
  part('house', SolomonLayer.house, () => _houseOutside(b));
  part('chambers', SolomonLayer.house, () => _chambers(b));
  part('windows', SolomonLayer.house, () => _upperWalls(b));
  part('porch', SolomonLayer.house, () => _porch(b));
  part('hekhalDoors', SolomonLayer.house, () => _hekhalDoors(b));
  b.indoor = true;
  part('hekhal', SolomonLayer.hekhal, () => _hekhal(b));
  part('oracle', SolomonLayer.oracle, () => _oracle(b));
  part('lampstands', SolomonLayer.holyVessels, () {
    b.maxSegments = 5;
    for (final at in lampstandPositions()) {
      HolyVessels.lampstand(b, at, blossoms: false);
    }
  });
  part('tables', SolomonLayer.holyVessels, () {
    b.maxSegments = 6;
    for (final at in tablePositions()) {
      HolyVessels.table(b, at);
    }
  });
  part(
    'goldenAltar',
    SolomonLayer.holyVessels,
    () => HolyVessels.incenseAltar(b, const V3(-36, _f, 0)),
  );
  part('veil', SolomonLayer.veil, () => _veil(b));
  part('oracleDoors', SolomonLayer.veil, () => _oracleDoors(b));
  part('chains', SolomonLayer.veil, () => _chains(b));
  part('cherubim', SolomonLayer.ark, () => _cherubim(b));
  part('ark', SolomonLayer.ark, () {
    HolyVessels.ark(b, _arkAt);
    HolyVessels.kapporet(b, _arkAt);
  });
}

const _arkAt = V3(-50, _f, 0);

/// Five on the right (south) and five on the left, along the walls.
List<V3> lampstandPositions() => [
  for (final z in [-8.0, 8.0])
    for (var i = 0; i < 5; i++) V3(-33.0 + i * 6, _f, z),
];

List<V3> tablePositions() => [
  for (final z in [-4.6, 4.6])
    for (var i = 0; i < 5; i++) V3(-31.0 + i * 6, _f, z),
];

/// Where the house stands in Jerusalem: its oracle over the rock, the great
/// court kept level on the hill's top, 740 metres above the sea.
final solomonSite = JerusalemSite(
  dx: -75,
  dz: -100,
  level: 740,
  flats: const [
    Flat(-150, -110, 220, 110, y: 0),
    Flat(_palaceX0, _palaceZ0, _palaceX1, _palaceZ1, y: _palaceY, margin: 30),
  ],
);

/// The wall round the city of David and the hill of the house, in metres
/// east and south of the middle of Herod's later mount.
const _cityWall = [
  (-200.0, -190.0),
  (140.0, -190.0),
  (160.0, 60.0),
  (150.0, 300.0),
  (130.0, 560.0),
  (90.0, 860.0),
  (-60.0, 990.0),
  (-150.0, 900.0),
  (-130.0, 600.0),
  (-160.0, 300.0),
  (-200.0, 40.0),
  (-200.0, -190.0),
];

/// The land under [site], each part of it drawn as [model]'s part of the
/// same name where it has one, and the courts' paving.
void solomonGround(MeshBuilder b, WalkModel model, JerusalemSite site) {
  final ids = {for (final p in model.parts) p.id};
  int? named(String id) => ids.contains(id) ? model.partIndex(id) : null;
  b.scoped(() {
    b.layer = SolomonLayer.ground.index;
    site.land(
      b,
      (land) => switch (land) {
        Land.olives => named('olives'),
        Land.kidron => named('kidron'),
        Land.hinnom => named('hinnom'),
        Land.cityOfDavid => named('cityOfDavid'),
        _ => null,
      },
    );
    // The great court's paving, then the inner court's, higher.
    b
      ..ground = true
      ..tex = Tex.paving
      ..color = 0xFFF4EEE2;
    b.rect(V3.up, const V3(-150, .02, -110), const V3(220, .02, 110), cell: 14);
    b.rect(V3.up, const V3(-100, _f, -50), const V3(100, _f, 50), cell: 8);
  });
}

/// The city of David below the house: its houses, south of the hill where
/// Solomon's own house stood, and its wall.
void _city(MeshBuilder b) {
  b.tex = Tex.ashlar;
  for (final h in solomonSite.houses(
    _cityWall,
    skip: (x, z) => solomonSite.metres(x, z).$2 < 240,
  )) {
    JerusalemSite.house(b, h);
  }
  b.color = 0xFFE4D8BE;
  solomonSite.wall(b, _cityWall, height: 16);
}

// --- The courts -------------------------------------------------------------

const _course = 1.5;

/// Three rows of hewn stone and a row of cedar beams (1 Kings 6:36; 7:12),
/// from [y0], over the box [min]–[max] in plan; [open] as for [wall].
void _stoneAndCedar(
  MeshBuilder b,
  V3 min,
  V3 max,
  double y0, {
  Set<String> open = const {},
  double below = 0,
}) {
  b.scoped(() {
    b
      ..tex = Tex.ashlar
      ..color = TempleColor.stone;
    wall(
      b,
      V3(min.x, y0 - below, min.z),
      V3(max.x, y0 + 3 * _course, max.z),
      open: {...open, 'top'},
      cell: 6,
    );
    b
      ..tex = Tex.wood
      ..color = 0xFFC08A55;
    wall(
      b,
      V3(min.x, y0 + 3 * _course, min.z),
      V3(max.x, y0 + 3 * _course + .8, max.z),
      open: open,
      cell: 6,
    );
  });
}

/// A gateway through a court wall: posts, a lintel and two leaves overlaid
/// with bronze (2 Chronicles 4:9), standing open inward. [along] runs
/// along the wall, [inward] into the court.
void _gate(
  MeshBuilder b,
  V3 mid,
  V3 along,
  V3 inward,
  double width,
  double y0,
) {
  final h = 3 * _course + .8;
  b.scoped(() {
    b
      ..tex = Tex.ashlar
      ..color = TempleColor.stone;
    for (final s in [-1.0, 1.0]) {
      final c = mid + along * (s * (width / 2 + 1.5)) + V3(0, (y0 + 8) / 2, 0);
      b.frameBox(
        c,
        along * 1.5,
        V3(0, (y0 + 8) / 2, 0),
        inward * 1.6,
        cell: 3,
        open: {'bottom'},
      );
    }
    b
      ..tex = Tex.wood
      ..color = 0xFFC08A55;
    b.frameBox(
      mid + V3(0, y0 + h + 1.7, 0),
      along * (width / 2),
      const V3(0, .7, 0),
      inward * 1.2,
      cell: 3,
    );
    b
      ..tex = Tex.bronzeDoor
      ..color = TempleColor.bronze
      ..doubleSided = true;
    for (final s in [-1.0, 1.0]) {
      final hinge = mid + along * (s * width / 2) + inward * 1.2;
      final leaf = inward * (width / 2);
      b.quad(
        hinge + V3(0, y0, 0),
        hinge + leaf + V3(0, y0, 0),
        hinge + leaf + V3(0, y0 + h + 1, 0),
        hinge + V3(0, y0 + h + 1, 0),
      );
    }
  });
}

void _greatCourt(MeshBuilder b) {
  const x0 = -150.0, x1 = 220.0, z0 = -110.0, z1 = 110.0, t = 2.0;
  const gate = 7.0;
  // North and south, each in two runs either side of a gate at x = 35.
  for (final z in [z0, z1 - t]) {
    _stoneAndCedar(
      b,
      V3(x0, 0, z),
      V3(35 - gate - 3, 0, z + t),
      0,
      open: {'+x'},
    );
    _stoneAndCedar(
      b,
      V3(35 + gate + 3, 0, z),
      V3(x1, 0, z + t),
      0,
      open: {'-x'},
    );
  }
  _stoneAndCedar(
    b,
    const V3(x0, 0, z0 + t),
    const V3(x0 + t, 0, z1 - t),
    0,
    open: {'-z', '+z'},
  );
  // The east, either side of its gate.
  _stoneAndCedar(
    b,
    const V3(x1 - t, 0, z0 + t),
    const V3(x1, 0, -gate - 3),
    0,
    open: {'-z', '+z'},
  );
  _stoneAndCedar(
    b,
    const V3(x1 - t, 0, gate + 3),
    const V3(x1, 0, z1 - t),
    0,
    open: {'-z', '+z'},
  );
  _gate(
    b,
    const V3(x1 - 1, 0, 0),
    const V3(0, 0, 1),
    const V3(-1, 0, 0),
    gate * 2,
    0,
  );
  _gate(
    b,
    const V3(35, 0, z0 + 1),
    const V3(1, 0, 0),
    const V3(0, 0, 1),
    gate * 2,
    0,
  );
  _gate(
    b,
    const V3(35, 0, z1 - 1),
    const V3(1, 0, 0),
    const V3(0, 0, -1),
    gate * 2,
    0,
  );
}

void _innerCourt(MeshBuilder b) {
  const t = 2.0, gate = 5.0;
  // The walls stand on the edge of the raised court, their outer faces
  // running down to the great court.
  for (final z in [-50.0, 50.0 - t]) {
    _stoneAndCedar(b, V3(-100, 0, z), V3(100, 0, z + t), _f, below: _f);
  }
  _stoneAndCedar(
    b,
    const V3(-100, 0, -50 + t),
    const V3(-100 + t, 0, 50 - t),
    _f,
    below: _f,
    open: {'-z', '+z'},
  );
  _stoneAndCedar(
    b,
    const V3(100 - t, 0, -50 + t),
    const V3(100, 0, -gate - 3),
    _f,
    below: _f,
    open: {'-z', '+z'},
  );
  _stoneAndCedar(
    b,
    const V3(100 - t, 0, gate + 3),
    const V3(100, 0, 50 - t),
    _f,
    below: _f,
    open: {'-z', '+z'},
  );
  // Six steps down to the great court.
  b.scoped(() {
    b
      ..tex = Tex.ashlar
      ..color = TempleColor.stone;
    stairs(b, const V3(106, 0, 0), const V3(-1, 0, 0), gate * 2, 6);
  });
  _gate(
    b,
    const V3(99, 0, 0),
    const V3(0, 0, 1),
    const V3(-1, 0, 0),
    gate * 2,
    _f,
  );
}

// --- In the court ------------------------------------------------------------

const _altarAt = V3(50, _f, 0);

void _altar(MeshBuilder b) {
  final c = _altarAt;
  b.color = TempleColor.bronze;
  // Twenty by twenty, ten high (2 Chronicles 4:1), with a ledge round it.
  b.box(c + const V3(-10, 0, -10), c + const V3(10, 10, 10), open: {'bottom'});
  b.box(
    c + const V3(-10.3, 4.6, -10.3),
    c + const V3(10.3, 5.1, 10.3),
    cell: 4,
  );
  for (final x in [-10.0, 9.0]) {
    for (final z in [-10.0, 9.0]) {
      b.box(c + V3(x, 10, z), c + V3(x + 1, 11, z + 1), open: {'bottom'});
    }
  }
  // The fire on it.
  b.scoped(() {
    b
      ..emissive = true
      ..color = TempleColor.ember;
    final rnd = math.Random(5);
    for (var i = 0; i < 14; i++) {
      final at =
          c + V3(rnd.nextDouble() * 12 - 6, 10, rnd.nextDouble() * 12 - 6);
      b.cylinder(
        at,
        at + V3(0, .9 + rnd.nextDouble(), 0),
        .7,
        r2: 0,
        segments: 5,
      );
    }
  });
  // Steps up on the east (Ezekiel 43:17).
  stairs(
    b,
    c + const V3(20, 0, 0),
    const V3(-1, 0, 0),
    6,
    20,
    rise: .5,
    run: .5,
  );
}

void _platform(MeshBuilder b) {
  b.color = TempleColor.bronze;
  const c = V3(80, _f, 0);
  b.box(
    c + const V3(-2.5, 0, -2.5),
    c + const V3(2.5, 3, 2.5),
    open: {'bottom'},
  );
}

const seaAt = V3(30, _f, 36);

/// The twelve oxen under the sea: three looking each way, their hinder
/// parts inward (1 Kings 7:25).
List<(V3 at, V3 facing)> seaOxen() => [
  for (final d in const [V3(0, 0, -1), V3(-1, 0, 0), V3(0, 0, 1), V3(1, 0, 0)])
    for (final s in [-1.6, 0.0, 1.6]) (seaAt + d * 4.8 + d.cross(V3.up) * s, d),
];

void _sea(MeshBuilder b) {
  b.color = TempleColor.bronze;
  for (final (at, facing) in seaOxen()) {
    ox(b, at, facing, length: 4.6);
  }
  // Resting on their backs: five high, thirty round the body, ten across
  // the brim, a handbreadth thick (7:23, 26).
  const hand = 1 / 6;
  const r = 30 / (2 * math.pi);
  final base = seaAt + const V3(0, 2.2, 0);
  b.cylinder(base, base + const V3(0, 1.2, 0), 4.3, r2: r - .3, segments: 28);
  b.cylinder(
    base + const V3(0, 1.2, 0),
    base + const V3(0, 4.4, 0),
    r - .3,
    r2: r,
    segments: 28,
    caps: false,
  );
  // The brim, turned out like the brim of a cup, a lily's flower.
  b.cylinder(
    base + const V3(0, 4.4, 0),
    base + const V3(0, 5, 0),
    r,
    r2: 5,
    segments: 28,
    caps: false,
  );
  b.annulus(base + const V3(0, 5, 0), 5 - hand, 5, segments: 28);
  b.cylinder(
    base + const V3(0, 5, 0),
    base + const V3(0, 1.3, 0),
    5 - hand,
    r2: 3.0,
    segments: 28,
    caps: false,
    inward: true,
  );
  // Two rows of knops under the brim (7:24).
  for (final y in [3.6, 4.05]) {
    b.cylinder(
      base + V3(0, y, 0),
      base + V3(0, y + .25, 0),
      r + .08,
      segments: 28,
      caps: false,
    );
  }
  b.scoped(() {
    b.color = TempleColor.water;
    b.annulus(base + const V3(0, 4.6, 0), 0, 4.75, segments: 28);
  });
  _seaWashing(b);
}

/// Where the priests drew from the sea: a stair on its south-east side to a
/// landing below the brim, a ewer there, and at the stair's foot a low dish
/// to wash at with a second ewer. None of it is stated; the brim is seven
/// cubits above the court, so the water must be drawn up and out.
const seaLandingTop = 5.0;

void _seaWashing(MeshBuilder b) {
  const out = V3(math.sqrt1_2, 0, math.sqrt1_2);
  const inward = V3(-math.sqrt1_2, 0, -math.sqrt1_2);
  final across = out.cross(V3.up).unit * .75;
  // The landing, a cubit and a half deep, its inner edge just outside the
  // brim.
  final inner = seaAt + out * 5.15, outer = seaAt + out * 6.65;
  const top = V3(0, seaLandingTop, 0);
  b.scoped(() {
    b.color = TempleColor.stone;
    b.quad(
      inner - across + top,
      inner + across + top,
      outer + across + top,
      outer - across + top,
      normal: V3.up,
    );
    b.quad(
      inner + across,
      inner - across,
      inner - across + top,
      inner + across + top,
      normal: inward,
    );
    for (final s in [-1.0, 1.0]) {
      final e = across * s;
      b.quad(
        inner + e,
        outer + e,
        outer + e + top,
        inner + e + top,
        normal: e.unit,
      );
    }
    // Ten steps of half a cubit up to it, coming in from the court.
    const steps = 10, run = .6;
    stairs(b, outer + out * (steps * run), inward, 1.5, steps, run: run);
  });
  b.scoped(() {
    b.color = TempleColor.bronze;
    ewer(b, inner + out * .45 + across * .6 + top, spout: inward);
    final dish = seaAt + out * 13.4 + across * 4;
    washDish(b, dish, radius: 1.5, foot: 1.35);
    ewer(b, dish + out * 1.9, spout: inward);
  });
}

/// The stands, five on each side of the house (7:39).
List<V3> standPositions() => [
  for (final z in [-38.0, 38.0])
    for (var i = 0; i < 5; i++) V3(-66.0 + i * 14, _f, z),
];

void _stands(MeshBuilder b) {
  b.color = TempleColor.bronze;
  for (final c in standPositions()) {
    // Four wheels of a cubit and a half (7:32), their axles under it.
    for (final x in [-1.6, 1.6]) {
      for (final z in [-2.05, 2.05]) {
        final hub = c + V3(x, .75, z);
        b.cylinder(
          hub - const V3(0, 0, .12),
          hub + const V3(0, 0, .12),
          .75,
          segments: 10,
        );
      }
    }
    // The stand: four by four, three high, its borders between ledges.
    b.box(c + const V3(-2, 1.2, -2), c + const V3(2, 4.2, 2), cell: 2);
    for (final y in [1.2, 2.6, 4.0]) {
      b.box(c + V3(-2.1, y, -2.1), c + V3(2.1, y + .2, 2.1), cell: 2);
    }
    // The round band, half a cubit (7:35), and the laver of four cubits.
    b.cylinder(
      c + const V3(0, 4.2, 0),
      c + const V3(0, 4.7, 0),
      .75,
      segments: 12,
    );
    b.cylinder(
      c + const V3(0, 4.7, 0),
      c + const V3(0, 6.2, 0),
      .9,
      r2: 2,
      segments: 18,
      caps: false,
    );
    b.cylinder(
      c + const V3(0, 6.2, 0),
      c + const V3(0, 4.9, 0),
      1.9,
      r2: .8,
      segments: 18,
      caps: false,
      inward: true,
    );
    b.annulus(c + const V3(0, 6.2, 0), 1.9, 2, segments: 18);
    b.scoped(() {
      b.color = TempleColor.water;
      b.annulus(c + const V3(0, 5.9, 0), 0, 1.75, segments: 18);
    });
    // Beside it, toward the house, a low dish to rinse the burnt offering
    // in, and a ewer to draw from the laver: the laver's brim is six
    // cubits up. Neither is stated.
    final toHouse = V3(0, 0, -c.z.sign);
    final dish = c + toHouse * 4.3;
    washDish(b, dish, radius: 1.4, foot: 1.25);
    ewer(b, dish + const V3(1.9, 0, 0), spout: -toHouse);
  }
}

// --- Jachin and Boaz -----------------------------------------------------------

/// Where a pillar stands: [side] 1 for Jachin on the right (south), −1 for
/// Boaz on the left.
V3 pillarAt(double side) => V3(26, _f, side * 9.5);

/// The pomegranates on one capital: two rows of a hundred (7:20, 42).
List<V3> pomegranates(double side) {
  final c = pillarAt(side);
  return [
    for (final y in [18.45, 18.95])
      for (var i = 0; i < 100; i++)
        c +
            V3(
              math.cos(i / 100 * math.pi * 2) * 2.42,
              y,
              math.sin(i / 100 * math.pi * 2) * 2.42,
            ),
  ];
}

void _pillar(MeshBuilder b, double side) {
  final c = pillarAt(side);
  const r = 12 / (2 * math.pi);
  b.color = TempleColor.bronze;
  // Eighteen cubits, twelve round (7:15).
  b.cylinder(c, c + const V3(0, 18, 0), r, segments: 20, caps: false);
  // The bowl, under its network (7:41).
  b.scoped(() {
    b.tex = Tex.bronzeNet;
    b.cylinder(
      c + const V3(0, 18, 0),
      c + const V3(0, 18.7, 0),
      r,
      r2: 2.3,
      segments: 20,
      caps: false,
    );
    b.cylinder(
      c + const V3(0, 18.7, 0),
      c + const V3(0, 19.3, 0),
      2.3,
      r2: 2.05,
      segments: 20,
      caps: false,
    );
  });
  // Seven wreaths of chain work (7:17).
  for (var i = 0; i < 7; i++) {
    final a0 = i / 7 * math.pi * 2, a1 = (i + 1) / 7 * math.pi * 2;
    V3 at(double a) => c + V3(math.cos(a) * 2.38, 19.25, math.sin(a) * 2.38);
    festoon(b, at(a0), at(a1), .55, .05);
  }
  // Two rows of pomegranates, a hundred in each (7:20; Jeremiah 52:23).
  b.color = 0xFFC08048;
  for (final p in pomegranates(side)) {
    b.bead(p, .11);
  }
  // Four cubits of lily work (7:19): a flaring cup of petals.
  b.color = TempleColor.bronze;
  b.cylinder(
    c + const V3(0, 19.3, 0),
    c + const V3(0, 23, 0),
    2.05,
    r2: 2.7,
    segments: 20,
    caps: false,
  );
  b.annulus(c + const V3(0, 23, 0), 0, 2.7, segments: 20);
  b.scoped(() {
    b.doubleSided = true;
    for (var i = 0; i < 12; i++) {
      final a = i / 12 * math.pi * 2;
      final out = V3(math.cos(a), 0, math.sin(a));
      final across = out.cross(V3.up) * .55;
      final foot = c + const V3(0, 19.6, 0) + out * 2.15;
      final tip = c + const V3(0, 23.2, 0) + out * 3.05;
      b.quad(
        foot - across,
        foot + across,
        tip + across * .4,
        tip - across * .4,
      );
    }
  });
}

// --- The house, outside ----------------------------------------------------

/// The house's outer measures: the side chambers' outer wall stands
/// sixteen cubits out from the inside of the house all round (a six-cubit
/// wall, chambers to eleven, and a five-cubit outer wall).
const _out = 16.0, _chambersTop = _f + 16, _upper = 14.0;

void _houseOutside(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  // The roof over the house, thirty cubits up, and over the chambers.
  b.rect(
    V3.up,
    const V3(-64, _f + 30, -_upper),
    const V3(0, _f + 30, _upper),
    cell: 4,
  );
}

void _chambers(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  // The outer wall: west, north and south, with the door of the middle
  // chamber on the right side (6:8).
  b.rect(
    const V3(-1, 0, 0),
    const V3(-76, _f, -26),
    const V3(-76, _chambersTop, 26),
    cell: 4,
  );
  b.rect(
    const V3(0, 0, -1),
    const V3(-76, _f, -26),
    const V3(6, _chambersTop, -26),
    cell: 4,
  );
  b.rect(
    const V3(0, 0, 1),
    const V3(-76, _f, 26),
    const V3(6, _chambersTop, 26),
    cell: 4,
    holes: [(const V3(-5, _f, 26), const V3(-2, _f + 5.5, 26))],
    depth: 1.2,
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.bronzeDoor
        ..color = TempleColor.cedar;
      b.quad(a + dv, a + du + dv, a + du, a, normal: const V3(0, 0, 1));
    }),
  );
  // Ends beside the porch.
  for (final s in [-1.0, 1.0]) {
    b.rect(
      const V3(1, 0, 0),
      V3(6, _f, s < 0 ? -26 : 16),
      V3(6, _chambersTop, s < 0 ? -16 : 26),
      cell: 4,
    );
  }
  // Their roof, round the upper walls.
  b.rect(
    V3.up,
    const V3(-76, _chambersTop, -26),
    const V3(0, _chambersTop, -_upper),
    cell: 4,
  );
  b.rect(
    V3.up,
    const V3(-76, _chambersTop, _upper),
    const V3(0, _chambersTop, 26),
    cell: 4,
  );
  b.rect(
    V3.up,
    const V3(-76, _chambersTop, -_upper),
    const V3(-64, _chambersTop, _upper),
    cell: 4,
  );
  b.rect(
    V3.up,
    const V3(0, _chambersTop, -26),
    const V3(6, _chambersTop, -_out),
    cell: 4,
  );
  b.rect(
    V3.up,
    const V3(0, _chambersTop, _out),
    const V3(6, _chambersTop, 26),
    cell: 4,
  );
}

/// The windows' places along the holy place (6:4): one to every five
/// cubits, above the chambers.
List<double> windowXs() => [for (var i = 0; i < 8; i++) -37.5 + i * 5];

List<(V3, V3)> _windowHoles(double z) => [
  for (final x in windowXs())
    (V3(x - .75, _f + 21, z), V3(x + .75, _f + 25, z)),
];

void _upperWalls(MeshBuilder b) {
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  void lattice(V3 a, V3 du, V3 dv, V3 n) => b.scoped(() {
    b
      ..tex = Tex.lattice
      ..color = TempleColor.white;
    b.quad(a + dv, a + du + dv, a + du, a, normal: n);
  });
  for (final s in [-1.0, 1.0]) {
    final n = V3(0, 0, s);
    b.rect(
      n,
      V3(-64, _chambersTop, s * _upper),
      V3(0, _f + 30, s * _upper),
      cell: 5,
      holes: _windowHoles(s * _upper),
      depth: 1,
      back: (a, du, dv) => lattice(a, du, dv, n),
    );
  }
  b.rect(
    const V3(-1, 0, 0),
    const V3(-64, _chambersTop, -_upper),
    const V3(-64, _f + 30, _upper),
    cell: 5,
  );
}

/// The porch: a tower twenty cubits by ten within (6:3), a hundred and
/// twenty high (2 Chronicles 3:4), its walls six thick.
void _porch(MeshBuilder b) {
  const top = _f + 120, open = 7.0, openTop = _f + 30;
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  // Outside: east, with the way in; north and south; the back above the
  // house; and the top.
  b.rect(
    const V3(1, 0, 0),
    const V3(22, _f, -16),
    const V3(22, top, 16),
    cell: 6,
    holes: [(const V3(22, _f, -open), const V3(22, openTop, open))],
    depth: 6,
    through: true,
  );
  for (final s in [-1.0, 1.0]) {
    b.rect(V3(0, 0, s), V3(6, _f, s * 16), V3(22, top, s * 16), cell: 6);
    b.rect(
      V3(0, 0, s),
      V3(0, _chambersTop, s * 16),
      V3(6, top, s * 16),
      cell: 6,
    );
    b.rect(
      const V3(-1, 0, 0),
      V3(0, _chambersTop, s < 0 ? -16 : _upper),
      V3(0, _f + 30, s < 0 ? -_upper : 16),
      cell: 6,
    );
  }
  b.rect(
    const V3(-1, 0, 0),
    const V3(0, _f + 30, -16),
    const V3(0, top, 16),
    cell: 6,
  );
  b.rect(V3.up, const V3(0, top, -16), const V3(22, top, 16), cell: 6);
  // Within, overlaid with gold: the floor, the sides, the front above the
  // way in, and the ceiling far above. The back wall, with the doors, is
  // the doors' part.
  b
    ..tex = Tex.solid
    ..color = TempleColor.gold;
  b.rect(
    V3.up,
    const V3(6, _f + .02, -10),
    const V3(22, _f + .02, 10),
    cell: 3,
  );
  for (final s in [-1.0, 1.0]) {
    b.rect(V3(0, 0, -s), V3(6, _f, s * 10), V3(16, top - 2, s * 10), cell: 5);
  }
  b.rect(
    const V3(-1, 0, 0),
    const V3(16, _f, -10),
    const V3(16, top - 2, 10),
    cell: 5,
    holes: [(const V3(16, _f, -open), const V3(16, openTop, open))],
    through: true,
    depth: 0,
  );
  b.rect(
    const V3(0, -1, 0),
    const V3(6, top - 2, -10),
    const V3(16, top - 2, 10),
    cell: 5,
  );
}

/// The back of the porch, with the doors of the temple: an opening a
/// fourth of the wall (6:33), its two folding doors closed in the middle
/// of the wall, seen from the porch and from within.
void _hekhalDoors(MeshBuilder b) {
  void doors(V3 a, V3 du, V3 dv, V3 n) => b.scoped(() {
    b
      ..tex = Tex.goldCarved
      ..color = TempleColor.white;
    // Two doors, each of two folding leaves (6:34).
    for (var i = 0; i < 4; i++) {
      final p = a + du * (i / 4);
      b.quad(p + dv, p + du * .25 + dv, p + du * .25, p, normal: n);
    }
  });
  b
    ..tex = Tex.goldCarved
    ..color = TempleColor.white;
  b.rect(
    const V3(1, 0, 0),
    const V3(6, _f, -10),
    const V3(6, _f + 118, 10),
    cell: 5,
    holes: [(const V3(6, _f, -2.5), const V3(6, _f + 10, 2.5))],
    depth: 3,
    back: (a, du, dv) => doors(a, du, dv, const V3(1, 0, 0)),
  );
  b.indoor = true;
  b.layer = SolomonLayer.hekhal.index;
  b.rect(
    const V3(-1, 0, 0),
    const V3(0, _f, -10),
    const V3(0, _f + 30, 10),
    cell: 5,
    holes: [(const V3(0, _f, -2.5), const V3(0, _f + 10, 2.5))],
    depth: 3,
    back: (a, du, dv) => doors(a, du, dv, const V3(-1, 0, 0)),
  );
}

// --- Within ------------------------------------------------------------------

void _hekhal(MeshBuilder b) {
  b
    ..tex = Tex.goldPlanks
    ..color = TempleColor.white
    ..ground = true;
  b.rect(
    V3.up,
    const V3(-39.6, _f + .02, -10),
    const V3(0, _f + .02, 10),
    cell: 4,
  );
  b.ground = false;
  b.tex = Tex.goldCarved;
  for (final s in [-1.0, 1.0]) {
    final n = V3(0, 0, -s);
    b.rect(
      n,
      V3(-39.6, _f, s * 10),
      V3(0, _f + 30, s * 10),
      cell: 5,
      holes: _windowHoles(s * 10),
      depth: 1,
      back: (a, du, dv) => b.scoped(() {
        // Daylight through the lattice.
        b
          ..tex = Tex.lattice
          ..emissive = true
          ..color = 0xFFFFF2D8;
        b.quad(a + dv, a + du + dv, a + du, a, normal: n);
      }),
    );
  }
  // The partition of cedar before the oracle (6:16), its doorway a fifth
  // of the wall (6:31).
  b.rect(
    const V3(1, 0, 0),
    const V3(-39.6, _f, -10),
    const V3(-39.6, _f + 30, 10),
    cell: 5,
    holes: [(const V3(-39.6, _f, -2), const V3(-39.6, _f + 8, 2))],
    depth: .4,
    through: true,
  );
  b
    ..tex = Tex.goldPlanks
    ..color = 0xFFEED79A;
  b.rect(
    const V3(0, -1, 0),
    const V3(-39.6, _f + 30, -10),
    const V3(0, _f + 30, 10),
    cell: 5,
  );
}

void _oracle(MeshBuilder b) {
  b
    ..tex = Tex.goldPlanks
    ..color = TempleColor.white
    ..ground = true;
  b.rect(
    V3.up,
    const V3(-60, _f + .02, -10),
    const V3(-40, _f + .02, 10),
    cell: 4,
  );
  b.ground = false;
  b.tex = Tex.goldCarved;
  for (final s in [-1.0, 1.0]) {
    b.rect(
      V3(0, 0, -s),
      V3(-60, _f, s * 10),
      V3(-40, _f + 20, s * 10),
      cell: 5,
    );
  }
  b.rect(
    const V3(1, 0, 0),
    const V3(-60, _f, -10),
    const V3(-60, _f + 20, 10),
    cell: 5,
  );
  b.rect(
    const V3(-1, 0, 0),
    const V3(-40, _f, -10),
    const V3(-40, _f + 20, 10),
    cell: 5,
    holes: [(const V3(-40, _f, -2), const V3(-40, _f + 8, 2))],
    depth: 0,
    through: true,
  );
  b
    ..tex = Tex.goldPlanks
    ..color = 0xFFEED79A;
  b.rect(
    const V3(0, -1, 0),
    const V3(-60, _f + 20, -10),
    const V3(-40, _f + 20, 10),
    cell: 5,
  );
}

void _veil(MeshBuilder b) {
  b
    ..tex = Tex.veil
    ..color = TempleColor.white
    ..doubleSided = true;
  b.grid(
    const V3(-39.8, _f + 8, 2),
    const V3(0, 0, -4),
    const V3(0, -8, 0),
    1,
    2,
    normal: const V3(1, 0, 0),
  );
}

void _oracleDoors(MeshBuilder b) {
  b
    ..tex = Tex.goldCarved
    ..color = TempleColor.white
    ..doubleSided = true;
  // Two leaves of olive wood, standing open into the holy place.
  for (final s in [-1.0, 1.0]) {
    final hinge = V3(-39.5, _f, s * 2);
    final leaf = V3(1, 0, s * 1.7).unit * 2;
    b.quad(
      hinge,
      hinge + leaf,
      hinge + leaf + const V3(0, 8, 0),
      hinge + const V3(0, 8, 0),
    );
  }
  // The posts and lintel.
  b
    ..tex = Tex.solid
    ..color = TempleColor.gold
    ..doubleSided = false;
  for (final s in [-1.0, 1.0]) {
    b.box(
      V3(-39.6, _f, s * 2 - .25),
      V3(-39.35, _f + 8.3, s * 2 + .25),
      open: {'bottom', '-x'},
    );
  }
  b.box(
    const V3(-39.6, _f + 8, -2.25),
    const V3(-39.35, _f + 8.5, 2.25),
    open: {'-x'},
  );
}

void _chains(MeshBuilder b) {
  b.color = 0xFFF0C653;
  for (var i = 0; i < 5; i++) {
    final z0 = -10 + i * 4.0;
    festoon(b, V3(-39.4, _f + 10.5, z0), V3(-39.4, _f + 10.5, z0 + 4), .9, .05);
  }
}

/// The two cherubim, ten high, their wings touching the walls and each
/// other above the ark (6:23–27), facing the house (2 Chronicles 3:13).
void _cherubim(MeshBuilder b) {
  b.color = 0xFFF0C653;
  for (final s in [-1.0, 1.0]) {
    final foot = V3(-52, _f, s * 5);
    // Standing on their feet: legs, a robed body, the head.
    for (final dz in [-.5, .5]) {
      b.cylinder(
        foot + V3(0, 0, dz),
        foot + V3(0, 4.2, dz * .7),
        .42,
        r2: .5,
        segments: 8,
      );
    }
    b.cylinder(
      foot + const V3(0, 3.6, 0),
      foot + const V3(0, 7.8, 0),
      1.25,
      r2: .85,
      segments: 12,
    );
    b.cylinder(
      foot + const V3(0, 7.8, 0),
      foot + const V3(0, 8.4, 0),
      .4,
      segments: 8,
    );
    // A head of four faces (Ezekiel 1:10; 10:20), the man's toward the
    // house (2 Chronicles 3:13).
    cherubHead(
      b,
      foot + const V3(.1, 9.15, 0),
      colors: CherubColors.gold(0xFFF0C653, 0xFF8E6418),
    );
    // Two wings of five cubits, spread from the shoulders to the wall and
    // to the other's wing.
    b.scoped(() {
      b.doubleSided = true;
      for (final w in [-1.0, 1.0]) {
        final root = foot + V3(-.3, 7.6, w * .7);
        final tip = V3(-52.6, _f + 8.4, s * 5 + w * 5);
        const steps = 6;
        for (var i = 0; i < steps; i++) {
          final t0 = i / steps, t1 = (i + 1) / steps;
          final a =
              lerp3(root, tip, t0) + V3(0, math.sin(t0 * math.pi) * .6, 0);
          final c =
              lerp3(root, tip, t1) + V3(0, math.sin(t1 * math.pi) * .6, 0);
          double chord(double t) => 2.6 * (1 - t) + .7;
          b.quad(
            a,
            c,
            c + V3(-.35, -chord(t1), 0),
            a + V3(-.35, -chord(t0), 0),
            normal: const V3(1, 0, 0),
          );
        }
      }
    });
  }
}

// --- The king's house (1 Kings 7:1–12) -------------------------------------

/// The king's court, on a terrace below the great court's south side.
const _palaceX0 = -50.0, _palaceX1 = 150.0, _palaceZ0 = 300.0;
const _palaceZ1 = 540.0, _palaceY = -30.0;

void _kingsHouse(MeshBuilder b) {
  const y = _palaceY, t = 2.0, gateX = 35.0, gate = 6.0;
  b
    ..tex = Tex.paving
    ..color = 0xFFF0E8D8
    ..ground = true;
  b.rect(
    V3.up,
    const V3(_palaceX0, y + .02, _palaceZ0),
    const V3(_palaceX1, y + .02, _palaceZ1),
    cell: 14,
  );
  b.ground = false;
  // The great court round about: hewn stone and cedar (7:12), on a
  // terrace walled down to the ground, with a gate north to the ascent.
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  block(
    b,
    const V3(_palaceX0, y - 12, _palaceZ0),
    const V3(_palaceX1, y, _palaceZ1),
    open: const {'top'},
    cell: 12,
  );
  for (final (x0, x1) in [
    (_palaceX0, gateX - gate),
    (gateX + gate, _palaceX1),
  ]) {
    _stoneAndCedar(b, V3(x0, 0, _palaceZ0), V3(x1, 0, _palaceZ0 + t), y);
  }
  _stoneAndCedar(
    b,
    const V3(_palaceX0, 0, _palaceZ1 - t),
    const V3(_palaceX1, 0, _palaceZ1),
    y,
  );
  for (final x in [_palaceX0, _palaceX1 - t]) {
    _stoneAndCedar(
      b,
      V3(x, 0, _palaceZ0 + t),
      V3(x + t, 0, _palaceZ1 - t),
      y,
      open: {'-z', '+z'},
    );
  }
  // His ascent to the house of Yahweh (10:5): up to the great court's
  // south gate.
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  stairs(b, const V3(gateX, y, _palaceZ0), const V3(0, 0, -1), gate * 2, 60);
  block(
    b,
    const V3(gateX - gate - 1, y - 12, _palaceZ0 - 60),
    const V3(gateX + gate + 1, y, _palaceZ0),
    open: const {'top'},
    cell: 12,
  );

  // His own house, and Pharaoh's daughter's, in their courts (7:8).
  void house(double x0, double z0, double x1, double z1, double h) {
    block(
      b,
      V3(x0, y, z0),
      V3(x1, y + h, z1),
      holes: {
        '+z': [
          (V3((x0 + x1) / 2 - 3, y, z1), V3((x0 + x1) / 2 + 3, y + 8, z1)),
        ],
      },
      back: (a, du, dv) => b.scoped(() {
        b
          ..tex = Tex.solid
          ..color = 0xFF2A241C;
        b.quad(a, a + du, a + du + dv, a + dv, normal: const V3(0, 0, 1));
      }),
      cell: 10,
    );
  }

  house(-45, 312, 25, 370, 25);
  house(50, 312, 125, 370, 20);
  // The porch of the throne, of judgment, open toward the south (7:7).
  block(
    b,
    const V3(20, y, 385),
    const V3(80, y + 25, 425),
    holes: {
      '+z': [(const V3(30, y, 425), const V3(70, y + 18, 425))],
    },
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.wood
        ..color = TempleColor.cedar;
      b.quad(a, a + du, a + du + dv, a + dv, normal: const V3(0, 0, 1));
    }),
    cell: 10,
  );
  // The porch of pillars, fifty by thirty, with a porch before them (7:6).
  b
    ..tex = Tex.wood
    ..color = TempleColor.cedar;
  b.box(const V3(25, y + 18, 440), const V3(75, y + 20, 470), cell: 12);
  for (var i = 0; i <= 5; i++) {
    for (final z in [441.0, 455.0, 469.0, 476.0]) {
      final x = 26 + i * 9.6;
      b.cylinder(V3(x, y, z), V3(x, y + 18, z), .7, segments: 6, caps: false);
    }
  }
  b.box(const V3(25, y + 18, 470), const V3(75, y + 19.4, 478), cell: 12);
}

void _forestHouse(MeshBuilder b) {
  const y = _palaceY, x0 = 0.0, x1 = 100.0, z0 = 480.0, z1 = 530.0;
  const h = 30.0;
  // Windows in three rows, light against light (7:4).
  List<(V3, V3)> windows(double z) => [
    for (var row = 0; row < 3; row++)
      for (var i = 0; i < 12; i++)
        (
          V3(x0 + 6 + i * 8, y + 8 + row * 7, z),
          V3(x0 + 9 + i * 8, y + 12 + row * 7, z),
        ),
  ];
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  block(
    b,
    const V3(x0, y, z0),
    const V3(x1, y + h, z1),
    holes: {'+z': windows(z1), '-z': windows(z0)},
    back: (a, du, dv) => b.scoped(() {
      b
        ..tex = Tex.solid
        ..color = 0xFF2A241C;
      // Facing out of whichever long side it is cut in.
      final out = V3(0, 0, a.z > (z0 + z1) / 2 ? 1 : -1);
      b.quad(a, a + du, a + du + dv, a + dv, normal: out);
    }),
    cell: 10,
  );
  // Its cedar roof.
  b
    ..tex = Tex.wood
    ..color = TempleColor.cedar;
  b.box(
    const V3(x0 - 1, y + h, z0 - 1),
    const V3(x1 + 1, y + h + 1.5, z1 + 1),
    cell: 20,
    open: const {'bottom'},
  );
}

void _gihon(MeshBuilder b) {
  // At the foot of the city of David's eastern slope.
  final (x, z) = solomonSite.model(150, 480);
  final y = solomonSite.surface(x, z);
  b
    ..tex = Tex.ashlar
    ..color = TempleColor.stone;
  JerusalemSite.steppedPool(
    b,
    x - 10,
    z - 7,
    x + 10,
    z + 7,
    y,
    steps: 3,
    run: 1.5,
    rise: .6,
    water: TempleColor.water,
  );
  // The cave's mouth in the slope above, westward.
  b
    ..tex = Tex.rock
    ..color = 0xFFB9A27C;
  b.box(V3(x - 22, y - 2, z - 9), V3(x - 10, y + 9, z + 9), cell: 10);
  b
    ..tex = Tex.solid
    ..color = 0xFF2A241C;
  b.rect(
    const V3(1, 0, 0),
    V3(x - 9.9, y, z - 3),
    V3(x - 9.9, y + 5, z + 3),
    cell: 10,
  );
}

// --- For the models of later Jerusalem on the same hill ---------------------

void buildKingsHouse(MeshBuilder b) => _kingsHouse(b);
void buildForestHouse(MeshBuilder b) => _forestHouse(b);
void buildGihon(MeshBuilder b) => _gihon(b);
void buildGreatCourt(MeshBuilder b) => _greatCourt(b);
void buildInnerCourt(MeshBuilder b) => _innerCourt(b);

/// The king's court's corners and level, for a model's [Flat].
const palaceFlat = Flat(
  _palaceX0,
  _palaceZ0,
  _palaceX1,
  _palaceZ1,
  y: _palaceY,
  margin: 30,
);
