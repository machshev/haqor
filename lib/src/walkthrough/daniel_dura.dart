// Daniel 3 on the plain of Dura, in the province of Babylon: the image of
// gold sixty cubits high, the rulers of the provinces gathered before it
// and falling down when the music sounds, the three who would not bow,
// the furnace heated seven times, and four men walking loose in the midst
// of the fire.
//
// World axes, in cubits: x east, y up, z south. The image stands at the
// middle facing east, the gathering before it to the east; the furnace to
// the north-east, its mouth to the south; Babylon on the skyline to the
// north-west.

import 'dart:math' as math;

import 'daniel.dart';
import 'daniel_parts.dart';
import 'figures.dart';
import 'fire.dart';
import 'scene.dart';
import 'walk_model.dart';

/// The image's height and breadth (Daniel 3:1), and the pedestal it is
/// drawn on, part of the sixty.
const duraImageHeight = 60.0, duraImageBreadth = 6.0;
const _pedestal = 22.0;

/// The gathering: rows facing west to the image, the front row nearest.
const _rows = 8, _perRow = 21;
const _frontX = 46.0, _rowGap = 3.2, _fileGap = 2.6;

/// Where the three stand in the front row, by their places in it.
const _threeFiles = [9, 10, 11];

/// The furnace: its middle, the radius of its wall without and within, the
/// height of its wall and of the roof about the opening above, and the
/// opening's radius.
const furnaceAt = V3(130, 0, -110);
const _outer = 9.0, _inner = 8.0, _wall = 14.0, _roof = 15.0, _opening = 3.0;

/// The mouth, on the south side: its half-width and height.
const _mouthHalf = 3.2, _mouthHigh = 7.0;

/// Where the bound and the mighty men stand on the roof, west of the
/// opening, facing east to it.
const _boundX = 125.4, _mightyX = 123.2;
const _onRoof = [-1.3, 0.0, 1.3];

/// How far within the furnace the four walk round.
const _walkRadius = 4.2;

/// Where the king stands before the mouth, and the three come forth to.
const kingAt = V3(121, 0, -91);
const _forthZ = -96.5;

/// The canal across the plain to the south, and Babylon to the north-west.
const _canalZ = 230.0, _canalHalf = 9.0;
const babylonAt = V3(-2500, 0, -2300);

const _imageStation = 'The image of gold';
const _gatheredStation = 'The rulers of the provinces gathered';
const _worshipStation = 'Fall down and worship';
const _furnaceStation = 'Heated seven times more';
const _fourStation = 'Four men loose in the fire';
const _forthStation = 'Come forth, and come hither';

// --- the motions ------------------------------------------------------------------

