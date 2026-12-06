// At Sinai: the making of the mishkan (Exodus 35–39) and, a year on, its
// taking down and the first journey (Numbers 4; 10). Each is a way of the
// Sinai model, shown on its own ground with figures (figures.dart) and the
// work in its several states; what moves is a WalkMotion.
//
// The making's stations leave out the whole sanctuary, as it was not yet
// made; the taking down's leave out more at each step, the reverse of the
// raising (Exodus 40), as Numbers 4 gives each family its charge.

import 'dart:math' as math;

import 'figures.dart';
import 'scene.dart';
import 'tabernacle_model.dart';

const _ex = ScripturePassage.exodus, _num = ScripturePassage.numbers;

abstract final class _C {
  static const blue = 0xFF2B4C9B;
  static const purple = 0xFF6A2E6E;
  static const scarlet = 0xFFB3242E;
  static const gold = 0xFFE3B649;
  static const silver = 0xFFD2D6DC;
  static const bronze = 0xFFB27A42;
  static const linen = 0xFFF2EEE4;
  static const goatHair = 0xFF2E2A28;
  static const ramRed = 0xFF9E3B2E;
  static const tachash = 0xFF6E6A62;
  static const wood = 0xFFA87A4C;
}

/// The parts of the making and the journey, after the Sinai model's own.
const sinaiJourneyParts = <WalkPart>[
  WalkPart(
    id: 'offerings',
    name: 'The offering of Yahweh',
    hebrew: 'תְּרוּמַת יְהוָה',
    transliteration: 'terumat yhwh',
    text:
        '"And they came, every one whose heart stirred him up … and they '
        'brought Yahweh’s offering to the work of the tent of meeting" '
        '(Exodus 35:21): bracelets, earrings, rings and tablets, all jewels '
        'of gold; blue, purple, scarlet, fine linen and goats’ hair; rams’ '
        'skins dyed red and tachash skins; silver and brass; shittim wood; '
        'onyx stones, spice and oil (35:22–28). "The people bring much more '
        'than enough for the service of the work" (36:5), and Moses had it '
        'proclaimed through the camp to bring no more (36:6–7).',
    passages: [
      ScripturePassage(_ex, 35, 4, 9),
      ScripturePassage(_ex, 35, 20, 29),
      ScripturePassage(_ex, 36, 3, 7),
    ],
    seeAlso: [
      ScripturePassage(_ex, 25, 1, 8),
      ScripturePassage(_ex, 38, 24, 31),
    ],
    notStated:
        'Where the offering was laid is not stated; it is drawn in heaps '
        'where the court would stand, the people bringing it from the camp.',
  ),
  WalkPart(
    id: 'workshops',
    name: 'Bezalel, Oholiab and the wise-hearted',
    hebrew: 'בְּצַלְאֵל וְאָהֳלִיאָב',
    transliteration: 'betsalel veoholiav',
    text:
        '"See, Yahweh hath called by name Bezaleel … and he hath filled him '
        'with the spirit of God, in wisdom, in understanding, and in '
        'knowledge, and in all manner of workmanship" (Exodus 35:30–31), and '
        'Oholiab with him, "to work all manner of work, of the engraver, and '
        'of the cunning workman, and of the embroiderer … and of the weaver" '
        '(35:35). "And they did beat the gold into thin plates, and cut it '
        'into wires, to work it in the blue" (39:3).',
    passages: [
      ScripturePassage(_ex, 35, 30, 35),
      ScripturePassage(_ex, 36, 1, 2),
      ScripturePassage(_ex, 36, 8),
      ScripturePassage(_ex, 39, 3),
    ],
    seeAlso: [ScripturePassage(_ex, 31, 1, 11)],
    notStated:
        'Where and how they worked is not stated. A loom with linen on it, '
        'a smith beating gold, and acacia planks being shaped are drawn as '
        'the work the text names.',
  ),
  WalkPart(
    id: 'workLaidOut',
    name: 'The work brought to Moses',
    hebrew: 'וַיָּבִיאוּ אֶת־הַמִּשְׁכָּן אֶל־מֹשֶׁה',
    transliteration: 'vayyaviu et-hammishkan el-mosheh',
    text:
        '"And they brought the tabernacle unto Moses, the tent, and all his '
        'furniture, his taches, his boards, his bars, and his pillars, and '
        'his sockets" (Exodus 39:33), the coverings, the veil, the ark, the '
        'table, the lampstand, the golden altar, the brasen altar, the laver, '
        'the hangings of the court and the garments (39:34–41). "And Moses '
        'did look upon all the work, and, behold, they had done it as Yahweh '
        'had commanded … and Moses blessed them" (39:43).',
    passages: [ScripturePassage(_ex, 39, 32, 43)],
    notStated:
        'How the work was laid out is not stated: the curtains and skins '
        'are drawn folded in stacks, the frames, bars and pillars in '
        'bundles, the sockets heaped, and the furniture in a row.',
  ),
  WalkPart(
    id: 'wrappedArk',
    name: 'The ark covered for the journey',
    hebrew: 'בֶּגֶד כְּלִיל תְּכֵלֶת',
    transliteration: 'beged kelil tekhelet',
    text:
        '"And when the camp setteth forward, Aaron shall come, and his sons, '
        'and they shall take down the covering veil, and cover the ark of '
        'testimony with it: and shall put thereon the covering of tachash '
        'skins, and shall spread over it a cloth wholly of blue, and shall '
        'put in the staves thereof" (Numbers 4:5–6).',
    passages: [ScripturePassage(_num, 4, 4, 6)],
    seeAlso: [ScripturePassage(_num, 4, 15, 20)],
    notStated:
        'The bundle’s shape is not given; it is drawn as the ark, kapporet '
        'and cherubim wrapped, the blue outermost, the staves through.',
  ),
  WalkPart(
    id: 'wrappedVessels',
    name: 'The holy vessels covered',
    hebrew: 'מִכְסֵה עוֹר תָּחַשׁ',
    transliteration: 'mikhseh or tachash',
    text:
        'The table: a cloth of blue, the dishes and bread upon it, a cloth '
        'of scarlet, and tachash skins over (Numbers 4:7–8). The lampstand: '
        'a cloth of blue, its lamps and vessels, tachash skins, "and shall '
        'put it upon a bar" (4:9–10). The golden altar: blue and tachash '
        '(4:11). The brasen altar: the ashes taken away, a purple cloth, its '
        'vessels upon it, tachash skins (4:13–14).',
    passages: [ScripturePassage(_num, 4, 7, 14)],
    notStated:
        'Their wrapped shapes are not given; the outer tachash is drawn over '
        'each, with its staves or its bar.',
  ),
  WalkPart(
    id: 'gershonLoads',
    name: 'The burden of the Gershonites',
    hebrew: 'מַשָּׂא בְּנֵי גֵרְשׁוֹן',
    transliteration: 'massa benei gereshon',
    text:
        '"They shall bear the curtains of the tabernacle, and the tent of '
        'meeting, his covering, and the covering of the tachash skins that is '
        'above upon it, and the hanging for the door … and the hangings of '
        'the court" (Numbers 4:25–26). "Two wagons and four oxen he gave unto '
        'the sons of Gershon, according to their service" (7:7).',
    passages: [ScripturePassage(_num, 4, 24, 28), ScripturePassage(_num, 7, 7)],
    notStated:
        'How they were folded and laden is not stated; they are drawn rolled '
        'beside the two wagons.',
  ),
  WalkPart(
    id: 'merariLoads',
    name: 'The charge of the sons of Merari',
    hebrew: 'מִשְׁמֶרֶת מַשָּׂאָם',
    transliteration: 'mishmeret massaam',
    text:
        '"And this is the charge of their burden … the boards of the '
        'tabernacle, and the bars thereof, and the pillars thereof, and '
        'sockets thereof, and the pillars of the court round about, and their '
        'sockets, and their pins, and their cords" (Numbers 4:31–32). "Four '
        'wagons and eight oxen he gave unto the sons of Merari" (7:8).',
    passages: [ScripturePassage(_num, 4, 29, 33), ScripturePassage(_num, 7, 8)],
    notStated:
        'How the ten-cubit frames went on the wagons is not stated; they are '
        'drawn stacked beside the four wagons, with the bars, pillars and '
        'sockets.',
  ),
  WalkPart(
    id: 'kohathBearers',
    name: 'The sons of Kohath bearing the holy things',
    hebrew: 'בַּכָּתֵף יִשָּׂאוּ',
    transliteration: 'bakkatef yissau',
    text:
        '"But unto the sons of Kohath he gave none: because the service of '
        'the sanctuary belonging unto them was that they should bear upon '
        'their shoulders" (Numbers 7:9). "The sons of Kohath shall come to '
        'bear it: but they shall not touch any holy thing, lest they die" '
        '(4:15).',
    passages: [ScripturePassage(_num, 4, 15), ScripturePassage(_num, 7, 9)],
    seeAlso: [
      ScripturePassage(_num, 10, 21),
      ScripturePassage(ScripturePassage.chronicles1, 15, 15),
    ],
    notStated:
        'How many bore each vessel is not stated; four or eight are drawn at '
        'the staves.',
  ),
  WalkPart(
    id: 'march',
    name: 'The camps setting forward',
    hebrew: 'וַיִּסְעוּ בָרִאשֹׁנָה',
    transliteration: 'vayyisu varishonah',
    text:
        '"And they first took their journey according to the commandment of '
        'Yahweh by the hand of Moses" (Numbers 10:13): the standard of the '
        'camp of Judah first (10:14); the tabernacle taken down, the sons of '
        'Gershon and Merari set forward bearing it (10:17); the camp of '
        'Reuben (10:18); the Kohathites bearing the sanctuary, "and the other '
        'did set up the tabernacle against they came" (10:21); the camp of '
        'Ephraim (10:22); the camp of Dan, "the rereward of all the camps" '
        '(10:25). "And the ark of the covenant of Yahweh went before them … '
        'and the cloud of Yahweh was upon them by day" (10:33–34).',
    passages: [
      ScripturePassage(_num, 10, 11, 28),
      ScripturePassage(_num, 10, 33, 36),
    ],
    seeAlso: [
      ScripturePassage(_num, 2, 17),
      ScripturePassage(_num, 9, 17, 23),
      ScripturePassage(ScripturePassage.psalms, 68, 2),
    ],
    notStated:
        'The column is drawn small: some thirty figures for each tribe, '
        'standing for many thousands, the order as Numbers 10 gives it, '
        'northward toward the wilderness of Paran (10:12). Where the ark went '
        'in the line is not plain: before them (10:33), and with the '
        'Kohathites (10:21); it is drawn at the head.',
  ),
];

