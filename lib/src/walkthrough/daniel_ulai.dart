// Daniel 8 by the river Ulai, at Shushan the palace in the province of
// Elam (Daniel 8:2): the ram with two high horns standing before the
// river, the he-goat coming from the west touching not the ground and
// casting the ram down, and the goat grown great, its great horn broken,
// four notable horns come up in its place and a little horn out of one of
// them.
//
// World axes, in cubits: x east, y up, z south, the river's middle line
// along z 0.

import 'dart:math' as math;

import 'daniel.dart';
import 'daniel_parts.dart';
import 'daniel_shapes.dart';
import 'scene.dart';
import 'walk_model.dart';

/// The river Ulai's middle line and half-width.
const ulaiZ = 0.0, ulaiHalf = 12.0;
const ramAt = V3(170, 0, -28);
const goatAt = V3(105, 5, -30);
const greatGoatAt = V3(420, 0, 60);

/// How far the plain reaches each way.
const _plain = 1000.0;

const _ramStation = 'The ram by the river';
const _goatStation = 'The he-goat from the west';
const _hornsStation = 'Four horns, and a little horn';

// --- the motions ------------------------------------------------------------------

/// The goat's charge, over again while the eye stays: it comes from the
/// west touching not the ground, runs at the ram in the fury of its power,
/// smites it and breaks its two horns, casts it down to the ground and
/// stamps upon it (Daniel 8:5–7); then all is as it was, and it comes
/// again.
const _period = 11.0;
const _arrive = (from: .2, len: 2.2), _charge = (from: 3.0, len: .6);
const _struck = 3.6;