double _ease(double t, double from, double len) {
  final x = ((t - from) / len).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// When the music sounds, and every row falls down, the front first.
const _music = 1.4;

/// Fallen down: turned forward, toward the image in the west, about the
/// line of the row's feet.
const _fallen = Pose(angle: 1.42);

Pose _rowFalling(double t, int row) {
  final from = _music + row * .14;
  final u = _ease(t, from, .9);
  if (u == 1) return _fallen;
  if (u == 0) return Pose.rest;
  return Pose(angle: 1.42 * u);
}

/// When the flame bursts from the opening and slays the mighty men, and
/// the three fall down bound into the midst.
const _cast = 1.6, _slain = 2.1;

/// The three, bound, falling down into the midst of the fire, the [k]th a
/// little after the one before.
Pose _fallingIn(double t, int k) {
  final from = _cast + k * .18;
  const len = 1.1;
  if (t >= from + len) return Pose.gone;
  final u = ((t - from) / len).clamp(0.0, 1.0);
  if (u == 0) return Pose.rest;
  final into = math.min(1.0, u * 2.2);
  return Pose(
    axis: const V3(0, 0, 1),
    angle: -1.3 * into,
    offset: V3(
      (furnaceAt.x - _boundX) * into,
      1.2 * math.sin(into * math.pi) - 15 * u * u,
      0,
    ),
    sunkBelow: u > .4 ? _roof - 1 : null,
  );
}

const _slainPose = Pose(angle: 1.5, offset: V3(0, .2, 0));

/// The mighty men, slain by the flame, falling back.
Pose _mightySlain(double t) {
  final u = _ease(t, _slain, .7);
  if (u == 1) return _slainPose;
  if (u == 0) return Pose.rest;
  return Pose(angle: 1.5 * u, offset: V3(0, .2 * u, 0));
}

/// The four, walking round in the midst of the fire.
const _walkRound = 14.0;

/// Once round in each [_walkRound], easing at the end of each round so
/// all is at rest, as it began, before the next.
Pose _walking(double t) {
  final x = t / (_walkRound - .3);
  if (x >= 1) return Pose.rest;
  return Pose(yaw: math.pi * 2 * x - math.sin(math.pi * 2 * x));
}

/// The three coming forth of the midst of the fire, out of the mouth to
/// stand before the king.
Pose _comingForth(double t) {
  const from = 1.0, len = 3.4;
  if (t >= from + len) return Pose.rest;
  final u = _ease(t, from, len);
  return Pose(offset: V3(0, 0, (furnaceAt.z - _forthZ) * (1 - u)));
}

// --- the model --------------------------------------------------------------------

/// Daniel 3, on the plain of Dura.
class DanielDuraModel extends WalkModel {
  DanielDuraModel._();

  @override
  String get id => 'daniel-dura';
  @override
  String get title => 'The image of gold';
  @override
  String get indexTitle => 'The visions of Daniel: the image of gold';
  @override
  String get siteName => 'The plain of Dura (Daniel 3)';
  @override
  String get summary =>
      'The image of gold, the three who would not bow, and four men '
      'walking in the fire.';
  @override
  List<WalkModel> get sites => danielSites;
  @override
  List<WalkPart> get parts => danielDuraParts;
  @override
  List<WalkLayer> get layers => DanielLayer.values;
  @override
  double get extent => 1300;
  @override
  double get ceiling => 700;

  /// Who is seen only at their moment.
  @override
  Set<String> get eventParts => const {
    'gathered',
    'three',
    'bound',
    'mighty',
    'inFire',
    'fourthInFire',
    'comeForth',
  };

  @override
  late final List<WalkTour> tours = [
    WalkTour('The image of gold (Daniel 3)', [
      for (final s in stations) s.title,
    ], summary: 'On the plain of Dura, in the province of Babylon'),
  ];

  @override
  late final List<WalkStation> stations = const [
    WalkStation(
      title: _imageStation,
      parts: ['goldImage', 'dura', 'babylon'],
      eye: V3(88, 26, 62),
      target: V3(0, 30, 0),
      intro:
          '"Nebuchadnezzar the king made an image of gold, whose height was '
          'threescore cubits, and the breadth thereof six cubits: he set it '
          'up in the plain of Dura, in the province of Babylon" (Daniel 3:1).',
    ),
    WalkStation(
      title: _gatheredStation,
      parts: ['gathered', 'three', 'goldImage'],
      eye: V3(104, 15, 34),
      target: V3(10, 20, -2),
      intro:
          '"Then the princes, the governors, and captains, the judges, the '
          'treasurers, the counsellors, the sheriffs, and all the rulers of '
          'the provinces, were gathered together unto the dedication of the '
          'image that Nebuchadnezzar the king had set up; and they stood '
          'before the image" (Daniel 3:3).',
    ),
    WalkStation(
      title: _worshipStation,
      parts: ['three', 'gathered'],
      eye: V3(35, 5.5, 9),
      target: V3(50, 2.2, -1),
      intro:
          '"At what time ye hear the sound of the cornet, flute, harp, '
          'sackbut, psaltery, dulcimer, and all kinds of musick, ye fall down '
          'and worship the golden image … all the people, the nations, and '
          'the languages, fell down and worshipped the golden image" (Daniel '
          '3:5, 7). Three did not: Hananiah, Mishael and Azariah (3:12).',
    ),
    WalkStation(
      title: _furnaceStation,
      parts: ['furnace', 'bound', 'mighty'],
      eye: V3(114, 21.5, -100),
      target: V3(126, 15, -110),
      intro:
          '"He spake, and commanded that they should heat the furnace one '
          'seven times more than it was wont to be heated … the flame of the '
          'fire slew those men that took up Shadrach, Meshach, and '
          'Abed-nego. And these three men … fell down bound into the midst '
          'of the burning fiery furnace" (Daniel 3:19, 22–23).',
    ),
    WalkStation(
      title: _fourStation,
      parts: ['inFire', 'fourthInFire', 'king'],
      eye: V3(132, 4.6, -85),
      target: V3(130, 2.6, -110),
      intro:
          '"Did not we cast three men bound into the midst of the fire? … Lo, '
          'I see four men loose, walking in the midst of the fire, and they '
          'have no hurt; and the form of the fourth is like the Son of God" '
          '(Daniel 3:24–25).',
    ),
    WalkStation(
      title: _forthStation,
      parts: ['comeForth', 'king', 'furnace'],
      eye: V3(142, 8, -78),
      target: V3(128, 3, -97),
      intro:
          '"Shadrach, Meshach, and Abed-nego, ye servants of the most high '
          'God, come forth, and come hither … upon whose bodies the fire had '
          'no power, nor was an hair of their head singed" (Daniel '
          '3:26–27). "Blessed be the God of Shadrach, Meshach, and '
          'Abed-nego, who hath sent his angel, and delivered his servants '
          'that trusted in him" (3:28).',
    ),
  ];

  /// What moves, in the order of [motions], numbered from 1: the rows
  /// falling down, the three falling in, the mighty men, the four walking
  /// and the three coming forth.
  static int _row(int r) => 1 + r;
  static int _bound(int k) => 1 + _rows + k;
  static const _mighty = 1 + _rows + 3, _walk = _mighty + 1;
  static const _forth = _walk + 1;

  @override
  late final List<WalkMotion> motions = [
    for (var r = 0; r < _rows; r++)
      WalkMotion(
        plays: const {_worshipStation: 0},
        pivot: V3(_frontX + r * _rowGap, 0, 0),
        holds: true,
        pose: (t) => _rowFalling(t, r),
      ),
    for (var k = 0; k < 3; k++)
      WalkMotion(
        plays: const {_furnaceStation: 0},
        pivot: V3(_boundX, _roof, furnaceAt.z + _onRoof[k]),
        holds: true,
        pose: (t) => _fallingIn(t, k),
      ),
    WalkMotion(
      plays: const {_furnaceStation: 0},
      pivot: const V3(_mightyX, _roof, -110),
      holds: true,
      pose: _mightySlain,
    ),
    WalkMotion(
      plays: const {_fourStation: 0},
      pivot: furnaceAt,
      period: _walkRound,
      pose: _walking,
    ),
    WalkMotion(
      plays: const {_forthStation: 0},
      pivot: furnaceAt,
      pose: _comingForth,
    ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);
    b.scoped(() {
      b
        ..layer = DanielLayer.ground.index
        ..part = p('dura');
      _plain(b);
      _canal(b);
      _palms(b);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.ground.index
        ..part = p('babylon');
      _babylon(b);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.dura.index
        ..part = p('goldImage');
      _goldImage(b);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.dura.index
        ..maxSegments = 6;
      _gathering(b, gathered: p('gathered'), three: p('three'));
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.dura.index
        ..part = p('furnace');
      _furnace(b);
    });
    b.scoped(() {
      b
        ..layer = DanielLayer.dura.index
        ..maxSegments = 8;
      _atTheFurnace(b, p);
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
    fogStart: 600,
    fogRange: 4500,
    fogMost: .5,
  );

  @override
  String get about =>
      'Daniel 3, drawn as the text describes it, on the plain of Dura in '
      'the province of Babylon.\n\n'
      'The readings taken:\n'
      '• The image of gold is made after the dream of Daniel 2, Babylon '
      'the head of gold made the whole; worship of it on pain of death is '
      'the pattern of the image of the beast (Revelation 13:15).\n'
      '• The fourth in the fire is an angel, as Nebuchadnezzar says (3:28), '
      'not the Son of God before he was born.\n\n'
      'What moves: when the music sounds the gathering falls down, row by '
      'row, and the three stand; the three fall bound into the furnace and '
      'the flame slays the men who took them up; four walk loose in the '
      'fire while the eye stays; the three come forth to the king.\n\n'
      'Where Dura was is not known. The plain is drawn as the land about '
      'Babylon is, with a canal and date palms, and Babylon on the skyline, '
      'nearer than it may have been. The shape of the image and of the '
      'furnace are not described: see each part. Royal cubits of about '
      '52.5 cm give the scale.\n\n'
      'Tap a part to see what the text says, what it stands for, and what '
      'the text leaves open.';
}

final danielDuraModel = DanielDuraModel._();

// --- the land ---------------------------------------------------------------------

/// The plain, level silt, finer near the middle and reaching to Babylon on
/// the skyline.
void _plain(MeshBuilder b) {
  b.scoped(() {
    b
      ..ground = true
      ..tex = Tex.silt
      ..color = 0xFFDCCB9E;
    const reach = 3600.0, cell = 200.0;
    for (var x = -reach; x < reach; x += cell) {
      for (var z = -reach; z < reach; z += cell) {
        final d = math.max((x + cell / 2).abs(), (z + cell / 2).abs());
        final n = d < 600 ? 16 : (d < 1400 ? 4 : 2);
        b.grid(
          V3(x, 0, z),
          const V3(0, 0, cell),
          const V3(cell, 0, 0),
          n,
          n,
          normal: V3.up,
        );
      }
    }
  });
}

/// A canal from the river running east and west across the plain to the
/// south, its banks green.
void _canal(MeshBuilder b) {
  b.scoped(() {
    b
      ..ground = true
      ..tex = Tex.solid;
    const step = 60.0;
    for (var x = -3600.0; x < 3600; x += step) {
      for (final (half, colour) in [
        (_canalHalf + 7, 0xFF8E9C5E),
        (_canalHalf, 0xFF4F7A86),
      ]) {
        b
          ..color = colour
          ..overlay = true
          ..quad(
            V3(x, 0, _canalZ - half),
            V3(x, 0, _canalZ + half),
            V3(x + step, 0, _canalZ + half),
            V3(x + step, 0, _canalZ - half),
            normal: V3.up,
          );
      }
    }
  });
}

/// Date palms along the canal's banks, and groves about the plain.
void _palms(MeshBuilder b) {
  final r = math.Random(11);
  b.scoped(() {
    b.maxSegments = 6;
    for (var x = -1500.0; x < 1500; x += 22 + r.nextDouble() * 18) {
      for (final side in [-1.0, 1.0]) {
        if (r.nextDouble() < .25) continue;
        _palm(
          b,
          V3(x, 0, _canalZ + side * (_canalHalf + 5 + r.nextDouble() * 8)),
          r,
        );
      }
    }
    for (final grove in const [
      V3(-420, 0, 90),
      V3(380, 0, -380),
      V3(-260, 0, -520),
      V3(620, 0, 120),
    ]) {
      for (var k = 0; k < 26; k++) {
        final a = r.nextDouble() * math.pi * 2;
        final d = math.sqrt(r.nextDouble()) * 70;
        _palm(b, grove + V3(math.cos(a) * d, 0, math.sin(a) * d), r);
      }
    }
  });
}

void _palm(MeshBuilder b, V3 at, math.Random r) {
  final h = 22 + r.nextDouble() * 12;
  final lean = V3(r.nextDouble() - .5, 0, r.nextDouble() - .5) * 3;
  final top = at + V3(0, h, 0) + lean;
  b
    ..tex = Tex.wood
    ..color = 0xFF8A6E4C;
  b.cylinder(at - const V3(0, .5, 0), top, .7, r2: .5, segments: 6);
  b
    ..tex = Tex.solid
    ..color = r.nextBool() ? 0xFF5F7E3A : 0xFF6B8640;
  for (var k = 0; k < 9; k++) {
    final a = k / 9 * math.pi * 2 + r.nextDouble() * .3;
    final tip =
        top + V3(math.cos(a) * 9, -4 + r.nextDouble() * 2, math.sin(a) * 9);
    final mid = (top + tip) * .5 + const V3(0, 1.6, 0);
    final side = V3(-math.sin(a), 0, math.cos(a)) * 1.6;
    b.tri(top, mid + side, mid - side);
    b.tri(top, mid - side, mid + side);
    b.tri(mid + side, tip, mid - side);
    b.tri(mid - side, tip, mid + side);
  }
}

/// Babylon on the skyline: its walls with their towers, and the stepped
/// temple tower rising within.
void _babylon(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 8;
    const half = 700.0, high = 30.0, thick = 16.0;
    final c = babylonAt;
    b.color = 0xFFC9AE80;
    for (final (from, to) in [
      (V3(-half, 0, -half), V3(half, 0, -half + thick)),
      (V3(half - thick, 0, -half), V3(half, 0, half)),
      (V3(-half, 0, half - thick), V3(half, 0, half)),
      (V3(-half, 0, -half), V3(-half + thick, 0, half)),
    ]) {
      b.box(c + from, c + to + const V3(0, high, 0), cell: 400);
      // Towers along it.
      final n = ((to - from).length / 70).round();
      for (var k = 0; k <= n; k++) {
        final at = c + from + (to - from) * (k / n);
        b.box(
          at - const V3(12, 0, 12),
          at + const V3(12, high + 12, 12),
          cell: 60,
        );
      }
    }
    // The temple tower: seven stages.
    b.color = 0xFFB89868;
    var side = 170.0, y = 0.0;
    for (var k = 0; k < 7; k++) {
      final h = k == 0 ? 60.0 : 22.0;
      b.box(
        c + V3(-side / 2, y, -side / 2),
        c + V3(side / 2, y + h, side / 2),
        cell: 200,
      );
      y += h;
      side *= k == 0 ? .7 : .8;
    }
    b.color = 0xFF3F5E9A;
    b.box(
      c + V3(-side / 2, y, -side / 2),
      c + V3(side / 2, y + 12, side / 2),
      cell: 60,
    );
  });
}

// --- the image --------------------------------------------------------------------

abstract final class _Gold {
  static const bright = 0xFFE8BD4E;
  static const deep = 0xFFB4862B;
}

/// The image of gold, sixty cubits high and six broad: a robed figure with
/// its hands clasped before it, on a pedestal, facing east.
void _goldImage(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 20;
    const w = duraImageBreadth / 2;
    // The pedestal, stepped at its foot and its head.
    b.color = _Gold.deep;
    b.box(const V3(-w - 1.4, 0, -w - 1.4), const V3(w + 1.4, 1.6, w + 1.4));
    b.color = _Gold.bright;
    b.box(const V3(-w, 1.6, -w), const V3(w, _pedestal - 1.2, w));
    b.color = _Gold.deep;
    b.box(const V3(-w, _pedestal - 1.2, -w), const V3(w, _pedestal, w));

    const y0 = _pedestal;
    b.color = _Gold.bright;
    // The robe, to the shoulders.
    b.cylinder(
      const V3(0, y0, 0),
      const V3(0, y0 + 24, 0),
      2.75,
      r2: 2.3,
      segments: 20,
    );
    b.cylinder(
      const V3(0, y0 + 24, 0),
      const V3(0, y0 + 29.5, 0),
      2.3,
      r2: 2.55,
      segments: 20,
    );
    b.color = _Gold.deep;
    b.cylinder(
      const V3(0, y0 + 17.5, 0),
      const V3(0, y0 + 18.6, 0),
      2.52,
      segments: 20,
    );
    // The arms, bent to the hands clasped before the breast.
    b.color = _Gold.bright;
    for (final z in [-1.0, 1.0]) {
      b.tube(
        [
          V3(0, y0 + 29, z * 2.45),
          V3(.5, y0 + 23.5, z * 2.6),
          V3(2.6, y0 + 21.5, z * .6),
        ],
        .55,
        segments: 8,
      );
    }
    b.sphere(const V3(2.75, y0 + 21.6, 0), .9, segments: 10);
    // The neck, the head and the beard, and a tall crown.
    b.cylinder(
      const V3(0, y0 + 29.4, 0),
      const V3(0, y0 + 31, 0),
      .85,
      segments: 12,
    );
    b.sphere(const V3(0, y0 + 32.4, 0), 1.65, segments: 14);
    b.color = _Gold.deep;
    b.sphere(const V3(.85, y0 + 31.1, 0), 1.2, segments: 10, squash: 1.4);
    b.cylinder(
      const V3(0, y0 + 33.4, 0),
      const V3(0, duraImageHeight, 0),
      1.55,
      r2: 1.7,
      segments: 14,
    );
  });
}

