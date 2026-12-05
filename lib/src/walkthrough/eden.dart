// The garden of Eden on Mount Aragats, as Haqor places it (haqor-core's
// data/place_overrides.json): Eden the mountain, the one river rising at its
// highest peak, running into the caldera and out by the east ravine, down
// through the garden "eastward in Eden" on the eastern slope, and parting at
// the garden's lower edge, on the level ground at the east foot, into the
// four heads (Genesis 2:8–14).
//
// The land is today's (aragats.dart): the text says the land was changed in
// the flood, and today's land does not let one river run downhill into all
// four, so each head is drawn as tool/build_eden_courses.dart estimated it,
// by the way of least climbing, climbing where it must.

import 'dart:math' as math;

import 'aragats.dart';
import 'scene.dart';
import 'walk_model.dart';

enum EdenLayer implements WalkLayer {
  ground('Ground'),
  rivers('The river and its heads'),
  garden('The trees of the garden'),
  cherubim('The cherubim');

  const EdenLayer(this.label);
  @override
  final String label;
  @override
  bool get menu => true;
  @override
  int get bit => 1 << index;
}

const _gen = ScripturePassage.genesis, _ezek = ScripturePassage.ezekiel;
const _rev = ScripturePassage.revelation, _isa = ScripturePassage.isaiah;

/// The garden's length along the river above the parting: 8.8 km, from
/// where the river first falls less than fifty metres in a kilometre to the
/// level ground at the east foot (place_overrides.json).
const gardenLength = 8800 / cubitMetres;

/// How far the garden reaches either side of the river, in cubits: not
/// stated; the model's choice.
const gardenReach = 600.0;

