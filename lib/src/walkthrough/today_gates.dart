// The gates of the old city as it is today, in Suleiman's walls
// (today_city.dart), each where OpenStreetMap has it.

import 'herod_temple.dart';
import 'scene.dart';
import 'today_city.dart';
import 'walk_model.dart';

/// A gate of the old city: where it is, the way out of it (level, along
/// x or z), and its tower's half-breadth along the wall, its half-depth
/// through it and its height over the ground, in cubits.
class TodayGate {
  const TodayGate(
    this.id,
    this.lat,
    this.lon,
    this.out, {
    this.half = 12,
    this.deep = 9,
    this.high = 34,
    this.flanked = false,
    this.door = 4.5,
  });
  final String id;
  final double lat, lon;
  final V3 out;
  final double half, deep, high, door;

  /// Whether a tower stands on either side of it.
  final bool flanked;

  /// Its middle on the ground, in the model's cubits: on the wall as it
  /// is drawn, where that passes nearest the gate's place on the map, and
  /// a little without it, so that its front stands out from the wall.
  V3 get at => _at[id] ??= () {
    final (gx, gz) = todaySite.at(lat, lon);
    var best = double.infinity, x = gx, z = gz;
    for (final line in todayCityWalls) {
      for (var i = 0; i + 1 < line.length; i++) {
        final (ax, az) = todaySite.model(line[i].$1, line[i].$2);
        final (bx, bz) = todaySite.model(line[i + 1].$1, line[i + 1].$2);
        final dx = bx - ax, dz = bz - az;
        final t = (((gx - ax) * dx + (gz - az) * dz) / (dx * dx + dz * dz))
            .clamp(0.0, 1.0);
        final px = ax + dx * t, pz = az + dz * t;
        final d = (px - gx) * (px - gx) + (pz - gz) * (pz - gz);
        if (d < best) {
          best = d;
          x = px;
          z = pz;
        }
      }
    }
    x += out.x * 4;
    z += out.z * 4;
    return V3(x, todaySite.surface(x, z), z);
  }();
  static final _at = <String, V3>{};
}

const _north = V3(0, 0, -1), _south = V3(0, 0, 1), _east = V3(1, 0, 0);
const _west = V3(-1, 0, 0);

/// The seven open gates, going round from the Jaffa gate by the north.
const todayGates = [
  TodayGate('jaffaGate', 31.77663, 35.22754, _west, half: 11, deep: 11),
  TodayGate('newGate', 31.77930, 35.22619, _north, half: 8, high: 28, door: 4),
  TodayGate(
    'damascusGate',
    31.78168,
    35.23035,
    _north,
    half: 14,
    deep: 10,
    high: 38,
    flanked: true,
    door: 5,
  ),
  TodayGate('herodsGate', 31.78296, 35.23368, _north, half: 10),
  TodayGate('lionsGate', 31.78084, 35.23692, _east, half: 11),
  TodayGate('dungGate', 31.77483, 35.23417, _south, half: 9, high: 26, door: 6),
  TodayGate('zionGate', 31.77286, 35.22964, _south, half: 11),
];

/// Whether ([x], [z]) is at a gate, where no house stands.
bool atTodayGate(double x, double z) => todayGates.any((g) {
  final p = g.at;
  return (x - p.x).abs() < 26 && (z - p.z).abs() < 26;
});

const _osm = 'OpenStreetMap';

