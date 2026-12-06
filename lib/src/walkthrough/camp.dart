// The camp of Israel round the tent of meeting (Numbers 2–3): the twelve
// tribes in four camps of three, each under its standard, and the Levites
// between them and the court. See doc/tabernacle.md for the readings chosen.
//
// The camp is drawn about the court's middle, x east, z south, in cubits,
// with one tent for every [menPerTent] men numbered.

import 'dart:math' as math;

import 'scene.dart';
import 'tabernacle_model.dart';

/// Men numbered to each tent drawn.
const menPerTent = 500;

/// The four sides, as Numbers 2 names them.
enum CampSide {
  east('on the east side, toward the sunrising', V3(1, 0, 0)),
  south('on the south side', V3(0, 0, 1)),
  west('on the west side', V3(-1, 0, 0)),
  north('on the north side', V3(0, 0, -1));

  const CampSide(this.words, this.out);
  final String words;

  /// Outward from the tent of meeting.
  final V3 out;

  /// Along the side, at right angles to [out].
  V3 get across => V3(-out.z, 0, out.x);
}

/// A tribe as Numbers 1–2 count and place it, with the sign drawn for it.
class CampTribe {
  const CampTribe({
    required this.id,
    required this.name,
    required this.hebrew,
    required this.transliteration,
    required this.side,
    required this.rank,
    required this.men,
    required this.prince,
    required this.verse,
    required this.census,
    required this.banner,
    required this.colour,
    required this.emblem,
    required this.emblemQuote,
    required this.emblemPassage,
  });

  final String id, name, hebrew, transliteration;
  final CampSide side;

  /// 0 for the tribe whose name the camp bears, then 1 and 2 in the order
  /// Numbers 2 gives.
  final int rank;

  /// Numbered from twenty years old, all able to go to war (1:3).
  final int men;
  final String prince;

  /// Where Numbers 2 places it, and where Numbers 1 counts it.
  final int verse, census;

  /// Its sign's texture and field colour.
  final Tex banner;
  final int colour;

  /// What its sign is drawn with, and why: the text gives no device.
  final String emblem, emblemQuote;
  final ScripturePassage emblemPassage;

  int get tents => (men / menPerTent).round();
}

const _gen = ScripturePassage.genesis, _deut = ScripturePassage.deuteronomy;