const edenParts = <WalkPart>[
  WalkPart(
    id: 'eden',
    name: 'Eden, the mountain of God',
    hebrew: 'עֵדֶן',
    transliteration: 'ʿeden',
    text:
        '"And Yahweh Elohim planted a garden eastward in Eden" (Genesis '
        '2:8). Ezekiel speaks of the king of Tyre: "Thou hast been in Eden '
        'the garden of God … thou wast upon the holy mountain of God; thou '
        'hast walked up and down in the midst of the stones of fire" '
        '(Ezekiel 28:13–14). So Eden is a land, and a mountain, and the '
        'garden is in it, to the east.',
    passages: [
      ScripturePassage(_gen, 2, 8),
      ScripturePassage(_ezek, 28, 13, 14),
    ],
    seeAlso: [
      ScripturePassage(_ezek, 31, 8, 9),
      ScripturePassage(_ezek, 31, 16, 18),
      ScripturePassage(_isa, 51, 3),
      ScripturePassage(_gen, 4, 16),
    ],
    notStated:
        'Scripture gives no place on a map. Haqor places Eden on Mount '
        'Aragats in Armenia, after Kevin McFarland, its extinct caldera '
        'ringed by four peaks; Calmet held the garden was in Armenia, '
        'between the sources of the Tigris, the Euphrates, the Phasis and '
        'the Araxes. The ground is drawn from satellite heights, smoothed, '
        'so the highest peak reads about 3,950 m (it is some 4,090 m). The '
        'land is today\'s: what it was before the flood is not stated.',
    sources: [
      'Kevin McFarland, "Eden and the Ark" (intofarlands.com, 2026)',
      'Augustin Calmet, Commentaire littéral, La Genèse (Paris 1707), p. 50',
      'SRTM heights, through the Terrain Tiles (public domain)',
    ],
  ),
  WalkPart(
    id: 'river',
    name: 'The river out of Eden',
    hebrew: 'נָהָר יֹצֵא מֵעֵדֶן',
    transliteration: 'nahar yotseʾ meʿeden',
    text:
        '"And a river went out of Eden to water the garden" (Genesis 2:10). '
        'One river goes in; it waters the garden as one stream. The waters '
        'Ezekiel saw issued from under the threshold of the house eastward, '
        'and became a river, "and every thing shall live whither the river '
        'cometh" (Ezekiel 47:1–9); John saw "a pure river of water of life, '
        'clear as crystal, proceeding out of the throne of God and of the '
        'Lamb" (Revelation 22:1).',
    passages: [
      ScripturePassage(_gen, 2, 10),
      ScripturePassage(_ezek, 47, 1, 9),
      ScripturePassage(_rev, 22, 1),
    ],
    seeAlso: [
      ScripturePassage(_gen, 2, 6),
      ScripturePassage(ScripturePassage.psalms, 46, 5),
    ],
    notStated:
        'Its course is not stated. It is drawn from the highest peak into '
        'the caldera and out by the east ravine, the caldera\'s outlet, down '
        'the eastern slope, as the water runs today (the haqor app\'s '
        'tool/build_eden_courses.dart). Its breadth is the model\'s choice.',
    sources: ['SRTM heights, through the Terrain Tiles (public domain)'],
  ),
  WalkPart(
    id: 'garden',
    name: 'The garden eastward in Eden',
    hebrew: 'גַּן־בְּעֵדֶן מִקֶּדֶם',
    transliteration: 'gan-beʿeden miqqedem',
    text:
        '"And Yahweh Elohim planted a garden eastward in Eden; and there he '
        'put the man whom he had formed. And out of the ground made Yahweh '
        'Elohim to grow every tree that is pleasant to the sight, and good '
        'for food" (Genesis 2:8–9). He "put him into the garden of Eden to '
        'dress it and to keep it" (2:15).',
    passages: [ScripturePassage(_gen, 2, 8, 9), ScripturePassage(_gen, 2, 15)],
    seeAlso: [
      ScripturePassage(_gen, 13, 10),
      ScripturePassage(_isa, 51, 3),
      ScripturePassage(ScripturePassage.joel, 2, 3),
    ],
    notStated:
        'Where in Eden, and how large, is not stated. The garden is drawn '
        'on the eastern slope along the one river, from where it first '
        'falls less than fifty metres in a kilometre (about 2,100 m up) to '
        'where it first reaches level ground at the east foot (about '
        '1,830 m), 8.8 km, where it parts. How far it reaches either side '
        'of the river (here some 300 m) and which trees grew in it are the '
        'model\'s choice.',
    sources: ['The garden\'s place: haqor-core, place_overrides.json'],
  ),
  WalkPart(
    id: 'treeOfLife',
    name: 'The tree of life',
    hebrew: 'עֵץ הַחַיִּים',
    transliteration: 'ʿets haḥayyim',
    text:
        '"The tree of life also in the midst of the garden" (Genesis 2:9). '
        'After the man had eaten of the other: "lest he put forth his hand, '
        'and take also of the tree of life, and eat, and live for ever" '
        '(3:22). John saw, "in the midst of the street of it, and on either '
        'side of the river, was there the tree of life, which bare twelve '
        'manner of fruits" (Revelation 22:2); "to him that overcometh will I '
        'give to eat of the tree of life, which is in the midst of the '
        'paradise of God" (2:7).',
    passages: [
      ScripturePassage(_gen, 2, 9),
      ScripturePassage(_gen, 3, 22),
      ScripturePassage(_rev, 22, 2),
      ScripturePassage(_rev, 2, 7),
    ],
    seeAlso: [ScripturePassage(_ezek, 47, 12), ScripturePassage(_rev, 22, 14)],
    notStated:
        'Its kind and size are not stated. It stands in the midst of the '
        'garden, halfway along it, on the river\'s north bank, as John saw '
        'it by the river; its twelve kinds of fruit are drawn from '
        'Revelation 22:2.',
  ),
  WalkPart(
    id: 'treeOfKnowledge',
    name: 'The tree of the knowledge of good and evil',
    hebrew: 'עֵץ הַדַּעַת טוֹב וָרָע',
    transliteration: 'ʿets hadaʿat tov waraʿ',
    text:
        '"And the tree of knowledge of good and evil" (Genesis 2:9). "Of '
        'the tree of the knowledge of good and evil, thou shalt not eat of '
        'it: for in the day that thou eatest thereof thou shalt surely die" '
        '(2:17). The woman said, "of the fruit of the tree which is in the '
        'midst of the garden, God hath said, Ye shall not eat of it" (3:3). '
        'She "saw that the tree was good for food, and that it was pleasant '
        'to the eyes, and a tree to be desired to make one wise" (3:6).',
    passages: [
      ScripturePassage(_gen, 2, 9),
      ScripturePassage(_gen, 2, 17),
      ScripturePassage(_gen, 3, 3),
      ScripturePassage(_gen, 3, 6),
    ],
    seeAlso: [ScripturePassage(_gen, 3, 11, 12)],
    notStated:
        'Its kind and its fruit are not stated (the apple is later '
        'tradition). Both trees are "in the midst of the garden"; this one '
        'is drawn on the south bank, across the river from the tree of '
        'life, which is the model\'s choice.',
  ),
  WalkPart(
    id: 'parting',
    name: 'The parting into four heads',
    hebrew: 'וּמִשָּׁם יִפָּרֵד',
    transliteration: 'umisham yippared',
    text:
        '"And from thence it was parted, and became into four heads" '
        '(Genesis 2:10): one river into the garden, four out of it.',
    passages: [ScripturePassage(_gen, 2, 10)],
    notStated:
        'Where it parted is not stated beyond "from thence", the garden. It '
        'is drawn at the garden\'s lower edge, where the river first reaches '
        'level ground at the east foot of the mountain, since a river parts '
        'only on level ground. Today the land there does not let one river '
        'run downhill into all four; the heads are drawn as they would '
        'have to go over today\'s land.',
    sources: ['The parting\'s place: haqor-core, place_overrides.json'],
  ),
  WalkPart(
    id: 'pishon',
    name: 'Pishon',
    hebrew: 'פִּישׁוֹן',
    transliteration: 'pishon',
    text:
        '"The name of the first is Pishon: that is it which compasseth the '
        'whole land of Havilah, where there is gold; and the gold of that '
        'land is good: there is bdellium and the shoham stone" (Genesis '
        '2:11–12).',
    passages: [ScripturePassage(_gen, 2, 11, 12)],
    notStated:
        'Haqor takes the Pishon for the Rioni, the Phasis of Colchis, and '
        'Havilah for Colchis, famed for its gold, after McFarland and Calmet. '
        'From the parting it is drawn north-west round the mountain, by the '
        'way of least climbing over today\'s land: it climbs some 1,200 m '
        'over the Javakheti plateau before it meets the Rioni, so the land '
        'must have changed.',
    sources: [
      'Calmet, Commentaire littéral, La Genèse (1707), p. 57',
      'Strabo, Geography 11.2.17',
    ],
  ),
  WalkPart(
    id: 'gihon',
    name: 'Gihon',
    hebrew: 'גִּיחוֹן',
    transliteration: 'giḥon',
    text:
        '"And the name of the second river is Gihon: the same is it that '
        'compasseth the whole land of Cush" (Genesis 2:13).',
    passages: [ScripturePassage(_gen, 2, 13)],
    notStated:
        'Haqor takes the Gihon for the Araxes (Aras), and its Cush for a '
        'land in Asia on the Araxes, after Calmet and McFarland. It alone '
        'runs downhill all the way from the parting, south by the valley of '
        'the Kasakh to the Araxes in the Ararat plain: the one river\'s own '
        'water going on.',
    sources: ['Calmet, Commentaire littéral, La Genèse (1707), p. 62'],
  ),
  WalkPart(
    id: 'hiddekel',
    name: 'Hiddekel (the Tigris)',
    hebrew: 'חִדֶּקֶל',
    transliteration: 'ḥiddeqel',
    text:
        '"And the name of the third river is Hiddekel: that is it which '
        'goeth toward the east of Assyria" (Genesis 2:14). Daniel stood "by '
        'the side of the great river, which is Hiddekel" (Daniel 10:4).',
    passages: [
      ScripturePassage(_gen, 2, 14),
      ScripturePassage(ScripturePassage.daniel, 10, 4),
    ],
    notStated:
        'It is drawn south-west from the parting over the mountain\'s '
        'south-eastern skirts, across the Ararat plain, by the way of least '
        'climbing over today\'s land; it climbs some 1,950 m before it meets '
        'the Tigris between Hasankeyf and Cizre.',
  ),
  WalkPart(
    id: 'euphrates',
    name: 'Perat (the Euphrates)',
    hebrew: 'פְּרָת',
    transliteration: 'perat',
    text:
        '"And the fourth river is Perat" (Genesis 2:14), the great river, '
        'the bound of the land promised to Abram (15:18).',
    passages: [ScripturePassage(_gen, 2, 14), ScripturePassage(_gen, 15, 18)],
    notStated:
        'It is drawn south-west from the parting, west of the Hiddekel, by '
        'the way of least climbing over today\'s land; it climbs some '
        '1,570 m before it meets the Euphrates at the head of the Murat. '
        'Strabo has the Euphrates and the Araxes flow from one mountain.',
    sources: ['Strabo, Geography 11.14.2'],
  ),
  WalkPart(
    id: 'cherubim',
    name: 'The cherubim, the flame of the sword',
    hebrew: 'הַכְּרֻבִים וְאֵת לַהַט הַחֶרֶב הַמִּתְהַפֶּכֶת',
    transliteration: 'hakkeruvim weʾet lahat haḥerev hammithappekhet',
    text:
        '"So he drove out the man; and he placed at the east of the garden '
        'of Eden the cherubim, even the flame of the sword which turned '
        'every way, to keep the way of the tree of life" (Genesis 3:24). The '
        'cherubim and the flame each take the mark of the object (ʾet … '
        'weʾet), and the "and" may be read "even": the cherubim are the '
        'flame. Lahat is a noun, "the flame of the sword", and hammithappekhet '
        'is "turning itself". So Ezekiel saw the living creatures, "and I '
        'knew that they were the cherubim" (Ezekiel 10:20): "their '
        'appearance was like burning coals of fire, and like the appearance '
        'of lamps: it went up and down among the living creatures; and the '
        'fire was bright, and out of the fire went forth lightning. And the '
        'living creatures ran and returned as the appearance of a flash of '
        'lightning" (1:13–14). Each had four faces, of a man before, a lion '
        'on the right, an ox on the left and an eagle (1:10), four wings, '
        'and straight feet that sparkled "like the colour of burnished '
        'brass" (1:7).',
    passages: [
      ScripturePassage(_gen, 3, 24),
      ScripturePassage(_ezek, 1, 5, 14),
      ScripturePassage(_ezek, 10, 20),
    ],
    seeAlso: [
      ScripturePassage(_ezek, 10, 14),
      ScripturePassage(_ezek, 28, 14),
      ScripturePassage(ScripturePassage.exodus, 25, 18, 20),
      ScripturePassage(ScripturePassage.psalms, 104, 4),
    ],
    notStated:
        'Their number beyond "cherubim" (more than one), their form, and '
        'where at the east are not stated. Two are drawn, in the form '
        'Ezekiel saw, ten cubits high like the cherubim of Solomon\'s oracle '
        '(1 Kings 6:23), either side of the way in at the garden\'s east '
        'edge, the fire turning about them and going up and down between '
        'them. Reading the "and" as joining two things, the King James '
        'Version and most since have the cherubim and a separate flaming '
        'sword; here there is no sword besides the cherubim. The way into '
        'the garden is from the east, as into the house Ezekiel saw.',
  ),
  WalkPart(
    id: 'land',
    name: 'The land about the mountain',
    hebrew: 'הָאֲדָמָה',
    transliteration: 'haʾadamah',
    text:
        '"For Yahweh Elohim had not caused it to rain upon the earth, and '
        'there was not a man to till the ground. But there went up a mist '
        'from the earth, and watered the whole face of the ground" (Genesis '
        '2:5–6). The man was driven out "to till the ground from whence he '
        'was taken" (3:23).',
    passages: [ScripturePassage(_gen, 2, 5, 6), ScripturePassage(_gen, 3, 23)],
    notStated:
        'The land is drawn as it is today, from satellite heights: the '
        'plain of the Araxes to the south and Masis (Mount Ararat) on the '
        'skyline. What it was like before the flood is not stated.',
    sources: ['SRTM heights, through the Terrain Tiles (public domain)'],
  ),
];

