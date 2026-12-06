// The tabernacle where scripture records it standing, beyond Sinai: at
// Kadesh in the wilderness of Zin, in the plains of Moab over against
// Jericho, at Shiloh, and on the great high place at Gibeon. Each is the
// tabernacle model on the satellite heights about the place
// (tool/build_site_land.dart), with the land's own parts and the events the
// text sets there as a way of their own.
//
// At Shiloh and Gibeon the tribes dwell in their inheritances, so there is
// no camp; the cloud and the fire are not spoken of there. At Gibeon the ark
// is not in the tent: David had brought it to Jerusalem (2 Chronicles 1:4).

import 'dart:math' as math;

import 'gibeon_land_data.dart';
import 'kadesh_land_data.dart';
import 'moab_land_data.dart';
import 'scene.dart';
import 'shiloh_land_data.dart';
import 'site_land.dart';
import 'tabernacle_model.dart';

const _num = ScripturePassage.numbers, _deut = ScripturePassage.deuteronomy;
const _josh = ScripturePassage.joshua, _judg = ScripturePassage.judges;
const _sam1 = ScripturePassage.samuel1, _kgs1 = ScripturePassage.kings1;
const _chr1 = ScripturePassage.chronicles1,
    _chr2 = ScripturePassage.chronicles2;
const _jer = ScripturePassage.jeremiah, _ps = ScripturePassage.psalms;

/// The tabernacle pitched on a site's land.
class TabernacleSite extends WalkModel {
  TabernacleSite({
    required this.id,
    required this.title,
    required this.siteName,
    required this.summary,
    required this.landAbout,
    required this.land,
    required this.ownParts,
    required this.tourTitle,
    required this.tourSummary,
    required List<WalkStation> Function(SiteLand land) stations,
    required this.face,
    required this.plain,
    this.camp = true,
    this.omit = const {},
    this.ground = 0xFFF2E6D0,
    this.blend = 600,
    this.ceiling = 1200,
    this.fogStart = 400,
    this.fogRange = 24000,
    this.extras,
    this.flat,
  }) : _stations = stations;

  @override
  final String id, title, siteName, summary;

  /// The about dialog's word on the land.
  final String landAbout;
  final LandData land;
  final List<WalkPart> ownParts;

  /// The site's own way: its events.
  final String tourTitle, tourSummary;
  final List<WalkStation> Function(SiteLand land) _stations;

  /// How a triangle of the land is coloured and named, by this model.
  final LandFace Function(TabernacleSite m) face;

  /// The part the held ground belongs to.
  final String plain;

  /// Whether the camp of Israel stands round about.
  final bool camp;

  /// Parts of the tabernacle not there.
  final Set<String> omit;
  final int ground;
  final double blend;
  @override
  final double ceiling;
  final double fogStart, fogRange;

  /// What else the site lays, as a spring and its palms.
  final void Function(MeshBuilder b, TabernacleSite m)? extras;

  /// Where the land is drawn in the held ground's texture: by default
  /// only the level.
  final bool Function(V3 c, double steep)? flat;

  late final SiteLand siteLand = SiteLand(land, blend: blend);

  @override
  String get indexTitle => title;

  @override
  late final List<WalkPart> parts = [...tabernacleParts, ...ownParts];

  @override
  late final Set<String> absentParts = {
    ...omit,
    if (!camp) ...[for (final p in campParts) p.id, 'wagons'],
  };

  /// The site's own stations.
  late final List<WalkStation> own = _stations(siteLand);

  @override
  late final List<WalkStation> stations = [
    ...own,
    for (final s in tabernacleStations)
      if (!s.parts.any(absentParts.contains)) s,
  ];

  @override
  late final List<WalkTour> tours = [
    WalkTour(tourTitle, [for (final s in own) s.title], summary: tourSummary),
    for (final t in tabernacleTours)
      if (t.stations.where(_has).isNotEmpty)
        WalkTour(t.title, [
          for (final s in t.stations.where(_has)) s,
        ], summary: t.summary),
  ];

  bool _has(String title) => stations.any((s) => s.title == title);

  @override
  List<WalkModel> get sites => tabernacleModel.sites;
  @override
  List<String> itemParts(String part) => tabernacleItemParts(part);
  @override
  List<WalkLayer> get layers => TabernacleLayer.values;
  @override
  int get defaultHidden => tabernacleModel.defaultHidden;
  @override
  double get extent => siteLand.reach - 100;
  @override
  double floorAt(double x, double z) => siteLand.surface(x, z);

