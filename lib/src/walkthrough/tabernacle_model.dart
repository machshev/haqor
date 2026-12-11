// The mishkan (tabernacle) and its court, built from the measures of Exodus
// 25–27 and 35–40, in cubits, with each part's Hebrew name, the verses that
// give it and what the text leaves open. See doc/tabernacle.md for the
// readings chosen.
//
// Layout, x east, z south: the court runs x −50…50, z −25…25, its gate on
// the east. The tent's inside runs x −30…0 and z −5…5; the veil stands at
// x = −20, so the most holy place is the cube x −30…−20.

import 'dart:math' as math;
import 'dart:typed_data';

import 'camp.dart';
import 'fire.dart';
import 'priest.dart';
import 'cherub.dart';
import 'scene.dart';
import 'sinai.dart';
import 'tabernacle_sites.dart';
import 'wilderness_events.dart';
import 'temple_common.dart';
import 'walk_model.dart';

export 'camp.dart';
export 'walk_model.dart';

/// What can be hidden, a bit each in [RenderOptions.hiddenLayers].
enum TabernacleLayer implements WalkLayer {
  ground('Ground'),
  court('Court hangings'),
  tachash('Tachash skins'),
  ramSkins('Rams’ skins'),
  goatHair('Goats’ hair tent'),
  linen('Linen curtains'),
  structure('Frames, pillars, screens'),
  furniture('Furniture'),

  /// The tribes and the Levites round about (Numbers 2–3).
  camp('The camp of Israel'),

  /// The goats' hair over the roof, apart from its sides, so the skins can
  /// stand in for it; shown and hidden with [goatHair].
  goatHairTop('Goats\u2019 hair roof', menu: false),

  /// The cloud by day and the fire by night; the reader hides or shows
  /// both together, and the time of day chooses between [cloud] and [fire].
  presence('Cloud and fire'),
  cloud('Cloud', menu: false),
  fire('Fire', menu: false),

  /// Aaron and his sons in the holy garments (Exodus 28).
  priests('Aaron and his sons'),

  /// The tablets within the ark, seen only while the kapporet is not yet
  /// upon it (40:20).
  testimony('The testimony', menu: false),

  /// Those who stand at the events in the wilderness (Numbers 11–17).
  people('People at the events');

  const TabernacleLayer(this.label, {this.menu = true});
  @override
  final String label;

  /// Whether the reader can show and hide it.
  @override
  final bool menu;
  @override
  int get bit => 1 << index;
}

/// Every part: the sanctuary's, then the camp's.
final tabernacleParts = <WalkPart>[..._sanctuaryParts, ...campParts];