/// The index of the point of [river] where the garden begins.
int gardenStartOf(RiverCourse river) {
  // Back up from the parting.
  var length = 0.0;
  for (var k = river.length - 1; k > 0; k--) {
    final dx = river[k].$1 - river[k - 1].$1;
    final dz = river[k].$2 - river[k - 1].$2;
    length += math.sqrt(dx * dx + dz * dz);
    if (length > gardenLength) return k;
  }
  return 0;
}

/// The garden of Eden.
final edenModel = EdenModel._();

class EdenModel extends WalkModel {
  EdenModel._();

  late final land = AragatsLand(
    centre: 'garden',
    // The garden and its edge in full.
    detail: (land, x, z, reach) =>
        AragatsLand.distanceTo(
          land.rivers['river']!,
          x,
          z,
          from: gardenStartOf(land.rivers['river']!),
        ) <
        gardenReach + 250 + reach,
  );

  RiverCourse get _river => land.rivers['river']!;

  /// The parting: the one river's last point.
  late final V3 parting = land.over(_river.last.$1, _river.last.$2);

  /// The index of the river's point where the garden begins, and of its
  /// midst.
  late final int gardenStart = gardenStartOf(_river);
  late final int midst = () {
    final total = AragatsLand.along(_river, _river.length - 1);
    final half = total - gardenLength / 2;
    for (var k = gardenStart; k < _river.length; k++) {
      if (AragatsLand.along(_river, k) >= half) return k;
    }
    return _river.length - 1;
  }();