/// The twelve, in the order of Numbers 2.
const campTribes = <CampTribe>[
  CampTribe(
    id: 'judah',
    name: 'Judah',
    hebrew: 'יְהוּדָה',
    transliteration: 'Yehudah',
    side: CampSide.east,
    rank: 0,
    men: 74600,
    prince: 'Nahshon son of Amminadab',
    verse: 3,
    census: 26,
    banner: Tex.bannerJudah,
    colour: 0xFF9B1C1C,
    emblem: 'a lion',
    emblemQuote: '“Judah is a lion’s whelp”',
    emblemPassage: ScripturePassage(_gen, 49, 9),
  ),
  CampTribe(
    id: 'issachar',
    name: 'Issachar',
    hebrew: 'יִשָּׂשכָר',
    transliteration: 'Yissakhar',
    side: CampSide.east,
    rank: 1,
    men: 54400,
    prince: 'Nethanel son of Zuar',
    verse: 5,
    census: 28,
    banner: Tex.bannerIssachar,
    colour: 0xFF1F3A6B,
    emblem: 'an ass couching between two burdens',
    emblemQuote: '“Issachar is a strong ass couching down between two burdens”',
    emblemPassage: ScripturePassage(_gen, 49, 14),
  ),
  CampTribe(
    id: 'zebulun',
    name: 'Zebulun',
    hebrew: 'זְבוּלֻן',
    transliteration: 'Zevulun',
    side: CampSide.east,
    rank: 2,
    men: 57400,
    prince: 'Eliab son of Helon',
    verse: 7,
    census: 30,
    banner: Tex.bannerZebulun,
    colour: 0xFF14706E,
    emblem: 'a ship',
    emblemQuote: '“he shall be for a haven of ships”',
    emblemPassage: ScripturePassage(_gen, 49, 13),
  ),
  CampTribe(
    id: 'reuben',
    name: 'Reuben',
    hebrew: 'רְאוּבֵן',
    transliteration: 'Reʾuven',
    side: CampSide.south,
    rank: 0,
    men: 46500,
    prince: 'Elizur son of Shedeur',
    verse: 10,
    census: 20,
    banner: Tex.bannerReuben,
    colour: 0xFF2D5A8C,
    emblem: 'waters',
    emblemQuote: '“unstable as water”',
    emblemPassage: ScripturePassage(_gen, 49, 4),
  ),
  CampTribe(
    id: 'simeon',
    name: 'Simeon',
    hebrew: 'שִׁמְעוֹן',
    transliteration: 'Shimʿon',
    side: CampSide.south,
    rank: 1,
    men: 59300,
    prince: 'Shelumiel son of Zurishaddai',
    verse: 12,
    census: 22,
    banner: Tex.bannerSimeon,
    colour: 0xFF5B6B1E,
    emblem: 'a sword',
    emblemQuote:
        '“instruments of violence are their swords” (the word, '
        'מְכֵרֹתֵיהֶם, is uncertain)',
    emblemPassage: ScripturePassage(_gen, 49, 5),
  ),
  CampTribe(
    id: 'gad',
    name: 'Gad',
    hebrew: 'גָּד',
    transliteration: 'Gad',
    side: CampSide.south,
    rank: 2,
    men: 45650,
    prince: 'Eliasaph son of Reuel (Deuel in 1:14)',
    verse: 14,
    census: 24,
    banner: Tex.bannerGad,
    colour: 0xFF3B2F2A,
    emblem: 'a lioness',
    emblemQuote: '“he dwells as a lioness (לָבִיא)”',
    emblemPassage: ScripturePassage(_deut, 33, 20),
  ),
  CampTribe(
    id: 'ephraim',
    name: 'Ephraim',
    hebrew: 'אֶפְרַיִם',
    transliteration: 'Ephrayim',
    side: CampSide.west,
    rank: 0,
    men: 40500,
    prince: 'Elishama son of Ammihud',
    verse: 18,
    census: 32,
    banner: Tex.bannerEphraim,
    colour: 0xFF1E5B34,
    emblem: 'a young bull',
    emblemQuote:
        '“his glory is like the firstling of his bullock … they are the ten '
        'thousands of Ephraim”, said of Joseph',
    emblemPassage: ScripturePassage(_deut, 33, 17),
  ),
  CampTribe(
    id: 'manasseh',
    name: 'Manasseh',
    hebrew: 'מְנַשֶּׁה',
    transliteration: 'Menashsheh',
    side: CampSide.west,
    rank: 1,
    men: 32200,
    prince: 'Gamaliel son of Pedahzur',
    verse: 20,
    census: 34,
    banner: Tex.bannerManasseh,
    colour: 0xFF8A5A12,
    emblem: 'the horns of a wild ox',
    emblemQuote:
        '“his horns are like the horns of a wild ox (רְאֵם) … they are the '
        'thousands of Manasseh”',
    emblemPassage: ScripturePassage(_deut, 33, 17),
  ),
  CampTribe(
    id: 'benjamin',
    name: 'Benjamin',
    hebrew: 'בִּנְיָמִן',
    transliteration: 'Binyamin',
    side: CampSide.west,
    rank: 2,
    men: 35400,
    prince: 'Abidan son of Gideoni',
    verse: 22,
    census: 36,
    banner: Tex.bannerBenjamin,
    colour: 0xFF5A2D7A,
    emblem: 'a wolf',
    emblemQuote: '“Benjamin shall ravin as a wolf”',
    emblemPassage: ScripturePassage(_gen, 49, 27),
  ),
  CampTribe(
    id: 'dan',
    name: 'Dan',
    hebrew: 'דָּן',
    transliteration: 'Dan',
    side: CampSide.north,
    rank: 0,
    men: 62700,
    prince: 'Ahiezer son of Ammishaddai',
    verse: 25,
    census: 38,
    banner: Tex.bannerDan,
    colour: 0xFF3E4A55,
    emblem: 'a serpent',
    emblemQuote: '“Dan shall be a serpent by the way”',
    emblemPassage: ScripturePassage(_gen, 49, 17),
  ),
  CampTribe(
    id: 'asher',
    name: 'Asher',
    hebrew: 'אָשֵׁר',
    transliteration: 'Asher',
    side: CampSide.north,
    rank: 1,
    men: 41500,
    prince: 'Pagiel son of Ocran',
    verse: 27,
    census: 40,
    banner: Tex.bannerAsher,
    colour: 0xFF7A3E1E,
    emblem: 'an olive branch',
    emblemQuote: '“let him dip his foot in oil”',
    emblemPassage: ScripturePassage(_deut, 33, 24),
  ),
  CampTribe(
    id: 'naphtali',
    name: 'Naphtali',
    hebrew: 'נַפְתָּלִי',
    transliteration: 'Naphtali',
    side: CampSide.north,
    rank: 2,
    men: 53400,
    prince: 'Ahira son of Enan',
    verse: 29,
    census: 42,
    banner: Tex.bannerNaphtali,
    colour: 0xFF6E1F45,
    emblem: 'a hind',
    emblemQuote: '“Naphtali is a hind let loose”',
    emblemPassage: ScripturePassage(_gen, 49, 21),
  ),
];

