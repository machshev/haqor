// The garden of Eden on Mount Aragats, as Haqor places it (haqor-core's
// data/place_overrides.json): Eden the mountain, the one river rising on the
// caldera floor and running out by the east ravine, down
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
import 'aragats_land_data.dart' show aragatsPlaces;
import 'cherub.dart';
import 'fire.dart';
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
        'Its course is not stated. Here it rises on the caldera floor and '
        'flows out by the east ravine, down '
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
    // Keep the rim and floor at full detail even far from the garden.
    detail: (land, x, z, reach) {
      final (cx, cz, _) = aragatsPlaces["caldera"]!;
      final dx = x + land.cx - cx, dz = z + land.cz - cz;
      final radius = 5300 + reach;
      return dx * dx + dz * dz <= radius * radius ||
          AragatsLand.distanceTo(
                land.rivers['river']!,
                x,
                z,
                from: gardenStartOf(land.rivers['river']!),
              ) <
              gardenReach + 250 + reach;
    },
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
            '2:8). Here we imagine Eden on Mount Aragats, the garden on its '
            'eastern slope. The land is drawn from satellite heights, as it '
            'is today.',
      ),
      WalkStation(
        title: 'Where the river goes out',
        parts: ['eden', 'river'],
        eye: summit + const V3(500, 200, 900),
        target: riverAt(0).$1,
        intro:
            '"And a river went out of Eden to water the garden" (Genesis '
            '2:10). Here the river begins on the caldera floor, below the '
            'four peaks.',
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
    // Group short reaches so distant triangles can skip whole stretches.
    final reaches = <(RiverCourse, int, int, double, double)>[];
    for (final course in land.rivers.values) {
      for (
        var k = course == _river ? gardenStart : 0;
        k < course.length - 1;
        k += 16
      ) {
        final (x, z) = course[k];
        reaches.add((course, k, math.min(k + 16, course.length - 1), x, z));
      }
    }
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
        // Low, flat banks stay green beyond the planted garden. The
        // 16 segments of each reach span at most 1280 cubits.
        final low = ((2250 - m) / 300).clamp(0.0, 1.0);
        final flat = (1 - steep * 12).clamp(0.0, 1.0);
        var base = land.groundColor(m, steep, salt);
        if (low * flat > 0 && d > gardenReach - 200) {
          var distance = 3000.0;
          for (final (course, start, end, x, z) in reaches) {
            if ((x - c.x).abs() > distance + 1300 ||
                (z - c.z).abs() > distance + 1300) {
              continue;
            }
            distance = math.min(
              distance,
              AragatsLand.distanceTo(course, c.x, c.z, from: start, to: end),
            );
          }
          final wet = ((3000 - distance) / 2400).clamp(0.0, 1.0);
          final meadow = AragatsLand.mix(
            0xFF608A41,
            0xFF789E48,
            AragatsLand.hash(salt, 17),
          );
          base = AragatsLand.mix(
            base,
            meadow,
            low * flat * wet * wet * (3 - 2 * wet),
          );
        }
        if (d >= gardenReach + 200) return base;
        final lush = AragatsLand.mix(
          0xFF4F7E37,
          0xFF3F6B2E,
          AragatsLand.hash(salt, 11),
        );
        final t = (1 - (d - gardenReach + 200) / 400).clamp(0.0, 1.0);
        return AragatsLand.mix(base, lush, t);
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
        sourceWidth: 5,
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
    final closeViews = [keep.first, bank(midst + 8, 160), cherubimAt];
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
        final at = land.over(x, z, -.5);
        if (closeViews.any((v) => (at - v).length < 350)) {
          _crown(b, at, h, h * .36, crown);
        } else {
          AragatsLand.tree(b, at, h, crown);
        }
      }
    }
  }

  void _crown(
    MeshBuilder b,
    V3 at,
    double height,
    double r,
    int color, {
    List<int> fruit = const [],
  }) {
    final rnd = math.Random(at.x.round() ^ (at.z.round() << 12));
    final detailed = fruit.isNotEmpty;
    void limb(V3 a, V3 end, double radius, double tip) {
      b
        ..color = 0xFF58412B
        ..cylinder(
          a,
          end,
          radius,
          r2: tip,
          segments: detailed ? 8 : 5,
          caps: false,
          piece: height,
        );
    }

    final fork = at + V3((rnd.nextDouble() - .5) * r * .28, height * .38, 0);
    limb(at - V3.up * .45, fork, height * .047, height * .027);
    final top = at + V3(0, height - r * .42, 0);
    limb(fork, top, height * .03, height * .009);
    b
      ..color = AragatsLand.mix(color, 0xFFA5BA54, .2)
      ..sphere(top, r * .57, segments: detailed ? 9 : 5, squash: .82);
    final phase = rnd.nextDouble() * math.pi * 2;
    final count = detailed ? 12 : 5;
    for (var i = 0; i < count; i++) {
      final a = phase + i * 2.399963;
      final out = V3(math.cos(a), 0, math.sin(a));
      final side = V3(-out.z, 0, out.x);
      final tier = i / count;
      final joint =
          fork + V3.up * (height * (.13 + tier * .19)) + out * (r * .32);
      final end =
          at +
          V3.up * (height - r * (1.18 - tier * .64)) +
          out * (r * (.62 + rnd.nextDouble() * .18 - tier * .25));
      limb(
        fork + (top - fork) * (tier * .38),
        joint,
        height * .019,
        height * .012,
      );
      limb(joint, end, height * .013, height * .004);
      final size = r * (.42 + rnd.nextDouble() * .14);
      final shade = AragatsLand.mix(
        color,
        tier < .45 ? 0xFF213F21 : 0xFFA4B953,
        .1 + rnd.nextDouble() * .24,
      );
      b
        ..color = shade
        ..sphere(end, size, segments: detailed ? 7 : 5, squash: .82);
      if (!detailed) continue;
      final tip = end + side * (size * .72) + out * (size * .2);
      limb(joint, tip, height * .009, height * .003);
      b
        ..color = AragatsLand.mix(shade, 0xFF93AE4D, .22)
        ..sphere(tip, size * .6, segments: 6, squash: .88);
      // Hang fruit from the lower outer edge of each foliage cluster.
      final n = fruit.length == 1 ? 2 : 3;
      for (var k = 0; k < n; k++) {
        final offset = k - (n - 1) * .5;
        final stem =
            end + (out * .62 + side * (offset * .44) - V3.up * .44) * size;
        final f = stem - V3.up * (.95 + rnd.nextDouble() * .55);
        limb(stem, f, .055, .04);
        b
          ..color = fruit[(i + k * 4) % fruit.length]
          ..sphere(f, .48 + rnd.nextDouble() * .16, segments: 6, squash: 1.1);
      }
    }
  }

  void _treeOfLife(MeshBuilder b, V3 at) {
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
    _crown(b, at, 34, 13, 0xFF3F7A34, fruit: fruit);
  }

  void _treeOfKnowledge(MeshBuilder b, V3 at) {
    _crown(b, at, 26, 10, 0xFF557F35, fruit: const [0xFFE0A93A]);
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
      'from the caldera floor, out by the east ravine and '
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
/// high: the likeness of a man (Ezekiel 1:5), standing on straight legs
/// with soles like a calf's foot, sparkling like burnished brass (1:7);
/// the hands of a man under the wings (1:8); four feathered wings, two
/// stretched upward and two covering the body (1:11, 23); and a head of
/// four faces, each carved in the round (1:10). [headPart] and [wingPart],
/// when given, are the parts the head and the wings are drawn as.
void cherub(MeshBuilder b, {int? headPart, int? wingPart}) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 12;
    const brass = 0xFFC99B4E, bright = 0xFFDDB466, deep = 0xFF9A7236;
    // Straight legs, a calf's cloven hoof beneath each (1:7).
    for (final z in [-.48, .48]) {
      b.color = brass;
      loft(b, [
        (V3(.02, .55, z), .16, .16),
        (V3(0, 1.0, z), .2, .19),
        (V3(-.04, 1.9, z * 1.02), .3, .27),
        (V3(0, 2.55, z * 1.03), .27, .26),
        (V3(.02, 3.4, z * 1.03), .38, .36),
        (V3(.02, 4.2, z), .46, .44),
        (V3(0, 4.75, z * .95), .5, .48),
      ], segments: 10);
      // The pastern and the two halves of the hoof.
      b
        ..cylinder(V3(.02, .62, z), V3(.12, .28, z), .17, r2: .2, segments: 8)
        ..color = deep;
      for (final k in [-1.0, 1.0]) {
        b.sphere(V3(.2, .16, z + k * .1), .19, segments: 8, squash: .85);
      }
    }
    // The body, broad in the shoulder and chest, narrow at the waist.
    b.color = brass;
    loft(b, [
      (const V3(0, 4.2, 0), .5, .85),
      (const V3(0, 4.8, 0), .6, 1.0),
      (const V3(0, 5.5, 0), .52, .86),
      (const V3(.04, 6.2, 0), .6, .98),
      (const V3(.06, 6.8, 0), .64, 1.12),
      (const V3(0, 7.3, 0), .55, 1.18),
      (const V3(-.02, 7.62, 0), .4, .8),
      (const V3(0, 7.85, 0), .3, .36),
      (const V3(0, 8.4, 0), .3, .33),
    ]);
    // A girdle at the waist.
    b.color = deep;
    loft(b, [(const V3(0, 5.4, 0), .55, .89), (const V3(0, 5.64, 0), .56, .9)]);
    // Arms of a man, the hands under the wings on their sides (1:8).
    for (final s in [-1.0, 1.0]) {
      final shoulder = V3(0, 7.2, s * 1.12);
      final elbow = V3(-.05, 5.95, s * 1.36);
      final wrist = V3(.7, 5.45, s * .98);
      b
        ..color = brass
        ..sphere(shoulder, .36, segments: 10)
        ..cylinder(shoulder, elbow, .29, r2: .2, segments: 8, caps: false)
        ..sphere(elbow, .2, segments: 8)
        ..cylinder(elbow, wrist, .2, r2: .14, segments: 8, caps: false)
        ..color = bright
        ..sphere(wrist + V3(.14, -.04, 0), .16, segments: 8, squash: .7);
      // Fingers, and a thumb inward.
      for (var f = 0; f < 4; f++) {
        final z = s * (.98 + (f - 1.5) * .07);
        b.cylinder(
          V3(.86, 5.4, z),
          V3(1.1, 5.22 - f * .01, z),
          .045,
          r2: .035,
          segments: 4,
        );
      }
      b.cylinder(
        V3(.8, 5.44, s * .86),
        V3(.96, 5.36, s * .78),
        .045,
        segments: 4,
      );
    }
    // The head: a face each way (1:10), the man before, the lion on the
    // right side, the ox on the left, the eagle behind.
    b.scoped(() {
      if (headPart != null) b.part = headPart;
      cherubHead(b, head);
    });
    if (wingPart != null) b.part = wingPart;
    const plumage = (
      bone: 0xFFC99D58,
      coverts: 0xFFCFA660,
      flight: 0xFFD9B266,
      tips: 0xFFF3E4BE,
    );
    for (final s in [-1.0, 1.0]) {
      // Two wings stretched upward, reaching one to another over the
      // head (1:11).
      featheredWing(
        b,
        root: V3(-.5, 7.45, s * .75),
        span: V3(-.3, .9, s * .4),
        trail: V3(-.35, -.25, s),
        length: 5.6,
        cup: .06 * s,
        colors: plumage,
      );
      // Two covering the body, folded down its sides and round toward
      // the front (1:11, 23).
      featheredWing(
        b,
        root: V3(-.45, 7.15, s * 1.55),
        span: V3(.12, -1, s * .08),
        trail: V3(1, 0, -s * .3),
        length: 4.7,
        wrap: -.6 * s,
        colors: plumage,
      );
    }
  });
}