// --- the people -------------------------------------------------------------------

/// Robes for the rulers, finer than the people's: madder, blue and white.
const _rulers = [0xFF8C2F2A, 0xFF34507E, 0xFFE2DAC6, 0xFF6B3D6E, 0xFF9C6A2E];

/// Where a figure of the gathering stands: row [r] back from the front,
/// file [f] from north to south.
V3 _inRow(int r, int f) =>
    V3(_frontX + r * _rowGap, 0, (f - (_perRow - 1) / 2) * _fileGap);

/// The gathering in rows before the image, facing west to it; the three in
/// the front row, who do not fall down.
void _gathering(MeshBuilder b, {required int gathered, required int three}) {
  final rnd = math.Random(5);
  for (var r = 0; r < _rows; r++) {
    for (var f = 0; f < _perRow; f++) {
      final isThree = r == 0 && _threeFiles.contains(f);
      final ruler = r < 3;
      b.scoped(() {
        b
          ..part = isThree ? three : gathered
          ..motion = isThree ? 0 : DanielDuraModel._row(r)
          ..origin = _inRow(r, f) + V3(rnd.nextDouble() * .4, 0, 0)
          ..yaw = math.pi;
        figure(
          b,
          robe: isThree
              ? const [0xFF6E5A48, 0xFF7C4F3A, 0xFF8C6A4A][f % 3]
              : ruler
              ? _rulers[rnd.nextInt(_rulers.length)]
              : FigureColor.robes[rnd.nextInt(FigureColor.robes.length)],
          cloth: FigureColor.cloths[rnd.nextInt(FigureColor.cloths.length)],
          staff: ruler && !isThree && rnd.nextDouble() < .3,
        );
      });
    }
  }
}