/// Each camp's whole, the verse that gives it, and its place on the march.
const campTotals = <CampSide, (int, int, String)>{
  CampSide.east: (186400, 9, 'first'),
  CampSide.south: (151450, 16, 'second'),
  CampSide.west: (108100, 24, 'third'),
  CampSide.north: (157600, 31, 'last'),
};

CampTribe campLeader(CampSide side) =>
    campTribes.firstWhere((t) => t.side == side && t.rank == 0);

/// The Levites' families, round the court (Numbers 3:21–38): (part id,
/// side, males from a month old, or null for Moses and Aaron).
const campLevites = <(String, CampSide, int?)>[
  ('gershon', CampSide.west, 7500),
  ('kohath', CampSide.south, 8600),
  ('merari', CampSide.north, 6200),
  ('priests', CampSide.east, null),
];

const _num = ScripturePassage.numbers;
const _ezek = ScripturePassage.ezekiel;

/// The face of the living creatures toward each camp, as the model reads
/// Ezekiel 1:10 against the camps' first tribes: the face, its Hebrew, its
/// texture.
const campFaces = <CampSide, (String, String, Tex)>{
  CampSide.east: ('a lion', 'אַרְיֵה', Tex.faceLion),
  CampSide.south: ('a man', 'אָדָם', Tex.faceMan),
  CampSide.west: ('an ox', 'שׁוֹר', Tex.faceOx),
  CampSide.north: ('an eagle', 'נֶשֶׁר', Tex.faceEagle),
};

const _facesPart = WalkPart(
  id: 'faces',
  name: 'The four faces',
  hebrew: 'אַרְבָּעָה פָנִים',
  transliteration: 'arbaʿah phanim',
  text:
      'Yahweh speaks with Moses “from above the kapporet, from between the '
      'two cherubim” (Exodus 25:22; Numbers 7:89). Ezekiel saw the cherubim '
      '(10:20) as living creatures with four faces each: “the face of a '
      'man, and the face of a lion on the right side, and the face of an ox '
      'on the left side, and the face of an eagle” (1:10). They went every '
      'one straight forward, and turned not when they went (1:9, 12), and '
      'above them was the likeness of the glory of Yahweh (1:26–28). The '
      'lion (אַרְיֵה) is Judah’s likeness (Genesis 49:9), camped on the east, '
      'and the ox (שׁוֹר) Joseph’s (Deuteronomy 33:17), whose Ephraim camped '
      'on the west: opposite one another, as the lion’s face and the ox’s '
      'are.',
  passages: [
    ScripturePassage(_ezek, 1, 4, 12),
    ScripturePassage(_ezek, 1, 26, 28),
    ScripturePassage(_ezek, 10, 14, 15),
    ScripturePassage(_ezek, 10, 20, 22),
  ],
  notStated:
      'Nothing was set on the ground; the faces are drawn as a picture of '
      'Yahweh, enthroned between the cherubim, looking out on every camp. '
      'Which face looks to which camp is not given. Drawn as Ezekiel saw '
      'them come out of the north toward him (1:4): the man toward him (the '
      'south, Reuben), the lion on his right (the east, Judah), the ox on '
      'his left (the west, Ephraim), the eagle beyond (the north, Dan). In '
      '10:14 a cherub’s face stands where the ox’s is in 1:10. Each face is '
      'drawn upright to the people looking toward the tent, 120 cubits out; '
      'beyond it the camp’s standard is laid the other way, upright to one '
      'looking out from the tent, so face meets face.',
  seeAlso: [
    ScripturePassage(ScripturePassage.exodus, 25, 18, 22),
    ScripturePassage(_num, 6, 24, 27),
    ScripturePassage(ScripturePassage.psalms, 80, 2, 4),
    ScripturePassage(ScripturePassage.revelation, 4, 6, 8),
  ],
);

