// The mishkan and the camp of Israel pitched in the wilderness of Sinai
// before the mount, on the land about Jabal al-Lawz in the north-west of
// Arabia (old Midian), as those who take that range for the mount of God
// place them: on the plain east of Jabal Maqla, its blackened peak.
//
// The tabernacle and the camp are the tabernacle model's own; only the
// ground is changed. The land is the satellite heights baked by
// tool/build_site_land.dart into sinai_land_data.dart, a raster every 100
// cubits, held level under the camp and eased into the land beyond it
// (SiteLand).

import 'dart:math' as math;

import 'scene.dart';
import 'sinai_journey.dart';
import 'sinai_land_data.dart';
import 'site_land.dart';
import 'tabernacle_model.dart';

/// The land about the camp, in the tabernacle model's cubits.
/// The land about the camp, in the tabernacle model's cubits.
abstract final class SinaiLand {
  static final instance = SiteLand(sinaiLand);

  /// The blackened peak and the range's highest summit: x, z in cubits and
  /// metres above the sea.
  static final maqla = sinaiLand.places['maqla']!;
  static final lawz = sinaiLand.places['lawz']!;
  static final altar = sinaiLand.places['altar']!;

  /// The metres above the sea of [y] cubits above the camp.
  static double metres(double y) => instance.metres(y);

  /// Whether ([x], [z]) at [y] cubits above the camp is on the mount: Jabal
  /// Maqla's mass, above the foot of its slopes.
  static bool onMount(double x, double z, double y) {
    final dx = x - maqla.$1, dz = z - maqla.$2;
    return dx * dx + dz * dz < 4200 * 4200 && y > 380;
  }

  /// The plain's gravel and sand, the granite of the slopes, reddish,
  /// darker where steep, and Maqla's cap of dark hornfels; the parts the
  /// mount, the range or the plain as each lies.
  static LandFace face({
    required int mount,
    required int range,
    required int plain,
  }) => (c, steep, m) {
    var color = 0xFFD5BB91;
    color = SiteLand.mix(color, 0xFFB98563, (steep * 6).clamp(0.0, 1.0));
    color = SiteLand.mix(color, 0xFF8E5F45, ((steep - .25) * 3).clamp(0.0, .8));
    final dx = c.x - maqla.$1, dz = c.z - maqla.$2;
    if (dx * dx + dz * dz < 3000 * 3000) {
      color = SiteLand.mix(
        color,
        0xFF3E3632,
        ((m - 2140) / 120).clamp(0.0, .9),
      );
    }
    // The higher summits of the range weathered darker too.
    color = SiteLand.mix(color, 0xFF6B5446, ((m - 2250) / 300).clamp(0.0, .5));
    final part = onMount(c.x, c.z, c.y)
        ? mount
        : (c.y > 250 || steep > .12)
        ? range
        : plain;
    return (color, part);
  };

  /// The rock some call the altar of the calf: a heap of granite boulders
  /// at its place, in no measured form.
  static void rock(MeshBuilder b) {
    final rnd = math.Random(5);
    final (ax, az, _) = altar;
    b
      ..tex = Tex.rock
      ..color = 0xFFC08E6C;
    for (var k = 0; k < 14; k++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final d = k < 4 ? rnd.nextDouble() * 3 : 3 + rnd.nextDouble() * 7;
      final x = ax + math.cos(a) * d, z = az + math.sin(a) * d;
      final r = k < 4 ? 4 + rnd.nextDouble() * 2 : 2 + rnd.nextDouble() * 2.5;
      // The first few heaped on top of the rest.
      final y = instance.surface(x, z) + (k < 4 ? r * 1.1 : r * .45);
      b.sphere(V3(x, y, z), r, segments: 7, squash: .7);
    }
  }
}

const _ex = ScripturePassage.exodus, _num = ScripturePassage.numbers;
const _deut = ScripturePassage.deuteronomy;