const _sanctuaryParts = <WalkPart>[
  WalkPart(
    id: 'court',
    name: 'The court',
    hebrew: 'חֲצַר הַמִּשְׁכָּן',
    transliteration: 'chatsar hammishkan',
    text:
        'A hundred cubits long on the south and on the north, fifty broad on '
        'the west and on the east, its hangings of fine twined linen, five '
        'cubits high (Exodus 27:9–18). The whole is made "according to the '
        'pattern" shown to Moses in the mount (25:9, 40).',
    passages: [ScripturePassage(1, 27, 9, 19), ScripturePassage(1, 38, 9, 20)],
    notStated:
        'Where the tent stands within the court is not given. It is drawn in '
        'the western half, the ark at the middle of the western square.',
    seeAlso: [ScripturePassage(ScripturePassage.hebrews, 8, 5)],
  ),
  WalkPart(
    id: 'courtPillars',
    name: 'Pillars of the court',
    hebrew: 'עַמֻּדֵי הֶחָצֵר',
    transliteration: 'ammudei hechatser',
    text:
        'Twenty pillars on the south, twenty on the north, ten on the west, '
        'and on the east three, four and three: sixty in all (27:10–16). '
        'Their sockets bronze, their hooks and fillets silver, their capitals '
        'overlaid with silver (38:17).',
    passages: [ScripturePassage(1, 27, 10, 17), ScripturePassage(1, 38, 17)],
    notStated:
        'Their thickness; and whether "bronze" in 27:10 covers the pillars or '
        'only their sockets (drawn as wood). The fillets (חֲשֻׁקִים) are drawn '
        'as rods joining the pillars’ tops.',
  ),
  WalkPart(
    id: 'gate',
    name: 'The gate of the court',
    hebrew: 'מָסַךְ שַׁעַר הֶחָצֵר',
    transliteration: 'masakh shaʿar hechatser',
    text:
        'A screen of twenty cubits, blue, purple, scarlet and fine twined '
        'linen, the embroiderer’s work, on four pillars (27:16), five '
        'cubits high, answering to the hangings (38:18). The way in is from '
        'the east (27:13).',
    passages: [
      ScripturePassage(1, 27, 13, 16),
      ScripturePassage(1, 38, 18, 19),
    ],
  ),
  WalkPart(
    id: 'pins',
    name: 'Pins and cords',
    hebrew: 'יְתֵדֹת וּמֵיתָרִים',
    transliteration: 'yetedot umeitarim',
    text:
        'All the pins of the mishkan and of the court are bronze (27:19; '
        '38:20); the cords are named with them (35:18; 39:40).',
    passages: [
      ScripturePassage(1, 27, 19),
      ScripturePassage(1, 35, 18),
      ScripturePassage(1, 39, 40),
    ],
    notStated: 'How they were set: drawn as one cord to each pillar.',
  ),
  WalkPart(
    id: 'altar',
    name: 'The altar of burnt offering',
    hebrew: 'מִזְבַּח הָעֹלָה',
    transliteration: 'mizbach haʿolah',
    text:
        'Five cubits long, five broad, foursquare, three high; acacia '
        'overlaid with bronze, a horn on each corner of one piece with it '
        '(27:1–2). Hollow, of boards (27:8). Its grating, a network of '
        'bronze, under the ledge, reaching halfway up the altar, with a ring '
        'at each corner for the poles (27:4–7). Set before the door of the '
        'tent (40:6, 29).',
    passages: [ScripturePassage(1, 27, 1, 8), ScripturePassage(1, 38, 1, 7)],
    // Covered for the march.
    seeAlso: [ScripturePassage(ScripturePassage.numbers, 4, 13, 14)],
    notStated:
        'Its distance from the door and the size of the horns. The grating '
        'is drawn on the outside, since the poles go through its rings '
        '(27:7; 38:5–7).',
  ),
  WalkPart(
    id: 'altarVessels',
    name: 'Vessels of the altar',
    hebrew: 'כְּלֵי הַמִּזְבֵּחַ',
    transliteration: 'kelei hammizbeach',
    text:
        'Its pots to take away the ashes, its shovels, basins, forks and '
        'firepans, all of bronze (27:3; 38:3).',
    passages: [ScripturePassage(1, 27, 3), ScripturePassage(1, 38, 3)],
    notStated: 'Their sizes and shapes.',
  ),
  WalkPart(
    id: 'laver',
    name: 'The laver and its base',
    hebrew: 'כִּיּוֹר וְכַנּוֹ',
    transliteration: 'kiyyor vekhanno',
    text:
        'Of bronze, made from the mirrors of the women who served at the '
        'door of the tent of meeting (38:8). Set between the tent and the '
        'altar, with water, for Aaron and his sons to wash their hands and '
        'feet when they go in or come near to the altar (30:17–21; '
        '40:30–32). They wash "from it" (מִמֶּנּוּ, 30:19; 40:31), not in '
        'it: the water is drawn out over hands and feet. The base (כֵּן) is '
        'a thing of its own, anointed and sanctified with the laver (30:28; '
        '40:11).',
    passages: [
      ScripturePassage(1, 30, 17, 21),
      ScripturePassage(1, 30, 28),
      ScripturePassage(1, 38, 8),
      ScripturePassage(1, 40, 30, 32),
    ],
    notStated:
        'No size or shape is given, nor how the water was drawn out. A '
        'bronze ewer to pour from is set beside it, and the base is drawn as '
        'a low, broad dish to stand at, catching what runs off hands and feet.',
  ),
  WalkPart(
    id: 'door',
    name: 'The screen of the door',
    hebrew: 'מָסָךְ לְפֶתַח הָאֹהֶל',
    transliteration: 'masakh lefetach haʾohel',
    text:
        'Blue, purple, scarlet and fine twined linen, the embroiderer’s '
        'work, on five pillars of acacia overlaid with gold, gold hooks, five '
        'sockets of bronze (26:36–37); their capitals and fillets gold '
        '(36:38).',
    passages: [
      ScripturePassage(1, 26, 36, 37),
      ScripturePassage(1, 36, 37, 38),
    ],
  ),
  WalkPart(
    id: 'doorPillars',
    name: 'Pillars of the door',
    hebrew: 'עַמּוּדֵי הַמָּסָךְ',
    transliteration: 'ʿammudei hammasakh',
    text:
        'Five pillars of acacia overlaid with gold, their hooks gold, and '
        'five sockets of bronze cast for them (26:37); their capitals and '
        'their fillets overlaid with gold (36:38). Moses reared them up '
        'with the frames, before the screen was hung on them (40:18, 28).',
    passages: [
      ScripturePassage(1, 26, 37),
      ScripturePassage(1, 36, 38),
      ScripturePassage(1, 40, 18),
    ],
    notStated: 'Their thickness and the capitals’ form.',
  ),
  WalkPart(
    id: 'frames',
    name: 'The frames',
    hebrew: 'קְרָשִׁים',
    transliteration: 'qerashim',
    text:
        'Of acacia, standing up, each ten cubits long and a cubit and a half '
        'broad, with two hands (יָדוֹת) joined one to another (26:15–17). '
        'Twenty on the south, twenty on the north, six on the west and two '
        'for the corners behind (26:18–25), overlaid with gold (26:29).',
    passages: [
      ScripturePassage(1, 26, 15, 30),
      ScripturePassage(1, 36, 20, 34),
    ],
    notStated:
        'Their thickness is not given. Drawn as open frames, two uprights '
        'joined like the rungs of a ladder (מְשֻׁלָּבֹת, 26:17), so the linen’s '
        'cherubim show through from within, and so the 28-cubit linen falls '
        'to a cubit from the ground (26:13). Solid boards even a quarter '
        'cubit thick would be some 20 tonnes for the 48, besides 3½ tonnes '
        'of silver sockets, for Merari’s four wagons (Numbers 7:8). The '
        'number of rungs, and the corner frames’ form (26:24), are not '
        'clear.',
    seeAlso: [ScripturePassage(ScripturePassage.numbers, 7, 8)],
  ),
  WalkPart(
    id: 'sockets',
    name: 'The sockets',
    hebrew: 'אֲדָנִים',
    transliteration: 'ʾadanim',
    text:
        'Two sockets of silver under each frame, one for each of its hands '
        '(26:19–25). With the four under the veil’s pillars they are a '
        'hundred, a talent to a socket (38:27).',
    passages: [
      ScripturePassage(1, 26, 19, 25),
      ScripturePassage(1, 38, 25, 28),
    ],
    notStated:
        'Their shape. Each is drawn as a block the size of a talent of silver '
        '(3,000 shekels, 38:25–26), taking a shekel at about 11.4 g, which '
        'the text does not give.',
  ),
  WalkPart(
    id: 'bars',
    name: 'The bars',
    hebrew: 'בְּרִיחִם',
    transliteration: 'berichim',
    text:
        'Five bars of acacia for the frames of each side and of the west, '
        'overlaid with gold, in gold rings; the middle bar passes through the '
        'midst of the frames from end to end (26:26–29).',
    passages: [
      ScripturePassage(1, 26, 26, 29),
      ScripturePassage(1, 36, 31, 34),
    ],
    notStated:
        'The other bars’ lengths and heights: drawn two above and two '
        'below, each half the wall.',
  ),
  WalkPart(
    id: 'linen',
    name: 'The curtains of the mishkan',
    hebrew: 'יְרִיעֹת הַמִּשְׁכָּן',
    transliteration: 'yeriʿot hammishkan',
    text:
        'Ten curtains of fine twined linen, blue, purple and scarlet, with '
        'cherubim of skilled work, each 28 cubits long and 4 broad; five '
        'joined to one another and five to one another, coupled by fifty '
        'loops of blue and fifty clasps of gold, "and it shall be one '
        'mishkan" (26:1–6).',
    passages: [ScripturePassage(1, 26, 1, 6), ScripturePassage(1, 36, 8, 13)],
    notStated:
        'Laid over the frames: the 28 cubits fall nine down each side, the '
        'forty cubits’ length ten down the back, and the clasps come 20 '
        'cubits in, where the veil hangs under them (26:33).',
  ),
  WalkPart(
    id: 'goatHair',
    name: 'The tent of goats’ hair',
    hebrew: 'יְרִיעֹת עִזִּים',
    transliteration: 'yeriʿot ʿizzim',
    text:
        'Eleven curtains of goats’ hair, a tent over the mishkan, each 30 '
        'cubits by 4, five joined and six joined, the sixth doubled in the '
        'forefront of the tent (26:7–9); fifty clasps of bronze couple the '
        'tent into one (26:11). The half curtain that remains hangs over the '
        'back, and the cubit on each side, which is over in its length, '
        'hangs over the sides to cover it (26:12–13).',
    passages: [ScripturePassage(1, 26, 7, 13), ScripturePassage(1, 36, 14, 18)],
    notStated:
        'Folding two cubits down over the front, it reaches twenty cubits in '
        'to its clasps, over the gold ones, and then ten more and ten down '
        'the back: 42 cubits from its 44.',
  ),
  WalkPart(
    id: 'ramSkins',
    name: 'Rams’ skins dyed red',
    hebrew: 'עֹרֹת אֵילִם מְאָדָּמִים',
    transliteration: 'ʿorot ʾeilim meʾoddamim',
    text: 'A covering for the tent (26:14; 36:19).',
    passages: [ScripturePassage(1, 26, 14), ScripturePassage(1, 36, 19)],
    notStated: 'Its size is not given: drawn over the roof.',
  ),
  WalkPart(
    id: 'tachash',
    name: 'Tachash skins',
    hebrew: 'עֹרֹת תְּחָשִׁים',
    transliteration: 'ʿorot techashim',
    text:
        'A covering above the rams’ skins (26:14), put "above upon it" '
        'when the tent was raised (40:19).',
    passages: [ScripturePassage(1, 26, 14), ScripturePassage(1, 40, 19)],
    notStated:
        'The animal is not identified, nor the colour or size: drawn over '
        'the roof.',
  ),
  WalkPart(
    id: 'table',
    name: 'The table',
    hebrew: 'שֻׁלְחָן',
    transliteration: 'shulchan',
    text:
        'Acacia, two cubits long, a cubit broad, a cubit and a half high, '
        'overlaid with pure gold, a gold crown round about; a border of a '
        'handbreadth round about with a gold crown; four gold rings at the '
        'four corners on its four feet, close by the border, for the poles '
        '(25:23–28). On the north side of the tent, outside the veil (26:35; '
        '40:22).',
    passages: [
      ScripturePassage(1, 25, 23, 29),
      ScripturePassage(1, 37, 10, 16),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.numbers, 4, 7, 8)],
    notStated:
        'Where the border sits on the legs (drawn between them), and how far '
        'from the veil the table stands.',
  ),
  WalkPart(
    id: 'showbread',
    name: 'The bread of the presence',
    hebrew: 'לֶחֶם פָּנִים',
    transliteration: 'lechem panim',
    text:
        'On the table before me always (25:30): twelve cakes in two rows, '
        'six to a row, pure frankincense on each row, set in order every '
        'sabbath (Leviticus 24:5–9). With its dishes, pans, jars and bowls of '
        'pure gold (25:29).',
    passages: [
      ScripturePassage(1, 25, 29, 30),
      ScripturePassage(ScripturePassage.leviticus, 24, 5, 9),
    ],
    notStated: 'The cakes’ size and the vessels’ shapes.',
  ),
  WalkPart(
    id: 'lampstand',
    name: 'The lampstand',
    hebrew: 'מְנֹרָה',
    transliteration: 'menorah',
    text:
        'Pure gold, beaten work: its base and shaft, its cups, knops and '
        'flowers of one piece with it; six branches out of its sides, three '
        'cups made like almond blossoms with a knop and a flower on each '
        'branch, four on the shaft, and a knop under each pair of branches; '
        'seven lamps to give light before it (25:31–37). A talent of pure '
        'gold, with its tongs and snuff dishes (25:38–39). On the south side, '
        'over against the table (26:35; 40:24).',
    passages: [
      ScripturePassage(1, 25, 31, 40),
      ScripturePassage(1, 37, 17, 24),
    ],
    notStated:
        'Its height and the shape of its branches are not given: drawn as '
        'arcs rising to one height.',
    seeAlso: [
      ScripturePassage(ScripturePassage.leviticus, 24, 1, 4),
      ScripturePassage(ScripturePassage.numbers, 8, 1, 4),
      ScripturePassage(ScripturePassage.numbers, 4, 9, 10),
    ],
  ),
  WalkPart(
    id: 'incenseAltar',
    name: 'The altar of incense',
    hebrew: 'מִזְבַּח מִקְטַר קְטֹרֶת',
    transliteration: 'mizbach miqtar qetoret',
    text:
        'Acacia, a cubit long and a cubit broad, foursquare, two cubits high, '
        'its horns of one piece with it, overlaid with pure gold, top, sides '
        'and horns, with a gold crown; two gold rings under the crown on two '
        'sides for the poles (30:1–5). Before the veil that is by the ark, '
        'before the kapporet (30:6; 40:26).',
    passages: [ScripturePassage(1, 30, 1, 10), ScripturePassage(1, 37, 25, 28)],
    seeAlso: [ScripturePassage(ScripturePassage.numbers, 4, 11)],
  ),
  WalkPart(
    id: 'veil',
    name: 'The veil',
    hebrew: 'פָּרֹכֶת',
    transliteration: 'parokhet',
    text:
        'Blue, purple, scarlet and fine twined linen, with cherubim of '
        'skilled work, hung on four pillars of acacia overlaid with gold, '
        'their hooks gold, on four sockets of silver; hung under the clasps, '
        'it divides the holy place from the most holy (26:31–33).',
    passages: [
      ScripturePassage(1, 26, 31, 33),
      ScripturePassage(1, 36, 35, 36),
    ],
    seeAlso: [
      ScripturePassage(ScripturePassage.matthew, 27, 51),
      ScripturePassage(ScripturePassage.hebrews, 10, 19, 20),
    ],
  ),
  WalkPart(
    id: 'veilPillars',
    name: 'Pillars of the veil',
    hebrew: 'עַמּוּדֵי הַפָּרֹכֶת',
    transliteration: 'ʿammudei happarokhet',
    text:
        'Four pillars of acacia overlaid with gold, their hooks gold, upon '
        'four sockets of silver (26:32; 36:36). Moses reared them up with '
        'the frames, and the veil was hung on them when the ark had been '
        'brought in (40:18, 21).',
    passages: [
      ScripturePassage(1, 26, 32),
      ScripturePassage(1, 36, 36),
      ScripturePassage(1, 40, 18),
    ],
    notStated: 'Their thickness, and whether they had capitals.',
  ),
  WalkPart(
    id: 'ark',
    name: 'The ark of the testimony',
    hebrew: 'אֲרוֹן הָעֵדֻת',
    transliteration: 'ʾaron haʿedut',
    text:
        'Acacia, two cubits and a half long, a cubit and a half broad and '
        'high, overlaid with pure gold within and without, a gold crown round '
        'about; four gold rings in its four feet, two on each side, and poles '
        'of acacia overlaid with gold that are not taken from it (25:10–15). '
        'The testimony is put in it (25:16, 21).',
    passages: [ScripturePassage(1, 25, 10, 16), ScripturePassage(1, 37, 1, 5)],
    notStated:
        'The poles’ direction: drawn east to west, their ends seen from '
        'the holy place (1 Kings 8:8).',
    seeAlso: [
      ScripturePassage(ScripturePassage.numbers, 4, 5, 6),
      ScripturePassage(ScripturePassage.kings1, 8, 8),
    ],
  ),
  WalkPart(
    id: 'kapporet',
    name: 'The kapporet (covering)',
    hebrew: 'כַּפֹּרֶת',
    transliteration: 'kapporet',
    text:
        'Pure gold, two cubits and a half long and a cubit and a half broad, '
        'put above upon the ark (25:17, 21). "There I will meet with thee, '
        'and I will commune with thee from above the kapporet, from between '
        'the two cherubim" (25:22).',
    passages: [ScripturePassage(1, 25, 17, 22), ScripturePassage(1, 37, 6)],
    seeAlso: [
      ScripturePassage(ScripturePassage.leviticus, 16, 2),
      ScripturePassage(ScripturePassage.romans, 3, 25),
      ScripturePassage(ScripturePassage.hebrews, 9, 5),
    ],
  ),
  WalkPart(
    id: 'cherubim',
    name: 'The cherubim',
    hebrew: 'כְּרֻבִים',
    transliteration: 'kerubim',
    text:
        'Two cherubim of beaten gold, of one piece with the kapporet at its '
        'two ends, their wings spread out on high covering it, their faces '
        'one to another, toward the kapporet (25:18–20).',
    passages: [ScripturePassage(1, 25, 18, 20), ScripturePassage(1, 37, 7, 9)],
    seeAlso: [
      ScripturePassage(ScripturePassage.ezekiel, 1, 10),
      ScripturePassage(ScripturePassage.ezekiel, 10, 20),
    ],
    notStated:
        'Exodus gives no form or height: drawn as kneeling winged figures, '
        'each with a head of four faces as Ezekiel saw the cherubim, of a '
        'man, a lion on the right, an ox on the left and an eagle (Ezekiel '
        '1:10; 10:20), the man’s face toward the other and the kapporet.',
  ),
  WalkPart(
    id: 'testimony',
    name: 'The testimony',
    hebrew: 'הָעֵדֻת',
    transliteration: 'haʿedut',
    text:
        '"Thou shalt put into the ark the testimony which I shall give '
        'thee" (25:16, 21): the two tablets of the testimony, tablets of '
        'stone written with the finger of God (31:18), written on both '
        'their sides (32:15–16). When the mishkan was raised Moses took the '
        'testimony and put it into the ark, set the poles on the ark and '
        'put the kapporet above upon it (40:20).',
    passages: [
      ScripturePassage(1, 25, 16),
      ScripturePassage(1, 25, 21),
      ScripturePassage(1, 31, 18),
      ScripturePassage(1, 32, 15, 16),
      ScripturePassage(1, 40, 20),
    ],
    seeAlso: [
      ScripturePassage(1, 34, 1, 4),
      ScripturePassage(ScripturePassage.deuteronomy, 10, 1, 5),
      ScripturePassage(ScripturePassage.kings1, 8, 9),
      ScripturePassage(ScripturePassage.hebrews, 9, 4),
    ],
    notStated:
        'The tablets’ size and shape. Drawn as two slabs of stone lying '
        'side by side within the ark, seen only before the kapporet is put '
        'upon it.',
  ),
  WalkPart(
    id: 'aaron',
    name: 'Aaron the priest',
    hebrew: 'אַהֲרֹן הַכֹּהֵן',
    transliteration: 'ʾaharon hakkohen',
    text:
        '"Take thou unto thee Aaron thy brother, and his sons with him, '
        'from among the children of Israel, that he may minister unto me in '
        'the priest’s office" (28:1). Holy garments for glory and for '
        'beauty: a breastplate, an ephod, a robe, a tunic of checker work, '
        'a turban and a sash (28:2–4). Moses brought him to the door of the '
        'tent of meeting, washed him with water, clothed him and anointed '
        'him (40:12–13; Leviticus 8:6–12).',
    passages: [
      ScripturePassage(1, 28, 1, 5),
      ScripturePassage(1, 29, 4, 9),
      ScripturePassage(1, 40, 12, 15),
    ],
    seeAlso: [
      ScripturePassage(ScripturePassage.leviticus, 8, 6, 13),
      ScripturePassage(ScripturePassage.hebrews, 5, 1, 5),
    ],
    notStated:
        'His likeness. Linen breeches from the loins to the thighs '
        '(28:42) are worn beneath and not drawn.',
  ),
  WalkPart(
    id: 'tunic',
    name: 'The tunic of checker work',
    hebrew: 'כְּתֹנֶת תַּשְׁבֵּץ',
    transliteration: 'ketonet tashbets',
    text:
        'The tunic of fine linen in checker work (28:4, 39), woven work for '
        'Aaron and for his sons (39:27).',
    passages: [ScripturePassage(1, 28, 39), ScripturePassage(1, 39, 27)],
    notStated:
        'Its length and sleeves. Drawn to the feet, seen below the robe and '
        'at the arms.',
  ),
  WalkPart(
    id: 'robe',
    name: 'The robe of the ephod',
    hebrew: 'מְעִיל הָאֵפוֹד',
    transliteration: 'meʿil haʾefod',
    text:
        'All of blue, with a hole for the head in the middle of it, bound '
        'round with woven work, that it be not torn. On its hem pomegranates '
        'of blue, purple and scarlet, and bells of gold between them round '
        'about, a bell and a pomegranate; "and his sound shall be heard when '
        'he goeth in unto the holy place before Yahweh … that he die not" '
        '(28:31–35).',
    passages: [
      ScripturePassage(1, 28, 31, 35),
      ScripturePassage(1, 39, 22, 26),
    ],
    notStated:
        'Its length and the number of bells and pomegranates: drawn to '
        'below the knee, sixteen of each.',
  ),
  WalkPart(
    id: 'ephod',
    name: 'The ephod',
    hebrew: 'אֵפוֹד',
    transliteration: 'ʾefod',
    text:
        'Of gold, blue, purple, scarlet and fine twined linen, skilfully '
        'worked, with two shoulder pieces joined at its two edges, and its '
        'band of the same work (28:6–8). On the shoulders two onyx stones '
        'in settings of gold, graven with the names of the children of '
        'Israel, six on each, according to their birth: "Aaron shall bear '
        'their names before Yahweh upon his two shoulders for a memorial" '
        '(28:9–12). The gold was beaten into thin plates and cut into wires '
        'to work in with the colours (39:3).',
    passages: [ScripturePassage(1, 28, 6, 14), ScripturePassage(1, 39, 2, 7)],
    notStated:
        'Its cut and length. Drawn as a garment from the shoulders to the '
        'hips, over the robe.',
  ),
  WalkPart(
    id: 'breastplate',
    name: 'The breastplate of judgment',
    hebrew: 'חֹשֶׁן מִשְׁפָּט',
    transliteration: 'choshen mishpat',
    text:
        'Of the ephod’s work, foursquare and doubled, a span long and a '
        'span broad, set with four rows of stones, three to a row, each '
        'graven with a name of the twelve tribes (28:15–21); bound to the '
        'ephod’s shoulder pieces by chains of gold and to its band by a '
        'lace of blue, "that the breastplate be not loosed from the ephod" '
        '(28:22–28). Aaron bears the names upon his heart, and in it the '
        'Urim and the Thummim (28:29–30).',
    passages: [ScripturePassage(1, 28, 15, 30), ScripturePassage(1, 39, 8, 21)],
    seeAlso: [
      ScripturePassage(ScripturePassage.leviticus, 8, 8),
      ScripturePassage(ScripturePassage.numbers, 27, 21),
    ],
    notStated:
        'What several of the stones are, and so their colours, which are the '
        'model’s choice. The Urim and Thummim are not described and are not '
        'drawn.',
  ),
  WalkPart(
    id: 'turban',
    name: 'The turban and the plate',
    hebrew: 'מִצְנֶפֶת וְצִיץ',
    transliteration: 'mitsnefet vetsits',
    text:
        'A turban of fine linen (28:39), and on its forefront a plate of pure '
        'gold graven like a signet, "Holiness to Yahweh", on a lace of '
        'blue: "it shall be always upon his forehead, that they may be '
        'accepted before Yahweh" (28:36–38; 39:30–31).',
    passages: [
      ScripturePassage(1, 28, 36, 39),
      ScripturePassage(1, 39, 28),
      ScripturePassage(1, 39, 30, 31),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.zechariah, 14, 20)],
    notStated: 'The turban’s shape and the plate’s size.',
  ),
  WalkPart(
    id: 'sash',
    name: 'The sash',
    hebrew: 'אַבְנֵט',
    transliteration: 'ʾavnet',
    text:
        'Of fine twined linen, blue, purple and scarlet, the embroiderer’s '
        'work (28:39; 39:29).',
    passages: [ScripturePassage(1, 28, 39), ScripturePassage(1, 39, 29)],
    notStated:
        'How it was tied. Aaron’s is under the ephod: only its ends are '
        'drawn, hanging below the band.',
  ),
  WalkPart(
    id: 'sons',
    name: 'Aaron’s sons',
    hebrew: 'בְּנֵי אַהֲרֹן',
    transliteration: 'benei ʾaharon',
    text:
        'Nadab and Abihu, Eleazar and Ithamar (28:1). For them tunics, '
        'sashes and caps, "for glory and for beauty" (28:40), and linen '
        'breeches (28:42–43). Moses brought them to the door of the tent of '
        'meeting with Aaron, washed them, clothed them and anointed them, '
        '"an everlasting priesthood throughout their generations" '
        '(40:12–15).',
    passages: [
      ScripturePassage(1, 28, 40, 43),
      ScripturePassage(1, 39, 27, 29),
      ScripturePassage(1, 40, 14, 15),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.leviticus, 8, 13)],
    notStated:
        'The caps’ (מִגְבָּעֹת) shape: drawn as round linen caps. Where '
        'the priests stand is the model’s choice.',
  ),
  WalkPart(
    id: 'wagons',
    name: 'The wagons and the oxen',
    hebrew: 'עֶגְלֹת צָב',
    transliteration: 'ʿeglot tsav',
    text:
        'On the day Moses had finished setting up the mishkan, the princes '
        'of Israel brought six covered wagons and twelve oxen, a wagon for '
        'two princes and an ox for each, before the mishkan (Numbers '
        '7:1–3). Two wagons and four oxen were given to the sons of Gershon, '
        'four wagons and eight oxen to the sons of Merari, for their '
        'service; to the sons of Kohath none, for they bore the holy things '
        'upon their shoulders (7:6–9).',
    passages: [ScripturePassage(ScripturePassage.numbers, 7, 1, 9)],
    seeAlso: [
      ScripturePassage(ScripturePassage.numbers, 4, 24, 33),
      ScripturePassage(ScripturePassage.samuel2, 6, 3, 7),
    ],
    notStated:
        'The wagons’ form; צָב is read as covered. Drawn as two-wheeled '
        'carts with a cloth hood, each drawn by two oxen, standing east of '
        'the gate: Merari’s four on the north, the side Merari camps on '
        '(3:35), and Gershon’s two on the south.',
  ),
  WalkPart(
    id: 'cloud',
    name: 'The cloud',
    hebrew: 'הֶעָנָן',
    transliteration: 'heʿanan',
    text:
        'The cloud covered the tent of meeting, and the glory of Yahweh '
        'filled the mishkan, so that Moses could not enter (40:34–35). When '
        'the cloud was taken up from over the mishkan, Israel went onward in '
        'all their journeys; if it was not taken up, they did not journey '
        '(40:36–37). On the day the mishkan was raised the cloud covered it, '
        'and so it was always: the cloud covered it by day (Numbers 9:15–16).',
    passages: [
      ScripturePassage(1, 40, 34, 38),
      ScripturePassage(ScripturePassage.numbers, 9, 15, 23),
    ],
    notStated:
        'Its shape and height. Drawn lying over the tent and rising as a '
        'pillar, as the pillar of cloud that stood over the door of the tent '
        '(Numbers 12:5; Deuteronomy 31:15).',
    seeAlso: [
      ScripturePassage(1, 13, 21, 22),
      ScripturePassage(ScripturePassage.numbers, 12, 5),
      ScripturePassage(ScripturePassage.kings1, 8, 10, 11),
    ],
  ),
  WalkPart(
    id: 'fire',
    name: 'The appearance of fire',
    hebrew: 'כְּמַרְאֵה אֵשׁ',
    transliteration: 'kemarʾeh ʾesh',
    text:
        'The cloud of Yahweh was upon the mishkan by day, and fire was in it '
        'by night, in the sight of all the house of Israel, throughout all '
        'their journeys (40:38). At evening it was upon the mishkan as the '
        'appearance of fire, until the morning (Numbers 9:15–16).',
    passages: [
      ScripturePassage(1, 40, 38),
      ScripturePassage(ScripturePassage.numbers, 9, 15, 16),
    ],
    notStated: 'Its form: drawn as fire within the cloud (40:38, "in it").',
    seeAlso: [ScripturePassage(1, 13, 21, 22)],
  ),
];

