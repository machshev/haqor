// Jerusalem in AD 70: "the people of the prince that shall come shall
// destroy the city and the sanctuary" (Daniel 9:26). The city and the
// temple are Herod's temple's (herod_temple.dart), on the same land; about
// them the camps of Titus's legions and the wall he built round the city,
// the house set on fire, the ensigns set up over against its eastern gate,
// and at last the city and the temple thrown down, not one stone left upon
// another, with the three towers he left standing. The measures and the
// course of events are Josephus's, who was there.
//
// World axes, in cubits, as Herod's temple: x east, z south, y 0 the court
// of the mount.

import 'dart:math' as math;

import 'daniel.dart';
import 'fire.dart';
import 'herod_temple.dart';
import 'scene.dart';
import 'walk_model.dart';

const _dan = ScripturePassage.daniel;
const _mat = ScripturePassage.matthew;
const _luke = ScripturePassage.luke;

// The reader's books are in the Tanakh's order.
const _micah = 19;

/// The parts of the siege, and the temple's parts gathered as the siege
/// treats them.
const danielSiegeParts = <WalkPart>[
  WalkPart(
    id: 'sanctuary',
    name: 'The sanctuary',
    hebrew: 'הַקֹּדֶשׁ',
    transliteration: 'haqqodesh',
    text:
        '"And the people of the prince that shall come shall destroy the city '
        'and the sanctuary" (Daniel 9:26). "And Jesus went out, and departed '
        'from the temple: and his disciples came to him for to shew him the '
        'buildings of the temple" (Matthew 24:1).',
    meaning:
        'The holy house of Herod\'s rebuilding, with its courts, its gates '
        'and the altar: the house the Lord left desolate (Matthew 23:38), '
        'burned by the Romans under Titus in AD 70.',
    passages: [
      ScripturePassage(_dan, 9, 26),
      ScripturePassage(_mat, 24, 1),
      ScripturePassage(_mat, 23, 38),
    ],
    sources: ['Josephus, War 5.5'],
    notStated:
        'The house and its courts are drawn as the temple of Herod draws '
        'them; see that model for the measures and what they leave open.',
  ),
  WalkPart(
    id: 'cloisters',
    name: 'The cloisters and Antonia',
    hebrew: 'הַר הַבַּיִת',
    transliteration: 'har habbayit',
    text:
        '"Seest thou these great buildings? there shall not be left one '
        'stone upon another, that shall not be thrown down" (Mark 13:2).',
    meaning:
        'The cloisters round the mount and the tower of Antonia at its '
        'north-west corner. Josephus tells how the cloisters were burned, '
        'first by the defenders and then by the Romans, and Antonia\'s '
        'foundations dug up to make a way for the army to the temple.',
    passages: [ScripturePassage(ScripturePassage.mark, 13, 1, 2)],
    sources: ['Josephus, War 6.2–6.3'],
    notStated:
        'The cloisters are drawn as the temple of Herod draws them. Their '
        'burning is drawn together with the house\'s, though Josephus has '
        'it come some days before.',
  ),
  WalkPart(
    id: 'mount',
    name: 'The walls of the mount',
    hebrew: 'הַר הַבַּיִת',
    transliteration: 'har habbayit',
    text:
        '"Master, see what manner of stones and what buildings are here!" '
        '(Mark 13:1).',
    meaning:
        'The great walls Herod raised about the mount, and the court of the '
        'Gentiles within them. Their lower courses stand to this day; '
        'stones thrown down from the top lie on the street below the '
        'south-west corner where they fell.',
    passages: [ScripturePassage(ScripturePassage.mark, 13, 1)],
    sources: ['Josephus, War 5.5.1'],
  ),
  WalkPart(
    id: 'city',
    name: 'The city',
    hebrew: 'הָעִיר',
    transliteration: 'haʿir',
    text:
        '"And when he was come near, he beheld the city, and wept over it … '
        'For the days shall come upon thee, that thine enemies shall cast a '
        'trench about thee … and shall lay thee even with the ground, and '
        'thy children within thee" (Luke 19:41–44).',
    meaning:
        'Jerusalem within its walls, which the Romans took quarter by '
        'quarter and burned, and Titus then commanded to be razed.',
    passages: [
      ScripturePassage(_dan, 9, 26),
      ScripturePassage(_luke, 19, 41, 44),
    ],
    sources: ['Josephus, War 6.8; 7.1.1'],
  ),
  WalkPart(
    id: 'towers',
    name: 'Herod\'s palace and its towers',
    hebrew: 'מִגְדָּלִים',
    transliteration: 'migdalim',
    text:
        'Scripture does not speak of the towers. Josephus: Titus commanded '
        'the whole city and the temple to be demolished, but left standing '
        'the three highest towers, Phasaelus, Hippicus and Mariamne, and so '
        'much of the wall as enclosed the city on the west, as a camp for '
        'the garrison, and to show posterity what a city the Romans had '
        'taken.',
    meaning:
        'What was left when all else was thrown down, by Titus\'s own '
        'command.',
    passages: [],
    sources: ['Josephus, War 7.1.1'],
    notStated:
        'The palace is drawn whole as the temple of Herod draws it; only '
        'the towers were left.',
  ),
  WalkPart(
    id: 'land',
    name: 'The land about the city',
    hebrew: 'הַר הַזֵּיתִים',
    transliteration: 'har hazzetim',
    text:
        '"And as he sat upon the mount of Olives, the disciples came unto '
        'him privately, saying, Tell us, when shall these things be?" '
        '(Matthew 24:3).',
    meaning:
        'The mount of Olives, where he foretold the end of the temple, and '
        'where the tenth legion camped against the city; the Kidron and the '
        'valley of Hinnom below.',
    passages: [ScripturePassage(_mat, 24, 3)],
    sources: ['Josephus, War 5.2.3'],
  ),
  WalkPart(
    id: 'armies',
    name: 'Jerusalem compassed with armies',
    hebrew: 'עַם נָגִיד הַבָּא',
    transliteration: 'ʿam nagid habbaʾ',
    text:
        '"The people of the prince that shall come" (Daniel 9:26). "And when '
        'ye shall see Jerusalem compassed with armies, then know that the '
        'desolation thereof is nigh. Then let them which are in Judaea flee '
        'to the mountains" (Luke 21:20–21).',
    meaning:
        'The Roman legions under Titus, son of Vespasian: the prince that '
        'should come, and his people. Josephus sets the fifth, twelfth and '
        'fifteenth legions at Scopus, seven furlongs north of the city, and '
        'the tenth on the mount of Olives, six furlongs east; Titus later '
        'pitched his own camp two furlongs from the wall, over against the '
        'tower Psephinus.',
    passages: [
      ScripturePassage(_dan, 9, 26),
      ScripturePassage(_luke, 21, 20, 21),
    ],
    seeAlso: [ScripturePassage(_mat, 22, 7)],
    sources: ['Josephus, War 5.2.3; 5.3.5'],
    notStated:
        'The camps\' size and shape are not given. They are drawn as Roman '
        'camps, squared, ditched and walled, with their tents in rows.',
  ),
  WalkPart(
    id: 'siegeWall',
    name: 'A trench cast about thee',
    hebrew: 'מָצוֹר',
    transliteration: 'matsor',
    text:
        '"For the days shall come upon thee, that thine enemies shall cast a '
        'trench about thee, and compass thee round, and keep thee in on '
        'every side" (Luke 19:43).',
    meaning:
        'The wall Titus built round the city, so none could go out: '
        'thirty-nine furlongs about, with thirteen forts upon it, raised in '
        'three days. It ran from his camp down through the Kidron, over the '
        'mount of Olives, south above Siloam, west across the valley of '
        'Hinnom and north again.',
    passages: [ScripturePassage(_luke, 19, 43)],
    sources: ['Josephus, War 5.12.2'],
    notStated:
        'Its height is not given. Its course is drawn from the places '
        'Josephus names, some 7 km round, its forts at the bends.',
  ),
  WalkPart(
    id: 'burning',
    name: 'The house set on fire',
    hebrew: 'וְקִצּוֹ בַשֶּׁטֶף',
    transliteration: 'veqitso vashshetef',
    text:
        '"And the end thereof shall be with a flood" (Daniel 9:26). "But '
        'when the king heard thereof, he was wroth: and he sent forth his '
        'armies, and destroyed those murderers, and burned up their city" '
        '(Matthew 22:7).',
    meaning:
        'Josephus: a soldier, unbidden, threw a burning brand in at a golden '
        'window, and the holy house burned, on the tenth day of the fifth '
        'month, the day the first house was burned by the king of Babylon. '
        'Titus could not stay the fire.',
    passages: [ScripturePassage(_dan, 9, 26), ScripturePassage(_mat, 22, 7)],
    sources: ['Josephus, War 6.4.5–7'],
    notStated:
        'The fire is drawn on the house, the cloisters and the city at once; '
        'the city\'s burning came later.',
  ),
  WalkPart(
    id: 'ensigns',
    name: 'The ensigns over against the eastern gate',
    hebrew: 'שִׁקּוּץ מְשֹׁמֵם',
    transliteration: 'shiqquts meshomem',
    text:
        '"And for the overspreading of abominations he shall make it '
        'desolate" (Daniel 9:27). "When ye therefore shall see the '
        'abomination of desolation, spoken of by Daniel the prophet, stand '
        'in the holy place, (whoso readeth, let him understand:) then let '
        'them which be in Judaea flee into the mountains" (Matthew '
        '24:15–16).',
    meaning:
        'The Roman army with its ensigns, which Luke names for Matthew\'s '
        '"abomination of desolation": "when ye shall see Jerusalem '
        'compassed with armies" (Luke 21:20). Josephus: while the house '
        'burned, the Romans brought their ensigns to the temple, set them '
        'over against its eastern gate, offered sacrifices to them there, '
        'and hailed Titus imperator.',
    passages: [
      ScripturePassage(_dan, 9, 27),
      ScripturePassage(_mat, 24, 15, 16),
      ScripturePassage(_luke, 21, 20),
    ],
    seeAlso: [ScripturePassage(_dan, 11, 31), ScripturePassage(_dan, 12, 11)],
    sources: ['Josephus, War 6.6.1'],
    notStated:
        'The ensigns are drawn as a legion\'s were: eagles on staves with '
        'their medallions, and a square banner. They are set east of the '
        'women\'s court, before its eastern gate.',
  ),
  WalkPart(
    id: 'ruin',
    name: 'Not one stone upon another',
    hebrew: 'שְׁמָמוֹת',
    transliteration: 'shememot',
    text:
        '"Verily I say unto you, There shall not be left here one stone upon '
        'another, that shall not be thrown down" (Matthew 24:2). "Unto the '
        'end of the war desolations are determined" (Daniel 9:26). "Zion '
        'shall be plowed like a field, and Jerusalem shall become heaps" '
        '(Micah 3:12).',
    meaning:
        'Josephus: Caesar gave order to demolish the whole city and the '
        'temple, leaving only the three towers and the western wall; the '
        'rest was so laid even with the ground that those who came after '
        'would hardly believe it had ever been inhabited.',
    passages: [
      ScripturePassage(_mat, 24, 2),
      ScripturePassage(_dan, 9, 26),
      ScripturePassage(_micah, 3, 12),
    ],
    seeAlso: [ScripturePassage(_luke, 19, 44)],
    sources: ['Josephus, War 7.1.1'],
    notStated:
        'The heaps are drawn where the house, the courts, the cloisters and '
        'the houses stood; the mount\'s great walls are left, as their lower '
        'courses stand today.',
  ),
];