/// The land's parts, after the tabernacle's own.
const sinaiParts = <WalkPart>[
  WalkPart(
    id: 'sinai',
    name: 'The mount',
    hebrew: 'הַר סִינַי',
    transliteration: 'har sinai',
    text:
        'In the third month Israel came into the wilderness of Sinai, '
        '"and there Israel camped before the mount" (Exodus 19:1–2). Bounds '
        'were set round about it (19:12), and the people stood at its '
        'nether part (19:17). "Mount Sinai was altogether on smoke, because '
        'Yahweh descended upon it in fire … and the whole mount quaked '
        'greatly" (19:18). It "burned with fire unto the heart of heaven" '
        '(Deuteronomy 4:11). Moses built an altar under the mount, and '
        'twelve pillars for the twelve tribes (Exodus 24:4). Paul writes, '
        '"this Hagar is mount Sinai in Arabia" (Galatians 4:25).',
    passages: [
      ScripturePassage(_ex, 19, 1, 2),
      ScripturePassage(_ex, 19, 12),
      ScripturePassage(_ex, 19, 16, 20),
      ScripturePassage(_ex, 24, 4),
      ScripturePassage(_deut, 4, 11),
      ScripturePassage(ScripturePassage.galatians, 4, 25),
    ],
    seeAlso: [
      ScripturePassage(_ex, 24, 15, 18),
      ScripturePassage(_ex, 34, 2, 4),
    ],
    notStated:
        'Scripture gives no place on a map. The model follows those who take '
        'Jabal Maqla, the dark-capped peak of the Jabal al-Lawz range in '
        'north-west Arabia (old Midian, Exodus 2:15; 3:1), for the mount. '
        'Its cap is dark hornfels over lighter granite; whether that is '
        'the mark of the fire is not stated. The ground is drawn from '
        'satellite heights, smoothed: the summit about 2,390 m, some 6 km '
        'west of the camp and 870 m above it.',
    sources: [
      'SRTM heights, through the Terrain Tiles (public domain)',
      'Jabal Maqla’s geology: the cap dark hornfels from volcanic rock, '
          'the slopes granite',
    ],
  ),
  WalkPart(
    id: 'horeb',
    name: 'Horeb, the range',
    hebrew: 'חֹרֵב',
    transliteration: 'ḥorev',
    text:
        'Moses led Jethro’s flock "to the back of the wilderness, and came to '
        'the mountain of God, to Horeb" (Exodus 3:1). Israel stripped '
        'themselves of their ornaments "by the mount Horeb" (33:6). '
        '"Yahweh our God made a covenant with us in Horeb" (Deuteronomy '
        '5:2). Elijah went forty days and forty nights "unto Horeb the '
        'mount of God" (1 Kings 19:8).',
    passages: [
      ScripturePassage(_ex, 3, 1),
      ScripturePassage(_ex, 33, 6),
      ScripturePassage(_deut, 5, 2),
      ScripturePassage(ScripturePassage.kings1, 19, 8),
    ],
    seeAlso: [ScripturePassage(_ex, 17, 6), ScripturePassage(_deut, 1, 2)],
    notStated:
        'Whether Horeb names the whole range and Sinai one peak of it, or '
        'both the one mount, is not stated. Here the range is Horeb. Jabal '
        'al-Lawz, its highest summit, about 2,530 m, stands some 12 km '
        'north-west of the camp. Drawn from satellite heights, smoothed.',
    sources: ['SRTM heights, through the Terrain Tiles (public domain)'],
  ),
  WalkPart(
    id: 'wilderness',
    name: 'The wilderness of Sinai',
    hebrew: 'מִדְבַּר סִינַי',
    transliteration: 'midbar sinai',
    text:
        'Israel camped "in the wilderness" before the mount (Exodus 19:2). '
        'There the tent was reared, the first day of the first month of '
        'the second year (40:17). There Yahweh spoke to Moses "in the '
        'wilderness of Sinai, in the tent of meeting", and the tribes were '
        'numbered and set about the tent (Numbers 1:1; 2:2). They set forth '
        'when the cloud was lifted, in the second month of the second year '
        '(Numbers 10:11–12). The dust of the calf was cast "into the brook '
        'that descended out of the mount" (Deuteronomy 9:21).',
    passages: [
      ScripturePassage(_ex, 19, 2),
      ScripturePassage(_ex, 40, 17),
      ScripturePassage(_num, 1, 1),
      ScripturePassage(_num, 10, 11, 12),
      ScripturePassage(_deut, 9, 21),
    ],
    seeAlso: [ScripturePassage(_ex, 32, 5), ScripturePassage(_num, 9, 1)],
    notStated:
        'Where on the plain the camp stood is not stated. It is set about '
        'the rock that proponents take for the altar of the calf, on the '
        'flattest ground within half a kilometre of it, about 1,520 m above '
        'the sea, the rock at the camp’s north-east edge. The '
        'ground is held level under the camp and eased into the land '
        'beyond. The camp is drawn at the tabernacle model’s scale, a tent '
        'for every 500 men, not the ground the whole host would cover.',
    sources: ['SRTM heights, through the Terrain Tiles (public domain)'],
  ),
  WalkPart(
    id: 'calfRock',
    name: 'The rock some call the altar of the calf',
    hebrew: 'מִזְבֵּחַ',
    transliteration: 'mizbeaḥ',
    text:
        'While Moses was in the mount, Aaron made a molten calf, "and when '
        'Aaron saw it, he built an altar before it" (Exodus 32:4–5); the '
        'people offered burnt offerings, sat down to eat and to drink, and '
        'rose up to play (32:6). Moses came down, cast the tables out of his '
        'hands "and brake them beneath the mount", burnt the calf, ground it '
        'to powder and strawed it upon the water (32:19–20).',
    passages: [
      ScripturePassage(_ex, 32, 4, 6),
      ScripturePassage(_ex, 32, 19, 20),
    ],
    seeAlso: [ScripturePassage(_deut, 9, 21)],
    notStated:
        'Whether this rock is that altar is not stated. It is a heap of '
        'boulders on the plain, about 1,530 m above the sea, with cattle '
        'carved on it, which proponents of Jabal al-Lawz take for Aaron’s '
        'altar. It is drawn as a heap of boulders at its place; its size '
        'and form are not measured here, and the carvings are not drawn.',
    sources: ['Its place, 28.58147 N 35.39611 E, as proponents give it'],
  ),
];

