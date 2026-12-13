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
    id: 'razed',
    name: 'What was thrown down',
    hebrew: 'הָעִיר וְהַקֹּדֶשׁ',
    transliteration: 'haʿir vehaqqodesh',
    text:
        '"The people of the prince that shall come shall destroy the city '
        'and the sanctuary" (Daniel 9:26).',
    meaning:
        'The holy house, its courts and cloisters, Antonia, and the houses '
        'of the city, as the temple of Herod draws them: here not drawn, '
        'for they were thrown down.',
    passages: [ScripturePassage(_dan, 9, 26)],
    sources: ['Josephus, War 7.1.1'],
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
  'city': 'razed',
  'palatialMansion': 'razed',
  'burntHouse': 'razed',
  'upperAgora': 'razed',
  'struthion': 'razed',
  'mikvaot': 'razed',
  'davidTombs': 'razed',
  'trumpetingStone': 'razed',
  'trumpetStair': 'razed',
  'cloisters': 'razed',
  'altar': 'razed',
  'corinthianGate': 'razed',
  'courtWomen': 'razed',
  'curtain': 'razed',
  'gates': 'razed',
  'holyOfHolies': 'razed',
  'holyPlace': 'razed',
  'house': 'razed',
  'incenseAltar': 'razed',
  'innerCourt': 'razed',
  'lampstand': 'razed',
  'porch': 'razed',
  'soreg': 'razed',
  'table': 'razed',
  'terrace': 'razed',
  'veil': 'razed',
  'vine': 'razed',
  'antonia': 'razed',
  'pinnacle': 'razed',
  'royalStoa': 'razed',
  'solomonsPorch': 'razed',
  'courtGentiles': 'mount',
  'heiferCauseway': 'mount',
  'eastGate': 'mount',
  'robinsonsArch': 'mount',
  'eastArch': 'mount',
  'southGates': 'mount',
  'southPassages': 'mount',
  'westGates': 'mount',
  'wilsonsArch': 'mount',
  'westStreet': 'mount',
  'bethesda': 'razed',
  'poolIsrael': 'mount',
  'siloam': 'razed',
  'street': 'razed',
  'tunnelPool': 'razed',
  'herodsPalace': 'towers',
  'gethsemane': 'land',
  'kidronTombs': 'land',
  'hinnom': 'land',
  'kidron': 'land',
  'olives': 'land',
};

/// The layers the temple's are drawn in.
int _layerOf(HerodLayer l) => switch (l) {
  HerodLayer.ground => DanielLayer.ground.index,
  HerodLayer.within ||
  HerodLayer.doors ||
  HerodLayer.vessels => DanielLayer.within.index,
  HerodLayer.below => DanielLayer.below.index,
  HerodLayer.causeway => DanielLayer.causeway.index,
  _ => DanielLayer.city.index,
};

// --- where things are -----------------------------------------------------------