/// The temple's own parts, as the siege gathers them.
const _herodPart = {
  'altar': 'sanctuary',
  'corinthianGate': 'sanctuary',
  'courtWomen': 'sanctuary',
  'curtain': 'sanctuary',
  'gates': 'sanctuary',
  'holyOfHolies': 'sanctuary',
  'holyPlace': 'sanctuary',
  'house': 'sanctuary',
  'incenseAltar': 'sanctuary',
  'innerCourt': 'sanctuary',
  'lampstand': 'sanctuary',
  'porch': 'sanctuary',
  'soreg': 'sanctuary',
  'table': 'sanctuary',
  'terrace': 'sanctuary',
  'veil': 'sanctuary',
  'vine': 'sanctuary',
  'antonia': 'cloisters',
  'pinnacle': 'cloisters',
  'royalStoa': 'cloisters',
  'solomonsPorch': 'cloisters',
  'courtGentiles': 'mount',
  'heiferCauseway': 'mount',
  'robinsonsArch': 'mount',
  'southGates': 'mount',
  'bethesda': 'city',
  'siloam': 'city',
  'street': 'city',
  'tunnelPool': 'city',
  'herodsPalace': 'towers',
  'gethsemane': 'land',
  'hinnom': 'land',
  'kidron': 'land',
  'olives': 'land',
};