  /// The river's point [k] and its downstream direction.
  (V3, V3) riverAt(int k) {
    final r = _river;
    final p = r[math.max(0, k - 1)], n = r[math.min(r.length - 1, k + 1)];
    final d = V3(n.$1 - p.$1, 0, n.$2 - p.$2).unit;
    return (land.over(r[k].$1, r[k].$2), d);
  }

  /// The ground at the river's point [k], [side] cubits to its left (north
  /// of an eastward river), raised [up].
  V3 bank(int k, double side, [double up = 0]) {
    final (p, d) = riverAt(k);
    final left = V3(d.z, 0, -d.x);
    final at = p + left * side;
    return land.over(at.x, at.z, up);
  }

  /// How far ([x], [z]) is from the river through the garden.
  double fromGarden(double x, double z) =>
      AragatsLand.distanceTo(_river, x, z, from: gardenStart);

  /// Where the tree of life and the tree of knowledge stand.
  V3 get treeOfLife => bank(midst, 70);
  V3 get treeOfKnowledge => bank(midst, -70);

  /// The way in at the garden's east edge, where the cherubim stand.
  late final int wayIn = math.max(gardenStart, _river.length - 5);
  V3 get cherubimAt => bank(wayIn, 110);

  @override
  String get id => 'eden';
  @override
  String get title => 'The garden of Eden';
  @override
  String get indexTitle => 'The garden of Eden';
  @override
  String get summary =>
      'The river out of Eden, the garden eastward on the mountain, and the '
      'four heads, on the land of Mount Aragats, drawn from satellite '
      'heights.';
  @override
  List<WalkPart> get parts => edenParts;
  @override
  List<WalkLayer> get layers => EdenLayer.values;
  @override
  int get defaultHidden => EdenLayer.cherubim.bit;
  @override
  double get extent => 46000;
  @override
  double get ceiling => 7500;
  @override
  double floorAt(double x, double z) => land.surface(x, z);

  @override
  late final List<WalkStation> stations = _stations();

  List<WalkStation> _stations() {
    final summit = land.place('summit');
    final caldera = land.place('caldera');
    final (mid, _) = riverAt(midst);
    final (ravine, _) = riverAt(gardenStart ~/ 2);
    final start = riverAt(gardenStart).$1;
    final cherub = cherubimAt;
    final r = land.rivers;
    V3 headAt(String name, int k) {
      final c = r[name]!;
      final p = c[math.min(k, c.length - 1)];
      return land.over(p.$1, p.$2);
    }

    return [
      WalkStation(
        title: 'Eden, the mountain of God',
        parts: ['eden', 'garden', 'land'],
        eye: land.over(5200, 9000, 2600),
        target: summit - const V3(0, 900, 0),
        intro:
            '"And Yahweh Elohim planted a garden eastward in Eden" (Genesis '
            '2:8). Mount Aragats from the south-east, the garden on its '
            'eastern slope. The land is drawn from satellite heights, as it '
            'is today.',
      ),
      WalkStation(
        title: 'Where the river goes out',
        parts: ['eden', 'river'],
        eye: summit + const V3(500, 200, 900),
        target: caldera,
        intro:
            '"And a river went out of Eden to water the garden" (Genesis '
            '2:10). From the highest peak the river runs down into the '
            'caldera.',
      ),
      WalkStation(
        title: 'The caldera',
        parts: ['eden', 'river'],
        eye: caldera + const V3(-1500, 900, 2600),
        target: caldera + const V3(2000, -300, 0),
        intro:
            '"Thou wast upon the holy mountain of God" (Ezekiel 28:14). The '
            'caldera ringed by its four peaks; its water goes out by the east '
            'ravine.',
      ),
      WalkStation(
        title: 'Down the east ravine',
        parts: ['river', 'eden'],
        eye: ravine + const V3(-1200, 700, 600),
        target: start,
        intro:
            'The one river comes down the ravine and the eastern slope toward '
            'the garden.',
      ),
      WalkStation(
        title: 'The garden eastward in Eden',
        parts: ['garden', 'river'],
        eye: parting + const V3(1800, 1300, 1400),
        target: mid,
        intro:
            '"Out of the ground made Yahweh Elohim to grow every tree that is '
            'pleasant to the sight, and good for food" (Genesis 2:9). The '
            'garden along the river, from the slope to the level ground.',
      ),
      WalkStation(
        title: 'In the midst of the garden',
        parts: ['treeOfLife', 'treeOfKnowledge'],
        eye: bank(midst + 2, 0, 30),
        target: bank(midst, 0, 12),
        intro:
            '"The tree of life also in the midst of the garden, and the tree '
            'of knowledge of good and evil" (Genesis 2:9).',
      ),
      WalkStation(
        title: 'The river waters the garden',
        parts: ['river', 'garden'],
        eye: bank(midst + 8, 160, 18),
        target: bank(midst + 2, 0, 0),
        intro:
            '"A river went out of Eden to water the garden" (Genesis 2:10). '
            'One river, through the whole garden.',
      ),
      WalkStation(
        title: 'From thence it was parted',
        parts: ['parting', 'pishon', 'gihon', 'hiddekel', 'euphrates'],
        eye: parting + const V3(-1400, 1100, -900),
        target: parting + const V3(600, -200, 900),
        intro:
            '"And from thence it was parted, and became into four heads" '
            '(Genesis 2:10). At the garden\'s lower edge, on the level ground '
            'at the east foot.',
      ),
      WalkStation(
        title: 'Pishon',
        parts: ['pishon'],
        eye: parting + const V3(1500, 1500, 2500),
        target: headAt('pishon', 90),
        intro:
            '"The name of the first is Pishon: that is it which compasseth '
            'the whole land of Havilah, where there is gold" (Genesis 2:11). '
            'North-west, round the mountain.',
      ),
      WalkStation(
        title: 'Gihon',
        parts: ['gihon'],
        eye: parting + const V3(2500, 1600, -1500),
        target: headAt('gihon', 140),
        intro:
            '"The same is it that compasseth the whole land of Cush" (Genesis '
            '2:13). South, down to the Araxes.',
      ),
      WalkStation(
        title: 'Hiddekel and Perat',
        parts: ['hiddekel', 'euphrates'],
        eye: parting + const V3(1500, 1800, -1200),
        target: headAt('hiddekel', 200),
        intro:
            '"And the name of the third river is Hiddekel … And the fourth '
            'river is Perat" (Genesis 2:14). South-west over the skirts of '
            'the mountain.',
      ),
      WalkStation(
        title: 'The way of the tree of life',
        parts: ['cherubim'],
        shown: {EdenLayer.cherubim},
        night: true,
        eye: cherub + const V3(24, 6, 7),
        target: cherub + const V3(0, 6, 0),
        intro:
            '"He placed at the east of the garden of Eden the cherubim, even '
            'the flame of the sword which turned every way, to keep the way '
            'of the tree of life" (Genesis 3:24). By night, as the fire '
            'shows.',
      ),
    ];
  }

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    final garden = partIndex('garden'), eden = partIndex('eden');
    final landPart = partIndex('land');
    final summit = land.place('summit');
    land.build(
      b,
      layer: EdenLayer.ground.index,
      farPart: landPart,
      partAt: (c, m) {
        if (fromGarden(c.x, c.z) < gardenReach) return garden;
        final dx = c.x - summit.x, dz = c.z - summit.z;
        return m > 2250 || dx * dx + dz * dz < 16000 * 16000 ? eden : landPart;
      },
      tint: (c, m, steep, salt) {
        final d = fromGarden(c.x, c.z);
        if (d >= gardenReach + 200) return null;
        final lush = AragatsLand.mix(
          0xFF4F7E37,
          0xFF3F6B2E,
          AragatsLand.hash(salt, 11),
        );
        final t = (1 - (d - gardenReach + 200) / 400).clamp(0.0, 1.0);
        return AragatsLand.mix(land.groundColor(m, steep, salt), lush, t);
      },
      fineRadius: 0,
    );

