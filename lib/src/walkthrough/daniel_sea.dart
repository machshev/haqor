// Daniel 7 on the shore of the great sea: the four winds striving upon it,
// the four beasts coming up out of it one after another on to the land of
// Israel, each that held dominion over the land in its turn, and the
// judgment set on the land, with one like the son of man brought near on
// the clouds. The land is the shore under Carmel from the satellite heights
// (carmel_land_data.dart, built by tool/build-site-land.sh carmel).
//
// The beasts are built as the vision leaves them, and move there from where
// they came up: the lion's wings are plucked and it is lifted up to stand as
// a man; the bear raises itself up on one side; the fourth beast comes up
// with ten horns, and the little horn comes up among them as three are
// plucked up by the roots.
//
// World axes, in cubits: x east, y up, z south, about the middle of the
// coastal plain some three hundred metres inland, held level at y 0.

import 'dart:math' as math;

import 'carmel_land_data.dart';
import 'daniel.dart';
import 'daniel_parts.dart';
import 'daniel_shapes.dart';
import 'glory.dart';
import 'scene.dart';
import 'site_land.dart';
import 'walk_model.dart';

/// The shore under Carmel.
final carmelShore = SiteLand(carmelLand, blend: 160);

/// The water's face, as the model's y: the sea is laid a metre below its
/// level (tool/build_site_land.dart).
final seaY = (-1 - carmelLand.level) / cubitMetres;

/// Where the water begins west of the middle along the line [z].
double shoreAt(double z) {
  for (var x = 0.0; x > -4000; x -= 4) {
    if (carmelShore.metres(carmelShore.surface(x, z)) < -.5) return x;
  }
  return -4000;
}

/// A place on the beach [inland] cubits from the water along [z].
V3 _onBeach(double z, double inland) {
  final x = shoreAt(z) + inland;
  return V3(x, carmelShore.surface(x, z), z);
}

/// Where each beast stands, come up on to the land, facing east.
final lionAt = _onBeach(-300, 75);
final bearAt = _onBeach(-100, 75);
final leopardAt = _onBeach(100, 75);
final fourthAt = _onBeach(320, 80);

/// The throne of the Ancient of days on the plain, facing west toward the
/// beasts.
const throneAt = V3(-20, 0, 0);

/// Where the son of man is brought near, on the clouds.
const sonOfManAt = V3(-38, 2.2, 6);

/// The middle of the winds' strife, out on the sea.
final windsAt = V3(shoreAt(-300) - 480, seaY, 60);

// --- the motions ------------------------------------------------------------------

/// How long a beast takes to come up out of the sea and on to its place.
const _rise = 2.6, _walk = 2.4, _up = _rise + _walk;

/// A beast [t] seconds on: rising out of the sea west of its place, then
/// going up on to the land to where it stands.
Pose _comingUp(double t) {
  const out = 170.0, edge = 85.0, depth = 50.0;
  if (t >= _up) return Pose.rest;
  if (t < _rise) {
    final x = t / _rise, u = 1 - (1 - x) * (1 - x);
    return Pose(
      offset: V3(-out + (out - edge) * u, -depth * (1 - u), 0),
      sunkBelow: seaY,
    );
  }
  final x = (t - _rise) / _walk, u = x * x * (3 - 2 * x);
  return Pose(
    offset: V3(-edge * (1 - u), (math.sin(u * math.pi * 6)).abs() * .8, 0),
  );
}