/// The camp's parts: the standards, each tribe, and the Levites.
final campParts = <WalkPart>[
  const WalkPart(
    id: 'camp',
    name: 'The standards of the camps',
    hebrew: 'דֶּגֶל',
    transliteration: 'degel',
    text:
        '“Every man of the children of Israel shall pitch by his own '
        'standard, with the signs of their fathers’ house: over against the '
        'tent of meeting round about shall they pitch” (Numbers 2:2). Four '
        'camps of three tribes, each named for its first and under one '
        'standard: Judah on the east, Reuben on the south, Ephraim on the '
        'west and Dan on the north; 603,550 men in all, the Levites not '
        'numbered among them (2:32–33). As they camped, so they set forward, '
        'every one by his standards (2:34); the tent of meeting set forward '
        'with the camp of the Levites in the midst of the camps (2:17).',
    passages: [
      ScripturePassage(_num, 2, 1, 2),
      ScripturePassage(_num, 2, 17),
      ScripturePassage(_num, 2, 32, 34),
      ScripturePassage(_num, 1, 52, 53),
    ],
    notStated:
        'What the standards and signs bore, their colours, how far off '
        '(מִנֶּגֶד, “over against”) the tribes camped, and how the tents lay. '
        'Drawn: each camp’s standard taller, bearing its first tribe’s sign; '
        'the tribes 200 cubits from the court’s middle, in blocks facing the '
        'tent, one tent for every 500 men numbered, the first tribe in the '
        'middle of its side. On the march the people kept 2,000 cubits from '
        'the ark (Joshua 3:4), but that is not said of the camp. '
        'Each camp’s standard is also laid on the ground beyond the face '
        'toward it, upright to one looking out from the tent.',
    seeAlso: [
      ScripturePassage(_num, 10, 11, 28),
      ScripturePassage(_num, 24, 2, 6),
      ScripturePassage(ScripturePassage.joshua, 3, 4),
    ],
  ),
  for (final t in campTribes) _tribePart(t),
  const WalkPart(
    id: 'priests',
    name: 'Moses, Aaron and his sons',
    hebrew: 'מֹשֶׁה וְאַהֲרֹן וּבָנָיו',
    transliteration: 'Mosheh veʾaharon uvanav',
    text:
        'Those that camp before the mishkan toward the east, before the tent '
        'of meeting toward the sunrising: Moses, and Aaron and his sons, '
        'keeping the charge of the sanctuary for the children of Israel; the '
        'stranger that comes near shall be put to death (Numbers 3:38).',
    passages: [ScripturePassage(_num, 3, 38)],
    notStated:
        'Their tents’ number and place: drawn as four, either side of the '
        'way to the gate.',
  ),
  const WalkPart(
    id: 'kohath',
    name: 'The families of Kohath',
    hebrew: 'קְהָת',
    transliteration: 'Qehat',
    text:
        'They pitch on the side of the mishkan southward: 8,600 males from a '
        'month old, keeping the charge of the sanctuary, their prince '
        'Elizaphan son of Uzziel. Their charge: the ark, the table, the '
        'lampstand, the altars, the vessels of the sanctuary and the screen '
        '(Numbers 3:27–32), carried on the shoulder (7:9).',
    passages: [
      ScripturePassage(_num, 3, 27, 32),
      ScripturePassage(_num, 4, 4, 15),
    ],
    notStated:
        'How their tents lay: one drawn for every 500 males counted. The '
        'Levites were counted from a month old (3:15), not from twenty.',
    seeAlso: [ScripturePassage(_num, 7, 9)],
  ),
  const WalkPart(
    id: 'merari',
    name: 'The families of Merari',
    hebrew: 'מְרָרִי',
    transliteration: 'Merari',
    text:
        'They pitch on the side of the mishkan northward: 6,200 males from a '
        'month old, their prince Zuriel son of Abihail. Their charge: the '
        'frames of the mishkan, its bars, pillars and sockets, and the '
        'pillars of the court round about, their sockets, pins and cords '
        '(Numbers 3:33–37), with four wagons and eight oxen (7:8).',
    passages: [
      ScripturePassage(_num, 3, 33, 37),
      ScripturePassage(_num, 4, 29, 33),
    ],
    notStated: 'How their tents lay: one drawn for every 500 males counted.',
    seeAlso: [ScripturePassage(_num, 7, 8)],
  ),
  const WalkPart(
    id: 'gershon',
    name: 'The families of Gershon',
    hebrew: 'גֵּרְשׁוֹן',
    transliteration: 'Gereshon',
    text:
        'They pitch behind the mishkan westward: 7,500 males from a month '
        'old, their prince Eliasaph son of Lael. Their charge: the mishkan '
        'and the tent, its covering, the screen of the door, the hangings of '
        'the court and its screen, and its cords (Numbers 3:21–26), with two '
        'wagons and four oxen (7:7).',
    passages: [
      ScripturePassage(_num, 3, 21, 26),
      ScripturePassage(_num, 4, 24, 28),
    ],
    notStated: 'How their tents lay: one drawn for every 500 males counted.',
    seeAlso: [ScripturePassage(_num, 7, 7)],
  ),
  _facesPart,
];