    // The river and the heads.
    final r = land.rivers;
    final river = partIndex('river'), parting = partIndex('parting');
    final near = r['river']!.length - 6;
    land
      ..river(
        b,
        r['river']!,
        width: 40,
        part: river,
        layer: EdenLayer.rivers.index,
        to: near,
      )
      ..river(
        b,
        r['river']!,
        width: 40,
        part: parting,
        layer: EdenLayer.rivers.index,
        from: near,
      );
    for (final name in ['pishon', 'gihon', 'hiddekel', 'euphrates']) {
      land
        ..river(
          b,
          r[name]!,
          width: 30,
          part: parting,
          layer: EdenLayer.rivers.index,
          to: 5,
        )
        ..river(
          b,
          r[name]!,
          width: 30,
          part: partIndex(name),
          layer: EdenLayer.rivers.index,
          from: 5,
        );
    }

    b.scoped(() {
      b
        ..overlay = true
        ..layer = EdenLayer.garden.index
        ..part = garden;
      _gardenTrees(b);
      b.part = partIndex('treeOfLife');
      _treeOfLife(b, treeOfLife);
      b.part = partIndex('treeOfKnowledge');
      _treeOfKnowledge(b, treeOfKnowledge);
    });

    b.scoped(() {
      b
        ..layer = EdenLayer.cherubim.index
        ..part = partIndex('cherubim');
      _cherubim(b);
    });
    return b.build();
  }

  /// Fruit trees through the garden, thicker by the river.
  void _gardenTrees(MeshBuilder b) {
    const spacing = 95.0;
    final r = _river;
    var minX = 1e9, maxX = -1e9, minZ = 1e9, maxZ = -1e9;
    for (var k = gardenStart; k < r.length; k++) {
      minX = math.min(minX, r[k].$1);
      maxX = math.max(maxX, r[k].$1);
      minZ = math.min(minZ, r[k].$2);
      maxZ = math.max(maxZ, r[k].$2);
    }
    const crowns = [0xFF4C7A33, 0xFF3E6A2C, 0xFF5A8A3A, 0xFF6B8F3E, 0xFF35602A];
    final keep = [treeOfLife, treeOfKnowledge];
    for (
      var gz = (minZ - gardenReach) ~/ spacing;
      gz <= (maxZ + gardenReach) ~/ spacing;
      gz++
    ) {
      for (
        var gx = (minX - gardenReach) ~/ spacing;
        gx <= (maxX + gardenReach) ~/ spacing;
        gx++
      ) {
        final x = (gx + AragatsLand.hash(gx, gz)) * spacing;
        final z = (gz + AragatsLand.hash(gz, gx + 7)) * spacing;
        final d = fromGarden(x, z);
        if (d > gardenReach || d < 40) continue;
        // Thinner toward the garden's edge.
        if (AragatsLand.hash(gx + 3, gz) > 1.1 - d / gardenReach * .6) continue;
        if (keep.any((t) => (t.x - x).abs() < 60 && (t.z - z).abs() < 60)) {
          continue;
        }
        final h = 14 + AragatsLand.hash(gx, gz + 5) * 12;
        final crown = crowns[(AragatsLand.hash(gx + 9, gz) * 5).floor()];
        AragatsLand.tree(b, land.over(x, z, -.5), h, crown);
      }
    }
  }

  void _crown(MeshBuilder b, V3 at, double height, double r, int color) {
    b
      ..color = 0xFF5B4632
      ..cylinder(at, at + V3(0, height - r, 0), height * .045, segments: 6);
    // Spreading boughs.
    for (var i = 0; i < 5; i++) {
      final a = i / 5 * math.pi * 2;
      final end =
          at + V3(math.cos(a) * r * .7, height - r * .9, math.sin(a) * r * .7);
      b.cylinder(
        at + V3(0, height * .45, 0),
        end,
        height * .02,
        segments: 4,
        caps: false,
      );
    }
    b.color = color;
    b.sphere(at + V3(0, height - r * .55, 0), r, segments: 10, squash: .7);
  }

  void _treeOfLife(MeshBuilder b, V3 at) {
    const height = 34.0, r = 13.0;
    _crown(b, at, height, r, 0xFF3F7A34);
    // Twelve manner of fruits (Revelation 22:2).
    const fruit = [
      0xFFD93A2B,
      0xFFF0A42A,
      0xFF7A3B8F,
      0xFFE8D24A,
      0xFFB8262E,
      0xFFF27E3F,
      0xFF6C2A4F,
      0xFFC7D94F,
      0xFFE35D6A,
      0xFF8E4B2A,
      0xFFF4C46A,
      0xFF4A2A6E,
    ];
    final centre = at + V3(0, height - r * .55, 0);
    for (var k = 0; k < 36; k++) {
      final a = k * 2.399963, y = 1 - (k + .5) / 36 * 1.6;
      final s = math.sqrt(math.max(0.0, 1 - y * y));
      b
        ..color = fruit[k % 12]
        ..bead(
          centre + V3(math.cos(a) * s * r, y * r * .7, math.sin(a) * s * r),
          .7,
        );
    }
  }

  void _treeOfKnowledge(MeshBuilder b, V3 at) {
    const height = 26.0, r = 10.0;
    _crown(b, at, height, r, 0xFF557F35);
    final centre = at + V3(0, height - r * .55, 0);
    for (var k = 0; k < 24; k++) {
      final a = k * 2.399963, y = 1 - (k + .5) / 24 * 1.6;
      final s = math.sqrt(math.max(0.0, 1 - y * y));
      b
        ..color = 0xFFE0A93A
        ..bead(
          centre + V3(math.cos(a) * s * r, y * r * .7, math.sin(a) * s * r),
          .65,
        );
    }
  }

  /// Two cherubim either side of the way in, facing east, and the flame of
  /// the sword turning every way about them.
  void _cherubim(MeshBuilder b) {
    final (_, d) = riverAt(wayIn);
    final at = cherubimAt;
    final yaw = math.atan2(d.z, d.x);
    final left = V3(d.z, 0, -d.x);
    for (final side in [-1.0, 1.0]) {
      final p = at + left * (side * cherubApart / 2);
      b.scoped(() {
        b
          ..origin = land.over(p.x, p.z)
          ..yaw = yaw;
        cherub(b);
        cherubFlame(b, side.round());
      });
    }
    // The fire going up and down among them, and its lightning (Ezekiel
    // 1:13).
    b.scoped(() {
      b
        ..origin = land.over(at.x, at.z)
        ..yaw = yaw;
      flameBetween(b);
    });
  }

  /// Where the fire among the cherubim lights the land by night.
  V3 get flameLight => cherubimAt + const V3(0, 6, 0);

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
    // By night the fire among the cherubim lights what is about it.
    glow: night && hidden & EdenLayer.cherubim.bit == 0 ? flameLight : null,
    fogStart: 600,
    fogRange: 90000,
    fogMost: .5,
  );

  @override
  String get about =>
      'The garden of Eden from Genesis 2–3, on the land of Mount Aragats in '
      'Armenia, where Haqor places Eden, after Kevin McFarland ("Eden and '
      'the Ark", 2026) and Augustin Calmet before him (1707).\n\n'
      'Scripture names the land, the garden, the river and its four heads, '
      'but gives no place on a map, and the flood changed the land. So:\n'
      '• Eden is the mountain, "the holy mountain of God" (Ezekiel '
      '28:13–14), and the garden is "eastward in Eden" (Genesis 2:8), on its '
      'eastern slope.\n'
      '• One river goes out of Eden to water the garden (2:10): it is drawn '
      'from the highest peak into the caldera, out by the east ravine and '
      'down the slope, as the water runs today.\n'
      '• The garden is the gentle ground along that river, from where it '
      'first falls less than fifty metres in a kilometre to the level ground '
      'at the east foot, where the river parts into four heads.\n'
      '• The heads are the Pishon (Rioni), Gihon (Araxes), Hiddekel (Tigris) '
      'and Perat (Euphrates), drawn by the way of least climbing over '
      'today\'s land; three must climb, showing how far the land has '
      'changed.\n\n'
      'The ground is drawn from SRTM satellite heights (public domain), a '
      'point every 105 m over the mountain and every 1.7 km beyond, out to '
      'Masis on the southern skyline, lowered for the curve of the earth. '
      'Royal cubits of about 52.5 cm give the scale.\n\n'
      'Tap a part to see what the text says and what it leaves open.';
}