const _coveringsEye = V3(22, 22, 30);
const _coveringsTarget = V3(-14, 4, 0);

/// The mishkan as Moses raised it, step by step (Exodus 40:17–33): what
/// each step set up.
const _raising = <List<String>>[
  ['sockets', 'frames', 'bars', 'veilPillars', 'doorPillars'],
  ['linen', 'goatHair', 'ramSkins', 'tachash'],
  ['testimony', 'ark'],
  ['kapporet', 'cherubim', 'veil'],
  ['table', 'showbread', 'lampstand', 'incenseAltar'],
  ['door'],
  ['altar', 'altarVessels'],
  ['laver'],
  ['court', 'courtPillars', 'gate', 'pins'],
];

/// What is not yet set up after [step] of [_raising]: the later steps, and
/// the wagons brought on the day the work was finished (Numbers 7:1–3).
List<String> _notYet(int step) => [
  for (final parts in _raising.skip(step + 1)) ...parts,
  'wagons',
];

/// The parts of Aaron in his garments, viewed together.
const aaronParts = [
  'aaron',
  'ephod',
  'breastplate',
  'robe',
  'turban',
  'tunic',
  'sash',
];

/// The coverings, lifted before the tent is spread over the frames.
const _coverings = {
  TabernacleLayer.tachash,
  TabernacleLayer.ramSkins,
  TabernacleLayer.goatHair,
  TabernacleLayer.linen,
};