/// The layers the temple's are drawn in.
int _layerOf(HerodLayer l) => switch (l) {
  HerodLayer.ground => DanielLayer.ground.index,
  HerodLayer.within || HerodLayer.vessels => DanielLayer.within.index,
  HerodLayer.below => DanielLayer.below.index,
  HerodLayer.causeway => DanielLayer.causeway.index,
  _ => DanielLayer.city.index,
};

// --- where things are -----------------------------------------------------------

/// The camps, in metres east and south of the middle of the mount: the
/// fifth, twelfth and fifteenth legions at Scopus, the tenth on the mount
/// of Olives, and Titus's camp over against Psephinus (War 5.2.3; 5.3.5).
const _camps = [
  (x: 450.0, z: -1650.0, half: 170.0),
  (x: 1020.0, z: -180.0, half: 130.0),
  (x: -1020.0, z: -780.0, half: 130.0),
];

/// The wall of the siege, in metres, round from Titus's camp: through the
/// new town to the Kidron, over the mount of Olives, south above Siloam,
/// west across Hinnom, and north again; thirteen forts at the bends (War
/// 5.12.2).
const _siegeWall = [
  (-900.0, -880.0),
  (-380.0, -1080.0),
  (180.0, -980.0),
  (560.0, -640.0),
  (820.0, -260.0),
  (860.0, 300.0),
  (640.0, 900.0),
  (330.0, 1300.0),
  (-260.0, 1400.0),
  (-820.0, 1180.0),
  (-1160.0, 650.0),
  (-1200.0, 20.0),
  (-1120.0, -520.0),
  (-900.0, -880.0),
];