double _ease(double t, double from, double len) {
  final x = ((t - from) / len).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// Done and at rest again before the loop begins once more.
bool _resting(double t) => t >= _period - 1;

Pose _goatCharge(double t) {
  if (_resting(t)) return Pose.rest;
  // From the west, just beyond the view, to where it is drawn: swift at
  // first, as touching not the ground, and slowing to face the ram.
  final a = ((t - _arrive.from) / _arrive.len).clamp(0.0, 1.0);
  final come = 1 - (1 - a) * (1 - a);
  var x = -150 * (1 - come);
  // On at the ram, to strike it head to head.
  final run = ((t - _charge.from) / _charge.len).clamp(0.0, 1.0);
  x += 44 * run * run;
  // Over the ram, stamping upon it.
  final over = _ease(t, _struck + .4, 1.2);
  x += 37 * over;
  final stamp = t > _struck + 1.6
      ? (math.sin((t - _struck - 1.6) * 9)).abs() * 1.8
      : 0.0;
  return Pose(offset: V3(x, .3 * over + stamp, -3.5 * over));
}

/// The ram, struck and cast down on its side.
Pose _ramCastDown(double t) {
  if (_resting(t)) return Pose.rest;
  final fall = _ease(t, _struck, .8);
  if (fall == 0) return Pose.rest;
  return Pose(
    axis: const V3(1, 0, 0),
    angle: -math.pi / 2 * fall,
    offset: V3(16 * fall, 2.6 * fall, 0),
  );
}

/// A horn of the ram ([k] −1 north, 1 south), broken off and thrown down.
Pose _hornBroken(double t, double k) {
  if (_resting(t)) return Pose.rest;
  final fly = _ease(t, _struck, 1.1);
  if (fly == 0) return Pose.rest;
  final arc = math.sin(fly * math.pi) * 10;
  return Pose(
    axis: const V3(0, 0, 1),
    angle: k * 1.3 * fly,
    offset: V3(10 * fly, arc - 6.5 * fly, k * 14 * fly),
  );
}

/// The four notable horns come up where the great horn was broken, toward
/// the four winds; then the little horn out of one of them, waxing
/// exceeding great (Daniel 8:8–9).
Pose _hornsRising(double t, {required double from, required double root}) {
  const len = 2.0;
  if (t >= from + len) return Pose.rest;
  final u = _ease(t, from, len);
  const s = greatGoatScale;
  return Pose(
    offset: V3(0, -.62 * s * (1 - u), 0),
    sunkBelow: greatGoatAt.y + root * s,
  );
}

// --- the model --------------------------------------------------------------------

/// Daniel 8, by the river Ulai.
class DanielUlaiModel extends WalkModel {
  DanielUlaiModel._();

  @override
  String get id => 'daniel-ulai';
  @override
  String get title => 'The ram and the he-goat';
  @override
  String get indexTitle => 'The visions of Daniel: the ram and the he-goat';
  @override
  String get siteName => 'By the river Ulai (Daniel 8)';
  @override
  String get summary =>
      'The ram with two horns, and the he-goat from the west that cast it '
      'down.';
  @override
  List<WalkModel> get sites => danielSites;
  @override
  List<WalkPart> get parts => danielUlaiParts;
  @override
  List<WalkLayer> get layers => DanielLayer.values;
  @override
  double get extent => 950;
  @override
  double get ceiling => 700;

  @override
  late final List<WalkTour> tours = [
    WalkTour('The ram and the he-goat (Daniel 8)', [
      for (final s in stations) s.title,
    ], summary: 'By the river Ulai, at Shushan the palace'),
  ];

  /// The goat grown great, not yet there until the ram is cast down: seen
  /// only at its own station.
  @override
  Set<String> get eventParts => const {'fourHorns', 'goatHorn'};

  @override
  late final List<WalkStation> stations = [
    WalkStation(
      title: _ramStation,
      parts: const ['ram', 'ulai'],
      eye: ramAt + const V3(-32, 14, -40),
      target: ramAt + const V3(0, 8, 0),
      intro:
          '"I saw in a vision; and it came to pass, when I saw, that I was at '
          'Shushan in the palace, which is in the province of Elam; and I saw '
          'in a vision, and I was by the river of Ulai … behold, there stood '
          'before the river a ram which had two horns: and the two horns '
          'were high; but one was higher than the other, and the higher came '
          'up last" (Daniel 8:2–3): Media and Persia.',
    ),
    WalkStation(
      title: _goatStation,
      parts: const ['goat', 'ram'],
      // From the south, the way it comes from the west across the view.
      eye: const V3(130, 18, -140),
      target: const V3(135, 6, -30),
      intro:
          '"Behold, an he goat came from the west on the face of the whole '
          'earth, and touched not the ground: and the goat had a notable '
          'horn between his eyes … and he was moved with choler against him, '
          'and smote the ram, and brake his two horns … but he cast him down '
          'to the ground, and stamped upon him" (Daniel 8:5–7): Greece, and '
          'Alexander.',
    ),
    WalkStation(
      title: _hornsStation,
      parts: const ['fourHorns', 'goatHorn'],
      eye: greatGoatAt + const V3(-32, 19, 28),
      target: greatGoatAt + const V3(-6, 14, 3),
      intro:
          '"When he was strong, the great horn was broken; and for it came '
          'up four notable ones toward the four winds of heaven. And out of '
          'one of them came forth a little horn, which waxed exceeding great, '
          'toward the south, and toward the east, and toward the pleasant '
          'land" (Daniel 8:8–9).',
    ),
  ];

  /// What moves, in the order of [motions], numbered from 1.
  static const _goat = 1, _ram = 2, _ramHorns = [3, 4];
  static const _four = 5, _little = 6;

  @override
  late final List<WalkMotion> motions = [
    WalkMotion(
      plays: const {_goatStation: 0},
      pivot: goatAt,
      period: _period,
      pose: _goatCharge,
    ),
    WalkMotion(
      plays: const {_goatStation: 0},
      pivot: ramAt,
      period: _period,
      pose: _ramCastDown,
    ),
    for (final k in [-1.0, 1.0])
      WalkMotion(
        plays: const {_goatStation: 0},
        pivot: ramAt + const V3(0, 7, 0),
        period: _period,
        pose: (t) => _hornBroken(t, k),
      ),
    WalkMotion(
      plays: const {_hornsStation: 0},
      pivot: greatGoatAt,
      pose: (t) => _hornsRising(t, from: .6, root: greatGoatHornRoot),
    ),
    WalkMotion(
      plays: const {_hornsStation: 0},
      pivot: greatGoatAt,
      pose: (t) => _hornsRising(t, from: 2.8, root: greatGoatLittleRoot),
    ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);

    // The plain about the river.
    b.scoped(() {
      b
        ..ground = true
        ..layer = DanielLayer.ground.index
        ..tex = Tex.silt
        ..color = 0xFFE2D4AE;
      for (var x = -_plain; x < _plain; x += 100) {
        for (var z = -_plain; z < _plain; z += 100) {
          final near = (x - 200).abs() < 300 && z.abs() < 300;
          b.grid(
            V3(x, 0, z),
            const V3(0, 0, 100),
            const V3(100, 0, 0),
            near ? 8 : 3,
            near ? 8 : 3,
            normal: V3.up,
          );
        }
      }
    });
    _river(b, p('ulai'));

    b.scoped(() {
      b.layer = DanielLayer.ramGoat.index;
      _placed(b, ramAt, math.pi, () {
        b
          ..part = p('ram')
          ..motion = _ram;
        ram(b, hornMotions: _ramHorns);
      });
      _placed(b, goatAt, 0, () {
        b
          ..part = p('goat')
          ..motion = _goat;
        heGoat(b, notable: true);
      });
      _placed(b, greatGoatAt, math.pi * .85, () {
        b.part = p('fourHorns');
        heGoat(b, notable: false, scale: greatGoatScale);
        greatGoatHorns(
          b,
          four: p('fourHorns'),
          little: p('goatHorn'),
          fourMotion: _four,
          littleMotion: _little,
        );
      });
    });
    return b.build();
  }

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
    fogStart: 500,
    fogRange: 4000,
    fogMost: .45,
  );

  @override
  String get about =>
      'Daniel 8, drawn as Daniel describes it, with what each part stands '
      'for as John Thomas read it.\n\n'
      'The readings taken:\n'
      '• The ram is Media and Persia and the goat Greece, as the angel names '
      'them (Daniel 8:20–21); the notable horn is Alexander.\n'
      '• The four horns are the four kingdoms his empire was parted into. '
      'The little horn is Rome, grown in the northern horn, which crucified '
      'the Prince of the host and cast down the sanctuary in AD 70; in the '
      'latter time the Russian power holds the same lands and is broken '
      'without hand.\n\n'
      'What moves: the goat comes from the west touching not the ground, '
      'smites the ram, breaks its two horns, casts it down and stamps upon '
      'it, over again while the eye stays; the four horns come up where the '
      'great horn was broken, and the little horn out of one of them.\n\n'
      'The beasts are some six times a beast\'s size, the goat grown great '
      'nine times. Royal cubits of about 52.5 cm give the scale.\n\n'
      'After John Thomas: Elpis Israel, Exposition of Daniel and Eureka.';
}

final danielUlaiModel = DanielUlaiModel._();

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

/// The river Ulai, running east and west.
void _river(MeshBuilder b, int part) {
  b.scoped(() {
    b
      ..ground = true
      ..part = part
      ..layer = DanielLayer.ramGoat.index
      ..tex = Tex.solid;
    for (var x = -_plain; x < _plain; x += 50) {
      final z0 = ulaiZ + math.sin(x / 140) * 10;
      final z1 = ulaiZ + math.sin((x + 50) / 140) * 10;
      b
        ..color = 0xFF8FA36A
        ..quad(
          V3(x, 0, z0 - ulaiHalf - 6),
          V3(x, 0, z0 + ulaiHalf + 6),
          V3(x + 50, 0, z1 + ulaiHalf + 6),
          V3(x + 50, 0, z1 - ulaiHalf - 6),
          normal: V3.up,
        )
        ..color = 0xFF3D6F88
        ..quad(
          V3(x, 0, z0 - ulaiHalf),
          V3(x, 0, z0 + ulaiHalf),
          V3(x + 50, 0, z1 + ulaiHalf),
          V3(x + 50, 0, z1 - ulaiHalf),
          normal: V3.up,
        );
    }
  });
}