final tabernacleStations = <WalkStation>[
  WalkStation(
    title: 'The court',
    parts: ['court', 'courtPillars'],
    eye: V3(88, 46, 72),
    target: V3(-6, 0, 0),
    intro:
        '"Let them make me a sanctuary; that I may dwell among them" '
        '(Exodus 25:8). Measures are in cubits; a cubit is drawn as a royal '
        'cubit of about 52.5 cm.',
  ),
  WalkStation(
    title: 'The gate',
    parts: ['gate', 'pins'],
    eye: V3(66, eyeHeight, 3),
    target: V3(50, 2.6, 0),
  ),
  WalkStation(
    title: 'The altar',
    parts: ['altar', 'altarVessels'],
    eye: V3(37, 4.4, 7),
    target: V3(25, 1.6, 0),
  ),
  WalkStation(
    title: 'The laver',
    parts: ['laver'],
    eye: V3(18.5, 3.8, 4.5),
    target: V3(12, 1.8, 0),
  ),
  WalkStation(
    title: 'The door of the tent',
    parts: ['door'],
    eye: V3(9, eyeHeight, 0),
    target: V3(0, 4.4, 0),
  ),
  WalkStation(
    title: 'Aaron and his sons',
    parts: [...aaronParts, 'sons'],
    eye: V3(8.8, 3.3, 1.6),
    target: V3(5.6, 2.3, 0),
    intro:
        '"Thou shalt bring Aaron and his sons unto the door of the tent of '
        'meeting … and thou shalt put upon Aaron the holy garments" (Exodus '
        '40:12–13). A man is drawn about 1.75 m tall.',
  ),
  WalkStation(
    title: 'The coverings',
    parts: ['tachash', 'ramSkins'],
    eye: _coveringsEye,
    target: _coveringsTarget,
  ),
  WalkStation(
    title: 'The tent of goats’ hair',
    parts: ['goatHair'],
    eye: _coveringsEye,
    target: _coveringsTarget,
    hidden: {TabernacleLayer.tachash, TabernacleLayer.ramSkins},
  ),
  WalkStation(
    title: 'The mishkan',
    parts: ['linen'],
    eye: _coveringsEye,
    target: _coveringsTarget,
    hidden: {
      TabernacleLayer.tachash,
      TabernacleLayer.ramSkins,
      TabernacleLayer.goatHair,
    },
  ),
  WalkStation(
    title: 'Frames, bars and sockets',
    parts: ['frames', 'bars', 'sockets'],
    eye: V3(8, 13, 17),
    target: V3(-14, 3, 2),
    hidden: {
      TabernacleLayer.tachash,
      TabernacleLayer.ramSkins,
      TabernacleLayer.goatHair,
      TabernacleLayer.linen,
    },
  ),
  WalkStation(
    title: 'The table',
    parts: ['table', 'showbread'],
    eye: V3(-5.5, eyeHeight, 1),
    target: V3(-10, 1.3, -3),
  ),
  WalkStation(
    title: 'The lampstand',
    parts: ['lampstand'],
    eye: V3(-5.5, eyeHeight, -1.5),
    target: V3(-10, 2.4, 3),
  ),
  WalkStation(
    title: 'The altar of incense',
    parts: ['incenseAltar'],
    eye: V3(-12.5, eyeHeight, 1.2),
    target: V3(-17.5, 1.5, 0),
  ),
  WalkStation(
    title: 'The veil',
    parts: ['veil'],
    eye: V3(-11, eyeHeight, 0),
    target: V3(-20, 4.6, 0),
  ),
  WalkStation(
    title: 'The most holy place',
    parts: ['ark', 'kapporet', 'cherubim'],
    eye: V3(-21.2, 3.4, 2.8),
    target: V3(-25, 1.9, 0),
    intro: 'Within the veil, a cube of ten cubits (26:33).',
  ),
  // The raising, step by step (Exodus 40:17–33).
  WalkStation(
    title: 'Raising: the frames',
    parts: ['frames', 'sockets', 'bars', 'veilPillars', 'doorPillars'],
    eye: const V3(16, 15, 24),
    target: const V3(-14, 3, 0),
    hidden: {..._coverings, TabernacleLayer.priests},
    hiddenParts: _notYet(0),
    intro:
        '"On the first day of the first month in the second year … Moses '
        'reared up the mishkan, and fastened its sockets, and set up its '
        'frames, and put in its bars, and reared up its pillars" (Exodus '
        '40:17–18).',
  ),
  WalkStation(
    title: 'Raising: the tent spread over',
    parts: ['goatHair', 'linen', 'ramSkins', 'tachash'],
    eye: _coveringsEye,
    target: _coveringsTarget,
    hidden: {TabernacleLayer.priests},
    hiddenParts: _notYet(1),
    intro:
        '"And he spread abroad the tent over the mishkan, and put the '
        'covering of the tent above upon it" (40:19).',
  ),
  WalkStation(
    title: 'Raising: the testimony in the ark',
    parts: ['testimony', 'ark'],
    eye: const V3(-22.4, 4.4, 1.4),
    target: const V3(-25, .2, 0),
    hidden: {TabernacleLayer.priests},
    shown: {TabernacleLayer.testimony},
    hiddenParts: _notYet(2),
    intro:
        '"And he took and put the testimony into the ark, and set the poles '
        'on the ark" (40:20).',
  ),
  WalkStation(
    title: 'Raising: the kapporet and the veil',
    parts: ['kapporet', 'cherubim', 'veil', 'veilPillars'],
    eye: const V3(-28.6, 4.6, 2.5),
    target: const V3(-20, 2.5, 0),
    hidden: {TabernacleLayer.priests},
    hiddenParts: _notYet(3),
    intro:
        '"… and put the kapporet above upon the ark: and he brought the ark '
        'into the mishkan, and set up the veil of the screen, and screened '
        'the ark of the testimony" (40:20–21).',
  ),
  WalkStation(
    title: 'Raising: the holy place',
    parts: ['table', 'showbread', 'lampstand', 'incenseAltar'],
    eye: const V3(-2.5, 4.6, 0),
    target: const V3(-15, 1.5, 0),
    hidden: {TabernacleLayer.priests},
    hiddenParts: _notYet(4),
    intro:
        'The table on the north side, the bread set in order upon it; the '
        'lampstand over against it on the south, its lamps lit before '
        'Yahweh; the golden altar before the veil, sweet incense burnt on '
        'it (40:22–27).',
  ),
  WalkStation(
    title: 'Raising: the screen of the door',
    parts: ['door', 'doorPillars'],
    eye: const V3(14, eyeHeight, 3),
    target: const V3(0, 4.4, 0),
    hidden: {TabernacleLayer.priests},
    hiddenParts: _notYet(5),
    intro: '"And he set up the screen of the door to the mishkan" (40:28).',
  ),
  WalkStation(
    title: 'Raising: the altar',
    parts: ['altar', 'altarVessels'],
    eye: const V3(40, 6, 9),
    target: const V3(15, 2, 0),
    hidden: {TabernacleLayer.priests},
    hiddenParts: _notYet(6),
    intro:
        '"And he set the altar of burnt offering at the door of the mishkan '
        'of the tent of meeting, and offered upon it the burnt offering and '
        'the meal offering" (40:29).',
  ),
  WalkStation(
    title: 'Raising: the laver',
    parts: ['laver', 'aaron', 'sons'],
    eye: const V3(18.5, 3.8, 4.5),
    target: const V3(9, 1.8, 0),
    hiddenParts: _notYet(7),
    intro:
        '"And he set the laver between the tent of meeting and the altar, '
        'and put water there, to wash withal. And Moses and Aaron and his '
        'sons washed their hands and their feet thereat" (40:30–31).',
  ),
  WalkStation(
    title: 'Raising: the court',
    parts: ['court', 'courtPillars', 'gate'],
    eye: const V3(88, 46, 72),
    target: const V3(-6, 0, 0),
    intro:
        '"And he reared up the court round about the mishkan and the altar, '
        'and set up the screen of the gate of the court. So Moses finished '
        'the work" (40:33).',
  ),
  WalkStation(
    title: 'The cloud by day',
    parts: ['cloud'],
    eye: V3(120, 26, 95),
    target: V3(-12, 30, 0),
    night: false,
    shown: {TabernacleLayer.presence},
    intro:
        'The cloud covered the tent of meeting, and the glory of Yahweh '
        'filled the mishkan (Exodus 40:34).',
  ),
  WalkStation(
    title: 'Fire by night',
    parts: ['fire'],
    eye: V3(120, 26, 95),
    target: V3(-12, 30, 0),
    night: true,
    shown: {TabernacleLayer.presence},
    intro:
        '"In the sight of all the house of Israel, throughout all their '
        'journeys" (Exodus 40:38).',
  ),
  WalkStation(
    title: 'The camp of Israel',
    parts: ['camp'],
    eye: V3(360, 250, 300),
    target: V3(0, 0, 0),
    intro:
        '"Every man of the children of Israel shall pitch by his own '
        'standard … round about the tent of meeting" (Numbers 2:2). One tent '
        'is drawn for every 500 men numbered.',
  ),
  WalkStation(
    title: 'The Levites',
    parts: ['priests', 'kohath', 'merari', 'gershon'],
    eye: V3(110, 62, 105),
    target: V3(-8, 0, 0),
    intro:
        '"The Levites shall pitch round about the mishkan of the testimony, '
        'that there be no wrath upon the congregation" (Numbers 1:53).',
  ),
  WalkStation(
    title: 'The wagons and the oxen',
    parts: ['wagons'],
    eye: const V3(68, 10, 3),
    target: const V3(90, .8, 0),
    intro:
        '"And they brought their offering before Yahweh, six covered wagons, '
        'and twelve oxen … and they brought them before the mishkan" '
        '(Numbers 7:3).',
  ),
  WalkStation(
    title: 'The four faces',
    parts: ['faces', 'camp'],
    eye: V3(150, 210, 120),
    target: V3(0, 0, 0),
    intro:
        '"Yahweh bless you, and keep you: Yahweh make his face shine upon '
        'you" (Numbers 6:24–25). The faces of the living creatures, drawn '
        'between the Levites and the tribes, look out on every camp.',
  ),
  WalkStation(
    title: 'The camp of Judah, east',
    parts: ['judah', 'issachar', 'zebulun'],
    eye: V3(132, 20, 0),
    target: V3(226, 3, 0),
  ),
  WalkStation(
    title: 'The camp of Reuben, south',
    parts: ['reuben', 'simeon', 'gad'],
    eye: V3(0, 20, 132),
    target: V3(0, 3, 226),
  ),
  WalkStation(
    title: 'The camp of Ephraim, west',
    parts: ['ephraim', 'manasseh', 'benjamin'],
    eye: V3(-132, 20, 0),
    target: V3(-226, 3, 0),
  ),
  WalkStation(
    title: 'The camp of Dan, north',
    parts: ['dan', 'asher', 'naphtali'],
    eye: V3(0, 20, -132),
    target: V3(0, 3, -226),
  ),
];

/// The ways through the tabernacle's stations: the finished work, its
/// raising, and the camp round it.
final tabernacleTours = <WalkTour>[
  WalkTour('The finished work', [
    for (final s in tabernacleStations)
      if (!s.title.startsWith('Raising:') && !_inCamp(s)) s.title,
  ], summary: 'The court, the tent and all that is in it (Exodus 25–30).'),
  WalkTour('The raising', [
    for (final s in tabernacleStations)
      if (s.title.startsWith('Raising:')) s.title,
  ], summary: 'Moses sets the mishkan up, in the order of Exodus 40:17–33.'),
  WalkTour('The camp', [
    for (final s in tabernacleStations)
      if (_inCamp(s)) s.title,
  ], summary: 'The tribes and the Levites round about (Numbers 2–3; 7).'),
];

/// Whether [s] is one of the camp's stations, which close the list.
bool _inCamp(WalkStation s) =>
    tabernacleStations.indexOf(s) >=
    tabernacleStations.indexWhere((s) => s.title == 'The camp of Israel');

/// Where the lampstand’s flames are, for lighting the inside.
const lampLight = V3(-10, 3.3, 3);

/// The heart of the fire over the tent by night, which lights the camp.
const fireLight = V3(-15, 20, 0);

/// Whether [p] is inside the tent.
bool insideTent(V3 p) =>
    p.x > -30.3 && p.x < 0.3 && p.z.abs() < 5.3 && p.y < 10;

/// What to draw from [eye], given the layers the reader has [hidden]: what
/// is covered from the eye is left out, so near-flat layers cannot show
/// through one another.
RenderOptions tabernacleView(
  V3 eye,
  int hidden, {
  int? highlightPart,
  bool night = false,
  double fogStart = 150,
  double fogRange = 1100,
  double fogMost = .65,
  bool landHides = false,
}) {
  var mask = hidden;
  bool shown(TabernacleLayer l) => mask & l.bit == 0;
  // The cloud by day; by night, fire in it (40:38).
  if (!shown(TabernacleLayer.presence)) {
    mask |= TabernacleLayer.cloud.bit | TabernacleLayer.fire.bit;
  } else {
    // By night the fire layer brings its own cloud, lit from within.
    mask |= night ? TabernacleLayer.cloud.bit : TabernacleLayer.fire.bit;
  }
  if (!shown(TabernacleLayer.goatHair)) mask |= TabernacleLayer.goatHairTop.bit;
  final inside = insideTent(eye);
  var backdrop = 0;
  var hideIndoor = false;
  if (inside && shown(TabernacleLayer.linen)) {
    // Within the linen nothing beyond it shows.
    mask |=
        TabernacleLayer.goatHair.bit |
        TabernacleLayer.goatHairTop.bit |
        TabernacleLayer.ramSkins.bit |
        TabernacleLayer.tachash.bit |
        TabernacleLayer.court.bit |
        TabernacleLayer.camp.bit |
        TabernacleLayer.priests.bit |
        TabernacleLayer.cloud.bit |
        TabernacleLayer.fire.bit;
    backdrop = TabernacleLayer.linen.bit;
  } else if (!inside) {
    if (shown(TabernacleLayer.tachash)) mask |= TabernacleLayer.ramSkins.bit;
    if (shown(TabernacleLayer.tachash) || shown(TabernacleLayer.ramSkins)) {
      mask |= TabernacleLayer.goatHairTop.bit;
    }
    // The goats' hair reaches the ground all round.
    hideIndoor = shown(TabernacleLayer.goatHair);
  }
  return RenderOptions(
    hiddenLayers: mask,
    highlightPart: highlightPart,
    lamp: inside ? lampLight : null,
    dark: night,
    glow: night && !inside && shown(TabernacleLayer.fire) ? fireLight : null,
    hideIndoor: hideIndoor,
    backdropLayers: backdrop,
    biasLayers: inside
        ? 0
        : TabernacleLayer.goatHair.bit |
              TabernacleLayer.goatHairTop.bit |
              TabernacleLayer.ramSkins.bit |
              TabernacleLayer.tachash.bit,
    fogStart: fogStart,
    fogRange: fogRange,
    fogMost: fogMost,
    landHides: landHides,
  ).withHiddenParts(inside && eye.x < -20.3 ? _behindVeil : null);
}

/// Within the most holy place, the veil's pillars stand behind it on the
/// holy place's side, where its near-flat cells would sort wrongly against
/// them.
final _behindVeil = Uint8List(tabernacleParts.length)
  ..[tabernacleModel.partIndex('veilPillars')] = 1;

/// What is seen with each part when it is viewed on its own: the kapporet
/// and the cherubim beaten out of one piece with it (25:18–19) on the ark,
/// the bread on the table, the vessels at the altar.
List<String> tabernacleItemParts(String part) => switch (part) {
  'ark' => const ['ark', 'kapporet', 'cherubim'],
  'kapporet' || 'cherubim' => const ['kapporet', 'cherubim'],
  'table' => const ['table', 'showbread'],
  'altar' => const ['altar', 'altarVessels'],
  'door' || 'doorPillars' => const ['door', 'doorPillars'],
  'veil' || 'veilPillars' => const ['veil', 'veilPillars'],
  'aaron' ||
  'ephod' ||
  'breastplate' ||
  'robe' ||
  'turban' ||
  'tunic' ||
  'sash' => aaronParts,
  _ => [part],
};

/// The mishkan, its court and the camp round it, as a walkthrough.
final tabernacleModel = TabernacleModel._();

class TabernacleModel extends WalkModel {
  TabernacleModel._();