String _thousands(int n) {
  final s = n.toString();
  return s.length <= 3
      ? s
      : '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
}

WalkPart _tribePart(CampTribe t) {
  final leader = campLeader(t.side);
  final (total, totalVerse, order) = campTotals[t.side]!;
  final where = t.rank == 0
      ? '${t.side.words[0].toUpperCase()}${t.side.words.substring(1)}, the '
            'standard of the camp of ${t.name} by their hosts (Numbers '
            '2:${t.verse}).'
      : 'In the camp of ${leader.name}, under its standard (Numbers '
            '2:${t.verse}).';
  final camp = t.rank == 0
      ? ' The camp of ${t.name}, ${_thousands(total)}, sets forth $order '
            '(2:$totalVerse).'
      : '';
  return WalkPart(
    id: t.id,
    name: 'The tribe of ${t.name}',
    hebrew: t.hebrew,
    transliteration: t.transliteration,
    text:
        '$where Its prince ${t.prince}; its host ${_thousands(t.men)} '
        '(2:${t.verse + 1}; 1:${t.census}–${t.census + 1}).$camp',
    passages: [
      ScripturePassage(_num, 2, t.verse, t.verse + 1),
      ScripturePassage(_num, 1, t.census, t.census + 1),
    ],
    notStated:
        'What its sign (אוֹת, 2:2) showed, and its colour. Drawn with '
        '${t.emblem}, from ${t.emblemQuote}.'
        '${t.rank == 0 ? '' : ' Which side of ${leader.name} it camped.'}',
    seeAlso: [t.emblemPassage],
  );
}

// --- Layout ------------------------------------------------------------------

/// From the court's middle to the tribes' first row of tents.
const campInner = 200.0;

/// Tents in a row across each tribe's block, and their spacing.
const _cols = 12;
const _pitch = 9.0;
const _blockGap = 18.0;