final sinaiJourneyIds = {for (final p in sinaiJourneyParts) p.id};

/// The work not yet made: everything of the sanctuary, and the wagons,
/// given only after it was raised (Numbers 7:1–3).
final _unmade = [...sanctuaryPartIds, 'wagons'];

const _vessels = [
  'ark',
  'kapporet',
  'cherubim',
  'testimony',
  'table',
  'showbread',
  'lampstand',
  'incenseAltar',
  'altar',
  'altarVessels',
];
const _gershon = [
  'tachash',
  'ramSkins',
  'goatHair',
  'linen',
  'veil',
  'door',
  'court',
  'gate',
];
const _merari = [
  'frames',
  'bars',
  'sockets',
  'doorPillars',
  'veilPillars',
  'courtPillars',
  'pins',
  'laver',
];

/// The way of the making.
const makingTour = WalkTour(
  'The making',
  [
    'Willing hearts bring the offering',
    'Much more than enough',
    'Bezalel and Oholiab at the work',
    'The work brought to Moses',
  ],
  summary:
      'The offering, the wise-hearted at the work, and all of it brought to '
      'Moses (Exodus 35–39).',
);

/// The way of the taking down and the first journey.
const journeyTour = WalkTour(
  'Taking down and journeying',
  [
    'The cloud taken up',
    'The ark covered with the veil',
    'The holy vessels covered',
    'Gershon’s charge',
    'Merari’s charge',
    'The sons of Kohath bear the holy things',
    'The camps set forward',
    'Rise up, Yahweh',
  ],
  summary:
      'Each family’s charge, the wagons and the shoulders, and the march '
      'from Sinai (Numbers 4; 10).',
);