/// How far on [t] is in what begins at [from] and takes [len], eased.
double _ease(double t, double from, double len) {
  final x = ((t - from) / len).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// [own] carried as the beast is in coming up at [t].
Pose _carried(double t, Pose own) {
  final up = _comingUp(t);
  final a = up.sunkBelow, own_ = own.sunkBelow;
  // The piece's own line moves with the beast.
  final b = own_ == null ? null : own_ + up.offset.y;
  return Pose(
    offset: own.offset + up.offset,
    axis: own.axis,
    angle: own.angle,
    sunkBelow: a == null ? b : (b == null ? a : math.max(a, b)),
  );
}

/// When the lion's wings are plucked, and when it is lifted up.
const _pluck = (from: 5.8, len: 1.9), _stand = (from: 8.0, len: 2.6);

/// A piece of the lion, laid by [laid], moving at [t]: carried up out of
/// the sea, then from where it was shaped to where it lies over [when];
/// [lift] the height of the arc it is carried in.
Pose _lionPiece(
  double t,
  Rigid laid,
  ({double from, double len}) when, {
  double lift = 0,
}) {
  if (t >= when.from + when.len) return Pose.rest;
  final u = _ease(t, when.from, when.len);
  final arc = u > 0 && u < 1 ? math.sin(u * math.pi) * lift : 0.0;
  return _carried(t, laid.scaled(LionLaid.scale).back(u, also: V3(0, arc, 0)));
}

/// The bear rises level out of the sea, then raises itself up on one side.
Pose _bearRising(double t) {
  const from = 5.4, len = 1.6;
  if (t >= from + len) return Pose.rest;
  final u = _ease(t, from, len);
  return _carried(t, Pose(axis: const V3(1, 0, 0), angle: bearRoll * (1 - u)));
}

/// The little horn comes up among the ten, and three of the first are
/// plucked up by the roots and fall.
const _little = (from: 5.6, len: 2.2);

Pose _pluckedHorn(double t, int j) {
  final from = 7.4 + j * .4, len = 1.7;
  if (t >= from + len) return Pose.rest;
  final u = _ease(t, from, len);
  final arc = u > 0 && u < 1 ? math.sin(u * math.pi) * 9 : 0.0;
  return _carried(
    t,
    FourthLaid.plucked(j).scaled(FourthLaid.scale).back(u, also: V3(0, arc, 0)),
  );
}

Pose _littleHorn(double t, V3 at) {
  if (t >= _little.from + _little.len) return Pose.rest;
  final u = _ease(t, _little.from, _little.len);
  const s = FourthLaid.scale;
  return _carried(
    t,
    Pose(
      offset: V3(0, -(FourthLaid.littleHeight + .15) * s * (1 - u), 0),
      sunkBelow: at.y + FourthLaid.littleRoot.y * s,
    ),
  );
}

// --- the model --------------------------------------------------------------------

const _winds = 'The four winds upon the great sea';
const _onToLand = 'One after another, on to the land';
const _lion = 'Like a lion, with eagle\'s wings';
const _bear = 'Like a bear, raised up on one side';
const _leopard = 'Like a leopard, with four heads';
const _fourth = 'The fourth beast';
const _littleStation = 'The little horn';

/// Daniel 7, by the great sea.
class DanielSeaModel extends WalkModel {
  DanielSeaModel._();

  @override
  String get id => 'daniel-sea';
  @override
  String get title => 'The four beasts';
  @override
  String get indexTitle => 'The visions of Daniel: the four beasts';
  @override
  String get siteName => 'The great sea and the land (Daniel 7)';
  @override
  String get summary =>
      'The four beasts coming up from the great sea on to the land of '
      'Israel, and the judgment.';
  @override
  List<WalkModel> get sites => danielSites;
  @override
  List<WalkPart> get parts => danielSeaParts;
  @override
  List<WalkLayer> get layers => DanielLayer.values;
  @override
  double get extent => carmelShore.reach - 100;
  @override
  double get ceiling => 1500;
  @override
  double floorAt(double x, double z) => carmelShore.surface(x, z);

  /// The fiery stream issues at the judgment, and is drawn there only.
  @override
  Set<String> get eventParts => const {'fieryStream'};

  @override
  late final List<WalkTour> tours = [
    WalkTour('The four beasts (Daniel 7)', [
      for (final s in stations) s.title,
    ], summary: 'Up from the great sea on to the land, and the judgment'),
  ];

  @override
  late final List<WalkStation> stations = [
    WalkStation(
      title: _winds,
      parts: const ['sea'],
      eye: V3(shoreAt(-420) + 60, 120, -470),
      target: windsAt + const V3(0, 25, 0),
      intro:
          '"I saw in my vision by night, and, behold, the four winds of the '
          'heaven strove upon the great sea. And four great beasts came up '
          'from the sea, diverse one from another" (Daniel 7:2–3).',
    ),
    WalkStation(
      title: _onToLand,
      parts: const ['land', 'lion', 'bear', 'leopard', 'fourth'],
      eye: const V3(-120, 150, 430),
      target: const V3(-560, 0, -20),
      intro:
          'The beasts come up out of the sea on to the land of Israel, each '
          'in its turn: the kingdoms that held dominion over the land, one '
          'after another. "These great beasts, which are four, are four '
          'kings, which shall arise out of the earth" (Daniel 7:17).',
    ),
    WalkStation(
      title: _lion,
      parts: const ['lion'],
      eye: lionAt + const V3(50, 22, 38),
      target: lionAt + const V3(0, 14, 0),
      intro:
          '"The first was like a lion, and had eagle\'s wings: I beheld till '
          'the wings thereof were plucked, and it was lifted up from the '
          'earth, and made stand upon the feet as a man, and a man\'s heart '
          'was given to it" (Daniel 7:4): Babylon, which took the land by '
          'war.',
    ),
    WalkStation(
      title: _bear,
      parts: const ['bear'],
      eye: bearAt + const V3(50, 16, 36),
      target: bearAt + const V3(0, 9, 0),
      intro:
          '"Like to a bear, and it raised up itself on one side, and it had '
          'three ribs in the mouth of it" (Daniel 7:5): Media and Persia, '
          'which gained the land by taking Babylon.',
    ),
    WalkStation(
      title: _leopard,
      parts: const ['leopard'],
      eye: leopardAt + const V3(50, 22, 36),
      target: leopardAt + const V3(0, 10, 0),
      intro:
          '"Like a leopard, which had upon the back of it four wings of a '
          'fowl; the beast had also four heads; and dominion was given to '
          'it" (Daniel 7:6): Greece.',
    ),
    WalkStation(
      title: _fourth,
      parts: const ['fourth', 'tenHorns'],
      eye: fourthAt + const V3(46, 24, 40),
      target: fourthAt + const V3(6, 14, 0),
      intro:
          '"A fourth beast, dreadful and terrible, and strong exceedingly; '
          'and it had great iron teeth … and it had ten horns" (Daniel '
          '7:7): Rome.',
    ),
    WalkStation(
      title: _littleStation,
      parts: const ['littleHorn', 'tenHorns'],
      eye: fourthAt + const V3(42, 30, -6),
      target: fourthAt + const V3(22, 22, 0),
      intro:
          '"There came up among them another little horn, before whom there '
          'were three of the first horns plucked up by the roots: and, '
          'behold, in this horn were eyes like the eyes of man, and a mouth '
          'speaking great things" (Daniel 7:8).',
    ),
    WalkStation(
      title: 'The thrones were cast down',
      parts: const ['thrones', 'ministers', 'ancientOfDays'],
      eye: throneAt + const V3(-48, 18, -36),
      target: throneAt + const V3(-14, 2, 0),
      intro:
          '"I beheld till the thrones were cast down, and the Ancient of '
          'days did sit … thousand thousands ministered unto him … the '
          'judgment was set, and the books were opened" (Daniel 7:9–10).',
    ),
    const WalkStation(
      title: 'The Ancient of days',
      parts: ['ancientOfDays', 'ministers'],
      eye: V3(-30, 6.2, 3),
      target: V3(-20.4, 4.4, 0),
      intro:
          '"Whose garment was white as snow, and the hair of his head like '
          'the pure wool: his throne was like the fiery flame, and his '
          'wheels as burning fire" (Daniel 7:9).',
    ),
    WalkStation(
      title: 'The fiery stream',
      parts: const ['fieryStream', 'fourth'],
      eye: V3((throneAt.x + fourthAt.x) / 2 + 140, 110, fourthAt.z + 120),
      target: V3((throneAt.x + fourthAt.x) / 2 - 40, 0, fourthAt.z * .6),
      intro:
          '"A fiery stream issued and came forth from before him … I beheld '
          'even till the beast was slain, and his body destroyed, and given '
          'to the burning flame" (Daniel 7:10–11).',
    ),
    const WalkStation(
      title: 'One like the son of man',
      parts: ['sonOfMan', 'ancientOfDays'],
      eye: V3(-43, 5.2, 19),
      target: V3(-29, 4.2, 1),
      intro:
          '"Behold, one like the Son of man came with the clouds of heaven, '
          'and came to the Ancient of days, and they brought him near before '
          'him. And there was given him dominion, and glory, and a kingdom" '
          '(Daniel 7:13–14).',
    ),
  ];

  /// What moves, in the order of [motions], numbered from 1.
  static const _lionHind = 1, _lionBody = 2, _lionHead = 3, _lionArms = 4;
  static const _wingNorth = 5, _wingSouth = 6, _bearMotion = 7;
  static const _leopardMotion = 8, _fourthBody = 9;
  static const _plucked = [10, 11, 12];
  static const _littleMotion = 13;

  /// The lion's at its own station, and all the beasts at the sea's and
  /// coming on to the land, one after another.
  @override
  late final List<WalkMotion> motions = () {
    Map<String, double> plays(double turn) => {
      _winds: turn * .5,
      _onToLand: turn,
    };
    final lionPlays = {...plays(0), _lion: 0.0};
    WalkMotion lionPiece(Rigid laid, Pose Function(double) pose) => WalkMotion(
      plays: lionPlays,
      pivot: lionAt + laid.scaled(LionLaid.scale).laid,
      pose: pose,
    );
    final hornPlays = {...plays(18), _fourth: 0.0, _littleStation: -_up};
    return [
      WalkMotion(plays: lionPlays, pivot: lionAt, pose: _comingUp),
      lionPiece(LionLaid.body, (t) => _lionPiece(t, LionLaid.body, _stand)),
      lionPiece(LionLaid.head, (t) => _lionPiece(t, LionLaid.head, _stand)),
      lionPiece(LionLaid.arms, (t) => _lionPiece(t, LionLaid.arms, _stand)),
      for (final k in [-1.0, 1.0])
        lionPiece(
          LionLaid.wing(k),
          (t) => _lionPiece(t, LionLaid.wing(k), _pluck, lift: 16),
        ),
      WalkMotion(
        plays: {...plays(6), _bear: 0},
        pivot: bearAt,
        pose: _bearRising,
      ),
      WalkMotion(
        plays: {...plays(12), _leopard: 0},
        pivot: leopardAt,
        pose: _comingUp,
      ),
      WalkMotion(
        plays: {...plays(18), _fourth: 0},
        pivot: fourthAt,
        pose: _comingUp,
      ),
      for (var j = 0; j < 3; j++)
        WalkMotion(
          plays: hornPlays,
          pivot: fourthAt + FourthLaid.plucked(j).scaled(FourthLaid.scale).laid,
          pose: (t) => _pluckedHorn(t, j),
        ),
      WalkMotion(
        plays: hornPlays,
        pivot: fourthAt,
        pose: (t) => _littleHorn(t, fourthAt),
      ),
    ];
  }();

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);
    final sea = p('sea'), land = p('land');

    carmelShore.build(
      b,
      layer: DanielLayer.ground.index,
      plain: land,
      ground: 0xFFC4BB90,
      groundTex: Tex.sand,
      water: (m) => m < -.5,
      // Sand on the beach; the plain and the ridge are earth and scrub.
      flat: (c, steep) => carmelShore.metres(c.y) < 1.6 && steep < .05,
      face: (c, steep, m) {
        if (m < -.5) return (0xFF2C5D7C, sea);
        if (m < 1.6 && steep < .05) return (0xFFE8DCC0, land);
        // The plain tilled, the ridge of Carmel green with scrub.
        var col = _slope(steep, 0xFFB0A675, 0xFF9C9078, 0xFF857A66);
        col = _scrub(col, c, m > 30 ? .75 : .4, 0xFF5F7340);
        return (col, land);
      },
    );
    _fieryStreamOnLand(b, p('fieryStream'));

    b.scoped(() {
      b
        ..layer = DanielLayer.sea.index
        ..part = sea;
      _windsUpon(b, windsAt);
    });
    b.scoped(() {
      b.layer = DanielLayer.beasts.index;
      _placed(b, lionAt, 0, () {
        b.part = p('lion');
        lion(
          b,
          motions: (
            hind: _lionHind,
            body: _lionBody,
            head: _lionHead,
            arms: _lionArms,
            wingNorth: _wingNorth,
            wingSouth: _wingSouth,
          ),
        );
      });
      _placed(b, bearAt, 0, () {
        b
          ..part = p('bear')
          ..motion = _bearMotion;
        bear(b);
      });
      _placed(b, leopardAt, 0, () {
        b
          ..part = p('leopard')
          ..motion = _leopardMotion;
        leopard(b);
      });
      _placed(b, fourthAt, 0, () {
        fourthBeast(
          b,
          body: p('fourth'),
          horns: p('tenHorns'),
          little: p('littleHorn'),
          motions: (
            body: _fourthBody,
            plucked: _plucked,
            little: _littleMotion,
          ),
        );
      });
    });
    b.scoped(() {
      b.layer = DanielLayer.judgment.index;
      _placed(b, throneAt, math.pi, () {
        b.part = p('ancientOfDays');
        throneOfFlame(b);
        b.part = p('ministers');
        ministers(b);
        b.part = p('thrones');
        castThrones(b);
      });
      _placed(b, sonOfManAt, 0, () {
        b.part = p('sonOfMan');
        // Built about a figure of two and a half times, laid in life-size.
        scaledInto(b, .4, sonOfMan);
      });
    });
    return b.build();
  }

  void _fieryStreamOnLand(MeshBuilder b, int part) => fieryStream(
    b,
    part: part,
    layer: DanielLayer.judgment.index,
    from: throneAt + const V3(-3, 0, 0),
    to: fourthAt + const V3(26, 0, 4),
    ground: carmelShore.surface,
    steps: 60,
  );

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
    glow: night && hidden & DanielLayer.judgment.bit == 0
        ? throneAt + const V3(0, 4, 0)
        : null,
    fogStart: 400,
    fogRange: 24000,
    fogMost: .55,
    landHides: hidden & DanielLayer.ground.bit == 0,
  );

  @override
  String get about =>
      'Daniel 7, drawn as Daniel describes it, with what each part stands '
      'for as John Thomas read it.\n\n'
      'The readings taken:\n'
      '• The four beasts are the four kingdoms of the image: Babylon, Media '
      'and Persia, Greece and Rome.\n'
      '• They come up from the great sea on to the land of Israel, which '
      'the sea bounds. Of the many nations and empires of those days, these '
      'four are the ones that held dominion over that land, one after '
      'another: Babylon by war, the Medes and Persians by taking Babylon, '
      'Greece under Alexander, and Rome.\n'
      '• The little horn is twofold: the horn the Holy Roman emperor, its '
      'eyes and mouth the Papacy. Its time, times and the dividing of time '
      'are 1,260 years, a day for a year, from AD 604–608 to 1864–1870.\n'
      '• The judgment of Daniel 7:9–14 is at Christ\'s return: the thrones '
      'of the kingdoms cast down, the Ancient of days the Father manifest '
      'in his Son, and the one like a son of man Christ with his saints, '
      'the clouds, receiving the kingdom.\n\n'
      'What moves: the beasts come up out of the sea one after another; the '
      'lion\'s wings are plucked and it is lifted up to stand as a man; the '
      'bear raises itself up on one side; the fourth beast comes up with '
      'ten horns, and the little horn comes up among them as three are '
      'plucked up by the roots.\n\n'
      'The shore is not named. It is drawn as the shore under Carmel, from '
      'the satellite heights (SRTM, public domain), where the land\'s ridge '
      'comes down to the sea. The beasts are some six times a beast\'s '
      'size. Royal cubits of about 52.5 cm give the scale.\n\n'
      'After John Thomas: Elpis Israel, Exposition of Daniel and Eureka.';
}