  @override
  String get id => 'tabernacle';
  @override
  String get title => 'The mishkan';
  @override
  String get indexTitle => 'The tabernacle';
  @override
  String get summary =>
      'The mishkan and its court from the measures of Exodus, the cloud and '
      'the fire, and the camp of Israel round about (Numbers 2–3).';
  @override
  late final List<WalkPart> parts = [
    ...tabernacleParts,
    ...wildernessEventParts,
  ];
  @override
  late final List<WalkStation> stations = [
    ...tabernacleStations,
    ...wildernessEventStations(TabernacleLayer.presence),
  ];
  @override
  List<WalkTour> get tours => [...tabernacleTours, wildernessEventTour];
  @override
  Set<String> get eventParts => wildernessEventIds;
  @override
  List<WalkModel> get sites => [
    this,
    sinaiModel,
    kadeshModel,
    moabModel,
    shilohModel,
    gibeonModel,
  ];
  @override
  String get siteName => 'On the sand';
  @override
  List<String> itemParts(String part) => tabernacleItemParts(part);
  @override
  List<WalkLayer> get layers => TabernacleLayer.values;
  @override
  int get defaultHidden =>
      TabernacleLayer.presence.bit | TabernacleLayer.testimony.bit;
  @override
  Mesh buildMesh() => buildTabernacleMesh(
    more: (b, part) => buildWildernessEvents(
      b,
      (id, build) => part(id, TabernacleLayer.people, build),
    ),
  );
  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) => tabernacleView(eye, hidden, highlightPart: highlightPart, night: night);

  @override
  String get about =>
      'Built from the measures of Exodus 25–27 and 35–40, in cubits. A '
      'cubit is drawn as a royal cubit of about 52.5 cm; the court is '
      'then about 52.5 m by 26 m.\n\n'
      'Readings chosen where the text leaves room:\n'
      '• The frames (קְרָשִׁים) are open frames, two hands joined like '
      'rungs (26:17), not solid boards.\n'
      '• The linen, "the mishkan" (26:1, 6), is laid over the frames, '
      'its cherubim seen from within; it falls to a cubit from the '
      'ground, and the goats’ hair covers that cubit (26:13).\n'
      '• The veil hangs under the gold clasps, 20 cubits in (26:33), '
      'making the most holy place a ten-cubit cube.\n'
      '• The rams’ and tachash skins have no measures and are drawn '
      'over the roof.\n'
      '• The priests wash "from" the laver (30:19), so water is poured '
      'from a ewer, and its base is a low dish to stand at.\n'
      '• Where the tent, altar and laver stand in the court, the height '
      'of the lampstand, and the cherubim’s form are not given.\n'
      '• Aaron and his sons stand at the door in the holy garments '
      '(Exodus 28; 40:12–15). The garments’ cut, the stones’ colours '
      'and the caps’ shape are the model’s choice.\n'
      '• The "Raising" stations follow the order in which Moses set the '
      'mishkan up (40:17–33). The layers menu shows the finished work.\n'
      '• The six wagons of Numbers 7 are drawn as covered carts east of '
      'the gate; their form is not given.\n\n'
      'Tap a part to see what the text says and what it leaves open.';
}

abstract final class _C {
  static const gold = 0xFFE3B649;
  static const bronze = 0xFFB27A42;
  static const silver = 0xFFD2D6DC;
  static const wood = 0xFFA87A4C;
  static const white = 0xFFFFFFFF;
  static const water = 0xFF7FA9D4;
  static const flame = 0xFFFFB12E;
  static const bread = 0xFFD8B278;
}

/// The whole scene's mesh, on the plain sand or on what [ground] lays;
/// without the camp unless [camp], and without the parts [omit] names.
Mesh buildTabernacleMesh({
  void Function(MeshBuilder b)? ground,
  bool camp = true,
  Set<String> omit = const {},
  int Function(String id)? partIndex,
  void Function(
    MeshBuilder b,
    void Function(String id, TabernacleLayer layer, void Function() build) part,
  )?
  more,
}) {
  final b = MeshBuilder();
  void part(String id, TabernacleLayer layer, void Function() build) {
    if (omit.contains(id)) return;
    if (!camp && layer == TabernacleLayer.camp) return;
    b.scoped(() {
      b.part = (partIndex ?? tabernacleModel.partIndex)(id);
      b.layer = layer.index;
      build();
    });
  }

  (ground ?? _ground)(b);
  part('court', TabernacleLayer.court, () => _hangings(b));
  part('gate', TabernacleLayer.court, () => _gate(b));
  part('courtPillars', TabernacleLayer.court, () => _courtPillars(b));
  part('pins', TabernacleLayer.court, () => _pins(b));
  part('altar', TabernacleLayer.furniture, () => _altar(b));
  part('altarVessels', TabernacleLayer.furniture, () => _altarVessels(b));
  part('laver', TabernacleLayer.furniture, () => _laver(b));
  part('door', TabernacleLayer.structure, () => _door(b, pillars: false));
  part('doorPillars', TabernacleLayer.structure, () => _door(b, screen: false));
  b.indoor = true;
  part('frames', TabernacleLayer.structure, () => _frames(b));
  part('sockets', TabernacleLayer.structure, () => _sockets(b));
  part('bars', TabernacleLayer.structure, () => _bars(b));
  part('veil', TabernacleLayer.structure, () => _veil(b, pillars: false));
  part('veilPillars', TabernacleLayer.structure, () => _veil(b, screen: false));
  part('linen', TabernacleLayer.linen, () => _linen(b));
  part('table', TabernacleLayer.furniture, () => _table(b));
  part('showbread', TabernacleLayer.furniture, () => _showbread(b));
  part('lampstand', TabernacleLayer.furniture, () => _lampstand(b));
  part('incenseAltar', TabernacleLayer.furniture, () => _incenseAltar(b));
  part('ark', TabernacleLayer.furniture, () => _ark(b));
  part('kapporet', TabernacleLayer.furniture, () => _kapporet(b));
  part('cherubim', TabernacleLayer.furniture, () => _cherubim(b));
  part('testimony', TabernacleLayer.testimony, () => _testimony(b));
  b.indoor = false;
  part('goatHair', TabernacleLayer.goatHair, () => _goatHair(b));
  part(
    'ramSkins',
    TabernacleLayer.ramSkins,
    () => _roof(b, 10.2, .15, Tex.ramSkin),
  );
  part(
    'tachash',
    TabernacleLayer.tachash,
    () => _roof(b, 10.28, .25, Tex.tachash),
  );
  part('cloud', TabernacleLayer.cloud, () => _cloud(b));
  part('fire', TabernacleLayer.fire, () => _fire(b));
  _priests(b, (id, build) => part(id, TabernacleLayer.priests, build));
  part('wagons', TabernacleLayer.camp, () => _wagons(b));
  buildCamp(b, (id, build) => part(id, TabernacleLayer.camp, build));
  more?.call(b, part);
  return b.build();
}

void _ground(MeshBuilder b) {
  b.scoped(() {
    b
      ..ground = true
      ..layer = TabernacleLayer.ground.index
      ..tex = Tex.gravel
      ..color = 0xFFF2E6D0;
    // Finer near the court, where it is walked on.
    for (var i = 0; i < 5; i++) {
      for (var j = 0; j < 5; j++) {
        final x0 = -200.0 + i * 80, z0 = -200.0 + j * 80;
        final n = (i - 2).abs() <= 1 && (j - 2).abs() <= 1 ? 16 : 6;
        b.grid(
          V3(x0, 0, z0),
          const V3(0, 0, 80),
          const V3(80, 0, 0),
          n,
          n,
          normal: V3.up,
        );
      }
    }
    // Coarser out to the camp and beyond it.
    for (var i = 0; i < 8; i++) {
      for (var j = 0; j < 8; j++) {
        final x0 = -800.0 + i * 200, z0 = -800.0 + j * 200;
        if (x0 >= -200 && x0 < 200 && z0 >= -200 && z0 < 200) continue;
        b.grid(
          V3(x0, 0, z0),
          const V3(0, 0, 200),
          const V3(200, 0, 0),
          4,
          4,
          normal: V3.up,
        );
      }
    }
  });
}

// --- The court -------------------------------------------------------------

/// The court's pillar positions, every five cubits round from the
/// north-east corner, east side first: sixty.
List<V3> courtPillarPositions() {
  final out = <V3>[];
  for (var i = 0; i < 60; i++) {
    final s = i * 5.0;
    if (s < 50) {
      out.add(V3(50, 0, -25 + s));
    } else if (s < 150) {
      out.add(V3(50 - (s - 50), 0, 25));
    } else if (s < 200) {
      out.add(V3(-50, 0, 25 - (s - 150)));
    } else {
      out.add(V3(-50 + (s - 200), 0, -25));
    }
  }
  return out;
}

const _courtHeight = 5.0;

/// How far within the pillar line the hangings hang: past the pillars'
/// sockets.
const _hangingInset = .35;

void _hangings(MeshBuilder b) {
  b
    ..tex = Tex.courtLinen
    ..doubleSided = true;
  void run(V3 from, V3 to) => b.panel(
    from + const V3(0, _courtHeight - .1, 0),
    to - from,
    const V3(0, -(_courtHeight - .25), 0),
    cell: 2.5,
  );
  // Hung within the pillars, clear of them and their sockets: south, west
  // and north whole; the east in its two fifteens.
  const e = 50 - _hangingInset, s = 25 - _hangingInset;
  run(const V3(e, 0, s), const V3(-e, 0, s));
  run(const V3(-e, 0, s), const V3(-e, 0, -s));
  run(const V3(-e, 0, -s), const V3(e, 0, -s));
  run(const V3(e, 0, -s), const V3(e, 0, -10));
  run(const V3(e, 0, 10), const V3(e, 0, s));
}

void _gate(MeshBuilder b) {
  b
    ..tex = Tex.screen
    ..doubleSided = true;
  b.panel(
    const V3(50 - _hangingInset, _courtHeight - .1, -10),
    const V3(0, 0, 20),
    const V3(0, -(_courtHeight - .25), 0),
    cell: 2.5,
  );
}

void _courtPillars(MeshBuilder b) {
  final at = courtPillarPositions();
  for (var i = 0; i < at.length; i++) {
    final p = at[i];
    b.color = _C.bronze;
    b.box(p + const V3(-.3, 0, -.3), p + const V3(.3, .35, .3));
    b.color = _C.wood;
    b.cylinder(
      p + const V3(0, .35, 0),
      p + const V3(0, 4.7, 0),
      .17,
      segments: 8,
    );
    b.color = _C.silver;
    b.cylinder(
      p + const V3(0, 4.7, 0),
      p + const V3(0, 5.05, 0),
      .2,
      r2: .27,
      segments: 8,
    );
    // A silver hook reaching inward over the linen. At a corner it
    // reaches diagonally to the junction of the two hangings.
    final inward = V3(
      p.x.abs() == 50 ? -p.x.sign : 0,
      0,
      p.z.abs() == 25 ? -p.z.sign : 0,
    );
    final tip = p + inward * (_hangingInset + .045) + const V3(0, 4.97, 0);
    b.cylinder(p + const V3(0, 4.97, 0), tip, .032, segments: 4, caps: false);
    b.cylinder(tip, tip - const V3(0, .16, 0), .032, segments: 4, caps: false);
    // Fillets.
    final next = at[(i + 1) % at.length];
    b.cylinder(
      p + const V3(0, 4.9, 0),
      next + const V3(0, 4.9, 0),
      .04,
      segments: 5,
      caps: false,
    );
  }
}

void _pins(MeshBuilder b) {
  b.color = _C.bronze;
  for (final p in courtPillarPositions()) {
    // Outward from the court's middle.
    final out = V3(
      p.x.abs() > 49.9 ? p.x.sign : 0,
      0,
      p.z.abs() > 24.9 ? p.z.sign : 0,
    ).unit;
    final peg = p + out * 3;
    b.cylinder(peg, peg + const V3(0, .3, 0), .06, segments: 5);
    b.scoped(() {
      b.color = 0xFFCDBB95;
      b.cord(
        p + const V3(0, 4.8, 0) + out * .17,
        peg + const V3(0, .25, 0),
        .03,
      );
    });
  }
}

// --- The altar and laver ---------------------------------------------------

const _altarAt = V3(25, 0, 0);
const _laverAt = V3(12, 0, 0);

void _altar(MeshBuilder b) {
  final c = _altarAt;
  b.color = _C.bronze;
  const t = .25;
  // Hollow, of boards: four walls, open above. Their outer faces are
  // drawn after, whole.
  b.box(
    c + const V3(-2.5, 0, -2.5),
    c + const V3(2.5, 3, -2.5 + t),
    open: {'-z', '+x', '-x'},
  );
  b.box(
    c + const V3(-2.5, 0, 2.5 - t),
    c + const V3(2.5, 3, 2.5),
    open: {'+z', '+x', '-x'},
  );
  b.box(
    c + const V3(-2.5, 0, -2.5 + t),
    c + const V3(-2.5 + t, 3, 2.5 - t),
    open: {'-x'},
  );
  b.box(
    c + const V3(2.5 - t, 0, -2.5 + t),
    c + const V3(2.5, 3, 2.5 - t),
    open: {'+x'},
  );
  // Each outer face: plain above the ledge, and below it the grating, a
  // network of bronze under the compass of the altar (Exodus 27:4–5),
  // drawn on the face itself so nothing stands a hair off it to flicker
  // in front of or behind it as the eye goes round.
  for (final (n, u) in const [
    (V3(0, 0, -1), V3(1, 0, 0)),
    (V3(0, 0, 1), V3(-1, 0, 0)),
    (V3(-1, 0, 0), V3(0, 0, 1)),
    (V3(1, 0, 0), V3(0, 0, -1)),
  ]) {
    final corner = c + n * 2.5 - u * 2.5;
    b.panel(
      corner + const V3(0, 1.4, 0),
      u * 5,
      const V3(0, 1.6, 0),
      normal: n,
    );
    b.scoped(() {
      b.tex = Tex.bronzeNet;
      b.panel(corner, u * 5, const V3(0, 1.4, 0), cell: 1, normal: n);
    });
  }
  // The ledge, halfway up.
  b.scoped(() {
    b.color = 0xFF9C6A38;
    const l = .22;
    b.box(
      c + const V3(-2.5 - l, 1.4, -2.5 - l),
      c + const V3(2.5 + l, 1.55, -2.5),
    );
    b.box(
      c + const V3(-2.5 - l, 1.4, 2.5),
      c + const V3(2.5 + l, 1.55, 2.5 + l),
    );
    b.box(c + const V3(-2.5 - l, 1.4, -2.5), c + const V3(-2.5, 1.55, 2.5));
    b.box(c + const V3(2.5, 1.4, -2.5), c + const V3(2.5 + l, 1.55, 2.5));
  });
  // Horns, of one piece with it.
  for (final sx in [-1.0, 1.0]) {
    for (final sz in [-1.0, 1.0]) {
      // On the corner where the walls meet.
      final base = c + V3(sx * 2.375, 3, sz * 2.375);
      b.cylinder(base, base + const V3(0, .6, 0), .12, r2: .05, segments: 8);
    }
  }
  // Rings at the grating's corners and the poles through them.
  for (final sz in [-1.0, 1.0]) {
    for (final sx in [-1.0, 1.0]) {
      final ring = c + V3(sx * 2.2, 1.3, sz * 2.64);
      b.cylinder(
        ring - const V3(.04, 0, 0),
        ring + const V3(.04, 0, 0),
        .14,
        segments: 6,
      );
    }
    b.cylinder(
      c + V3(-4.5, 1.3, sz * 2.72),
      c + V3(4.5, 1.3, sz * 2.72),
      .09,
      segments: 6,
    );
  }
  // Fire continually on the altar (Leviticus 6:13).
  hearthFire(b, c + const V3(0, 2.1, 0), halfX: 2, halfZ: 2, size: .9);
  b.scoped(() {
    b.color = 0xFF5A2A14;
    // Only its top shows, within the walls.
    b.box(
      c + const V3(-2.24, 1.9, -2.24),
      c + const V3(2.24, 2.1, 2.24),
      open: {'+x', '-x', '+z', '-z', 'bottom'},
    );
  });
}