/// Where the march's head stands when it comes to rest, north of the camp.
const _head = V3(0, 0, -420);

/// The stations of both ways. [presence] and [camp] are the tabernacle's
/// layers of the cloud and fire and of the camp.
List<WalkStation> sinaiJourneyStations(WalkLayer presence, WalkLayer camp) => [
  WalkStation(
    title: 'Willing hearts bring the offering',
    parts: ['offerings'],
    eye: const V3(66, 14, 42),
    target: const V3(28, 1, 0),
    hiddenParts: _unmade,
    intro:
        '"And they came, both men and women, as many as were willing hearted, '
        'and brought bracelets, and earrings, and rings, and tablets, all '
        'jewels of gold" (Exodus 35:22).',
  ),
  WalkStation(
    title: 'Much more than enough',
    parts: ['offerings'],
    eye: const V3(42, 5, -26),
    target: const V3(28, 1, 0),
    hiddenParts: _unmade,
    intro:
        '"The people bring much more than enough for the service of the work, '
        'which Yahweh commanded to make … So the people were restrained from '
        'bringing" (Exodus 36:5–6).',
  ),
  WalkStation(
    title: 'Bezalel and Oholiab at the work',
    parts: ['workshops'],
    eye: const V3(-1, 4.6, 9),
    target: const V3(-12, 1.8, -3),
    hiddenParts: _unmade,
    intro:
        '"Then wrought Bezaleel and Aholiab, and every wise hearted man, in '
        'whom Yahweh put wisdom and understanding to know how to work all '
        'manner of work for the service of the sanctuary" (Exodus 36:1).',
  ),
  WalkStation(
    title: 'The work brought to Moses',
    parts: ['workLaidOut'],
    eye: const V3(34, 16, 30),
    target: const V3(-10, 0, 0),
    hiddenParts: _unmade,
    intro:
        '"And Moses did look upon all the work, and, behold, they had done it '
        'as Yahweh had commanded, even so had they done it: and Moses blessed '
        'them" (Exodus 39:43).',
  ),
  WalkStation(
    title: 'The cloud taken up',
    parts: ['cloud'],
    eye: const V3(120, 30, 95),
    target: const V3(-12, 40, 0),
    night: false,
    shown: {presence},
    intro:
        '"And it came to pass on the twentieth day of the second month, in '
        'the second year, that the cloud was taken up from off the tabernacle '
        'of the testimony" (Numbers 10:11).',
  ),
  WalkStation(
    title: 'The ark covered with the veil',
    parts: ['wrappedArk'],
    eye: const V3(-11, 3.6, 2.4),
    target: const V3(-25, 1.4, 0),
    hiddenParts: ['ark', 'kapporet', 'cherubim', 'testimony', 'veil'],
    intro:
        '"Aaron shall come, and his sons, and they shall take down the '
        'covering veil, and cover the ark of testimony with it" (Numbers '
        '4:5).',
  ),
  WalkStation(
    title: 'The holy vessels covered',
    parts: ['wrappedVessels', 'wrappedArk'],
    eye: const V3(-2, 4.4, 3.4),
    target: const V3(-15, 1, 0),
    hiddenParts: _vessels,
    intro:
        '"And upon the table of shewbread they shall spread a cloth of blue … '
        'and cover the same with a covering of tachash skins, and shall put '
        'in the staves thereof" (Numbers 4:7–8).',
  ),
  WalkStation(
    title: 'Gershon’s charge',
    parts: ['gershonLoads', 'wrappedVessels', 'wrappedArk'],
    eye: const V3(118, 34, 46),
    target: const V3(30, 0, 0),
    hiddenParts: [..._vessels, ..._gershon],
    intro:
        '"This is the service of the families of the Gershonites, to serve, '
        'and for burdens: and they shall bear the curtains of the tabernacle" '
        '(Numbers 4:24–25).',
  ),
  WalkStation(
    title: 'Merari’s charge',
    parts: ['merariLoads', 'gershonLoads', 'wrappedVessels', 'wrappedArk'],
    eye: const V3(124, 30, -46),
    target: const V3(40, 0, 0),
    hiddenParts: [..._vessels, ..._gershon, ..._merari],
    intro:
        '"And this is the charge of their burden … the boards of the '
        'tabernacle, and the bars thereof, and the pillars thereof, and '
        'sockets thereof" (Numbers 4:31).',
  ),
  WalkStation(
    title: 'The sons of Kohath bear the holy things',
    parts: ['kohathBearers'],
    eye: const V3(122, 9, -62),
    target: const V3(88, 2, -34),
    hiddenParts: _unmade,
    intro:
        '"But unto the sons of Kohath he gave none: because the service of '
        'the sanctuary belonging unto them was that they should bear upon '
        'their shoulders" (Numbers 7:9).',
  ),
  WalkStation(
    title: 'The camps set forward',
    parts: ['march'],
    eye: V3(_head.x - 70, 42, _head.z - 50),
    target: V3(_head.x, 0, _head.z + 120),
    night: false,
    hidden: {camp},
    hiddenParts: _unmade,
    intro:
        '"In the first place went the standard of the camp of the children '
        'of Judah according to their armies" (Numbers 10:14), and the rest '
        'after them in their order, Dan the rereward (10:25).',
  ),
  WalkStation(
    title: 'Rise up, Yahweh',
    parts: ['march'],
    eye: V3(_head.x - 22, 9, _head.z - 34),
    target: V3(_head.x, 3, _head.z + 6),
    night: false,
    hidden: {camp},
    hiddenParts: _unmade,
    intro:
        '"And it came to pass, when the ark set forward, that Moses said, '
        'Rise up, Yahweh, and let thine enemies be scattered" (Numbers '
        '10:35).',
  ),
];