const todayGateParts = <WalkPart>[
  WalkPart(
    id: 'jaffaGate',
    name: 'The Jaffa gate',
    hebrew: 'שַׁעַר יָפוֹ',
    transliteration: 'shaʿar yafo',
    text:
        'The gate on the west, by the citadel, where the roads from Jaffa '
        'and from Hebron came in: built by Suleiman in 1538, its way '
        'turning a corner within, so that none could ride straight '
        'through. The breach in the wall beside it was made in 1898, for '
        'the carriage of the German emperor.',
    passages: [],
    sources: [_osm, 'Wikipedia, “Jaffa Gate”'],
  ),
  WalkPart(
    id: 'newGate',
    name: 'The new gate',
    hebrew: 'הַשַּׁעַר הֶחָדָשׁ',
    transliteration: 'hashshaʿar hechadash',
    text:
        'Cut through the wall at its north-west in 1889, for those going '
        'between the Christian quarter and the houses built without.',
    passages: [],
    sources: [_osm, 'Wikipedia, “New Gate”'],
  ),
  WalkPart(
    id: 'damascusGate',
    name: 'The Damascus gate',
    hebrew: 'שַׁעַר שְׁכֶם',
    transliteration: 'shaʿar shekhem',
    text:
        'The great gate on the north, of 1537, where the road to Shechem '
        'and Damascus goes out and the two chief streets of the city '
        'begin. Under it stands the gate of the Roman city Hadrian built '
        'here after AD 135, three arches between two towers; its eastern '
        'arch is seen below the bridge.',
    passages: [],
    sources: [_osm, 'Wikipedia, “Damascus Gate”'],
    notStated: 'The Roman gate beneath is not drawn.',
  ),
  WalkPart(
    id: 'herodsGate',
    name: 'Herod’s gate',
    hebrew: 'باب الساهرة',
    transliteration: 'bāb as-sāhirah',
    text:
        'A small gate on the north, east of the Damascus gate. Pilgrims '
        'named it for a house near it that they took for Herod Antipas’s; '
        'in Arabic it is the gate of the watchers.',
    passages: [],
    sources: [_osm, 'Wikipedia, “Herod’s Gate”'],
  ),
  WalkPart(
    id: 'lionsGate',
    name: 'The Lions’ gate',
    hebrew: 'שַׁעַר הָאֲרָיוֹת',
    transliteration: 'shaʿar haʾarayot',
    text:
        'The gate on the east, north of the mount, of 1538–39, toward the '
        'Kidron and the mount of Olives; two beasts are carved on either '
        'side of it. Christians call it St Stephen’s gate. Within it are '
        'St Anne’s and the pools of Bethesda.',
    passages: [],
    sources: [_osm, 'Wikipedia, “Lions’ Gate”'],
    notStated: 'The carved beasts are not drawn.',
  ),
  WalkPart(
    id: 'dungGate',
    name: 'The dung gate',
    hebrew: 'שַׁעַר הָאַשְׁפּוֹת',
    transliteration: 'shaʿar haʾashpot',
    text:
        'The gate on the south nearest the Western Wall, toward Silwan: a '
        'small postern of Suleiman’s, widened in 1952. It has the name of '
        'the gate Nehemiah went out by (Nehemiah 2:13), which stood far '
        'down the hill, at the foot of the city of David.',
    passages: [],
    seeAlso: [ScripturePassage(ScripturePassage.nehemiah, 2, 13)],
    sources: [_osm, 'Wikipedia, “Dung Gate”'],
  ),
  WalkPart(
    id: 'zionGate',
    name: 'The Zion gate',
    hebrew: 'שַׁעַר צִיּוֹן',
    transliteration: 'shaʿar tsiyyon',
    text:
        'The gate on the south-west, of 1540, out to the hill now called '
        'mount Zion, which the first wall of Herod’s day took in and '
        'Suleiman’s left out. Its stones are pitted by the fighting of '
        '1948.',
    passages: [],
    sources: [_osm, 'Wikipedia, “Zion Gate”'],
  ),
];

/// A place [above] the ground, [out] cubits before the gate [id] and
/// [aside] to its left as one comes in.
V3 _before(String id, double out, double above, [double aside = 0]) {
  final g = todayGates.firstWhere((g) => g.id == id);
  final p = g.at;
  final side = V3(g.out.z, 0, -g.out.x);
  final at = p + g.out * out + side * aside;
  return V3(at.x, todaySite.surface(at.x, at.z) + above, at.z);
}