/// How far apart the two cherubim stand, in cubits.
const cherubApart = 18.0;

/// A cherub as Ezekiel saw the living creatures, facing +x, ten cubits
/// high: straight legs, a body like burnished brass, four wings (two
/// stretched up, two covering the body), hands under the wings, and a head
/// of four faces, each carved in the round (Ezekiel 1:5–11).
void cherub(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFFC99B4E
      ..maxSegments = 12;
    // Straight feet, the soles like a calf's (1:7).
    for (final s in [-.55, .55]) {
      b
        ..cylinder(V3(0, 0, s), V3(0, 3.6, s), .32, segments: 6)
        ..sphere(V3(.15, .15, s), .42, segments: 6, squash: .5);
    }
    // The body.
    b.frameBox(
      const V3(0, 5.6, 0),
      const V3(.75, 0, 0),
      const V3(0, 2.1, 0),
      const V3(0, 0, 1.15),
      cell: 4,
    );
    // The neck.
    b.cylinder(const V3(0, 7.6, 0), const V3(0, 8.1, 0), .55, segments: 10);
    // Hands of a man under their wings (1:8).
    for (final s in [-1.0, 1.0]) {
      b
        ..cylinder(V3(.2, 7.2, s * 1.2), V3(.9, 5.2, s * 1.35), .2, segments: 5)
        ..sphere(V3(.95, 5.05, s * 1.36), .26, segments: 6);
    }
    // The head: a face each way (1:10), the man before, the lion on the
    // right side, the ox on the left, the eagle behind. Facing +x, the right
    // is +z; each face is built looking +x and turned into place.
    b
      ..color = 0xFFB98A48
      ..sphere(head, .82, segments: 12, squash: 1.1);
    for (final (turn, face) in [
      (0, _manFace),
      (1, _lionFace),
      (3, _oxFace),
      (2, _eagleFace),
    ]) {
      b.scoped(() {
        b.turns = turn;
        face(b);
      });
    }
    // Four wings: two stretched upward, joined one to another over the
    // head (1:11), two covering the body (1:23).
    b
      ..doubleSided = true
      ..color = 0xFFE3C27A;
    for (final s in [-1.0, 1.0]) {
      final root = V3(-.6, 7.2, s * 1.0);
      // Each wing in feathered strips, lighter toward the tips.
      for (var k = 0; k < 4; k++) {
        final t0 = k / 4, t1 = (k + 1) / 4;
        V3 lead(double t) =>
            lerp3(root, V3(-.7, 12.6, s * 2.4), t) + V3(0, 0, s * t * .4);
        V3 trail(double t) =>
            lerp3(root + V3(0, -.5, s * .2), V3(-1.0, 11.4, s * 4.4), t);
        b
          ..color = AragatsLand.mix(0xFFD9B266, 0xFFF1DFAE, t0)
          ..quad(lead(t0), trail(t0), trail(t1), lead(t1));
      }
      b
        ..color = 0xFFD6AE62
        ..quad(
          V3(-.8, 7.4, s * 1.1),
          V3(-.8, 3.4, s * 1.3),
          V3(-.2, 3.8, s * 1.6),
          V3(-.2, 7.2, s * 1.4),
        );
    }
  });
}