/// What moves: the offerers coming in, the smith's hammer, the bearers and
/// the march. Numbered from [first] in the mesh.
List<WalkMotion> sinaiJourneyMotions() => [
  // The offerers walk in from the camp, each to the next one's place,
  // over and again.
  WalkMotion(
    plays: const {'Willing hearts bring the offering': 0},
    pivot: V3.zero,
    period: 5,
    // Each walks one place on, then stands, so the line comes to rest.
    pose: (t) {
      final s = (t / 4).clamp(0.0, 1.0);
      return s >= 1
          ? Pose.rest
          : Pose(offset: _offerDir * (_offerGap * (s - 1)));
    },
  ),
  // The smith's hammer rising and falling.
  WalkMotion(
    plays: const {'Bezalel and Oholiab at the work': 0},
    pivot: _hammerPivot,
    period: .9,
    pose: (t) => Pose(pitch: -.9 * math.max(0, math.sin(t / .9 * math.pi * 2))),
  ),
  // The bearers come out from the court, once.
  WalkMotion(
    plays: const {'The sons of Kohath bear the holy things': .4},
    pivot: V3.zero,
    pose: (t) {
      final s = _ease(t / 12);
      return s >= 1 ? Pose.rest : Pose(offset: V3(-60 * (1 - s), 0, 0));
    },
  ),
  // The whole column moves off northward, once.
  WalkMotion(
    plays: const {'The camps set forward': .4, 'Rise up, Yahweh': 0},
    pivot: V3.zero,
    pose: (t) {
      final s = _ease(t / 30);
      return s >= 1 ? Pose.rest : Pose(offset: V3(0, 0, 140 * (1 - s)));
    },
  ),
];

double _ease(double t) {
  final s = t.clamp(0.0, 1.0);
  return s * s * (3 - 2 * s);
}

/// The offerers' line: from the camp toward the heaps, a figure every
/// [_offerGap] cubits.
const _offerFrom = V3(150, 0, 60), _offerTo = V3(44, 0, 6);
final _offerDir = (_offerTo - _offerFrom).unit;
const _offerGap = 6.0;

/// The smith at his anvil, and where his hammer turns.
const _smithAt = V3(-6, 0, 10);
const _hammerPivot = V3(-5.7, 2.5, 10.35);