final todayGateStations = <WalkStation>[
  WalkStation(
    title: 'The Jaffa gate',
    parts: const ['jaffaGate', 'citadel'],
    eye: _before('jaffaGate', 100, 30, -30),
    target: _before('jaffaGate', 0, 14),
    intro: 'The gate on the west, and the citadel south of it.',
  ),
  WalkStation(
    title: 'The new gate',
    parts: const ['newGate'],
    eye: _before('newGate', 70, 24, 20),
    target: _before('newGate', 0, 12),
  ),
  WalkStation(
    title: 'The Damascus gate',
    parts: const ['damascusGate'],
    eye: _before('damascusGate', 100, 34, -30),
    target: _before('damascusGate', 0, 16),
    intro: 'The great gate on the north, where the city’s streets begin.',
  ),
  WalkStation(
    title: 'Herod’s gate',
    parts: const ['herodsGate'],
    eye: _before('herodsGate', 70, 24, 20),
    target: _before('herodsGate', 0, 12),
  ),
  WalkStation(
    title: 'The Lions’ gate',
    parts: const ['lionsGate'],
    eye: _before('lionsGate', 80, 26, -25),
    target: _before('lionsGate', 0, 12),
    intro: 'On the east, toward the mount of Olives.',
  ),
  WalkStation(
    title: 'The dung gate',
    parts: const ['dungGate'],
    eye: _before('dungGate', 70, 26, 20),
    target: _before('dungGate', 0, 10),
  ),
  WalkStation(
    title: 'The Zion gate',
    parts: const ['zionGate'],
    eye: _before('zionGate', 80, 26, -20),
    target: _before('zionGate', 0, 12),
  ),
];

void _gate(MeshBuilder b, TodayGate g) {
  final p = g.at, y = p.y;
  final alongX = g.out.x == 0;
  final hx = alongX ? g.half : g.deep, hz = alongX ? g.deep : g.half;
  b
    ..tex = Tex.ashlar
    ..color = 0xFFDDD1B8;
  // The gate's tower, standing out from the wall and over it, under its
  // battlement.
  void tower(V3 mid, double halfX, double halfZ, double high) {
    todaySite.groundedBox(
      b,
      mid,
      V3(halfX, 0, 0),
      V3(0, 0, halfZ),
      y + high,
      cell: 8,
    );
    b.box(
      V3(mid.x - halfX - .7, y + high, mid.z - halfZ - .7),
      V3(mid.x + halfX + .7, y + high + 3, mid.z + halfZ + .7),
      cell: 6,
    );
  }

  final mid = p;
  tower(mid, hx, hz, g.high);
  if (g.flanked) {
    final side = V3(g.out.z, 0, -g.out.x);
    for (final s in [-1.0, 1.0]) {
      tower(mid + side * (s * (g.half + 7)) + g.out * 3, 7, 7, g.high + 5);
    }
  }
  // The doorway in its outer face, dark, its sill on the ground without.
  final face = mid + g.out * g.deep;
  final side = V3(g.out.z.abs(), 0, g.out.x.abs());
  final sill = todaySite.surface(face.x + g.out.x * 2, face.z + g.out.z * 2);
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..color = 0xFF2A241D;
    final a = face - side * g.door, c = face + side * g.door + g.out * 1.5;
    b.box(
      V3(a.x < c.x ? a.x : c.x, sill, a.z < c.z ? a.z : c.z),
      V3(a.x > c.x ? a.x : c.x, sill + g.door * 2.6, a.z > c.z ? a.z : c.z),
      cell: 6,
      open: const {'bottom'},
    );
  });
}

/// Adds the gates to [b], each part and layer set by [part].
void addTodayGates(
  MeshBuilder b,
  void Function(String id, HerodLayer layer, void Function() build) part,
) {
  for (final g in todayGates) {
    part(g.id, HerodLayer.oldCity, () => _gate(b, g));
  }
}