/// The middle of a cherub's head.
const head = V3(0, 8.8, 0);

/// The fire turning about a cherub: a ring of flame about its feet, each
/// tongue licking the way the ring turns, [turn] 1 or −1, so the two turn
/// every way between them (Genesis 3:24; Ezekiel 1:13).
void cherubFlame(MeshBuilder b, int turn) {
  b.scoped(() {
    b.maxSegments = 8;
    const count = 13;
    for (var k = 0; k < count; k++) {
      final a = turn * (k / count * math.pi * 2 + .2);
      final r = 2.4 + math.sin(k * 1.7) * .3;
      final base = V3(math.cos(a) * r, -.3, math.sin(a) * r);
      final along = V3(-math.sin(a), 0, math.cos(a)) * turn.toDouble();
      flameTongue(
        b,
        base,
        height: 2.2 + (math.sin(k * 2.3) + 1) * .8,
        width: .6 + math.sin(k * 1.1) * .1,
        lean: along * .35,
        sway: .14,
        phase: k * 1.3,
      );
    }
  });
}

/// The fire going up and down between the two cherubim, bright, like
/// burning coals and like lamps, with lightning going forth out of it
/// (Ezekiel 1:13–14).
void flameBetween(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 8;
    final rnd = math.Random(3);
    // A bed of coals, glowing.
    b.emissive = true;
    for (var k = 0; k < 16; k++) {
      final a = k * 2.399963, r = 2.2 * math.sqrt((k + .5) / 16);
      b
        ..color = k % 3 == 0 ? 0xFFFFB040 : 0xFFE0481A
        ..sphere(
          V3(math.cos(a) * r, .2, math.sin(a) * r * 1.3),
          .35 + rnd.nextDouble() * .25,
          segments: 6,
          squash: .55,
        );
    }
    // Tongues of flame out of them, the tallest in the middle.
    flameTongue(
      b,
      const V3(0, .1, 0),
      height: 6.8,
      width: 1.5,
      lean: const V3(.1, 0, .15),
      sway: .16,
    );
    for (var k = 0; k < 9; k++) {
      final a = k / 9 * math.pi * 2 + rnd.nextDouble() * .4;
      final r = 1.0 + rnd.nextDouble() * .9;
      final out = V3(math.cos(a), 0, math.sin(a) * 1.3);
      flameTongue(
        b,
        out * r + const V3(0, .1, 0),
        height: 3 + rnd.nextDouble() * 3.2,
        width: .6 + rnd.nextDouble() * .35,
        lean: out * .25,
        sway: .18,
        phase: k * 1.9,
      );
    }
    b.emissive = true;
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