/// Lays the figures and the work, each as its part; [part] sets the part,
/// [motion] the number of what moves (from 1, in [sinaiJourneyMotions]'s
/// order, after [motionBase]).
void buildSinaiJourney(
  MeshBuilder b,
  void Function(String id, void Function() build) part, {
  int motionBase = 0,
}) {
  final rnd = math.Random(29);
  int robe() => FigureColor.robes[rnd.nextInt(FigureColor.robes.length)];
  int cloth() => FigureColor.cloths[rnd.nextInt(FigureColor.cloths.length)];
  void person(
    V3 at,
    double face, {
    bool woman = false,
    bool staff = false,
    int? robeColor,
    int beard = FigureColor.beard,
  }) {
    b.scoped(() {
      b
        ..origin = b.origin + at
        ..yaw = face;
      figure(
        b,
        robe: robeColor ?? robe(),
        cloth: cloth(),
        woman: woman,
        staff: staff,
        beard: beard,
      );
    });
  }

  void moses(V3 at, double face) => person(
    at,
    face,
    staff: true,
    robeColor: 0xFF6E5A48,
    beard: FigureColor.grey,
  );

  part('offerings', () {
    _heaps(b);
    moses(const V3(30, 0, -14), math.pi / 2 + .6);
    b.maxSegments = 6;
    // Those already come, standing by.
    for (var k = 0; k < 14; k++) {
      final a = k / 14 * math.pi - math.pi / 2;
      person(
        V3(46 + math.cos(a) * 3, 0, math.sin(a) * 14),
        math.pi,
        woman: k.isOdd,
      );
    }
    // Those coming in, each with a gift in hand.
    b.scoped(() {
      b.motion = motionBase + 1;
      final d = (_offerTo - _offerFrom).length;
      for (var s = 0.0; s < d; s += _offerGap) {
        final at = _offerFrom + _offerDir * s;
        final face = math.atan2(_offerDir.z, _offerDir.x);
        person(
          at + V3(0, 0, rnd.nextDouble() - .5),
          face,
          woman: rnd.nextBool(),
        );
        b.color = [_C.gold, _C.silver, _C.blue, _C.scarlet][rnd.nextInt(4)];
        b.sphere(at + _offerDir * .55 + V3(0, 1.6, 0), .16, segments: 5);
      }
    });
  });

  part('workshops', () {
    _loom(b, const V3(-14, 0, -8));
    // Bezalel and Oholiab, and the weavers at the loom.
    person(const V3(-10, 0, -4), -math.pi / 2 - .3, robeColor: 0xFF7C4F3A);
    person(const V3(-8, 0, -6), math.pi, robeColor: 0xFF5F5F55);
    person(const V3(-14, 0, -6.2), -math.pi / 2, woman: true);
    person(const V3(-11.5, 0, -6.2), -math.pi / 2, woman: true);
    // The smith beating gold into plates (39:3).
    b.color = 0xFF5A5550;
    b.box(_smithAt + const V3(.6, 0, -.3), _smithAt + const V3(1.3, 1.4, .3));
    b.color = _C.gold;
    b.box(
      _smithAt + const V3(.65, 1.4, -.25),
      _smithAt + const V3(1.25, 1.43, .25),
    );
    person(_smithAt, 0);
    b.scoped(() {
      b
        ..motion = motionBase + 2
        ..color = 0xFF6B4E33;
      b.cylinder(
        _hammerPivot,
        _hammerPivot + const V3(.9, -.5, 0),
        .04,
        segments: 4,
      );
      b.color = 0xFF5A5550;
      b.box(
        _hammerPivot + const V3(.85, -.58, -.08),
        _hammerPivot + const V3(1.05, -.4, .08),
      );
    });
    // Acacia planks being shaped for the frames.
    b.color = _C.wood;
    for (var k = 0; k < 5; k++) {
      b.box(V3(-26, .2 + k * .16, 6 + k * .02), V3(-16, .34 + k * .16, 7.5));
    }
    b.box(const V3(-24, 0, 6.3), const V3(-23.6, .2, 7.2));
    b.box(const V3(-18, 0, 6.3), const V3(-17.6, .2, 7.2));
    person(const V3(-20, 0, 9.4), -math.pi / 2);
    person(const V3(-23, 0, 9.2), -math.pi / 2);
  });

  part('workLaidOut', () {
    _laidOut(b);
    moses(const V3(22, 0, 0), math.pi);
    b.maxSegments = 6;
    for (var k = 0; k < 9; k++) {
      person(V3(26 + (k % 3) * 1.6, 0, -4 + (k ~/ 3) * 4), math.pi);
    }
  });

  part('wrappedArk', () => _wrappedArk(b, tabernacleFurniture['ark']!));
  part('wrappedVessels', () => _wrappedVessels(b, V3.zero));

  part('gershonLoads', () {
    for (final z in [10.8, 18.0]) {
      _curtainRolls(b, V3(96, 0, z));
    }
  });
  part('merariLoads', () {
    for (final z in [-18.0, -10.8, -3.6, 3.6]) {
      _frameStack(b, V3(96, 0, z));
    }
  });

  part('kohathBearers', () {
    b.scoped(() {
      b.motion = motionBase + 3;
      _bearers(b, V3(108, 0, -34), person);
    });
  });

  part('march', () {
    b.scoped(() {
      b.motion = motionBase + 4;
      b.maxSegments = 5;
      _march(b, person, moses);
    });
  });
}

// --- the offering --------------------------------------------------------------