/// The middle of a cherub's head.
const head = V3(0, 8.8, 0);

/// [p] about the head's middle.
V3 _h(double x, double y, double z) => head + V3(x, y, z);

void _eyes(MeshBuilder b, double x, double y, double apart, double r) {
  b.color = 0xFF1E1610;
  for (final s in [-1.0, 1.0]) {
    b.sphere(_h(x, y, s * apart), r, segments: 6);
  }
}

/// A pyramid from the square about [base] ([halfY] by [halfZ] across x) to
/// [tip].
void _point(MeshBuilder b, V3 base, double halfY, double halfZ, V3 tip) {
  final c = [
    base + V3(0, halfY, -halfZ),
    base + V3(0, halfY, halfZ),
    base + V3(0, -halfY, halfZ),
    base + V3(0, -halfY, -halfZ),
  ];
  for (var i = 0; i < 4; i++) {
    final a = c[i], d = c[(i + 1) % 4];
    b.tri(tip, a, d, normal: (a - tip).cross(d - tip).unit * -1);
  }
}

/// The face of a man (1:10): brow, eyes, nose, cheeks, lips and chin.
void _manFace(MeshBuilder b) {
  b.color = 0xFFD8A878;
  b
    ..sphere(_h(.5, -.05, 0), .55, segments: 10, squash: 1.2)
    ..sphere(_h(.62, -.2, .3), .28, segments: 8)
    ..sphere(_h(.62, -.2, -.3), .28, segments: 8)
    ..sphere(_h(.66, -.58, 0), .24, segments: 8, squash: .8)
    ..cylinder(_h(.88, .26, -.34), _h(.88, .26, .34), .08, segments: 6);
  _point(b, _h(.95, -.08, 0), .2, .1, _h(1.2, -.22, 0));
  _eyes(b, .9, .12, .2, .07);
  b
    ..color = 0xFFA05A44
    ..cylinder(_h(.98, -.4, -.15), _h(.98, -.4, .15), .05, segments: 5);
  // The hair, over the crown and down the back of this face.
  b
    ..color = 0xFF5A3E26
    ..sphere(_h(.35, .5, 0), .5, segments: 10, squash: .55);
}

/// The face of a lion (1:10): muzzle, nose, eyes, ears and a mane.
void _lionFace(MeshBuilder b) {
  b.color = 0xFF9A5A22;
  // The mane, spread about the face, broad above and below, narrow at the
  // sides so it keeps clear of the faces either side.
  for (var k = 0; k < 14; k++) {
    final a = k / 14 * math.pi * 2;
    final y = math.sin(a), z = math.cos(a);
    b.cylinder(
      _h(.5, y * .55, z * .35),
      _h(.12, y * 1.25, z * .62),
      .3,
      r2: 0,
      segments: 5,
    );
  }
  b
    ..color = 0xFFD8A040
    ..sphere(_h(.62, .05, 0), .5, segments: 10)
    ..sphere(_h(1.0, -.22, 0), .36, segments: 10, squash: .8)
    ..sphere(_h(.95, -.46, 0), .2, segments: 6, squash: .7);
  b
    ..color = 0xFF2A1A12
    ..sphere(_h(1.3, -.1, 0), .11, segments: 6);
  _eyes(b, 1.0, .18, .2, .07);
  b.color = 0xFFC08A36;
  for (final s in [-1.0, 1.0]) {
    b.cylinder(
      _h(.5, .5, s * .28),
      _h(.45, .82, s * .34),
      .14,
      r2: 0,
      segments: 5,
    );
  }
}