/// The house's middle, and where the ensigns stand: in the court before
/// the women's court's eastern gate.
const _houseMiddle = V3(-125, 70, -100);
const _ensignsAt = V3(196, 0, -100);

// --- the model --------------------------------------------------------------------

const _first = 'The city and the sanctuary destroyed';
const _compassed = 'Jerusalem compassed with armies';
const _trench = 'A trench cast about thee';
const _fire = 'The house set on fire';
const _ensignsStation = 'The ensigns over against the eastern gate';
const _ruinStation = 'Not one stone upon another';

/// Daniel 9:26–27 done: Jerusalem in AD 70.
class DanielSiegeModel extends WalkModel {
  DanielSiegeModel._();

  @override
  String get id => 'daniel-jerusalem';
  @override
  String get title => 'Jerusalem, AD 70';
  @override
  String get indexTitle => 'The visions of Daniel: Jerusalem, AD 70';
  @override
  String get siteName => 'Jerusalem, AD 70 (Daniel 9:26)';
  @override
  String get summary =>
      'The city and the sanctuary destroyed by the people of the prince '
      'that should come.';
  @override
  List<WalkModel> get sites => danielSites;
  @override
  List<WalkPart> get parts => danielSiegeParts;
  @override
  List<WalkLayer> get layers => DanielLayer.values;
  @override
  double get extent => 4800;
  @override
  double get ceiling => 1400;
  @override
  double floorAt(double x, double z) => herodModel.floorAt(x, z);

  @override
  int get defaultHidden => DanielLayer.causeway.bit;

  @override
  Set<String> get eventParts => const {'burning', 'ensigns', 'ruin'};

  @override
  int partIndex(String id) => super.partIndex(_herodPart[id] ?? id);

  @override
  late final List<WalkTour> tours = [
    WalkTour('The city and the sanctuary (Daniel 9:26–27)', [
      for (final s in stations) s.title,
    ], summary: 'Jerusalem compassed with armies, burned and thrown down'),
  ];