/// The camps, in metres east and south of the middle of the mount: the
/// fifth, twelfth and fifteenth legions at Scopus, the tenth on the mount
/// of Olives, and Titus's camp over against Psephinus (War 5.2.3; 5.3.5).
const _camps = [
  (x: 450.0, z: -1600.0, half: 170.0),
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

/// Where the ensigns stand: in the court before the women's court's
/// eastern gate.
const _ensignsAt = V3(196, 0, -100);

// --- the model --------------------------------------------------------------------

const _first = 'The city and the sanctuary destroyed';
const _compassed = 'Jerusalem compassed with armies';
const _trench = 'A trench cast about thee';
const _ensignsStation = 'The abomination of desolation';
const _ruinStation = 'Not one stone upon another';
const _towersStation = 'The towers left standing';

/// Daniel 9:26–27 done: Jerusalem as the Romans left it in AD 70, the city
/// and the sanctuary thrown down, the armies about it.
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

  /// What was thrown down is not drawn.
  @override
  Set<String> get absentParts => const {'razed'};

  @override
  int partIndex(String id) => super.partIndex(_herodPart[id] ?? id);

  @override
  late final List<WalkTour> tours = [
    WalkTour('The city and the sanctuary (Daniel 9:26–27)', [
      for (final s in stations) s.title,
    ], summary: 'Jerusalem as the Romans left it, compassed with armies'),
  ];

  @override
  late final List<WalkStation> stations = const [
    WalkStation(
      title: _first,
      parts: ['ruin', 'towers', 'land', 'armies'],
      eye: V3(1480, 170, -260),
      target: V3(-200, 0, 120),
      intro:
          '"And after threescore and two weeks shall Messiah be cut off, but '
          'not for himself: and the people of the prince that shall come '
          'shall destroy the city and the sanctuary; and the end thereof '
          'shall be with a flood, and unto the end of the war desolations '
          'are determined" (Daniel 9:26). Jerusalem from the mount of '
          'Olives, as the Romans left it in AD 70.',
    ),
    WalkStation(
      title: _compassed,
      parts: ['armies', 'land'],
      eye: V3(865, 235, -3350),
      target: V3(855, 5, -3030),
      intro:
          '"And when ye shall see Jerusalem compassed with armies, then know '
          'that the desolation thereof is nigh" (Luke 21:20): the camps of '
          'Titus\'s legions at Scopus, on the mount of Olives, and before the '
          'walls.',
    ),
    WalkStation(
      title: _trench,
      parts: ['siegeWall'],
      eye: V3(700, 155, 2820),
      target: V3(570, -35, 2440),
      intro:
          '"Thine enemies shall cast a trench about thee, and compass thee '
          'round, and keep thee in on every side" (Luke 19:43): the wall '
          'Titus raised round the city in three days, thirty-nine furlongs '
          'with thirteen forts.',
    ),
    WalkStation(
      title: _ensignsStation,
      parts: ['ensigns', 'ruin'],
      eye: V3(250, 12, -66),
      target: V3(170, 6, -100),
      intro:
          '"When ye therefore shall see the abomination of desolation, '
          'spoken of by Daniel the prophet, stand in the holy place …" '
          '(Matthew 24:15). The Roman ensigns where they were set up, over '
          'against the eastern gate, among the ruins.',
    ),
    WalkStation(
      title: _ruinStation,
      parts: ['ruin', 'mount'],
      eye: V3(300, 230, 430),
      target: V3(-120, 0, -80),
      intro:
          '"There shall not be left here one stone upon another, that shall '
          'not be thrown down" (Matthew 24:2). The house, its courts and its '
          'cloisters in heaps; the great walls of the mount below them left.',
    ),
    WalkStation(
      title: _towersStation,
      parts: ['towers', 'ruin'],
      eye: V3(-1000, 150, -250),
      target: V3(-1390, 30, 170),
      intro:
          'Titus left standing the three highest towers, Phasaelus, Hippicus '
          'and Mariamne, and the wall on the city\'s west, to show what a '
          'city the Romans had taken (Josephus, War 7.1.1). All else was laid '
          'even with the ground (Luke 19:44).',
    ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);
    addHerodMesh(b, this, layerOf: _layerOf, cityGround: 'land', ruined: true);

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
        ..layer = DanielLayer.city.index
        ..part = p('ruin');
      _ruin(b);
    });
    // The house, the courts, the cloisters and the city's houses are
    // thrown down: what Herod's temple builds of them is taken away.
    return b.build().without({p('razed')});
  }

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) {
    var mask = hidden;
    if (onMount(eye)) mask |= DanielLayer.below.bit;
    return RenderOptions(
      hiddenLayers: mask,
      highlightPart: highlightPart,
      dark: night,
      fogStart: 300,
      fogRange: 5000,
      groundHides:
          (onMount(eye) || eye.y > 0) && mask & DanielLayer.ground.bit == 0,
      landHides: mask & DanielLayer.ground.bit == 0,
    );
  }

  @override
  String get about =>
      'Daniel 9:26–27 fulfilled: "the people of the prince that shall come '
      'shall destroy the city and the sanctuary". Jerusalem is drawn as the '
      'Romans left it in AD 70, on the land of the temple of Herod: the '
      'house, its courts and cloisters, and the city\'s houses in heaps; '
      'the walls of the mount and the three towers left; the legions\' '
      'camps about it and the wall of the siege. The siege is drawn from '
      'Josephus, who was there.\n\n'
      'The readings taken:\n'
      '• The prince that should come is Titus, and his people the Roman '
      'legions; the end came "with a flood" of armies (Daniel 11:22).\n'
      '• The abomination of desolation that Matthew and Mark name is the '
      'Roman army with its idolatrous ensigns, as Luke has it: "when ye '
      'shall see Jerusalem compassed with armies" (Luke 21:20).\n'
      '• The seventy sevens had ended with Messiah cut off; the desolation '
      'came after them, in AD 70.\n\n'
      'From Josephus: the camps at Scopus, on the mount of Olives and '
      'before the wall (War 5.2.3; 5.3.5); the wall of the siege, '
      'thirty-nine furlongs with thirteen forts (5.12.2); the ensigns set '
      'over against the eastern gate (6.6.1); the city and temple thrown '
      'down, the three towers left (7.1.1).\n\n'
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