/// The face of an ox (1:10): broad muzzle, nostrils, eyes, ears and horns.
void _oxFace(MeshBuilder b) {
  b.color = 0xFF7A5034;
  b
    ..frameBox(
      _h(.72, .18, 0),
      const V3(.2, 0, 0),
      const V3(0, .34, 0),
      const V3(0, 0, .36),
      cell: 2,
    )
    ..frameBox(
      _h(1.0, -.32, 0),
      const V3(.24, 0, 0),
      const V3(0, .26, 0),
      const V3(0, 0, .3),
      cell: 2,
    );
  b
    ..color = 0xFF3A2418
    ..sphere(_h(1.24, -.3, .13), .07, segments: 5)
    ..sphere(_h(1.24, -.3, -.13), .07, segments: 5);
  _eyes(b, .93, .22, .3, .07);
  for (final s in [-1.0, 1.0]) {
    b
      ..color = 0xFF6A4630
      ..cylinder(
        _h(.55, .32, s * .38),
        _h(.5, .42, s * .62),
        .12,
        r2: .03,
        segments: 5,
      )
      ..color = 0xFFE6D8B8
      ..tube(
        [_h(.6, .5, s * .3), _h(.6, .7, s * .55), _h(.68, 1.05, s * .62)],
        .07,
        segments: 5,
      );
  }
}

/// The face of an eagle (1:10): feathered head, hooked beak and eyes.
void _eagleFace(MeshBuilder b) {
  b.color = 0xFF8A6238;
  b.sphere(_h(.55, .05, 0), .52, segments: 10, squash: 1.05);
  b.color = 0xFFEDE6D6;
  b.sphere(_h(.62, .18, 0), .42, segments: 10);
  b
    ..color = 0xFFE8B030
    ..cylinder(_h(.92, .02, 0), _h(1.42, -.12, 0), .2, r2: .03, segments: 8)
    ..cylinder(_h(1.42, -.12, 0), _h(1.34, -.34, 0), .05, r2: .01, segments: 5);
  _eyes(b, .9, .24, .22, .07);
  b
    ..color = 0xFF6A4628
    ..cylinder(_h(.88, .34, -.32), _h(.88, .34, .32), .06, segments: 5);
}

/// The fire turning about a cherub: tongues of flame climbing round it,
/// [turn] 1 or −1 the way they wind, so the two turn every way between
/// them (Genesis 3:24; Ezekiel 1:13).
void cherubFlame(MeshBuilder b, int turn) {
  b.scoped(() {
    b
      ..emissive = true
      ..tex = Tex.solid
      ..maxSegments = 5;
    for (var k = 0; k < 40; k++) {
      final a = turn * k * .55, y = .2 + k * .3;
      final r = 2.3 + math.sin(k * 1.7) * .35;
      final base = V3(math.cos(a) * r, y, math.sin(a) * r);
      // Each tongue leans along the way the fire turns, and up: orange
      // without, a bright core within.
      final along = V3(-math.sin(a), 0, math.cos(a)) * turn.toDouble();
      final rise = 1.1 + (k % 4) * .25;
      final tip = base + along * .7 + V3(0, rise, 0);
      final core = base + along * .4 + V3(0, rise * .6, 0);
      b
        ..color = k.isEven ? 0xFFFF6A1A : 0xFFFF8E2A
        ..cylinder(base, tip, .24, r2: 0, caps: false)
        ..color = 0xFFFFE9A0
        ..cylinder(base + along * .05, core, .13, r2: 0, caps: false);
    }
  });
}

/// The fire going up and down between the two cherubim, bright, with
/// lightning going forth out of it (Ezekiel 1:13–14).
void flameBetween(MeshBuilder b) {
  b.scoped(() {
    b
      ..emissive = true
      ..tex = Tex.solid
      ..maxSegments = 6;
    final rnd = math.Random(3);
    for (var k = 0; k < 18; k++) {
      final x = rnd.nextDouble() * 3 - 1.5, z = rnd.nextDouble() * 5 - 2.5;
      final h = 3 + rnd.nextDouble() * 7;
      b
        ..color = k.isEven ? 0xFFFF6A1A : 0xFFFF8E2A
        ..cylinder(
          V3(x, 0, z),
          V3(x * .6, h, z * .6),
          .35 + h * .04,
          r2: 0,
          caps: false,
        )
        ..color = 0xFFFFE9A0
        ..cylinder(
          V3(x, 0, z),
          V3(x * .7, h * .6, z * .7),
          .18 + h * .02,
          r2: 0,
          caps: false,
        );
    }
    // Coals of fire at its root.
    b.color = 0xFFFF5A1A;
    for (var k = 0; k < 9; k++) {
      final a = k / 9 * math.pi * 2;
      b.sphere(
        V3(math.cos(a) * 1.4, .25, math.sin(a) * 1.8),
        .45,
        segments: 5,
        squash: .6,
      );
    }
    // Lightning, out of the fire, toward each cherub and up.
    b.color = 0xFFEAF2FF;
    for (final (to, salt) in [
      (const V3(.5, 9.5, cherubApart / 2 - 1.5), 1),
      (const V3(-.5, 8.5, -cherubApart / 2 + 1.5), 2),
      (const V3(.8, 14, 1.5), 3),
    ]) {
      final r = math.Random(salt);
      var p = const V3(0, 6, 0);
      for (var s = 1; s <= 5; s++) {
        final q =
            lerp3(const V3(0, 6, 0), to, s / 5) +
            (s < 5
                ? V3(
                        r.nextDouble() - .5,
                        r.nextDouble() - .5,
                        r.nextDouble() - .5,
                      ) *
                      1.6
                : V3.zero);
        b.cord(p, q, .12);
        p = q;
      }
    }
  });
}