  @override
  Mesh buildMesh() => buildTabernacleMesh(
    camp: camp,
    omit: absentParts,
    ground: (b) {
      siteLand.build(
        b,
        layer: TabernacleLayer.ground.index,
        plain: partIndex(plain),
        face: face(this),
        flat: flat,
        ground: ground,
      );
      final more = extras;
      if (more != null) {
        b.scoped(() {
          b.layer = TabernacleLayer.ground.index;
          more(b, this);
        });
      }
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
    fogStart: fogStart,
    fogRange: fogRange,
    fogMost: .55,
  );

  @override
  String get about => '${tabernacleModel.about}\n\n$landAbout';
}

const _srtm = 'SRTM heights, through the Terrain Tiles (public domain)';

// --- colours ----------------------------------------------------------------

int _mix(int c, int to, double t) => SiteLand.mix(c, to, t.clamp(0.0, 1.0));

/// Steep ground goes from [soil] through [rock] to [cliff].
int _slope(double steep, int soil, int rock, int cliff) {
  var c = _mix(soil, rock, steep * 6);
  return _mix(c, cliff, (steep - .25) * 3);
}

/// Scattered scrub, by a hash of where the triangle lies.
int _scrub(int c, V3 at, double much, int green) {
  final h = SiteLand.hash((at.x / 9).floor(), (at.z / 9).floor());
  return h < much ? _mix(c, green, .3 + h * .3) : c;
}

// --- Kadesh -----------------------------------------------------------------

final kadeshModel = TabernacleSite(
  id: 'tabernacle-kadesh',
  title: 'The mishkan at Kadesh',
  flat: (c, steep) => steep < .05,
  siteName: 'At Kadesh (Ein el-Qudeirat)',
  summary:
      'The mishkan and the camp in the wilderness of Zin, below the spring '
      'of Ein el-Qudeirat.',
  land: kadeshLand,
  plain: 'zin',
  ceiling: 1400,
  fogRange: 22000,
  ownParts: _kadeshParts,
  tourTitle: 'At Kadesh',
  tourSummary:
      'The spies’ return, the waters of Meribah and the messengers to Edom '
      '(Numbers 13–14; 20).',
  face: (m) {
    final zin = m.partIndex('zin');
    final (sx, sz, _) = m.siteLand.place('spring');
    return (c, steep, metres) {
      // Pale loess and chalk on the level, grey-buff limestone on the
      // slopes; green along the wadi below the spring.
      var color = _slope(steep, 0xFFE2D2AE, 0xFFC7B38E, 0xFFA28E70);
      final dx = c.x - sx, dz = c.z - sz;
      final d = math.sqrt(dx * dx + dz * dz);
      if (steep < .08 && d < 450) {
        color = _scrub(color, c, .5 * (1 - d / 450), 0xFF7E8F52);
      }
      return (color, zin);
    };
  },
  extras: (b, m) {
    final land = m.siteLand;
    final (sx, sz, _) = land.place('spring');
    b.part = m.partIndex('kadeshSpring');
    _spring(b, land, sx, sz);
    b.part = m.partIndex('eshcol');
    _eshcol(b);
  },
  stations: (land) {
    final (sx, sz, _) = land.place('spring');
    return [
      WalkStation(
        title: 'The wilderness of Zin',
        parts: ['zin'],
        eye: const V3(700, 320, 900),
        target: const V3(0, 0, 0),
        intro:
            '"And the children of Israel, the whole congregation, came into '
            'the wilderness of Zin in the first month: and the people abode '
            'in Kadesh" (Numbers 20:1). The camp is drawn on the open wadi '
            'below the spring of Ein el-Qudeirat.',
      ),
      WalkStation(
        title: 'The spies return',
        parts: ['eshcol'],
        eye: const V3(70, 5, 12),
        target: const V3(57, 1.5, -3),
        intro:
            '"And they went and came to Moses, and to Aaron, and to all the '
            'congregation of the children of Israel, unto the wilderness of '
            'Paran, to Kadesh; … and shewed them the fruit of the land" '
            '(Numbers 13:26).',
      ),
      WalkStation(
        title: 'The glory in the tent of meeting',
        parts: ['door'],
        eye: const V3(48, 14, 30),
        target: const V3(-10, 18, 0),
        night: false,
        shown: {TabernacleLayer.presence},
        intro:
            '"And all the congregation bade stone them with stones. And the '
            'glory of Yahweh appeared in the tent of meeting before all the '
            'children of Israel" (Numbers 14:10).',
      ),
      WalkStation(
        title: 'The waters of Meribah',
        parts: ['kadeshSpring'],
        eye: land.over(sx - 46, sz + 30, 9),
        target: land.over(sx, sz, 2),
        intro:
            '"Speak ye unto the rock before their eyes, that it give forth '
            'his water" (Numbers 20:8). "This is the water of Meribah; '
            'because the children of Israel strove with Yahweh" (20:13).',
      ),
      WalkStation(
        title: 'Messengers to the king of Edom',
        parts: ['zin'],
        eye: const V3(-80, 70, 10),
        target: const V3(4000, 120, 300),
        intro:
            '"Behold, we are in Kadesh, a city in the uttermost of thy '
            'border: let us pass, I pray thee, through thy country" (Numbers '
            '20:16–17). Edom lay to the east.',
      ),
    ];
  },
  landAbout:
      'The land: the text sets Kadesh in the wilderness of Zin (Numbers '
      '20:1; 27:14; 33:36), on Judah’s south border (34:4; Joshua 15:3), at '
      'the foot of the hill country of the Amorites (Deuteronomy 1:19–20) '
      'and at the edge of Edom’s border (Numbers 20:16). The spies’ Kadesh '
      'and Kadesh-barnea are one place (13:26; 32:8). The model takes Ein '
      'el-Qudeirat, the strongest spring of the region, near ʿAin Qudeis, '
      'which keeps the name; that identification is not stated. Some take '
      'Petra for Kadesh, after the Targums’ "Reqam"; Petra lies within Edom '
      '(20:17), so it is not used. The camp is set on the flattest ground '
      'within 3 km of the spring, on the wadi plain below it (about 30.653 '
      'N, 34.393 E), and held level. Heights are SRTM’s, through the '
      'Terrain Tiles (public domain).',
);

/// A pool at the spring, palms about it and a rock over it.
void _spring(MeshBuilder b, SiteLand land, double x, double z) {
  final y = land.surface(x, z);
  b.scoped(() {
    b
      ..sunk = true
      ..tex = Tex.solid
      ..color = 0xFF5D8FA8;
    final rim = [
      for (var k = 0; k < 16; k++)
        V3(
          x + math.cos(k / 16 * math.pi * 2) * 9,
          y + .4,
          z + math.sin(k / 16 * math.pi * 2) * 6,
        ),
    ];
    for (var k = 0; k < 16; k++) {
      b.tri(V3(x, y + .4, z), rim[(k + 1) % 16], rim[k], normal: V3.up);
    }
  });
  final rnd = math.Random(11);
  b
    ..tex = Tex.rock
    ..color = 0xFFCDBB9A;
  for (var k = 0; k < 9; k++) {
    final px = x - 12 + rnd.nextDouble() * 6, pz = z - 9 + rnd.nextDouble() * 6;
    final r = 2.5 + rnd.nextDouble() * 3;
    b.sphere(V3(px, land.surface(px, pz) + r * .6, pz), r, squash: .75);
  }
  for (var k = 0; k < 7; k++) {
    final a = k / 7 * math.pi * 2 + rnd.nextDouble() * .5;
    final d = 13 + rnd.nextDouble() * 10;
    _palm(b, land, x + math.cos(a) * d, z + math.sin(a) * d, rnd);
  }
}

void _palm(MeshBuilder b, SiteLand land, double x, double z, math.Random r) {
  final y = land.surface(x, z);
  final h = 14 + r.nextDouble() * 8;
  final lean = V3(r.nextDouble() - .5, 0, r.nextDouble() - .5) * 2;
  final top = V3(x, y + h, z) + lean;
  b
    ..tex = Tex.wood
    ..color = 0xFF8A6E4C;
  b.cylinder(V3(x, y - .5, z), top, .5, r2: .35, segments: 6);
  b
    ..tex = Tex.solid
    ..color = 0xFF5F7E3A;
  for (var k = 0; k < 7; k++) {
    final a = k / 7 * math.pi * 2;
    final tip = top + V3(math.cos(a) * 6, -2.5, math.sin(a) * 6);
    final side = V3(-math.sin(a), 0, math.cos(a)) * 1.2;
    b.tri(top, tip + side, tip - side);
    b.tri(top, tip - side, tip + side);
  }
}

/// The fruit of the land at the gate: the cluster on its staff, borne "between
/// two" (Numbers 13:23), laid on two rests, with pomegranates and figs.
void _eshcol(MeshBuilder b) {
  const x = 57.0, z = -3.0;
  b
    ..tex = Tex.wood
    ..color = 0xFF9A7A52;
  for (final dz in [-4.5, 4.5]) {
    b.box(V3(x - .3, 0, z + dz - .3), V3(x + .3, 2.2, z + dz + .3));
  }
  b.cylinder(V3(x, 2.4, z - 5.5), V3(x, 2.4, z + 5.5), .15, segments: 6);
  b
    ..tex = Tex.solid
    ..color = 0xFF5A2E55;
  final rnd = math.Random(3);
  for (var k = 0; k < 40; k++) {
    final t = k / 40;
    final r = (1 - t) * .7 + .15;
    final a = rnd.nextDouble() * math.pi * 2;
    b.sphere(
      V3(x + math.cos(a) * r, 2.2 - t * 2, z + math.sin(a) * r),
      .2,
      segments: 5,
    );
  }
  b.color = 0xFFB0332A;
  for (var k = 0; k < 5; k++) {
    b.sphere(V3(x + 1.5 + k * .35, .25, z + 1.4 + (k % 2) * .4), .25);
  }
  b.color = 0xFF6B4A5E;
  for (var k = 0; k < 6; k++) {
    b.sphere(V3(x + 1.4 + k * .3, .15, z - 1.5 - (k % 2) * .3), .15);
  }
}

const _kadeshParts = <WalkPart>[
  WalkPart(
    id: 'zin',
    name: 'The wilderness of Zin',
    hebrew: 'מִדְבַּר צִן',
    transliteration: 'midbar tsin',
    text:
        'The spies searched the land "from the wilderness of Zin unto Rehob" '
        '(Numbers 13:21). In the fortieth year "the whole congregation came '
        'into the wilderness of Zin in the first month: and the people abode '
        'in Kadesh; and Miriam died there, and was buried there" (20:1). '
        '"They … pitched in the wilderness of Zin, which is Kadesh" (33:36). '
        'Judah’s south border ran "from the wilderness of Zin along by the '
        'coast of Edom" (34:3).',
    passages: [
      ScripturePassage(_num, 13, 21),
      ScripturePassage(_num, 20, 1),
      ScripturePassage(_num, 33, 36),
      ScripturePassage(_num, 34, 3, 4),
    ],
    seeAlso: [
      ScripturePassage(_deut, 1, 19, 20),
      ScripturePassage(_deut, 1, 46),
      ScripturePassage(_josh, 15, 1, 3),
      ScripturePassage(_judg, 11, 16, 17),
    ],
    notStated:
        'Where Kadesh lay is not given on a map. The model takes Ein '
        'el-Qudeirat, in the north-east of the Sinai, and its wadi plain; '
        'drawn from satellite heights, smoothed.',
    sources: [_srtm],
  ),
  WalkPart(
    id: 'kadeshSpring',
    name: 'The waters of Meribah',
    hebrew: 'מֵי מְרִיבַת קָדֵשׁ',
    transliteration: 'mei merivat qadesh',
    text:
        '"And there was no water for the congregation" (Numbers 20:2). '
        'Moses and Aaron went to the door of the tent of meeting and the '
        'glory of Yahweh appeared to them (20:6). Moses took the rod "from '
        'before Yahweh", gathered the congregation before the rock, and '
        'smote it twice, "and the water came out abundantly" (20:9–11). '
        '"This is the water of Meribah" (20:13); "the waters of Meribah in '
        'Kadesh in the wilderness of Zin" (27:14).',
    passages: [
      ScripturePassage(_num, 20, 2, 13),
      ScripturePassage(_num, 27, 14),
    ],
    seeAlso: [
      ScripturePassage(_deut, 32, 51),
      ScripturePassage(_ps, 95, 8),
      ScripturePassage(ScripturePassage.ezekiel, 47, 19),
    ],
    notStated:
        'Which rock is not stated. The spring of Ein el-Qudeirat, from the '
        'foot of the hill above the camp, is drawn with a pool, a few palms '
        'and the rock it rises under; their form is the model’s.',
    sources: [_srtm],
  ),
  WalkPart(
    id: 'eshcol',
    name: 'The fruit of the land',
    hebrew: 'אֶשְׁכּוֹל',
    transliteration: 'eshkol',
    text:
        'At the brook of Eshcol the spies "cut down from thence a branch '
        'with one cluster of grapes, and they bare it between two upon a '
        'staff; and they brought of the pomegranates, and of the figs" '
        '(Numbers 13:23). They "shewed them the fruit of the land" at Kadesh '
        '(13:26): "surely it floweth with milk and honey; and this is the '
        'fruit of it" (13:27).',
    passages: [ScripturePassage(_num, 13, 23, 27)],
    seeAlso: [ScripturePassage(_deut, 1, 24, 25)],
    notStated:
        'The cluster’s size is not given. It is drawn laid on two rests by '
        'the gate of the court; where it was shown is not stated.',
  ),
];

// --- the plains of Moab -------------------------------------------------------

final moabModel = TabernacleSite(
  id: 'tabernacle-moab',
  title: 'The mishkan in the plains of Moab',
  flat: (c, steep) => steep < .05,
  siteName: 'In the plains of Moab',
  summary:
      'The mishkan and the camp beyond the Jordan over against Jericho, '
      'Nebo above them.',
  land: moabLand,
  plain: 'plainsOfMoab',
  ceiling: 3000,
  fogRange: 60000,
  ownParts: _moabParts,
  tourTitle: 'In the plains of Moab',
  tourSummary:
      'From Shittim to Nebo: the last camp before the Jordan (Numbers 22–36; '
      'Deuteronomy).',
  face: (m) {
    final plains = m.partIndex('plainsOfMoab');
    final nebo = m.partIndex('nebo');
    final jordan = m.partIndex('jordanValley');
    final sea = m.partIndex('saltSea');
    final (nx, nz, _) = m.siteLand.place('nebo');
    return (c, steep, metres) {
      if (metres < -404 && steep < .01) return (0xFF3E6E88, sea);
      // Grey-buff marl of the plain, tan limestone on the slopes, the thick
      // green of the Jordan's own valley floor.
      var color = _slope(steep, 0xFFD6C6A2, 0xFFC4A57C, 0xFF8C6E50);
      if (metres > 600) color = _mix(color, 0xFFB9A07A, .4);
      // The Jordan's own floor, the thicket of its banks (Jeremiah 12:5).
      if (metres < -358 && steep < .06) return (0xFF6C8048, jordan);
      if (metres < -330 && steep < .06) {
        return (_scrub(color, c, .35, 0xFF7E8C55), jordan);
      }
      final dx = c.x - nx, dz = c.z - nz;
      if (dx * dx + dz * dz < 5000 * 5000 && metres > 250) {
        return (color, nebo);
      }
      return (_scrub(color, c, .12, 0xFF7E8C55), plains);
    };
  },
  stations: (land) {
    final (nx, nz, _) = land.place('nebo');
    final (jx, jz, _) = land.place('jericho');
    final jy = land.surface(jx, jz);
    return [
      WalkStation(
        title: 'The plains of Moab',
        parts: ['plainsOfMoab'],
        eye: const V3(-700, 420, 800),
        target: const V3(0, 0, 0),
        intro:
            '"And the children of Israel set forward, and pitched in the '
            'plains of Moab on this side Jordan by Jericho" (Numbers 22:1); '
            '"from Beth-jeshimoth even unto Abel-shittim" (33:49).',
      ),
      WalkStation(
        title: 'Weeping at the door of the tent',
        parts: ['door'],
        eye: const V3(64, eyeHeight, -4),
        target: const V3(0, 4.4, 0),
        intro:
            '"And, behold, one of the children of Israel came and brought unto '
            'his brethren a Midianitish woman in the sight of Moses … who were '
            'weeping before the door of the tent of meeting" (Numbers 25:6).',
      ),
      WalkStation(
        title: 'The daughters of Zelophehad',
        parts: ['door'],
        eye: const V3(15, eyeHeight, -6),
        target: const V3(0, 4.4, 0),
        intro:
            '"And they stood before Moses, and before Eleazar the priest, and '
            'before the princes and all the congregation, by the door of the '
            'tent of meeting" (Numbers 27:2).',
      ),
      WalkStation(
        title: 'A memorial before Yahweh',
        parts: ['door'],
        eye: const V3(7, eyeHeight, 1.5),
        target: const V3(-12, 2, 0),
        intro:
            '"And Moses and Eleazar the priest took the gold of the captains of '
            'thousands and of hundreds, and brought it into the tent of '
            'meeting, for a memorial for the children of Israel before '
            'Yahweh" (Numbers 31:54).',
      ),
      WalkStation(
        title: 'The pillar of cloud over the door',
        parts: ['cloud', 'door'],
        eye: const V3(44, 12, 34),
        target: const V3(-8, 20, 0),
        night: false,
        shown: {TabernacleLayer.presence},
        intro:
            '"And Moses and Joshua went, and presented themselves in the tent '
            'of meeting. And Yahweh appeared in the tent in a pillar of a '
            'cloud: and the pillar of the cloud stood over the door of the '
            'tent" (Deuteronomy 31:14–15).',
      ),
      WalkStation(
        title: 'Over against Jericho',
        parts: ['jordanValley'],
        eye: const V3(-1500, 520, 500),
        target: V3(jx, jy, jz),
        intro:
            '"Joshua the son of Nun sent out of Shittim two men to spy '
            'secretly, saying, Go view the land, even Jericho" (Joshua 2:1). '
            'The Jordan’s valley floor lies between, Jericho beyond it.',
      ),
      WalkStation(
        title: 'From the top of Pisgah',
        parts: ['nebo', 'saltSea'],
        eye: () {
          // On the summit's brow toward the plains, above its own slope.
          final d = math.sqrt(nx * nx + nz * nz);
          return land.over(nx - nx / d * 500, nz - nz / d * 500, 260);
        }(),
        target: const V3(-14000, -250, -1500),
        intro:
            '"And Moses went up from the plains of Moab unto the mountain of '
            'Nebo, to the top of Pisgah, that is over against Jericho. And '
            'Yahweh shewed him all the land" (Deuteronomy 34:1).',
      ),
    ];
  },
  landAbout:
      'The land: Israel camped "in the plains of Moab by Jordan near '
      'Jericho … from Beth-jeshimoth even unto Abel-shittim" (Numbers '
      '33:48–49). The model takes Tell el-Azeimeh for Beth-jeshimoth and '
      'Tall el-Hammam for Abel-shittim, and sets the camp on the flattest '
      'ground between them (about 31.822 N, 35.632 E, some 244 m below the '
      'sea), held level; those identifications are not stated. Jericho is '
      'drawn as Tell es-Sultan’s ground, Nebo as the height west of Madaba. '
      'Heights are SRTM’s, through the Terrain Tiles (public domain), every '
      '136 m; the salt sea is drawn where the ground lies at its surface.',
);

const _moabParts = <WalkPart>[
  WalkPart(
    id: 'plainsOfMoab',
    name: 'The plains of Moab',
    hebrew: 'עַרְבוֹת מוֹאָב',
    transliteration: 'arvot moav',
    text:
        'Israel "pitched in the plains of Moab on this side Jordan by '
        'Jericho" (Numbers 22:1), "from Beth-jeshimoth even unto '
        'Abel-shittim" (33:49). Israel abode in Shittim (25:1). There Moses '
        'numbered the people (26:63), and spoke the words of Deuteronomy '
        '"on this side Jordan, in the land of Moab" (Deuteronomy 1:5).',
    passages: [
      ScripturePassage(_num, 22, 1),
      ScripturePassage(_num, 25, 1),
      ScripturePassage(_num, 26, 63),
      ScripturePassage(_num, 33, 48, 50),
      ScripturePassage(_deut, 1, 5),
    ],
    seeAlso: [ScripturePassage(_num, 36, 13), ScripturePassage(_josh, 3, 1)],
    notStated:
        'The camp’s place is not stated beyond its two ends. Beth-jeshimoth '
        'is taken as Tell el-Azeimeh and Abel-shittim as Tall el-Hammam; '
        'the camp lies between them. Drawn from satellite heights, smoothed.',
    sources: [_srtm],
  ),
  WalkPart(
    id: 'nebo',
    name: 'Nebo, the top of Pisgah',
    hebrew: 'הַר נְבוֹ רֹאשׁ הַפִּסְגָּה',
    transliteration: 'har nevo rosh hapisgah',
    text:
        '"Get thee up into this mountain Abarim, unto mount Nebo, which is in '
        'the land of Moab, that is over against Jericho; and behold the land '
        'of Canaan" (Deuteronomy 32:49). "And Moses went up from the plains '
        'of Moab unto the mountain of Nebo, to the top of Pisgah" (34:1). '
        'There he died, and Yahweh buried him "in a valley in the land of '
        'Moab, over against Beth-peor" (34:5–6).',
    passages: [
      ScripturePassage(_deut, 32, 49, 50),
      ScripturePassage(_deut, 34, 1, 6),
    ],
    seeAlso: [
      ScripturePassage(_num, 27, 12, 13),
      ScripturePassage(_deut, 3, 27),
    ],
    notStated:
        'The model takes the height west of Madaba now called Nebo, some '
        '10 km east-south-east of the camp and about 940 m above it; which '
        'summit is "the top of Pisgah" is not stated.',
    sources: [_srtm],
  ),
  WalkPart(
    id: 'jordanValley',
    name: 'The Jordan',
    hebrew: 'הַיַּרְדֵּן',
    transliteration: 'hayarden',
    text:
        'The plains lay "on this side Jordan by Jericho" (Numbers 22:1). '
        'From Shittim Israel came to the Jordan and lodged there before they '
        'passed over (Joshua 3:1); "Jordan overfloweth all his banks all the '
        'time of harvest" (3:15).',
    passages: [
      ScripturePassage(_josh, 3, 1),
      ScripturePassage(_josh, 3, 15, 17),
    ],
    seeAlso: [ScripturePassage(_josh, 2, 1)],
    notStated:
        'The river itself is not drawn, only its valley floor, green where '
        'it lies lowest; Jericho stands on the land beyond, its walls not '
        'drawn.',
    sources: [_srtm],
  ),
  WalkPart(
    id: 'saltSea',
    name: 'The salt sea',
    hebrew: 'יָם הַמֶּלַח',
    transliteration: 'yam hamelach',
    text:
        '"The sea of the plain, even the salt sea, under Ashdoth-pisgah '
        'eastward" (Deuteronomy 3:17).',
    passages: [ScripturePassage(_deut, 3, 17)],
    seeAlso: [ScripturePassage(_num, 34, 3), ScripturePassage(_josh, 3, 16)],
    notStated:
        'Drawn at its surface as the satellite heights found it (about 410 m '
        'below the sea); its shore in Moses’ day is not stated.',
    sources: [_srtm],
  ),
];

// --- Shiloh ---------------------------------------------------------------------

/// The hill country's terra rossa and grey limestone, with scrub and olives.
LandFace _hills(int part, {int Function(V3 c)? partAt}) => (c, steep, metres) {
  var color = _slope(steep, 0xFFB49E80, 0xFFBDB6A6, 0xFF8F887A);
  color = _scrub(color, c, .3, 0xFF7C8458);
  return (color, partAt?.call(c) ?? part);
};

final shilohModel = TabernacleSite(
  id: 'tabernacle-shiloh',
  title: 'The mishkan at Shiloh',
  siteName: 'At Shiloh',
  summary:
      'The tent of meeting set up at Shiloh, on the level court north of the '
      'city’s hill.',
  land: shilohLand,
  plain: 'shiloh',
  camp: false,
  omit: const {'cloud', 'fire'},
  ground: 0xFFD8C3A0,
  blend: 90,
  ceiling: 900,
  fogStart: 250,
  fogRange: 9000,
  ownParts: _shilohParts,
  extras: (b, m) {
    final land = m.siteLand;
    final (tx, tz, _) = land.place('tell');
    b.part = m.partIndex('shilohTell');
    _town(b, land, tx + 20, tz + 40, 110, houses: 45, seed: 7);
  },
  tourTitle: 'At Shiloh',
  tourSummary:
      'From the dividing of the land to Eli and Samuel (Joshua 18–19; '
      '1 Samuel 1–4).',
  face: (m) {
    final shiloh = m.partIndex('shiloh');
    final tell = m.partIndex('shilohTell');
    final (tx, tz, _) = m.siteLand.place('tell');
    return _hills(
      shiloh,
      partAt: (c) {
        final dx = c.x - tx, dz = c.z - tz;
        return dx * dx + dz * dz < 260 * 260 && c.y > 3 ? tell : shiloh;
      },
    );
  },
  stations: (land) {
    final (tx, tz, _) = land.place('tell');
    return [
      WalkStation(
        title: 'Shiloh',
        parts: ['shiloh'],
        eye: const V3(260, 120, 300),
        target: const V3(0, 0, 0),
        intro:
            '"And the whole congregation of the children of Israel assembled '
            'together at Shiloh, and set up the tent of meeting there. And the '
            'land was subdued before them" (Joshua 18:1).',
      ),
      WalkStation(
        title: 'The lots before Yahweh',
        parts: ['door'],
        eye: const V3(30, eyeHeight, -9),
        target: const V3(0, 4, 0),
        intro:
            '"These are the inheritances, which Eleazar the priest, and Joshua '
            'the son of Nun, … divided for an inheritance by lot in Shiloh '
            'before Yahweh, at the door of the tent of meeting" (Joshua 19:51).',
      ),
      WalkStation(
        title: 'Hannah at the house of Yahweh',
        parts: ['door'],
        eye: const V3(15, eyeHeight, 7),
        target: const V3(0, 4.4, 0),
        intro:
            '"Now Eli the priest sat upon a seat by a post of the temple of '
            'Yahweh. And she was in bitterness of soul, and prayed unto '
            'Yahweh, and wept sore" (1 Samuel 1:9–10).',
      ),
      WalkStation(
        title: 'Ere the lamp of God went out',
        parts: ['lampstand'],
        eye: const V3(-4, 1.1, 2.2),
        target: const V3(-10, 2.6, 3),
        night: true,
        intro:
            '"And ere the lamp of God went out in the temple of Yahweh, where '
            'the ark of God was, and Samuel was laid down to sleep; that '
            'Yahweh called Samuel" (1 Samuel 3:3–4).',
      ),
      WalkStation(
        title: 'My place which was in Shiloh',
        parts: ['shilohTell'],
        eye: land.over(tx, tz - 30, 24),
        target: const V3(-10, 2, 0),
        intro:
            '"But go ye now unto my place which was in Shiloh, where I set my '
            'name at the first, and see what I did to it for the wickedness of '
            'my people Israel" (Jeremiah 7:12).',
      ),
    ];
  },
  landAbout:
      'The land: Shiloh lay "on the north side of Bethel, on the east side '
      'of the highway that goeth up from Bethel to Shechem, and on the south '
      'of Lebonah" (Judges 21:19), at Khirbet Seilun. The court is set on the '
      'level ground north of the tell that Wilson (1873) and Kaufman (1988) '
      'took for the tabernacle’s place: some 25 m wide between rock north and '
      'south, as the court is fifty cubits broad; that it stood there is not '
      'stated. The tent is drawn as Moses made it; the "post" and "doors" of '
      'the house of Yahweh at Shiloh (1 Samuel 1:9; 3:15) are not drawn, as '
      'their form is not given. Heights are SRTM’s, through the Terrain '
      'Tiles (public domain), every 21 m.',
);

const _shilohParts = <WalkPart>[
  WalkPart(
    id: 'shiloh',
    name: 'Shiloh',
    hebrew: 'שִׁלֹה',
    transliteration: 'shiloh',
    text:
        'The congregation "set up the tent of meeting there" (Joshua 18:1). '
        'There the land was divided by lot before Yahweh (18:10; 19:51). '
        '"The house of God was in Shiloh" all the days of the judges '
        '(Judges 18:31). Elkanah went up yearly "to worship and to '
        'sacrifice unto Yahweh of hosts in Shiloh" (1 Samuel 1:3).',
    passages: [
      ScripturePassage(_josh, 18, 1),
      ScripturePassage(_josh, 18, 8, 10),
      ScripturePassage(_josh, 19, 51),
      ScripturePassage(_judg, 18, 31),
      ScripturePassage(_judg, 21, 19),
      ScripturePassage(_sam1, 1, 3),
    ],
    seeAlso: [
      ScripturePassage(_josh, 22, 12),
      ScripturePassage(_sam1, 2, 22),
      ScripturePassage(_sam1, 4, 3, 4),
    ],
    notStated:
        'Where on the site the tent stood is not stated; the level court '
        'north of the tell is the model’s choice.',
    sources: [
      _srtm,
      'C. W. Wilson, PEF Quarterly Statement 1873: the level court north of '
          'the tell',
      'A. Kaufman, Biblical Archaeology Review 14:6 (1988)',
    ],
  ),
  WalkPart(
    id: 'shilohTell',
    name: 'The city of Shiloh',
    hebrew: 'שִׁלֹה',
    transliteration: 'shiloh',
    text:
        'Eli sat by the wayside watching when the man of Benjamin "came into '
        'the city, and told it, and all the city cried out" (1 Samuel 4:13). '
        '"He forsook the tabernacle of Shiloh, the tent which he placed among '
        'men" (Psalm 78:60). "Go ye now unto my place which was in Shiloh … '
        'and see what I did to it" (Jeremiah 7:12).',
    passages: [
      ScripturePassage(_sam1, 4, 12, 13),
      ScripturePassage(_ps, 78, 60),
      ScripturePassage(_jer, 7, 12, 14),
    ],
    seeAlso: [ScripturePassage(_jer, 26, 6)],
    notStated:
        'The tell of Khirbet Seilun, drawn from satellite heights; its walls '
        'and houses are not drawn.',
    sources: [_srtm],
  ),
];

// --- Gibeon -----------------------------------------------------------------------

final gibeonModel = TabernacleSite(
  id: 'tabernacle-gibeon',
  title: 'The mishkan at Gibeon',
  siteName: 'At Gibeon (the high place)',
  summary:
      'The tabernacle and the bronze altar on the great high place at Gibeon, '
      'the ark away in Jerusalem.',
  land: gibeonLand,
  plain: 'highPlace',
  camp: false,
  omit: const {'cloud', 'fire', 'ark', 'kapporet', 'cherubim', 'testimony'},
  ground: 0xFFD3C2A4,
  blend: 90,
  ceiling: 900,
  fogStart: 250,
  fogRange: 9000,
  ownParts: _gibeonParts,
  extras: (b, m) {
    final land = m.siteLand;
    final (gx, gz, _) = land.place('gibeon');
    b.part = m.partIndex('gibeonTown');
    _town(b, land, gx, gz, 260, houses: 110, seed: 9);
  },
  tourTitle: 'At Gibeon',
  tourSummary:
      'Zadok’s daily offerings and Solomon’s thousand (1 Chronicles 16; '
      '2 Chronicles 1).',
  face: (m) {
    final high = m.partIndex('highPlace');
    final town = m.partIndex('gibeonTown');
    final (gx, gz, _) = m.siteLand.place('gibeon');
    return _hills(
      high,
      partAt: (c) {
        final dx = c.x - gx, dz = c.z - gz;
        return dx * dx + dz * dz < 700 * 700 ? town : high;
      },
    );
  },
  stations: (land) {
    final (gx, gz, _) = land.place('gibeon');
    return [
      WalkStation(
        title: 'The great high place',
        parts: ['highPlace'],
        eye: const V3(240, 110, 260),
        target: const V3(0, 0, 0),
        intro:
            '"And the king went to Gibeon to sacrifice there; for that was the '
            'great high place" (1 Kings 3:4).',
      ),
      WalkStation(
        title: 'Zadok before the tabernacle',
        parts: ['altar'],
        eye: const V3(37, 4.4, 7),
        target: const V3(25, 1.6, 0),
        intro:
            '"And Zadok the priest, and his brethren the priests, before the '
            'tabernacle of Yahweh in the high place that was at Gibeon, to '
            'offer burnt offerings unto Yahweh upon the altar of the burnt '
            'offering continually morning and evening" (1 Chronicles '
            '16:39–40).',
      ),
      WalkStation(
        title: 'A thousand burnt offerings',
        parts: ['altar'],
        eye: const V3(60, 14, -26),
        target: const V3(25, 1.6, 0),
        intro:
            '"And Solomon went up thither to the brasen altar before Yahweh, '
            'which was at the tent of meeting, and offered a thousand burnt '
            'offerings upon it" (2 Chronicles 1:6).',
      ),
      WalkStation(
        title: 'The ark not here',
        parts: ['veil'],
        eye: const V3(-28.6, 3, 3.2),
        target: const V3(-20, 3.2, 0),
        intro:
            '"But the ark of God had David brought up from Kirjath-jearim to '
            'the place which David had prepared for it: for he had pitched a '
            'tent for it at Jerusalem" (2 Chronicles 1:4).',
      ),
      WalkStation(
        title: 'Gibeon below',
        parts: ['gibeonTown'],
        eye: land.over(60, -330, 50),
        target: V3(gx, land.surface(gx, gz), gz),
        intro:
            '"Now therefore ye are cursed, and there shall none of you be freed '
            'from being bondmen, and hewers of wood and drawers of water for '
            'the house of my God" (Joshua 9:23).',
      ),
    ];
  },
  landAbout:
      'The land: the tabernacle that Moses made and the altar of burnt '
      'offering were "in the high place at Gibeon" (1 Chronicles 21:29), '
      '"the great high place" (1 Kings 3:4). Gibeon is el-Jib; the model '
      'sets the high place on the summit of Nebi Samwil, the highest ground '
      'nearby, some 1.6 km south of el-Jib and 100 m above it. That '
      'identification is not stated; the high place may as well have been '
      'at el-Jib itself. The ark was in Jerusalem (2 Chronicles 1:4), so the '
      'most holy place is drawn empty. Heights are SRTM’s, through the '
      'Terrain Tiles (public domain), every 21 m.',
);

const _gibeonParts = <WalkPart>[
  WalkPart(
    id: 'highPlace',
    name: 'The great high place',
    hebrew: 'הַבָּמָה הַגְּדוֹלָה',
    transliteration: 'habamah hagedolah',
    text:
        'David left Zadok and the priests "before the tabernacle of Yahweh '
        'in the high place that was at Gibeon" (1 Chronicles 16:39). "The '
        'tabernacle of Yahweh, which Moses made in the wilderness, and the '
        'altar of the burnt offering, were at that season in the high place '
        'at Gibeon" (21:29). Solomon went there, "for there was the tent of '
        'meeting of God" (2 Chronicles 1:3), and there Yahweh appeared to him '
        'in a dream by night (1 Kings 3:4–5).',
    passages: [
      ScripturePassage(_kgs1, 3, 4, 5),
      ScripturePassage(_chr1, 16, 39, 40),
      ScripturePassage(_chr1, 21, 29),
      ScripturePassage(_chr2, 1, 3, 6),
      ScripturePassage(_chr2, 1, 13),
    ],
    seeAlso: [ScripturePassage(_kgs1, 8, 4)],
    notStated:
        'Which height was the high place is not stated. The model takes the '
        'summit of Nebi Samwil over el-Jib; drawn from satellite heights, '
        'smoothed.',
    sources: [_srtm],
  ),
  WalkPart(
    id: 'gibeonTown',
    name: 'Gibeon',
    hebrew: 'גִּבְעוֹן',
    transliteration: 'givon',
    text:
        'Gibeon "was a great city, as one of the royal cities" (Joshua '
        '10:2). Its people deceived Joshua, and were made "hewers of wood and '
        'drawers of water for the congregation, and for the altar of '
        'Yahweh" (9:27).',
    passages: [
      ScripturePassage(_josh, 9, 3),
      ScripturePassage(_josh, 9, 23, 27),
      ScripturePassage(_josh, 10, 2),
    ],
    seeAlso: [ScripturePassage(ScripturePassage.samuel2, 2, 12, 13)],
    notStated:
        'Gibeon is taken as el-Jib, by the jar handles inscribed with its '
        'name found there; its walls and houses are not drawn.',
    sources: [_srtm, 'J. B. Pritchard, excavations at el-Jib, 1956–62'],
  ),
];

/// A town of flat-roofed stone houses within [radius] cubits of ([x], [z]),
/// each set into the slope it stands on; their plan is the model's.
void _town(
  MeshBuilder b,
  SiteLand land,
  double x,
  double z,
  double radius, {
  required int houses,
  required int seed,
}) {
  final rnd = math.Random(seed);
  final placed = <(double, double, double)>[];
  b.tex = Tex.rock;
  for (var tries = 0; placed.length < houses && tries < houses * 20; tries++) {
    final a = rnd.nextDouble() * math.pi * 2;
    final d = math.sqrt(rnd.nextDouble()) * radius;
    final hx = x + math.cos(a) * d, hz = z + math.sin(a) * d;
    final w = 7 + rnd.nextDouble() * 7, l = 7 + rnd.nextDouble() * 9;
    final s = math.max(w, l);
    if (placed.any((p) {
      final dx = p.$1 - hx, dz = p.$2 - hz;
      return dx * dx + dz * dz < math.pow((p.$3 + s) * .62, 2);
    })) {
      continue;
    }
    placed.add((hx, hz, s));
    var lo = double.infinity, hi = -double.infinity;
    for (final (cx, cz) in [
      (hx - w / 2, hz - l / 2),
      (hx + w / 2, hz - l / 2),
      (hx - w / 2, hz + l / 2),
      (hx + w / 2, hz + l / 2),
    ]) {
      final y = land.surface(cx, cz);
      lo = math.min(lo, y);
      hi = math.max(hi, y);
    }
    b.color = SiteLand.mix(0xFFCFC2A6, 0xFFA89A80, rnd.nextDouble());
    b.box(
      V3(hx - w / 2, lo - 1, hz - l / 2),
      V3(hx + w / 2, hi + 5 + rnd.nextDouble() * 3, hz + l / 2),
      cell: 4,
    );
  }
}