  @override
  late final List<WalkStation> stations = [
    const WalkStation(
      title: _first,
      parts: ['city', 'sanctuary', 'land'],
      eye: V3(1480, 170, -260),
      target: V3(-200, 0, 120),
      intro:
          '"And after threescore and two weeks shall Messiah be cut off, but '
          'not for himself: and the people of the prince that shall come '
          'shall destroy the city and the sanctuary; and the end thereof '
          'shall be with a flood, and unto the end of the war desolations '
          'are determined" (Daniel 9:26). Jerusalem from the mount of '
          'Olives, in the spring of AD 70.',
    ),
    const WalkStation(
      title: _compassed,
      parts: ['armies', 'land'],
      eye: V3(2300, 900, -3900),
      target: V3(-100, -60, 200),
      intro:
          '"And when ye shall see Jerusalem compassed with armies, then know '
          'that the desolation thereof is nigh" (Luke 21:20): the legions of '
          'Titus at Scopus, on the mount of Olives, and before the walls.',
    ),
    const WalkStation(
      title: _trench,
      parts: ['siegeWall'],
      eye: V3(2200, 380, 3300),
      target: V3(0, -60, 900),
      intro:
          '"Thine enemies shall cast a trench about thee, and compass thee '
          'round, and keep thee in on every side" (Luke 19:43): the wall '
          'Titus raised round the city in three days, thirty-nine furlongs '
          'with thirteen forts.',
    ),
    const WalkStation(
      title: _fire,
      parts: ['burning', 'sanctuary', 'cloisters'],
      eye: V3(130, 40, 330),
      target: V3(-110, 70, -100),
      night: true,
      intro:
          'The tenth day of the fifth month, AD 70: "And the end thereof '
          'shall be with a flood" (Daniel 9:26). The holy house burns, on '
          'the day of the year the first house was burned by the king of '
          'Babylon.',
    ),
    const WalkStation(
      title: _ensignsStation,
      parts: ['ensigns', 'burning'],
      eye: V3(238, 9, -74),
      target: V3(188, 7, -100),
      night: true,
      intro:
          '"When ye therefore shall see the abomination of desolation, '
          'spoken of by Daniel the prophet, stand in the holy place …" '
          '(Matthew 24:15). The ensigns set up over against the eastern '
          'gate, and sacrifices offered to them.',
    ),
    const WalkStation(
      title: _ruinStation,
      parts: ['ruin', 'towers', 'mount'],
      eye: V3(300, 230, 430),
      target: V3(-120, 0, -80),
      night: false,
      hiddenParts: ['sanctuary', 'cloisters', 'city'],
      intro:
          '"There shall not be left here one stone upon another, that shall '
          'not be thrown down" (Matthew 24:2). The city and the temple laid '
          'even with the ground, the three towers left standing.',
    ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);
    addHerodMesh(b, this, layerOf: _layerOf, cityGround: 'land');

    b.scoped(() {
      b
        ..layer = DanielLayer.siege.index
        ..part = p('armies');
      for (final c in _camps) {
        _camp(b, c.x, c.z, c.half);
      }
      b.part = p('siegeWall');
      b.color = 0xFFB9A888;
      b.tex = Tex.rock;
      herodSite.wall(b, _siegeWall, height: 7, thickness: 4);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.siege.index
        ..part = p('ensigns');
      _ensigns(b);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.burning.index
        ..part = p('burning');
      _burning(b);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.city.index
        ..part = p('ruin');
      _ruin(b);
    });
    return b.build();
  }

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) {
    var mask = hidden;
    final inside = insideHouse(eye);
    var backdrop = 0;
    var hideIndoor = false;
    if (onMount(eye)) mask |= DanielLayer.below.bit;
    if (inside) {
      mask |=
          DanielLayer.city.bit |
          DanielLayer.below.bit |
          DanielLayer.siege.bit |
          DanielLayer.burning.bit;
      backdrop = DanielLayer.within.bit;
    } else {
      hideIndoor = mask & DanielLayer.city.bit == 0;
    }
    return RenderOptions(
      hiddenLayers: mask,
      highlightPart: highlightPart,
      dark: night,
      hideIndoor: hideIndoor,
      backdropLayers: backdrop,
      glow: night && mask & DanielLayer.burning.bit == 0 ? _houseMiddle : null,
      fogStart: 300,
      fogRange: 5000,
      groundHides: onMount(eye) && mask & DanielLayer.ground.bit == 0,
      landHides: mask & DanielLayer.ground.bit == 0,
    );
  }

  @override
  String get about =>
      'Daniel 9:26–27 fulfilled: "the people of the prince that shall come '
      'shall destroy the city and the sanctuary". The city and the temple '
      'are those of the temple of Herod, on the same land; the siege is '
      'drawn from Josephus, who was there, and is a firm witness for it.\n\n'
      'The readings taken:\n'
      '• The prince that should come is Titus, and his people the Roman '
      'legions; the end came "with a flood" of armies (Daniel 11:22).\n'
      '• The abomination of desolation that Matthew and Mark name is the '
      'Roman army with its idolatrous ensigns, as Luke has it: "when ye '
      'shall see Jerusalem compassed with armies" (Luke 21:20).\n'
      '• The seventy sevens had ended with Messiah cut off; the desolation '
      'came after them, in AD 70.\n\n'
      'What is drawn: the camps at Scopus, on the mount of Olives and '
      'before the wall (War 5.2.3; 5.3.5); the wall of the siege, '
      'thirty-nine furlongs with thirteen forts (5.12.2); the house set on '
      'fire on the tenth of the fifth month (6.4.5–7); the ensigns set '
      'over against the eastern gate (6.6.1); and the city and temple '
      'thrown down, the three towers left (7.1.1). Events some days apart '
      'are drawn together at each station; each part says which.\n\n'
      'Tap a part to see its verses, its sources and what they leave open.';
}