/// A tent: where it stands and the way its door faces.
typedef CampTent = (V3 at, V3 facing);

/// Where each part's tents stand: tribes and Levites, by part id.
Map<String, List<CampTent>> campTents() {
  final rnd = math.Random(17);
  double jitter() => (rnd.nextDouble() * 2 - 1) * 1.2;
  final out = <String, List<CampTent>>{};

  List<CampTent> block(
    int count,
    CampSide side,
    double inner,
    double along,
    int cols,
    double pitch,
  ) {
    final tents = <CampTent>[];
    final facing = -side.out;
    for (var i = 0; i < count; i++) {
      final row = i ~/ cols;
      // The last row, if short, is centred.
      final inRow = math.min(cols, count - row * cols);
      final col = i % cols;
      final a = along + (col - (inRow - 1) / 2) * pitch + jitter();
      final d = inner + pitch / 2 + row * pitch + jitter();
      tents.add((side.out * d + side.across * a, facing));
    }
    return tents;
  }

  for (final t in campTribes) {
    out[t.id] = block(t.tents, t.side, campInner, tribeAlong(t), _cols, _pitch);
  }
  out['gershon'] = block(15, CampSide.west, 60, 0, 8, 8.5);
  out['kohath'] = block(17, CampSide.south, 35, 0, 9, 8.5);
  out['merari'] = block(12, CampSide.north, 35, 0, 6, 8.5);
  out['priests'] = [
    for (final x in [64.0, 73.0])
      for (final z in [-18.0, 18.0]) (V3(x, 0, z), const V3(-1, 0, 0)),
  ];
  return out;
}

/// The tribe's block's middle along its side: the first in the middle,
/// the second and third either side of it.
double tribeAlong(CampTribe t) {
  const step = _cols * _pitch + _blockGap;
  return switch (t.rank) {
    0 => 0,
    1 => step,
    _ => -step,
  };
}

/// Where a tribe's sign stands, before its block toward the tent; the
/// first tribe's to one side, clear of the camp's standard.
V3 tribeSignAt(CampTribe t) =>
    t.side.out * (campInner - 6) +
    t.side.across * (tribeAlong(t) + (t.rank == 0 ? 24 : 0));

/// Where a camp's standard stands, before the middle of its first tribe.
V3 campStandardAt(CampSide side) => side.out * (campInner - 22);

/// Where the face toward a camp lies, between the Levites and the tribes,
/// and its radius.
V3 campFaceAt(CampSide side) => side.out * 120;
const campFaceRadius = 20.0;

/// Where the camp's standard lies on the ground, just beyond its face, and
/// half its side.
V3 campGroundStandardAt(CampSide side) => side.out * 156;
const campGroundStandardHalf = 14.0;

// --- Mesh --------------------------------------------------------------------

const _tentTints = [0xFFFFFFFF, 0xFFE6D9C2, 0xFFCDBBA0, 0xFFF0E4CC];

/// Adds the camp, calling [part] to set each part's id and layer.
void buildCamp(
  MeshBuilder b,
  void Function(String id, void Function() build) part,
) {
  final tents = campTents();
  var n = 0;
  for (final MapEntry(key: id, value: list) in tents.entries) {
    part(id, () {
      for (final (at, facing) in list) {
        _tent(b, at, facing, _tentTints[n++ % _tentTints.length]);
      }
    });
  }
  for (final t in campTribes) {
    part(t.id, () => _sign(b, tribeSignAt(t), -t.side.out, t.banner, false));
  }
  part('camp', () {
    for (final side in CampSide.values) {
      _sign(b, campStandardAt(side), -side.out, campLeader(side).banner, true);
      _groundStandard(b, side);
    }
  });
  part('faces', () {
    for (final side in CampSide.values) {
      _face(b, side);
    }
  });
}