void _heaps(MeshBuilder b) {
  final rnd = math.Random(5);
  void heap(V3 at, int color, double r, {double squash = .5}) {
    b.color = color;
    for (var k = 0; k < 9; k++) {
      final a = rnd.nextDouble() * math.pi * 2, d = rnd.nextDouble() * r;
      b.sphere(
        at + V3(math.cos(a) * d, r * .3 * (1 - d / r) + .2, math.sin(a) * d),
        r * .45,
        segments: 6,
        squash: squash,
      );
    }
  }

  b.tex = Tex.solid;
  // Gold, silver and brass.
  heap(const V3(24, 0, -6), _C.gold, 1.6);
  heap(const V3(24, 0, 0), _C.silver, 1.8);
  heap(const V3(24, 0, 6), _C.bronze, 2.2);
  // Yarns: blue, purple, scarlet; linen and goats' hair; skins.
  for (final (i, c) in [
    _C.blue,
    _C.purple,
    _C.scarlet,
    _C.linen,
    _C.goatHair,
  ].indexed) {
    b.color = c;
    for (var k = 0; k < 6; k++) {
      final at = V3(30 + (k % 3) * .7, .3 + (k ~/ 3) * .5, -8 + i * 3.4);
      b.cylinder(
        at - const V3(0, 0, .9),
        at + const V3(0, 0, .9),
        .3,
        segments: 6,
      );
    }
  }
  for (final (i, c) in [_C.ramRed, _C.tachash].indexed) {
    b.color = c;
    for (var k = 0; k < 5; k++) {
      final y = .1 + k * .12;
      b.box(
        V3(34, y, -5 + i * 6),
        V3(37 + rnd.nextDouble(), y + .1, -2 + i * 6 + rnd.nextDouble()),
      );
    }
  }
  // Acacia wood.
  b.color = _C.wood;
  for (var k = 0; k < 6; k++) {
    b.box(V3(19, .25 * k, 8 + (k % 2) * .4), V3(29, .25 * k + .22, 9.4));
  }
  // Oil in jars, and the onyx and setting stones.
  b.color = 0xFFB58955;
  for (var k = 0; k < 4; k++) {
    b.cylinder(
      V3(33 + k * .9, 0, 9),
      V3(33 + k * .9, 1.2, 9),
      .35,
      r2: .22,
      segments: 7,
    );
  }
  b.color = 0xFF3A4A46;
  heap(const V3(36, 0, 9), 0xFF3A4A46, .7);
}

// --- the workshops --------------------------------------------------------------

/// An upright loom with the linen of a curtain on it.
void _loom(MeshBuilder b, V3 at) {
  b.color = _C.wood;
  for (final dx in [0.0, 6.0]) {
    b.cylinder(at + V3(dx, 0, 0), at + V3(dx, 4.2, 0), .12, segments: 6);
  }
  b.cylinder(
    at + const V3(-.3, 4, 0),
    at + const V3(6.3, 4, 0),
    .1,
    segments: 6,
  );
  b.cylinder(
    at + const V3(-.3, .5, 0),
    at + const V3(6.3, .5, 0),
    .1,
    segments: 6,
  );
  b.scoped(() {
    b
      ..tex = Tex.linen
      ..color = 0xFFFFFFFF;
    final a = at + const V3(.2, 3.9, .02), c = at + const V3(5.8, 1.4, .02);
    b.quad(a, V3(c.x, a.y, a.z), c, V3(a.x, c.y, a.z), normal: V3(0, 0, 1));
    b.quad(V3(a.x, c.y, a.z), c, V3(c.x, a.y, a.z), a, normal: V3(0, 0, -1));
  });
  // The warp threads below the woven cloth.
  b.color = _C.linen;
  for (var k = 0; k < 14; k++) {
    final x = at.x + .3 + k * .4;
    b.cylinder(
      V3(x, at.y + .55, at.z),
      V3(x, at.y + 1.4, at.z),
      .015,
      segments: 3,
    );
  }
}

// --- the work laid out -------------------------------------------------------------

void _laidOut(MeshBuilder b) {
  // The furniture in a row along the north.
  const row = -9.0;
  for (final (id, x) in [
    ('ark', -36.0),
    ('table', -28.0),
    ('lampstand', -21.0),
    ('incenseAltar', -15.0),
    ('altar', -4.0),
    ('laver', 8.0),
  ]) {
    tabernacleFurnitureAt(b, id, V3(x, 0, row));
  }
  b.tex = Tex.solid;
  // Curtains and coverings folded in stacks along the south.
  void stack(V3 at, int color, int count, {double w = 3, double d = 2.4}) {
    b.color = color;
    for (var k = 0; k < count; k++) {
      final y = k * .22;
      b.box(at + V3(0, y, 0), at + V3(w, y + .2, d));
    }
  }

  stack(const V3(-40, 0, 6), _C.linen, 10); // ten curtains (26:1)
  stack(const V3(-36, 0, 6), _C.goatHair, 11); // eleven (26:7)
  stack(const V3(-32, 0, 6), _C.ramRed, 6);
  stack(const V3(-28, 0, 6), _C.tachash, 6);
  stack(const V3(-24, 0, 6), _C.blue, 3); // the veil and the two screens
  stack(const V3(-20, 0, 6), _C.linen, 8, w: 3.6); // the court's hangings
  // The frames, overlaid with gold, in four stacks of twelve.
  b.color = _C.gold;
  for (var s = 0; s < 4; s++) {
    for (var k = 0; k < 12; k++) {
      final y = k * .2;
      b.box(V3(-14 + s * 0, y, 3 + s * 1.7), V3(-4, y + .16, 4.5 + s * 1.7));
    }
  }
  // The bars and the pillars in bundles.
  for (var k = 0; k < 15; k++) {
    final z = 11 + (k % 5) * .3, y = .15 + (k ~/ 5) * .3;
    b.cylinder(V3(-14, y, z), V3(-4, y, z), .13, segments: 6);
  }
  b.color = _C.wood;
  for (var k = 0; k < 20; k++) {
    final z = 3 + (k % 10) * .45, y = .2 + (k ~/ 10) * .42;
    b.cylinder(V3(0, y, z), V3(5, y, z), .2, segments: 6);
  }
  // The sockets: a hundred of silver (38:27), and the court's of brass.
  final rnd = math.Random(9);
  b.color = _C.silver;
  for (var k = 0; k < 40; k++) {
    b.box(
      V3(8 + rnd.nextDouble() * 4, (k ~/ 14) * .5, 3 + rnd.nextDouble() * 4),
      V3(
        9 + rnd.nextDouble() * 4,
        (k ~/ 14) * .5 + .45,
        4 + rnd.nextDouble() * 4,
      ),
    );
  }
  b.color = _C.bronze;
  for (var k = 0; k < 24; k++) {
    final x = 14 + rnd.nextDouble() * 3, z = 3 + rnd.nextDouble() * 4;
    b.box(V3(x, 0, z), V3(x + .7, .4, z + .7));
  }
}