final danielSiegeModel = DanielSiegeModel._();

// --- the siege ----------------------------------------------------------------------

/// A Roman camp about ([mx], [mz]) metres, [half] metres from its middle to
/// each wall: a ditch and rampart, a gate in each side, and the tents in
/// rows within.
void _camp(MeshBuilder b, double mx, double mz, double half) {
  final (cx, cz) = herodSite.model(mx, mz);
  final h = half / cubitMetres;
  b.scoped(() {
    b
      ..tex = Tex.rock
      ..color = 0xFFA89676;
    // The rampart, broken by a gate in each side.
    for (final (ax, az, bx, bz) in [
      (-h, -h, h, -h),
      (h, -h, h, h),
      (h, h, -h, h),
      (-h, h, -h, -h),
    ]) {
      final a = V3(cx + ax, 0, cz + az), c = V3(cx + bx, 0, cz + bz);
      final along = c - a;
      final across = along.cross(V3.up).unit * 3;
      const pieces = 8;
      for (var k = 0; k < pieces; k++) {
        if (k == pieces ~/ 2 - 1 || k == pieces ~/ 2) continue;
        final p0 = a + along * (k / pieces),
            p1 = a + along * ((k + 1) / pieces);
        final mid = (p0 + p1) * .5;
        herodSite.groundedBox(
          b,
          mid,
          (p1 - p0) * .5,
          across,
          herodSite.surface(mid.x, mid.z) + 7,
        );
      }
    }
    // The tents: leather, in rows along the streets.
    b
      ..tex = Tex.solid
      ..maxSegments = 4;
    final r = math.Random((mx * 7 + mz).round());
    for (var i = -h + 24; i < h - 20; i += 14) {
      if ((i).abs() < 14) continue;
      for (var j = -h + 22; j < h - 20; j += 12) {
        if ((j).abs() < 12) continue;
        final x = cx + i, z = cz + j;
        final y = herodSite.surface(x, z);
        b.color = 0xFFC9B48C - r.nextInt(3) * 0x00080808;
        // A ridge tent: two sloping sides and two ends.
        const hw = 3.4, hl = 4.6, ht = 4.2;
        final ridgeA = V3(x - hl, y + ht, z), ridgeB = V3(x + hl, y + ht, z);
        b
          ..quad(
            V3(x - hl, y, z - hw),
            V3(x + hl, y, z - hw),
            ridgeB,
            ridgeA,
            normal: const V3(0, .63, -.78),
          )
          ..quad(
            V3(x + hl, y, z + hw),
            V3(x - hl, y, z + hw),
            ridgeA,
            ridgeB,
            normal: const V3(0, .63, .78),
          )
          ..tri(
            V3(x - hl, y, z + hw),
            V3(x - hl, y, z - hw),
            ridgeA,
            normal: const V3(-1, 0, 0),
          )
          ..tri(
            V3(x + hl, y, z - hw),
            V3(x + hl, y, z + hw),
            ridgeB,
            normal: const V3(1, 0, 0),
          );
      }
    }
    // The general's tent in the middle, and a standard before it.
    final y = herodSite.surface(cx, cz);
    b
      ..color = 0xFF9E3A2C
      ..box(V3(cx - 9, y, cz - 7), V3(cx + 9, y + 9, cz + 7));
    _ensign(b, V3(cx + 16, y, cz), eagle: true);
  });
}