void _altarVessels(MeshBuilder b) {
  b.color = _C.bronze;
  final c = _altarAt + const V3(0, 0, -4.6);
  // Pots for the ashes.
  for (final dx in [-1.6, -1.0]) {
    b.cylinder(c + V3(dx, 0, 0), c + V3(dx, .45, 0), .22, r2: .26, segments: 8);
  }
  // Basins.
  for (final dx in [-.2, .35]) {
    b.cylinder(c + V3(dx, 0, 0), c + V3(dx, .2, 0), .12, r2: .26, segments: 8);
  }
  // Shovels, forks and firepans, laid down.
  for (final dx in [1.0, 1.3, 1.6, 1.9]) {
    b.cylinder(c + V3(dx, .03, -.6), c + V3(dx, .03, .5), .025, segments: 4);
  }
  b.box(c + const V3(.9, 0, .5), c + const V3(1.12, .04, .8));
  b.box(c + const V3(1.2, 0, .5), c + const V3(1.42, .04, .8));
  for (final dx in [1.55, 1.65, 1.75]) {
    b.cylinder(c + V3(dx, .03, .5), c + V3(dx, .03, .8), .015, segments: 4);
  }
  b.cylinder(
    c + const V3(1.95, 0, .65),
    c + const V3(1.95, .06, .65),
    .16,
    segments: 8,
  );
}

void _laver(MeshBuilder b) {
  final c = _laverAt;
  b.color = 0xFFC99252;
  // The base (כֵּן, 30:18), drawn as a low, broad dish to stand at, catching
  // what runs off hands and feet: outside, rim, inside, floor and water.
  const dishWall = .06;
  washDish(b, c, wall: dishWall);
  // A ewer to pour from (the washing is "from it", 30:19), standing on
  // the ground beside the dish.
  b.scoped(() {
    b.color = _C.bronze;
    ewer(b, c + const V3(1.9, 0, 1.45));
  });
  // The stem, rising from the dish to the bowl.
  b.cylinder(
    c + const V3(0, dishWall, 0),
    c + const V3(0, .35, 0),
    .4,
    r2: .3,
    segments: 14,
  );
  b.cylinder(
    c + const V3(0, .35, 0),
    c + const V3(0, 1.6, 0),
    .22,
    r2: .16,
    segments: 10,
  );
  // The bowl, its wall a little thick: outside, rim, inside and floor.
  const bottom = 1.6, top = 2.45, wall = .07;
  b.cylinder(
    c + const V3(0, bottom, 0),
    c + const V3(0, top, 0),
    .45,
    r2: 1.2,
    segments: 20,
    caps: false,
  );
  b.annulus(c + const V3(0, bottom, 0), 0, .45, segments: 20, down: true);
  b.annulus(c + const V3(0, top, 0), 1.2 - wall, 1.2, segments: 20);
  const innerBottom = bottom + wall, innerFoot = .45 - wall;
  const innerTop = 1.2 - wall;
  b.cylinder(
    c + const V3(0, innerBottom, 0),
    c + const V3(0, top, 0),
    innerFoot,
    r2: innerTop,
    segments: 20,
    caps: false,
    inward: true,
  );
  b.annulus(c + const V3(0, innerBottom, 0), 0, innerFoot, segments: 20);
  // The water, filling the bowl to within a little of the rim, inside the
  // wall at that height.
  const level = 2.3;
  const atLevel =
      innerFoot +
      (innerTop - innerFoot) * (level - innerBottom) / (top - innerBottom);
  b.scoped(() {
    b.color = _C.water;
    b.annulus(c + const V3(0, level, 0), 0, atLevel - .01, segments: 20);
  });
}

// --- The tent's structure --------------------------------------------------

/// The frames' depth, not given in the text.
const frameDepth = .25;

/// The breadth of each of a frame's two hands (uprights).
const framePost = .15;

/// The frames, as (x0, x1 or z0, z1 along the wall, side): every one.
List<(double, double, String)> frameSpans() {
  final out = <(double, double, String)>[];
  for (var i = 0; i < 20; i++) {
    out.add((-30 + i * 1.5, -30 + (i + 1) * 1.5, 'south'));
  }
  for (var i = 0; i < 20; i++) {
    out.add((-30 + i * 1.5, -30 + (i + 1) * 1.5, 'north'));
  }
  out.add((-5 - frameDepth, -4.5, 'west'));
  for (var i = 0; i < 6; i++) {
    out.add((-4.5 + i * 1.5, -4.5 + (i + 1) * 1.5, 'west'));
  }
  out.add((4.5, 5 + frameDepth, 'west'));
  return out;
}

/// A box on a wall, from [a] to [b] along it, [y0] to [y1] up, [d0] to
/// [d1] out from the inside face.
void _onWall(
  MeshBuilder b,
  String side,
  double a,
  double c,
  double y0,
  double y1,
  double d0,
  double d1,
) {
  switch (side) {
    case 'south':
      b.box(V3(a, y0, 5 + d0), V3(c, y1, 5 + d1));
    case 'north':
      b.box(V3(a, y0, -5 - d1), V3(c, y1, -5 - d0));
    default:
      b.box(V3(-30 - d1, y0, a), V3(-30 - d0, y1, c));
  }
}

void _frames(MeshBuilder b) {
  b.color = _C.gold;
  const post = framePost;
  // The lowest rung clears the sockets.
  const rungs = [.62, 3.6, 6.6, 9.82];
  for (final (a, c, side) in frameSpans()) {
    // Two hands joined like a ladder's rungs.
    _onWall(b, side, a, a + post, 0, 10, 0, frameDepth);
    _onWall(b, side, c - post, c, 0, 10, 0, frameDepth);
    for (final y in rungs) {
      _onWall(b, side, a + post, c - post, y, y + .18, .03, frameDepth - .03);
    }
  }
}

void _sockets(MeshBuilder b) {
  b.color = _C.silver;
  // A talent each: about .033 cubic cubits. As narrow as the hand it takes,
  // so neighbours do not run into one another.
  // Wider and deeper than the hand standing in it; set in from the frame's
  // edge, so it keeps clear of the next frame's socket.
  const along = .2, depth = .34, height = .48;
  for (final (a, c, side) in frameSpans()) {
    for (final (from, to) in [
      (a + .005, a + .005 + along),
      (c - .005 - along, c - .005),
    ]) {
      _onWall(
        b,
        side,
        from,
        to,
        0,
        height,
        frameDepth / 2 - depth / 2,
        frameDepth / 2 + depth / 2,
      );
    }
  }
  // The veil's four, silver; the door's five are with the door.
  const s = .32;
  for (final z in veilPillarZ) {
    b.box(V3(-20 - s / 2, 0, z - s / 2), V3(-20 + s / 2, s, z + s / 2));
  }
}

void _bars(MeshBuilder b) {
  b.color = _C.gold;
  const out = frameDepth + .12;
  void bar(String side, double from, double to, double y, double d) {
    V3 at(double s) => switch (side) {
      'south' => V3(s, y, 5 + d),
      'north' => V3(s, y, -5 - d),
      _ => V3(-30 - d, y, s),
    };
    b.cylinder(at(from), at(to), .08, segments: 6);
  }

  for (final (side, from, to) in [
    ('south', -30.0, 0.0),
    ('north', -30.0, 0.0),
    ('west', -5.25, 5.25),
  ]) {
    final mid = (from + to) / 2;
    for (final y in [8.6, 1.6]) {
      bar(side, from, mid, y, out);
      bar(side, mid, to, y, out);
    }
    // The middle bar, through the midst of the frames from end to end.
    bar(side, from, to, 5, frameDepth / 2);
  }
  // Gold rings on the frames for the outer bars, each against a hand.
  for (final (a, _, side) in frameSpans()) {
    final m = a + framePost / 2;
    for (final y in [8.6, 1.6]) {
      V3 at(double s) => switch (side) {
        'south' => V3(s, y, 5 + out),
        'north' => V3(s, y, -5 - out),
        _ => V3(-30 - out, y, s),
      };
      b.cylinder(at(m - .04), at(m + .04), .12, segments: 6);
    }
  }
}

const doorPillarZ = [-5.0, -2.5, 0.0, 2.5, 5.0];
const veilPillarZ = [-3.75, -1.25, 1.25, 3.75];

void _door(MeshBuilder b, {bool pillars = true, bool screen = true}) {
  if (pillars) {
    for (final z in doorPillarZ) {
      b.color = _C.bronze;
      b.box(V3(.1 - .2, 0, z - .2), V3(.1 + .2, .3, z + .2));
      b.color = _C.gold;
      b.cylinder(V3(.1, .3, z), V3(.1, 9.6, z), .16, segments: 8, piece: 1);
      b.cylinder(V3(.1, 9.6, z), V3(.1, 10, z), .18, r2: .26, segments: 8);
    }
  }
  if (!screen) return;
  b.cylinder(const V3(.1, 9.85, -5), const V3(.1, 9.85, 5), .04, segments: 5);
  b
    ..tex = Tex.screen
    ..color = _C.white
    ..doubleSided = true;
  // Hung within the pillars.
  b.panel(
    const V3(-.35, 9.8, -4.98),
    const V3(0, 0, 9.96),
    const V3(0, -9.8, 0),
    cell: 2.6,
  );
}

void _veil(MeshBuilder b, {bool pillars = true, bool screen = true}) {
  if (pillars) {
    for (final z in veilPillarZ) {
      b.color = _C.gold;
      b.cylinder(V3(-20, .32, z), V3(-20, 10, z), .16, segments: 8);
    }
  }
  if (!screen) return;
  b
    ..tex = Tex.veil
    ..color = _C.white
    ..doubleSided = true;
  b.panel(
    const V3(-20.25, 9.95, -4.98),
    const V3(0, 0, 9.96),
    const V3(0, -9.95, 0),
    cell: 2,
  );
}

// --- The coverings ---------------------------------------------------------

/// The tent's outer half width and west face, over the frames.
const _halfWidth = 5 + frameDepth;
const _back = -30 - frameDepth;

void _linen(MeshBuilder b) {
  b
    ..tex = Tex.linen
    ..color = _C.white
    ..doubleSided = true;
  const y = 10.02, w = _halfWidth + .25, back = _back - .25;
  const drop = (28 - 2 * w) / 2;
  // Over the top, then down each side and the back.
  b.grid(
    const V3(0, y, -w),
    const V3(back, 0, 0),
    const V3(0, 0, 2 * w),
    15,
    5,
  );
  b.grid(const V3(0, y, w), const V3(back, 0, 0), const V3(0, -drop, 0), 15, 4);
  b.grid(
    const V3(0, y, -w),
    const V3(back, 0, 0),
    const V3(0, -drop, 0),
    15,
    4,
  );
  b.grid(V3(back, y, -w), const V3(0, 0, 2 * w), V3(0, -(40 + back), 0), 5, 5);
  // Fifty gold clasps where the two fives meet, 20 cubits in.
  b
    ..tex = Tex.solid
    ..color = _C.gold
    ..doubleSided = false;
  for (var i = 0; i < 50; i++) {
    final s = (i + .5) / 50 * 28;
    final V3 at;
    if (s < drop) {
      at = V3(-20, y - drop + s, w - .05);
    } else if (s < drop + 2 * w) {
      at = V3(-20, y - .05, w - (s - drop));
    } else {
      at = V3(-20, y - (s - drop - 2 * w), -w + .05);
    }
    b.sphere(at, .06, segments: 4);
  }
}