// --- the coverings ---------------------------------------------------------------

/// A wrapped bundle [w] by [d], [h] high, from [at] on the ground; with
/// staves along x when [staves].
void _bundle(
  MeshBuilder b,
  V3 at,
  double w,
  double d,
  double h,
  int color, {
  Tex tex = Tex.solid,
  bool staves = true,
  double lift = 0,
}) {
  b.scoped(() {
    b
      ..tex = tex
      ..color = color;
    b.box(
      at + V3(-w / 2, lift, -d / 2),
      at + V3(w / 2, lift + h, d / 2),
      cell: 1.5,
    );
  });
  if (staves) {
    b.color = _C.gold;
    for (final z in [-d / 2 - .12, d / 2 + .12]) {
      b.cylinder(
        at + V3(-w / 2 - 2, lift + h * .4, z),
        at + V3(w / 2 + 2, lift + h * .4, z),
        .07,
        segments: 6,
      );
    }
  }
}

void _wrappedArk(MeshBuilder b, V3 at, {double lift = 0}) =>
    _bundle(b, at, 2.8, 1.8, 3.1, _C.blue, lift: lift);

/// The table, lampstand, golden and brasen altars wrapped where they stand,
/// moved by [shift].
void _wrappedVessels(MeshBuilder b, V3 shift, {double lift = 0}) {
  final f = tabernacleFurniture;
  _bundle(
    b,
    f['table']! + shift,
    2.2,
    1.2,
    1.8,
    0xFFFFFFFF,
    tex: Tex.tachash,
    lift: lift,
  );
  _bundle(
    b,
    f['incenseAltar']! + shift,
    1.2,
    1.2,
    2.2,
    0xFFFFFFFF,
    tex: Tex.tachash,
    lift: lift,
  );
  _bundle(
    b,
    f['altar']! + shift,
    5.2,
    5.2,
    3.2,
    0xFFFFFFFF,
    tex: Tex.tachash,
    lift: lift,
  );
  // The lampstand lying on its bar (4:10).
  final l = f['lampstand']! + shift;
  _bundle(
    b,
    l,
    3.4,
    1.3,
    1.2,
    0xFFFFFFFF,
    tex: Tex.tachash,
    staves: false,
    lift: lift,
  );
  b.color = _C.wood;
  b.cylinder(
    l + V3(-3.6, lift + .1, 0),
    l + V3(3.6, lift + .1, 0),
    .1,
    segments: 6,
  );
}

/// Curtains rolled beside a wagon at [at]: linen, goats' hair, rams' skins,
/// tachash and the court's hangings.
void _curtainRolls(MeshBuilder b, V3 at) {
  for (final (i, c) in [
    _C.linen,
    _C.goatHair,
    _C.ramRed,
    _C.tachash,
    _C.linen,
  ].indexed) {
    b.color = c;
    final z = at.z - 2 + i * .9;
    b.cylinder(V3(at.x, .45, z), V3(at.x + 5, .45, z), .45, segments: 8);
  }
}

/// Frames, bars, pillars and sockets beside a wagon at [at].
void _frameStack(MeshBuilder b, V3 at) {
  b.color = _C.gold;
  for (var k = 0; k < 8; k++) {
    final y = k * .2;
    b.box(V3(at.x, y, at.z - .75), V3(at.x + 10, y + .16, at.z + .75));
  }
  for (var k = 0; k < 4; k++) {
    b.cylinder(
      V3(at.x, 1.75, at.z - .6 + k * .4),
      V3(at.x + 10, 1.75, at.z - .6 + k * .4),
      .12,
      segments: 6,
    );
  }
  b.color = _C.silver;
  for (var k = 0; k < 6; k++) {
    b.box(
      V3(at.x + 10.5 + (k % 3) * .8, (k ~/ 3) * .5, at.z - .9),
      V3(at.x + 11.2 + (k % 3) * .8, (k ~/ 3) * .5 + .45, at.z - .2),
    );
  }
}

// --- bearing and marching -----------------------------------------------------------

typedef _Person =
    void Function(
      V3 at,
      double face, {
      bool woman,
      bool staff,
      int? robeColor,
      int beard,
    });