/// One ensign at [at]: a staff with its medallions and, at its head, an
/// eagle with its wings spread; or a square banner on a cross-bar.
void _ensign(MeshBuilder b, V3 at, {required bool eagle}) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 8
      ..color = 0xFF6A4A2A
      ..cylinder(at, at + const V3(0, 10, 0), .12, segments: 6);
    if (eagle) {
      b.color = 0xFFD8B04A;
      for (var k = 0; k < 4; k++) {
        b.cylinder(
          at + V3(0, 4.2 + k * 1.1, 0),
          at + V3(0, 4.5 + k * 1.1, 0),
          .55,
          segments: 10,
        );
      }
      // The eagle, its wings spread up and out.
      final top = at + const V3(0, 10.4, 0);
      b
        ..sphere(top, .5, segments: 8, squash: 1.3)
        ..sphere(top + const V3(.45, .45, 0), .25, segments: 6)
        ..doubleSided = true;
      for (final s in [-1.0, 1.0]) {
        b.tri(
          top + V3(0, .1, s * .3),
          top + V3(-.4, 1.4, s * 1.7),
          top + V3(.3, .5, s * 1.9),
          normal: const V3(1, 0, 0),
        );
      }
      b.doubleSided = false;
    } else {
      b
        ..color = 0xFF6A4A2A
        ..cylinder(
          at + const V3(0, 9, -1.4),
          at + const V3(0, 9, 1.4),
          .08,
          segments: 4,
        )
        ..color = 0xFFA82A22
        ..doubleSided = true
        ..quad(
          at + const V3(.05, 9, -1.3),
          at + const V3(.05, 9, 1.3),
          at + const V3(.05, 6.4, 1.3),
          at + const V3(.05, 6.4, -1.3),
          normal: const V3(1, 0, 0),
        )
        ..doubleSided = false;
    }
  });
}

/// The ensigns set up over against the eastern gate, and the altar where
/// sacrifice was offered to them (War 6.6.1).
void _ensigns(MeshBuilder b) {
  for (var k = 0; k < 7; k++) {
    final z = _ensignsAt.z + (k - 3) * 5.0;
    _ensign(b, _ensignsAt + V3(0, 0, z - _ensignsAt.z), eagle: k != 3);
  }
  b.scoped(() {
    b
      ..tex = Tex.rock
      ..color = 0xFFCFC2A6
      ..box(_ensignsAt + const V3(-11, 0, -2), _ensignsAt + const V3(-7, 3, 2));
  });
  flameTongue(
    b,
    _ensignsAt + const V3(-9, 3, 0),
    height: 3,
    width: 1.4,
    phase: .7,
  );
}

/// The burning: the holy house aflame, the cloisters along the north and
/// west, fires in the city, and smoke going up over all.
void _burning(MeshBuilder b) {
  final r = math.Random(70);
  // The house: its roof, its porch and its sides.
  const front = -75.0, back = -175.0, roof = 123.0;
  for (var k = 0; k < 18; k++) {
    final x = back + r.nextDouble() * (front - back);
    final z = -100 + (r.nextDouble() - .5) * 64;
    flameTongue(
      b,
      V3(x, roof - 2, z),
      height: 14 + r.nextDouble() * 18,
      width: 5 + r.nextDouble() * 4,
      lean: const V3(.3, 0, .1),
      phase: k * 1.3,
    );
  }
  for (var k = 0; k < 8; k++) {
    flameTongue(
      b,
      V3(front + 4, 30 + r.nextDouble() * 70, -100 + (k - 3.5) * 11),
      height: 12 + r.nextDouble() * 10,
      width: 4,
      lean: const V3(.4, 0, 0),
      phase: k * .9,
    );
  }
  // The cloisters, north and west.
  for (var x = -270.0; x < 270; x += 26) {
    flameTongue(
      b,
      V3(x + r.nextDouble() * 8, 26, -436),
      height: 8 + r.nextDouble() * 8,
      width: 4,
      phase: x,
    );
  }
  for (var z = -420.0; z < 440; z += 30) {
    flameTongue(
      b,
      V3(-276, 26, z + r.nextDouble() * 8),
      height: 8 + r.nextDouble() * 8,
      width: 4,
      phase: z,
    );
  }
  // The city: here and there a house aflame.
  final houses = herodCityHouses;
  for (var k = 0; k < houses.length; k += 7) {
    final h = houses[k];
    flameTongue(
      b,
      V3(h.foot.x, h.foot.y + h.height, h.foot.z),
      height: 6 + r.nextDouble() * 6,
      width: 3,
      phase: k * .37,
    );
  }
  // Smoke going up over the house, and drifting east.
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 8;
    for (var k = 0; k < 46; k++) {
      final t = k / 46;
      final at = V3(
        -125 + t * 260 + (r.nextDouble() - .5) * 40,
        roof + 20 + t * 420,
        -100 + (r.nextDouble() - .5) * 50,
      );
      b
        ..color = k.isEven ? 0xFF4C4843 : 0xFF625D57
        ..sphere(
          at,
          18 + t * 46 + r.nextDouble() * 10,
          segments: 8,
          squash: .7,
        );
    }
  });
}