/// Cubits above the camp of the drawn ground at ([x], [z]), plus [up].
V3 _over(double x, double z, double up) =>
    V3(x, SinaiLand.instance.surface(x, z) + up, z);

/// The guided way: the mount and the range, then the tabernacle's own.
final sinaiStations = <WalkStation>[
  WalkStation(
    title: 'Before the mount',
    parts: ['sinai', 'wilderness'],
    eye: const V3(700, 400, 200),
    target: _over(SinaiLand.maqla.$1, SinaiLand.maqla.$2, -300),
    intro:
        '"And there Israel camped before the mount" (Exodus 19:2). The land '
        'is drawn from satellite heights about Jabal al-Lawz in north-west '
        'Arabia, the mishkan pitched on the plain east of Jabal Maqla.',
  ),
  WalkStation(
    title: 'The mount from the gate',
    parts: ['sinai'],
    eye: const V3(70, eyeHeight, 6),
    target: _over(SinaiLand.maqla.$1, SinaiLand.maqla.$2, -200),
    intro:
        '"Take heed to yourselves, that ye go not up into the mount, or '
        'touch the border of it" (Exodus 19:12).',
  ),
  WalkStation(
    title: 'From the top of the mount',
    parts: ['sinai', 'wilderness'],
    eye: _over(SinaiLand.maqla.$1 + 150, SinaiLand.maqla.$2, 160),
    target: const V3(0, 0, 0),
    intro:
        '"The sight of the glory of Yahweh was like devouring fire on the '
        'top of the mount in the eyes of the children of Israel" (Exodus '
        '24:17).',
  ),
  WalkStation(
    title: 'Horeb, the range',
    parts: ['horeb'],
    eye: const V3(600, 900, 1400),
    target: _over(SinaiLand.lawz.$1, SinaiLand.lawz.$2, -400),
    intro:
        '"Yahweh our God made a covenant with us in Horeb" (Deuteronomy '
        '5:2). Jabal al-Lawz, the range’s highest summit, to the north-west.',
  ),
  WalkStation(
    title: 'The rock by the camp',
    parts: ['calfRock'],
    eye: _over(SinaiLand.altar.$1 + 60, SinaiLand.altar.$2 - 70, 30),
    target: V3(0, 0, 0),
    intro:
        '"And when Aaron saw it, he built an altar before it" (Exodus '
        '32:5). The rock some take for that altar, at the camp’s north-east '
        'edge.',
  ),
  ...tabernacleStations,
];