/// At the furnace: the three bound on its roof with the mighty men behind
/// them; the four walking within; the three come forth; the king and his
/// counsellors before the mouth.
void _atTheFurnace(MeshBuilder b, int Function(String) p) {
  void man(
    V3 at,
    double yaw, {
    required int part,
    int motion = 0,
    int robe = 0xFF6E5A48,
    int cloth = 0xFFD9CFBA,
    bool bound = false,
    bool shining = false,
  }) {
    b.scoped(() {
      b
        ..part = part
        ..motion = motion
        ..origin = at
        ..yaw = yaw
        ..emissive = shining;
      figure(b, robe: robe, cloth: cloth);
      if (bound) {
        // The cords about the arms and the knees.
        b
          ..tex = Tex.solid
          ..color = 0xFF4A3A28;
        for (final y in [1.75, 2.2, .8]) {
          b.cylinder(V3(0, y, 0), V3(0, y + .12, 0), .5, segments: 8);
        }
      }
    });
  }

  const threeRobes = [0xFF6E5A48, 0xFF7C4F3A, 0xFF8C6A4A];
  const hats = [0xFFBFAF92, 0xFFCFC0A4, 0xFFD9CFBA];
  for (var k = 0; k < 3; k++) {
    final z = furnaceAt.z + _onRoof[k];
    man(
      V3(_boundX, _roof, z),
      0,
      part: p('bound'),
      motion: DanielDuraModel._bound(k),
      robe: threeRobes[k],
      cloth: hats[k],
      bound: true,
    );
    man(
      V3(_mightyX, _roof, z),
      0,
      part: p('mighty'),
      motion: DanielDuraModel._mighty,
      robe: 0xFF7A3B2C,
      cloth: 0xFF8E8778,
    );
  }
  // The four, walking round the middle: each faces the way it goes.
  for (var k = 0; k < 4; k++) {
    final a = math.pi / 2 + k * math.pi / 2;
    final at = furnaceAt + V3(math.cos(a), 0, math.sin(a)) * _walkRadius;
    final fourth = k == 3;
    man(
      at,
      a + math.pi / 2,
      part: p(fourth ? 'fourthInFire' : 'inFire'),
      motion: DanielDuraModel._walk,
      robe: fourth ? FigureColor.snow : threeRobes[k],
      cloth: fourth ? FigureColor.snow : hats[k],
      shining: fourth,
    );
  }
  // Come forth, standing before the king.
  for (var k = 0; k < 3; k++) {
    man(
      V3(furnaceAt.x + (k - 1) * 1.4, 0, _forthZ),
      math.pi / 2,
      part: p('comeForth'),
      motion: DanielDuraModel._forth,
      robe: threeRobes[k],
      cloth: hats[k],
    );
  }
  // The king, facing the mouth, his counsellors about him.
  final toMouth = math.atan2(
    furnaceAt.z + _outer - kingAt.z,
    furnaceAt.x - kingAt.x,
  );
  b.scoped(() {
    b
      ..part = p('king')
      ..origin = kingAt
      ..yaw = toMouth;
    figure(b, robe: 0xFF2E3F78, cloth: 0xFFE2DAC6, staff: true);
    b
      ..tex = Tex.solid
      ..color = _Gold.bright
      ..cylinder(const V3(0, 3.0, 0), const V3(0, 3.35, 0), .17, r2: .2);
  });
  final rnd = math.Random(9);
  for (final (dx, dz) in const [
    (-2.4, 1.6),
    (-1.0, 2.6),
    (-3.2, -.4),
    (.6, 3.0),
    (-2.6, 3.4),
    (-4.2, 1.8),
  ]) {
    man(
      kingAt + V3(dx, 0, dz),
      toMouth + (rnd.nextDouble() - .5) * .4,
      part: p('king'),
      robe: _rulers[rnd.nextInt(_rulers.length)],
      cloth: FigureColor.cloths[rnd.nextInt(FigureColor.cloths.length)],
    );
  }
}