void _goatHair(MeshBuilder b) {
  b
    ..tex = Tex.goatHair
    ..color = _C.white
    ..doubleSided = true;
  const y = 10.12, w = _halfWidth + .35, back = _back - .35, front = .4;
  const drop = y; // to the ground
  b.scoped(() {
    b.layer = TabernacleLayer.goatHairTop.index;
    b.grid(
      const V3(front, y, -w),
      const V3(back - front, 0, 0),
      const V3(0, 0, 2 * w),
      15,
      5,
    );
  });
  b.grid(
    const V3(front, y, w),
    const V3(back - front, 0, 0),
    const V3(0, -drop, 0),
    15,
    5,
  );
  b.grid(
    const V3(front, y, -w),
    const V3(back - front, 0, 0),
    const V3(0, -drop, 0),
    15,
    5,
  );
  b.grid(
    const V3(back, y, -w),
    const V3(0, 0, 2 * w),
    const V3(0, -drop, 0),
    5,
    5,
  );
  // The sixth curtain doubled over the front, in small cells, since the
  // door's pillars stand just behind it.
  b.grid(
    const V3(front, y, -w),
    const V3(0, 0, 2 * w),
    const V3(0, -2, 0),
    22,
    4,
  );
  // Fifty bronze clasps.
  b
    ..tex = Tex.solid
    ..color = _C.bronze
    ..doubleSided = false;
  for (var i = 0; i < 50; i++) {
    final s = (i + .5) / 50 * (2 * drop + 2 * w);
    final V3 at;
    if (s < drop) {
      at = V3(-20, s, w + .05);
    } else if (s < drop + 2 * w) {
      at = V3(-20, y + .05, w - (s - drop));
    } else {
      at = V3(-20, y - (s - drop - 2 * w), -w - .05);
    }
    b.sphere(at, .07, segments: 4);
  }
}

void _roof(MeshBuilder b, double y, double over, Tex tex) {
  b
    ..tex = tex
    ..color = _C.white
    ..doubleSided = true;
  final w = _halfWidth + over + .35;
  b.grid(
    V3(.4 + over, y, -w),
    V3(_back - .35 - over - (.4 + over), 0, 0),
    V3(0, 0, 2 * w),
    12,
    4,
  );
  // A hem down each edge.
  b.grid(
    V3(.4 + over, y, w),
    V3(_back - .35 - over - (.4 + over), 0, 0),
    const V3(0, -.3, 0),
    12,
    1,
  );
  b.grid(
    V3(.4 + over, y, -w),
    V3(_back - .35 - over - (.4 + over), 0, 0),
    const V3(0, -.3, 0),
    12,
    1,
  );
}

// --- The holy place --------------------------------------------------------

const _tableAt = V3(-10, 0, -3);
const _lampAt = V3(-10, 0, 3);
const _incenseAt = V3(-17.5, 0, 0);

/// A crown (זֵר): a gold moulding round the box [min]–[max] at height
/// [y], standing out [out].
void _crown(MeshBuilder b, V3 min, V3 max, double y, double h, double out) {
  b.box(V3(min.x - out, y, min.z - out), V3(max.x + out, y + h, min.z));
  b.box(V3(min.x - out, y, max.z), V3(max.x + out, y + h, max.z + out));
  b.box(V3(min.x - out, y, min.z), V3(min.x, y + h, max.z));
  b.box(V3(max.x, y, min.z), V3(max.x + out, y + h, max.z));
}

void _table(MeshBuilder b) {
  b.color = _C.gold;
  final c = _tableAt;
  final min = c + const V3(-1, 0, -.5), max = c + const V3(1, 0, .5);
  b.box(V3(min.x, 1.38, min.z), V3(max.x, 1.5, max.z));
  _crown(b, min, max, 1.44, .1, .04);
  const leg = .1;
  for (final x in [min.x + .05, max.x - .05 - leg]) {
    for (final z in [min.z + .05, max.z - .05 - leg]) {
      b.box(V3(x, 0, z), V3(x + leg, 1.38, z + leg));
    }
  }
  // The border, a handbreadth, between the legs, with its crown.
  const hand = 1 / 6;
  final bmin = min + const V3(.1, 0, .1), bmax = max - const V3(.1, 0, .1);
  for (final z in [bmin.z, bmax.z - .03]) {
    b.box(V3(bmin.x, .62, z), V3(bmax.x, .62 + hand, z + .03));
  }
  for (final x in [bmin.x, bmax.x - .03]) {
    b.box(V3(x, .62, bmin.z), V3(x + .03, .62 + hand, bmax.z));
  }
  _crown(b, bmin, bmax, .62 + hand, .04, .03);
  // Rings on the feet by the border, against the legs, and the poles.
  for (final z in [min.z - .04, max.z + .04]) {
    for (final x in [min.x + .1, max.x - .1]) {
      b.cylinder(V3(x - .03, .55, z), V3(x + .03, .55, z), .09, segments: 6);
    }
    b.cylinder(
      V3(min.x - 1.4, .55, z),
      V3(max.x + 1.4, .55, z),
      .05,
      segments: 6,
    );
  }
}

void _showbread(MeshBuilder b) {
  final c = _tableAt + const V3(0, 1.5, 0);
  for (final dx in [-.5, .5]) {
    for (var i = 0; i < 6; i++) {
      b.color = _C.bread;
      final at = c + V3(dx, i * .085, 0);
      b.cylinder(at, at + const V3(0, .075, 0), .31, segments: 12);
    }
    // Frankincense on each row.
    b.color = _C.gold;
    final top = c + V3(dx, 6 * .085, 0);
    b.cylinder(top, top + const V3(0, .07, 0), .06, r2: .1, segments: 8);
    b.scoped(() {
      b.color = 0xFFF2EAD8;
      b.sphere(top + const V3(0, .08, 0), .07, segments: 6, squash: .5);
    });
  }
  // Dishes, pans, jars and bowls.
  b.color = _C.gold;
  for (final dx in [-.86, .86]) {
    b.cylinder(
      c + V3(dx, 0, -.3),
      c + V3(dx, .18, -.3),
      .05,
      r2: .04,
      segments: 8,
    );
    b.cylinder(
      c + V3(dx, .18, -.3),
      c + V3(dx, .24, -.3),
      .03,
      r2: .05,
      segments: 8,
    );
    b.cylinder(
      c + V3(dx, 0, .3),
      c + V3(dx, .05, .3),
      .05,
      r2: .09,
      segments: 8,
    );
  }
}

void _lampstand(MeshBuilder b, {bool blossoms = true}) {
  b.color = _C.gold;
  final c = _lampAt;
  const top = 3.0;
  b.cylinder(c, c + const V3(0, .12, 0), .5, r2: .42, segments: 12);
  b.cylinder(
    c + const V3(0, .12, 0),
    c + const V3(0, .4, 0),
    .42,
    r2: .12,
    segments: 12,
  );
  b.cylinder(
    c + const V3(0, .4, 0),
    c + const V3(0, top + .1, 0),
    .06,
    segments: 8,
  );

  // A cup like an almond blossom, with its knop and flower, along a stem
  // pointing [dir] at [at].
  void blossom(V3 at, V3 dir) {
    if (!blossoms) return;
    final d = dir.unit;
    b.sphere(at - d * .1, .075, segments: 6);
    b.cylinder(at, at + d * .14, .03, r2: .09, segments: 8);
    b.cylinder(
      at + d * .14,
      at + d * .19,
      .09,
      r2: .11,
      segments: 8,
      caps: false,
    );
  }

  // Four on the shaft; a knop under each pair of branches.
  for (final y in [top - .05, 2.3, 1.75, 1.05]) {
    blossom(c + V3(0, y - .15, 0), V3.up);
  }
  final lamps = <V3>[c + const V3(0, top + .1, 0)];
  for (var i = 1; i <= 3; i++) {
    final r = .42 * i;
    b.sphere(c + V3(0, top - r, 0), .09, segments: 6);
    for (final side in [-1.0, 1.0]) {
      final points = <V3>[];
      const steps = 9;
      for (var k = 0; k <= steps; k++) {
        final th = k / steps * math.pi / 2;
        points.add(c + V3(side * r * math.sin(th), top - r * math.cos(th), 0));
      }
      points.add(c + V3(side * r, top + .1, 0));
      for (var k = 0; k + 1 < points.length; k++) {
        b.cylinder(points[k], points[k + 1], .045, segments: 6, caps: false);
      }
      // Three cups on each branch.
      for (final f in [.45, .7, .9]) {
        final th = f * math.pi / 2;
        final at = c + V3(side * r * math.sin(th), top - r * math.cos(th), 0);
        blossom(at, V3(side * math.cos(th), math.sin(th), 0));
      }
      lamps.add(c + V3(side * r, top + .1, 0));
    }
  }
  // The seven lamps, giving light before it.
  for (final l in lamps) {
    b.sphere(l + const V3(0, .06, 0), .11, segments: 8, squash: .5);
    b.scoped(() {
      b
        ..emissive = true
        ..color = _C.flame;
      b.cylinder(
        l + const V3(0, .1, -.06),
        l + const V3(0, .32, -.1),
        .04,
        r2: 0,
        segments: 5,
      );
    });
  }
  // Tongs and snuff dishes.
  b.cylinder(
    c + const V3(.7, .02, -.4),
    c + const V3(1.1, .02, -.4),
    .012,
    segments: 4,
  );
  b.cylinder(
    c + const V3(.7, .02, -.36),
    c + const V3(1.1, .02, -.37),
    .012,
    segments: 4,
  );
  b.cylinder(
    c + const V3(-.9, 0, -.4),
    c + const V3(-.9, .04, -.4),
    .14,
    segments: 8,
  );
}

void _incenseAltar(MeshBuilder b) {
  b.color = _C.gold;
  final c = _incenseAt;
  final min = c + const V3(-.5, 0, -.5), max = c + const V3(.5, 0, .5);
  b.box(V3(min.x, 0, min.z), V3(max.x, 2, max.z));
  _crown(b, min, max, 1.82, .1, .04);
  for (final x in [min.x + .1, max.x - .1]) {
    for (final z in [min.z + .1, max.z - .1]) {
      b.cylinder(V3(x, 2, z), V3(x, 2.22, z), .07, r2: .025, segments: 6);
    }
  }
  for (final z in [min.z - .09, max.z + .09]) {
    b.cylinder(
      V3(c.x - .03, 1.65, z),
      V3(c.x + .03, 1.65, z),
      .09,
      segments: 6,
    );
    b.cylinder(
      V3(c.x - 1.7, 1.65, z),
      V3(c.x + 1.7, 1.65, z),
      .045,
      segments: 6,
    );
  }
  // Incense burning on it.
  b.scoped(() {
    b
      ..emissive = true
      ..color = 0xFFFFD27A;
    b.cylinder(
      c + const V3(0, 2, 0),
      c + const V3(0, 2.15, 0),
      .2,
      r2: .05,
      segments: 6,
    );
  });
}

// --- The most holy place ---------------------------------------------------

const _arkAt = V3(-25, 0, 0);
const _arkTop = 1.65;

void _ark(MeshBuilder b) {
  b.color = _C.gold;
  final c = _arkAt;
  final min = c + const V3(-1.25, 0, -.75), max = c + const V3(1.25, 0, .75);
  // Its four feet.
  for (final x in [min.x, max.x - .2]) {
    for (final z in [min.z, max.z - .2]) {
      b.box(V3(x, 0, z), V3(x + .2, .15, z + .2));
    }
  }
  b.box(V3(min.x, .15, min.z), V3(max.x, _arkTop, max.z), open: {'top'});
  // Within: its floor and walls, seen before the kapporet is put on (40:20).
  {
    final lo = V3(min.x + .04, .19, min.z + .04);
    final hi = V3(max.x - .04, _arkTop - .01, max.z - .04);
    final d = hi - lo;
    final dx = V3(d.x, 0, 0), dy = V3(0, d.y, 0), dz = V3(0, 0, d.z);
    b.panel(lo, dz, dx, cell: 1, normal: V3.up);
    b.panel(lo, dx, dy, cell: 1, normal: const V3(0, 0, 1));
    b.panel(lo + dz, dx, dy, cell: 1, normal: const V3(0, 0, -1));
    b.panel(lo, dz, dy, cell: 1, normal: const V3(1, 0, 0));
    b.panel(lo + dx, dz, dy, cell: 1, normal: const V3(-1, 0, 0));
  }
  _crown(b, min, max, _arkTop - .14, .14, .05);
  // Two rings on each side, in its feet, and the poles.
  for (final z in [min.z - .11, max.z + .11]) {
    for (final x in [min.x + .25, max.x - .25]) {
      b.cylinder(V3(x - .04, .4, z), V3(x + .04, .4, z), .11, segments: 6);
    }
    b.cylinder(V3(c.x - 3.4, .4, z), V3(c.x + 3.4, .4, z), .06, segments: 6);
  }
}

void _kapporet(MeshBuilder b) {
  b.color = 0xFFF0C653;
  final c = _arkAt;
  b.box(
    c + const V3(-1.25, _arkTop, -.75),
    c + const V3(1.25, _arkTop + .1, .75),
  );
}