/// The camp's standard laid on the ground beyond its face, upright to one
/// looking out from the tent: the tribes' "face" over against Yahweh's.
void _groundStandard(MeshBuilder b, CampSide side) {
  b.scoped(() {
    b
      ..ground = true
      ..tex = campLeader(side).banner
      ..color = 0xFFFFFFFF;
    final c = campGroundStandardAt(side) + V3.up * .02;
    final up = side.out * campGroundStandardHalf;
    final right = side.across * campGroundStandardHalf;
    b.quad(
      c + up - right,
      c + up + right,
      c - up + right,
      c - up - right,
      normal: V3.up,
    );
  });
}

/// The face toward [side], a roundel laid on the ground: drawn with the
/// ground, after the sand, and upright to one looking in toward the tent.
void _face(MeshBuilder b, CampSide side) {
  b.scoped(() {
    b
      ..ground = true
      ..tex = campFaces[side]!.$3
      ..color = 0xFFFFFFFF;
    final c = campFaceAt(side) + V3.up * .02;
    // The texture's top toward the tent, its right to the onlooker's right.
    final up = -side.out, right = V3(side.out.z, 0, -side.out.x);
    const n = 32;
    (double, double) uv(double a) =>
        (.5 + math.cos(a) * .5, .5 - math.sin(a) * .5);
    V3 at(double a) =>
        c + (right * math.cos(a) + up * math.sin(a)) * campFaceRadius;
    for (var i = 0; i < n; i++) {
      final a0 = i * 2 * math.pi / n, a1 = (i + 1) * 2 * math.pi / n;
      b.tri(
        c,
        at(a1),
        at(a0),
        normal: V3.up,
        ua: (.5, .5),
        ub: uv(a1),
        uc: uv(a0),
      );
    }
  });
}

/// A ridge tent, its door toward [facing].
void _tent(MeshBuilder b, V3 at, V3 facing, int tint) {
  b.scoped(() {
    const halfLength = 2.6, halfWidth = 2.0, height = 2.5;
    final f = facing.unit, s = V3(-f.z, 0, f.x);
    final front = at + f * halfLength, back = at - f * halfLength;
    final rf = front + V3.up * height, rb = back + V3.up * height;
    final fl = front + s * halfWidth, fr = front - s * halfWidth;
    final bl = back + s * halfWidth, br = back - s * halfWidth;
    b
      ..tex = Tex.tent
      ..color = tint;
    b.quad(fl, rf, rb, bl, normal: (s * height + V3.up * halfWidth).unit);
    b.quad(fr, br, rb, rf, normal: (-s * height + V3.up * halfWidth).unit);
    b.tri(bl, rb, br, normal: -f);
    // The way in, open and dark.
    b
      ..tex = Tex.solid
      ..color = 0xFF3A2B20;
    b.tri(fr, rf, fl, normal: f);
  });
}

/// A sign on its pole, facing [facing]; a camp's [standard] is larger.
void _sign(MeshBuilder b, V3 at, V3 facing, Tex banner, bool standard) {
  b.scoped(() {
    final f = facing.unit, s = V3(-f.z, 0, f.x);
    final height = standard ? 12.0 : 8.0;
    // Square, as the sign is painted.
    final w = standard ? 2.2 : 1.5, h = 2 * w;
    b.color = 0xFFA87A4C;
    b.cylinder(at, at + V3.up * (height + .3), .1, segments: 6);
    final bar = at + V3.up * height + f * .14;
    b.cylinder(bar - s * (w + .1), bar + s * (w + .1), .05, segments: 5);
    if (standard) {
      b.color = 0xFFE3B649;
      b.sphere(at + V3.up * (height + .45), .22, segments: 6);
    }
    // Two faces back to back, each reading the right way round.
    final top = bar + f * .04 - V3.up * .06;
    final tl = top + s * w, tr = top - s * w;
    final bl = tl - V3.up * h, br = tr - V3.up * h;
    b
      ..tex = banner
      ..color = 0xFFFFFFFF;
    b.quad(tl, tr, br, bl, normal: f);
    b.quad(tr, tl, bl, br, normal: -f);
  });
}

/// A tribe's sign or a camp's [standard] on its pole at [at], facing
/// [facing]: as the camp draws them, for others to carry.
void campSign(MeshBuilder b, V3 at, V3 facing, Tex banner, bool standard) =>
    _sign(b, at, facing, banner, standard);