// --- the furnace ------------------------------------------------------------------

/// The furnace: a round kiln of burnt brick, a door at its foot on the
/// south and an opening above, a ramp up its west side; the fire within
/// it, and the flame out of the opening, heated seven times.
void _furnace(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.rock
      ..maxSegments = 8;
    const c = furnaceAt;
    const sides = 28, bands = 5;
    const brick = 0xFF9A5A3A, within = 0xFF4A2418;
    // The wall, in bands so it sorts against what is within; the door
    // left open.
    for (var i = 0; i < sides; i++) {
      final a0 = i / sides * math.pi * 2, a1 = (i + 1) / sides * math.pi * 2;
      final d0 = V3(math.cos(a0), 0, math.sin(a0));
      final d1 = V3(math.cos(a1), 0, math.sin(a1));
      final mid = (d0 + d1).unit;
      final inDoor = mid.z > 0 && (mid.x * _outer).abs() < _mouthHalf;
      for (var j = 0; j < bands; j++) {
        final y0 = _wall * j / bands, y1 = _wall * (j + 1) / bands;
        if (inDoor && y1 <= _mouthHigh) continue;
        final lo = inDoor ? math.max(y0, _mouthHigh) : y0;
        b
          ..color = brick
          ..quad(
            c + d0 * _outer + V3(0, lo, 0),
            c + d0 * _outer + V3(0, y1, 0),
            c + d1 * _outer + V3(0, y1, 0),
            c + d1 * _outer + V3(0, lo, 0),
            normal: mid,
          )
          ..color = within
          ..quad(
            c + d1 * _inner + V3(0, lo, 0),
            c + d1 * _inner + V3(0, y1, 0),
            c + d0 * _inner + V3(0, y1, 0),
            c + d0 * _inner + V3(0, lo, 0),
            normal: -mid,
          );
      }
      if (inDoor) {
        // The lintel's underside and the jambs.
        b
          ..color = within
          ..quad(
            c + d0 * _outer + const V3(0, _mouthHigh, 0),
            c + d1 * _outer + const V3(0, _mouthHigh, 0),
            c + d1 * _inner + const V3(0, _mouthHigh, 0),
            c + d0 * _inner + const V3(0, _mouthHigh, 0),
            normal: -V3.up,
          );
      }
      // The roof, rising a little from the wall to the opening.
      b
        ..color = 0xFF8A5034
        ..quad(
          c + d0 * _outer + const V3(0, _wall, 0),
          c + d0 * _opening + const V3(0, _roof, 0),
          c + d1 * _opening + const V3(0, _roof, 0),
          c + d1 * _outer + const V3(0, _wall, 0),
          normal: V3.up,
        )
        ..color = within
        ..quad(
          c + d1 * _inner + const V3(0, _wall - .8, 0),
          c + d1 * _opening + const V3(0, _roof - .8, 0),
          c + d0 * _opening + const V3(0, _roof - .8, 0),
          c + d0 * _inner + const V3(0, _wall - .8, 0),
          normal: -V3.up,
        )
        ..color = 0xFF3A1A10
        ..quad(
          c + d0 * _opening + const V3(0, _roof, 0),
          c + d0 * _opening + const V3(0, _roof - .8, 0),
          c + d1 * _opening + const V3(0, _roof - .8, 0),
          c + d1 * _opening + const V3(0, _roof, 0),
          normal: -mid,
        );
    }
    // The jambs of the door.
    for (final s in [-1.0, 1.0]) {
      final x = s * _mouthHalf;
      final zo = math.sqrt(_outer * _outer - x * x);
      final zi = math.sqrt(_inner * _inner - x * x);
      b
        ..color = within
        ..quad(
          c + V3(x, 0, zi),
          c + V3(x, _mouthHigh, zi),
          c + V3(x, _mouthHigh, zo),
          c + V3(x, 0, zo),
          normal: V3(-s, 0, 0),
        );
    }
    // The ramp up the west side to the roof.
    b
      ..tex = Tex.silt
      ..color = 0xFFB89A72;
    const rampFoot = 96.0, rampHalf = 2.6;
    final top = c.x - _outer + .4;
    final n0 = V3(rampFoot, 0, c.z - rampHalf),
        n1 = V3(top, _roof, c.z - rampHalf);
    final s0 = V3(rampFoot, 0, c.z + rampHalf),
        s1 = V3(top, _roof, c.z + rampHalf);
    final slope = (n1 - n0).cross(s0 - n0).unit;
    b.quad(n0, n1, s1, s0, normal: slope.y < 0 ? -slope : slope);
    for (final (a, d, nrm) in [
      (n0, n1, const V3(0, 0, -1)),
      (s0, s1, const V3(0, 0, 1)),
    ]) {
      b.tri(a, d, V3(d.x, 0, d.z), normal: nrm);
    }
    // A landing on the roof where the ramp meets it.
    b.box(
      V3(top - .2, _wall, c.z - rampHalf),
      V3(c.x - _opening - .3, _roof, c.z + rampHalf),
    );
  });
  // The fire within, and the flame out of the opening.
  hearthFire(
    b,
    furnaceAt + const V3(0, .1, 0),
    halfX: _inner - .6,
    halfZ: _inner - .6,
    size: .9,
    count: 40,
  );
  final r = math.Random(4);
  for (var k = 0; k < 14; k++) {
    final a = k * 2.399963;
    final d = math.sqrt((k + .5) / 14) * (_opening - .6);
    flameTongue(
      b,
      furnaceAt + V3(math.cos(a) * d, _roof - 1, math.sin(a) * d),
      height: 12 + r.nextDouble() * 10 - d * 2,
      width: 1.4 + r.nextDouble() * .6,
      lean: V3(r.nextDouble() - .5, 0, r.nextDouble() - .5) * .3,
      sway: .1,
      phase: k.toDouble(),
    );
  }
}