void _cherubim(MeshBuilder b) {
  b.color = 0xFFF0C653;
  const base = _arkTop + .1;
  for (final side in [-1.0, 1.0]) {
    // At each end, kneeling, facing the other and the kapporet.
    final at = _arkAt + V3(side * .98, base, 0);
    final inward = V3(-side, 0, 0);
    // Knees and thighs, then the body leaning in, the head bowed.
    b.box(
      at + V3(-.13, 0, -.16) + inward * .06,
      at + V3(.13, .16, .16) + inward * .06,
    );
    final hips = at + const V3(0, .14, 0) - inward * .04;
    final shoulders = at + const V3(0, .62, 0) + inward * .06;
    b.cylinder(hips, shoulders, .12, r2: .1, segments: 10);
    b.cylinder(shoulders, shoulders + const V3(0, .06, 0), .05, segments: 6);
    // A head of four faces (Ezekiel 1:10; 10:20), the man's toward the
    // other and the kapporet (25:20).
    cherubHead(
      b,
      shoulders + V3(0, .16, 0) + inward * .07,
      facing: math.atan2(inward.z, inward.x),
      scale: .11,
      colors: CherubColors.gold(0xFFF0C653, 0xFF8E6418),
    );
    // Arms forward, toward the kapporet.
    for (final z in [-1.0, 1.0]) {
      final s = shoulders + V3(0, -.04, z * .11);
      b.tube(
        [
          s,
          s + inward * .16 + const V3(0, -.18, 0),
          s + inward * .32 + const V3(0, -.2, 0),
        ],
        .028,
        segments: 5,
      );
    }
    // Wings spread out on high (25:20): each a tapering strip rising from
    // the shoulder and reaching over the middle of the kapporet.
    b.scoped(() {
      b.doubleSided = true;
      for (final z in [-1.0, 1.0]) {
        final p0 = shoulders + V3(0, 0, z * .1);
        final p1 = at + inward * .1 + V3(0, 1.1, z * .7);
        final p2 = _arkAt + V3(side * .1, base + .98, z * .66);
        const steps = 8;
        V3 along(double t) =>
            p0 * ((1 - t) * (1 - t)) + p1 * (2 * t * (1 - t)) + p2 * (t * t);
        for (var i = 0; i < steps; i++) {
          final t0 = i / steps, t1 = (i + 1) / steps;
          // The wing's breadth, hanging below its leading edge.
          double chord(double t) => .5 * (1 - t) + .18;
          final a = along(t0), c = along(t1);
          final down0 = V3(0, -chord(t0) * .45, 0) - inward * (chord(t0) * .9);
          final down1 = V3(0, -chord(t1) * .45, 0) - inward * (chord(t1) * .9);
          b.quad(a, c, c + down1, a + down0);
        }
      }
    });
  }
}

// --- The cloud and the fire ------------------------------------------------

/// Puffs of the cloud: lying over the tent, then rising as a pillar.
List<(V3, double)> _cloudPuffs() {
  final rnd = math.Random(7);
  double jitter(double s) => (rnd.nextDouble() * 2 - 1) * s;
  final out = <(V3, double)>[];
  for (var x = -28.5; x <= -1; x += 3.4) {
    for (final z in [-4.2, 0.0, 4.2]) {
      // Resting on the skins, not sunk into them.
      out.add((
        V3(x + jitter(.8), 12.6 + rnd.nextDouble() * .5, z + jitter(.6)),
        3.1,
      ));
    }
  }
  for (var level = 0; level < 15; level++) {
    final y = 15.0 + level * 4.0;
    final spread = 3.5 + level * .25;
    final turn = rnd.nextDouble() * math.pi;
    out.add((V3(-15 + jitter(1), y, jitter(1)), 4.4 + level * .1));
    for (var k = 0; k < 5; k++) {
      final a = turn + k / 5 * math.pi * 2;
      out.add((
        V3(
          -15 + math.cos(a) * spread + jitter(.8),
          y + jitter(1.2),
          math.sin(a) * spread + jitter(.8),
        ),
        3.6 + level * .1 + jitter(.4),
      ));
    }
  }
  return out;
}

void _cloud(MeshBuilder b) {
  b.color = 0xB4F3F3F5;
  for (final (at, r) in _cloudPuffs()) {
    b.puff(at, r, segments: 12, squash: .72);
  }
}

void _fire(MeshBuilder b) {
  final rnd = math.Random(11);
  // The cloud by night: dark, and lit by the fire in it.
  b.color = 0x70C8A890;
  for (final (at, r) in _cloudPuffs()) {
    b.puff(at, r, segments: 12, squash: .72);
  }
  b.emissive = true;
  // A glow in the heart of the cloud.
  b.color = 0x99FF7A1F;
  for (var level = 0; level < 13; level++) {
    final y = 15.5 + level * 4.0;
    b.puff(
      V3(-15 + (rnd.nextDouble() - .5) * 2, y, (rnd.nextDouble() - .5) * 2),
      3.6 + rnd.nextDouble() * 1.4,
      segments: 10,
      squash: .8,
    );
  }
  // Fire within it, taller than it is broad, all the way up.
  const colours = [0xC0FFB02E, 0xC0FF7A1C, 0xC0FFD45A];
  for (var i = 0; i < 110; i++) {
    final y = 10.6 + rnd.nextDouble() * 58;
    final spread = 2.0 + (y - 10) * .05;
    final a = rnd.nextDouble() * math.pi * 2;
    final h = 2.2 + rnd.nextDouble() * 3;
    final wide = .9 + rnd.nextDouble() * 1.1;
    b
      ..color = colours[i % colours.length]
      ..puff(
        V3(
          -15 + math.cos(a) * spread * rnd.nextDouble(),
          y + h / 2,
          math.sin(a) * spread * rnd.nextDouble(),
        ),
        wide * 1.4,
        segments: 8,
        squash: h / (wide * 2.8),
      );
  }
  // Over the length of the tent, where the cloud lies on it.
  for (var x = -28.0; x <= -2; x += 2.6) {
    for (final z in [-3.0, 0.0, 3.0]) {
      final h = 1.8 + rnd.nextDouble() * 2;
      b
        ..color = colours[(x * 3 + z).round().abs() % colours.length]
        ..puff(
          V3(x + (rnd.nextDouble() - .5), 10.5 + h / 2, z),
          1.1,
          segments: 8,
          squash: h / 2.2,
        );
    }
  }
}

// --- The testimony, the priests and the wagons -----------------------------

/// The two tablets lying side by side on the ark's floor (40:20).
void _testimony(MeshBuilder b) {
  b.color = 0xFFB9B1A3;
  for (final x in [-1.12, .06]) {
    b.box(_arkAt + V3(x, .2, -.33), _arkAt + V3(x + 1.06, .32, .33), cell: 1);
  }
}

/// Where Aaron stands, at the door of the tent (40:12), facing east.
const aaronAt = V3(5.6, 0, 0);

/// Aaron and, either side of him, his four sons.
void _priests(MeshBuilder b, void Function(String id, void Function()) part) {
  b.scoped(() {
    b.origin = aaronAt;
    highPriest(b, part);
  });
  part('sons', () {
    for (final z in [-2.6, -1.3, 1.3, 2.6]) {
      b.scoped(() {
        b.origin = aaronAt + V3(-.8, 0, z);
        priestSon(b);
      });
    }
  });
}

/// The six wagons and twelve oxen before the mishkan (Numbers 7:3), east of
/// the gate, facing it: Merari's four to the north, Gershon's two to the
/// south.
void _wagons(MeshBuilder b) {
  for (var i = 0; i < 6; i++) {
    b.scoped(() {
      b.origin = V3(90, 0, -18 + i * 7.2);
      _wagon(b);
    });
  }
}

/// A two-wheeled cart with a cloth hood, its pole forward (west) to a yoke
/// on two oxen.
void _wagon(MeshBuilder b) {
  const bed = 1.0, half = 1.05, front = -1.8, back = 1.8;
  b.color = _C.wood;
  // The bed and its low sides.
  b.box(const V3(front, bed, -half), const V3(back, bed + .12, half), cell: 1);
  for (final z in [-half, half - .1]) {
    b.box(V3(front, bed + .12, z), V3(back, bed + .6, z + .1), cell: 1);
  }
  for (final x in [front, back - .1]) {
    b.box(
      V3(x, bed + .12, -half + .1),
      V3(x + .1, bed + .6, half - .1),
      cell: 1,
    );
  }
  // The axle and two wheels.
  const axle = .78;
  b.cylinder(
    const V3(0, axle, -half - .3),
    const V3(0, axle, half + .3),
    .07,
    segments: 6,
  );
  b.color = 0xFF7E5A36;
  for (final z in [-half - .22, half + .1]) {
    b.cylinder(V3(0, axle, z), V3(0, axle, z + .12), axle - .02, segments: 14);
  }
  // The pole and the yoke.
  b.color = _C.wood;
  b.cylinder(
    const V3(front, bed + .05, 0),
    const V3(front - 3.1, 1.25, 0),
    .06,
    segments: 6,
  );
  b.cylinder(
    const V3(front - 3.1, 1.3, -1.15),
    const V3(front - 3.1, 1.3, 1.15),
    .07,
    segments: 6,
  );
  // The hood: a cloth arched over the bed, open at the ends.
  b.scoped(() {
    b
      ..tex = Tex.tent
      ..color = 0xFFE6DCC6
      ..doubleSided = true;
    const n = 6, rise = .95;
    for (var k = 0; k < n; k++) {
      final a0 = math.pi * k / n, a1 = math.pi * (k + 1) / n;
      V3 at(double a, double x) =>
          V3(x, bed + .6 + math.sin(a) * rise, -math.cos(a) * half);
      for (var s = 0; s < 3; s++) {
        final x0 = front + .25 + s * 1.1, x1 = x0 + 1.1;
        b.quad(at(a0, x0), at(a1, x0), at(a1, x1), at(a0, x1));
      }
    }
  });
  // The oxen, side by side under the yoke.
  b.color = 0xFF8A6A4E;
  for (final z in [-.62, .62]) {
    ox(b, V3(front - 3.1 + .95, 0, z), const V3(-1, 0, 0), length: 2.2);
  }
}

// --- For the temples -------------------------------------------------------

/// The holy vessels as the tabernacle has them, set elsewhere: the temples
/// follow their pattern (1 Chronicles 28:11–19) where the text gives no
/// other form. Each is built about [at] on the floor.
abstract final class HolyVessels {
  static void _at(MeshBuilder b, V3 at, V3 from, void Function() build) =>
      b.scoped(() {
        b.origin = b.origin + at - V3(from.x, 0, from.z);
        build();
      });

  static void table(MeshBuilder b, V3 at, {bool bread = true}) =>
      _at(b, at, _tableAt, () {
        _table(b);
        if (bread) _showbread(b);
      });

  /// Without [blossoms], the cups, knops and flowers are left off: for
  /// lampstands drawn many times over.
  static void lampstand(MeshBuilder b, V3 at, {bool blossoms = true}) =>
      _at(b, at, _lampAt, () => _lampstand(b, blossoms: blossoms));

  static void incenseAltar(MeshBuilder b, V3 at) =>
      _at(b, at, _incenseAt, () => _incenseAltar(b));

  /// The ark with its poles, east to west (1 Kings 8:8).
  static void ark(MeshBuilder b, V3 at) => _at(b, at, _arkAt, () => _ark(b));

  /// The kapporet and its two cherubim.
  static void kapporet(MeshBuilder b, V3 at) => _at(b, at, _arkAt, () {
    _kapporet(b);
    _cherubim(b);
  });
}

/// Where each piece of furniture stands in the court and the tent, its
/// middle on the ground.
const tabernacleFurniture = <String, V3>{
  'ark': _arkAt,
  'table': _tableAt,
  'lampstand': _lampAt,
  'incenseAltar': _incenseAt,
  'altar': _altarAt,
  'laver': _laverAt,
};

/// The furniture [id] (a key of [tabernacleFurniture]) built with its
/// middle at [at] instead of its place, as the work laid out before Moses.
void tabernacleFurnitureAt(MeshBuilder b, String id, V3 at) {
  final place = tabernacleFurniture[id]!;
  b.scoped(() {
    b.origin = b.origin + at - place;
    switch (id) {
      case 'ark':
        _ark(b);
        _kapporet(b);
        _cherubim(b);
      case 'table':
        _table(b);
        _showbread(b);
      case 'lampstand':
        _lampstand(b);
      case 'incenseAltar':
        _incenseAltar(b);
      case 'altar':
        _altar(b);
      case 'laver':
        _laver(b);
    }
  });
}

/// One of the covered wagons with its two oxen, at [b]'s origin, its pole
/// toward -x.
void tabernacleWagon(MeshBuilder b) => _wagon(b);

/// The ids of the mishkan, its court, furniture and priests: everything but
/// the camp, the cloud and the fire.
final sanctuaryPartIds = [
  for (final p in tabernacleParts)
    if (!campParts.any((c) => c.id == p.id) &&
        p.id != 'wagons' &&
        p.id != 'cloud' &&
        p.id != 'fire')
      p.id,
];