final danielSeaModel = DanielSeaModel._();

/// Runs [build] with the builder moved to [at] and turned [yaw].
void _placed(MeshBuilder b, V3 at, double yaw, void Function() build) {
  b.scoped(() {
    b
      ..origin = at
      ..yaw = yaw
      ..tex = Tex.solid;
    build();
  });
}

// --- the land and the sea ----------------------------------------------------------

int _mix(int c, int to, double t) => SiteLand.mix(c, to, t.clamp(0.0, 1.0));

/// Steep ground goes from [soil] through [rock] to [cliff].
int _slope(double steep, int soil, int rock, int cliff) {
  final c = _mix(soil, rock, steep * 6);
  return _mix(c, cliff, (steep - .25) * 3);
}

/// Scattered scrub, by a hash of where the triangle lies.
int _scrub(int c, V3 at, double much, int green) {
  final h = SiteLand.hash((at.x / 9).floor(), (at.z / 9).floor());
  return h < much ? _mix(c, green, .3 + h * .3) : c;
}

/// The four winds of the heaven striving upon the sea (Daniel 7:2): a
/// whirl coming in from each quarter about [centre], and the sea broken
/// into white water where they meet.
void _windsUpon(MeshBuilder b, V3 centre) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 6;
    for (var w = 0; w < 4; w++) {
      final from = w * math.pi / 2 + .3;
      for (var strand = 0; strand < 3; strand++) {
        final pts = <V3>[];
        for (var i = 0; i <= 40; i++) {
          final t = i / 40;
          final reach = 260 * (1 - t) + 20;
          final a = from + t * 2.2 + strand * .12;
          final h = 70 * (1 - t) + 8 + math.sin(t * 9 + strand) * 5;
          pts.add(centre + V3(math.cos(a) * reach, h, math.sin(a) * reach));
        }
        b
          ..color = strand == 0 ? 0xFFE6ECF1 : 0xFFC8D4DD
          ..tube(pts, 2.2 - strand * .5, segments: 5);
      }
    }
    final r = math.Random(11);
    b.color = 0xFFF2F6F8;
    for (var k = 0; k < 90; k++) {
      final a = r.nextDouble() * math.pi * 2;
      final d = 30 + math.sqrt(r.nextDouble()) * 260;
      b.sphere(
        centre + V3(math.cos(a) * d, .6, math.sin(a) * d),
        3 + r.nextDouble() * 5,
        segments: 6,
        squash: .25,
      );
    }
  });
}