/// The holy things on Kohathite shoulders, going east from [at]: the ark,
/// the table, the lampstand, the golden altar and the brasen.
void _bearers(MeshBuilder b, V3 at, _Person person) {
  const shoulder = 2.5;
  var x = at.x;
  void carried(double length, double width, void Function(V3 c) item, int n) {
    final c = V3(x, 0, at.z);
    item(c);
    // Bearers at the staves' ends, facing east.
    for (var k = 0; k < n; k++) {
      final front = k < n / 2;
      final side = k.isEven ? -1.0 : 1.0;
      final along = (front ? 1 : -1) * (length / 2 + 1.2 + (k ~/ 4) * 1.1);
      person(
        c + V3(along, 0, side * (width / 2 + .12)),
        0,
        robeColor: 0xFFE8E2D4,
      );
    }
    x -= length + 7;
  }

  carried(2.8, 1.8, (c) => _wrappedArk(b, c, lift: shoulder - 1.3), 4);
  carried(2.2, 1.2, (c) {
    _bundle(
      b,
      c,
      2.2,
      1.2,
      1.8,
      0xFFFFFFFF,
      tex: Tex.tachash,
      lift: shoulder - .7,
    );
  }, 4);
  carried(3.4, 1.3, (c) {
    _bundle(
      b,
      c,
      3.4,
      1.3,
      1.2,
      0xFFFFFFFF,
      tex: Tex.tachash,
      staves: false,
      lift: shoulder,
    );
    b.color = _C.wood;
    b.cylinder(
      c + V3(-3.6, shoulder + .05, 0),
      c + V3(3.6, shoulder + .05, 0),
      .1,
      segments: 6,
    );
  }, 2);
  carried(1.2, 1.2, (c) {
    _bundle(
      b,
      c,
      1.2,
      1.2,
      2.2,
      0xFFFFFFFF,
      tex: Tex.tachash,
      lift: shoulder - .9,
    );
  }, 4);
  carried(5.2, 5.2, (c) {
    _bundle(
      b,
      c,
      5.2,
      5.2,
      3.2,
      0xFFFFFFFF,
      tex: Tex.tachash,
      lift: shoulder - 1.3,
    );
  }, 8);
}

/// The column, head at [_head], going north (-z): the ark and its bearers
/// under the cloud, then the camps in the order of Numbers 10, the wagons
/// after Judah and the sanctuary after Reuben.
void _march(
  MeshBuilder b,
  _Person person,
  void Function(V3 at, double face) moses,
) {
  const north = -math.pi / 2;
  var z = _head.z;
  // The ark before them (10:33), its four bearers, the cloud above (10:34).
  _wrappedArk(b, V3(_head.x, 0, z), lift: 1.2);
  for (final (dx, dz) in [(-.95, -2.6), (.95, -2.6), (-.95, 2.6), (.95, 2.6)]) {
    person(V3(_head.x + dx, 0, z + dz), north, robeColor: 0xFFE8E2D4);
  }
  b.scoped(() {
    b
      ..color = 0xFFF4F4F2
      ..emissive = true;
    for (var k = 0; k < 9; k++) {
      final a = k / 9 * math.pi * 2;
      b.sphere(
        V3(_head.x + math.cos(a) * 6, 34, z + math.sin(a) * 6 + 4),
        6,
        segments: 8,
      );
    }
  });
  moses(V3(_head.x - 4, 0, z + 8), north);
  z += 14;
  final rnd = math.Random(13);

  void tribe(CampTribe t) {
    // Its sign before it, the camp's standard before the first of three.
    campSign(
      b,
      V3(_head.x - 3.4, 0, z),
      const V3(0, 0, -1),
      t.banner,
      t.rank == 0,
    );
    z += 2.5;
    for (var row = 0; row < 6; row++) {
      for (var k = 0; k < 5; k++) {
        person(
          V3(
            _head.x - 3.6 + k * 1.8 + rnd.nextDouble() * .3,
            0,
            z + rnd.nextDouble() * .3,
          ),
          north,
          woman: rnd.nextInt(3) == 0,
        );
      }
      z += 1.9;
    }
    z += 3;
  }

  void wagons() {
    for (var k = 0; k < 6; k++) {
      b.scoped(() {
        b
          ..origin = b.origin + V3(_head.x, 0, z + 2)
          ..yaw = north;
        tabernacleWagon(b);
      });
      z += 7;
    }
    z += 3;
  }

  void sanctuary() {
    // The Kohathites with the holy things, two by two along the line.
    for (final (w, d, h, lift) in [
      (2.2, 1.2, 1.8, 1.8),
      (1.2, 1.2, 2.2, 1.6),
      (5.2, 5.2, 3.2, 1.2),
    ]) {
      _bundle(
        b,
        V3(_head.x, 0, z + 2),
        d,
        w,
        h,
        0xFFFFFFFF,
        tex: Tex.tachash,
        staves: false,
        lift: lift,
      );
      for (final (dx, dz) in [
        (-1.0, 0.0),
        (1.0, 0.0),
        (-1.0, 4.0),
        (1.0, 4.0),
      ]) {
        person(
          V3(_head.x + dx * (d / 2 + .3), 0, z + dz),
          north,
          robeColor: 0xFFE8E2D4,
        );
      }
      z += 8;
    }
    z += 3;
  }

  for (final (i, t) in campTribes.indexed) {
    tribe(t);
    if (i == 2) wagons(); // Gershon and Merari after Judah (10:17)
    if (i == 5) sanctuary(); // the Kohathites after Reuben (10:21)
  }
}