/// The tabernacle model pitched before the mount.
final sinaiModel = SinaiTabernacleModel._();

class SinaiTabernacleModel extends WalkModel {
  SinaiTabernacleModel._();

  @override
  String get id => 'tabernacle-sinai';
  @override
  String get title => 'The mishkan at Sinai';
  @override
  String get indexTitle => 'The tabernacle at Sinai';
  @override
  String get summary =>
      'The mishkan and the camp pitched before the mount, on the land about '
      'Jabal al-Lawz in Arabia, drawn from satellite heights.';
  @override
  late final List<WalkPart> parts = [
    ...tabernacleParts,
    ...sinaiParts,
    ...sinaiJourneyParts,
  ];
  @override
  late final List<WalkStation> stations = [
    ...sinaiStations,
    ...sinaiJourneyStations(TabernacleLayer.presence, TabernacleLayer.camp),
  ];
  @override
  late final List<WalkTour> tours = [
    WalkTour('At Sinai', [
      for (final s in sinaiStations.take(
        sinaiStations.length - tabernacleStations.length,
      ))
        s.title,
    ], summary: 'The mount, the range and the rock by the camp.'),
    makingTour,
    ...tabernacleTours,
    journeyTour,
  ];
  @override
  Set<String> get eventParts => sinaiJourneyIds;
  @override
  late final List<WalkMotion> motions = sinaiJourneyMotions();
  @override
  List<WalkModel> get sites => tabernacleModel.sites;
  @override
  String get siteName => 'At Sinai (Jabal al-Lawz)';
  @override
  List<String> itemParts(String part) => tabernacleItemParts(part);
  @override
  List<WalkLayer> get layers => TabernacleLayer.values;
  @override
  int get defaultHidden => tabernacleModel.defaultHidden;
  @override
  double get extent => 18000;
  @override
  double get ceiling => 2800;
  @override
  double floorAt(double x, double z) => SinaiLand.instance.surface(x, z);

  @override
  Mesh buildMesh() => buildTabernacleMesh(
    partIndex: partIndex,
    more: (b, part) => buildSinaiJourney(
      b,
      (id, build) => part(id, TabernacleLayer.people, build),
    ),
    ground: (b) {
      SinaiLand.instance.build(
        b,
        layer: TabernacleLayer.ground.index,
        plain: partIndex('wilderness'),
        groundTex: Tex.gravel,
        face: SinaiLand.face(
          mount: partIndex('sinai'),
          range: partIndex('horeb'),
          plain: partIndex('wilderness'),
        ),
      );
      b.scoped(() {
        b
          ..part = partIndex('calfRock')
          ..layer = TabernacleLayer.ground.index;
        SinaiLand.rock(b);
      });
    },
  );

  @override
  RenderOptions view(
    V3 eye,
    int hidden, {
    int? highlightPart,
    bool night = false,
  }) => tabernacleView(
    eye,
    hidden,
    highlightPart: highlightPart,
    night: night,
    fogStart: 400,
    fogRange: 32000,
    fogMost: .55,
    landHides: hidden & TabernacleLayer.ground.bit == 0,
  );

  @override
  String get about =>
      '${tabernacleModel.about}\n\n'
      'The land: Scripture names the mount and the wilderness but gives no '
      'place on a map; Paul sets "mount Sinai in Arabia" (Galatians 4:25). '
      'This model follows those who take the Jabal al-Lawz range in '
      'north-west Arabia, old Midian (Exodus 3:1), for Horeb, and its '
      'blackened peak Jabal Maqla for the mount. The ground is drawn from '
      'SRTM satellite heights (public domain), averaged to a point every '
      '52 m and meshed more coarsely where the ground is level or far. The '
      'camp is set beside the rock proponents take for the altar of the calf, '
      'on the flattest ground near it, and held level.';
}