/// The ruin: heaps of stone where the house and the courts stood, the
/// cloisters' columns burned to stumps, the stones thrown down from the
/// mount's top on the street below, and the city's houses brought low.
void _ruin(MeshBuilder b) {
  final r = math.Random(9);
  b.scoped(() {
    b
      ..tex = Tex.herodian
      ..maxSegments = 6;
    // The house: a great heap, highest where it stood.
    for (var k = 0; k < 700; k++) {
      final a = r.nextDouble() * math.pi * 2;
      final d = math.sqrt(r.nextDouble());
      final x = -125 + math.cos(a) * d * 75;
      final z = -100 + math.sin(a) * d * 52;
      final heap = (1 - d * d) * 38;
      final s = 3 + r.nextDouble() * 5;
      final y = r.nextDouble() * heap;
      b
        ..color = k % 5 == 0 ? 0xFF8C8170 : 0xFFDCCFB4
        ..box(V3(x, y, z), V3(x + s * 1.6, y + s, z + s));
    }
    // The courts, strewn.
    for (var k = 0; k < 360; k++) {
      final x = -190 + r.nextDouble() * 360;
      final z = -175 + r.nextDouble() * 150;
      final s = 1.5 + r.nextDouble() * 3;
      b
        ..color = k % 4 == 0 ? 0xFF8C8170 : 0xFFDCCFB4
        ..box(V3(x, 0, z), V3(x + s * 1.5, s, z + s));
    }
    // The stones thrown down from the top of the west wall at its south
    // end, on the street below.
    for (var k = 0; k < 90; k++) {
      final x = -300 - r.nextDouble() * 18;
      final z = 300 + r.nextDouble() * 160;
      final y = herodSite.surface(x, z) + r.nextDouble() * 4;
      final s = 3 + r.nextDouble() * 4;
      b
        ..color = 0xFFD8CBB0
        ..box(V3(x, y, z), V3(x + s, y + s * .8, z + s * 2));
    }
    // The cloisters: burned stumps of their columns.
    b
      ..tex = Tex.solid
      ..color = 0xFF4E443C;
    void stumps(V3 from, V3 to, int n) {
      for (var k = 0; k <= n; k++) {
        final at = lerp3(from, to, k / n);
        b.cylinder(at, at + V3(0, 1 + r.nextDouble() * 4, 0), .9, segments: 5);
      }
    }

    stumps(const V3(-270, 0, -432), const V3(270, 0, -432), 36);
    stumps(const V3(-272, 0, -420), const V3(-272, 0, 380), 44);
    stumps(const V3(272, 0, -420), const V3(272, 0, 440), 46);
    for (final z in [404.0, 420.0, 436.0, 452.0]) {
      stumps(V3(-270, 0, z), V3(270, 0, z), 40);
    }
    // The city's houses, each a low heap where it stood.
    b.tex = Tex.herodian;
    for (final h in herodCityHouses) {
      final top = h.foot.y + h.height * .22;
      b.color = SiteMix.darker(h.color);
      herodSite.groundedBox(
        b,
        h.foot,
        V3(h.halfX * .9, 0, 0),
        V3(0, 0, h.halfZ * .9),
        top,
      );
    }
  });
}

/// Colours of what is thrown down.
abstract final class SiteMix {
  /// [c] dulled, as stone blackened by fire.
  static int darker(int c) {
    final a = c & 0xFF000000;
    int ch(int shift) => ((c >> shift & 0xFF) * .72).round() << shift;
    return a | ch(16) | ch(8) | ch(0);
  }
}
