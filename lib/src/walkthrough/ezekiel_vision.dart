// Ezekiel's vision by the river Chebar (Ezekiel 1): the whirlwind out of
// the north, and in it the chariot of the cherubim (glory.dart), coming
// down to stand before Ezekiel on the far bank, with the throne and the
// likeness of a man upon it, and the bow round about. Each part carries
// what it stands for (ezekiel_vision_parts.dart).
//
// World axes, in cubits: x east, y up, z south. The chariot stands at the
// middle, facing south across the river toward Ezekiel; it comes from the
// north.

import 'dart:math' as math;

import 'ezekiel_vision_parts.dart';
import 'glory.dart';
import 'scene.dart';
import 'walk_model.dart';

enum EzekielVisionLayer implements WalkLayer {
  ground('Ground'),
  river('The river and the captives'),
  cloud('The cloud and the whirlwind'),
  chariot('The chariot'),

  /// The cloud by night, lit by the fire in it: shown in place of [cloud]
  /// by night, and hidden with it.
  fire('The fire in the cloud', menu: false);

  const EzekielVisionLayer(this.label, {this.menu = true});
  @override
  final String label;
  @override
  final bool menu;
  @override
  int get bit => 1 << index;
}

/// What moves: the chariot, each of its wheels turning as it comes, and
/// the whirlwind turning about it always: its upper part as one, and its
/// foot in [_sectors] sectors after these, numbered from [_footMotion].
enum EzekielVisionMotion {
  chariot,
  wheel0,
  wheel1,
  wheel2,
  wheel3,
  whirl;

  int get number => index + 1;
}

/// The river Chebar's middle and half its width, south of the chariot,
/// where Ezekiel stands over against it; it winds, and broadens and
/// narrows, as it goes ([_chebarMid], [_chebarHalf]).
const chebarZ = 24.0, chebarHalf = 5.0;

/// Where Ezekiel stands, on the south bank, looking north.
const ezekielAt = V3(0, 0, 34);

/// The chariot faces south: its own +x is the world's +z.
const chariotYaw = math.pi / 2;

/// Where the chariot comes from, before it stands: far to the north and
/// high, "lifted up from the earth" (Ezekiel 1:19).
const chariotFrom = V3(0, 70, -460);

/// Wheel [k]'s middle in the world, the chariot standing.
V3 wheelAt(int k) {
  final c = gloryWheelCentre(k);
  final cs = math.cos(chariotYaw), sn = math.sin(chariotYaw);
  return V3(c.x * cs - c.z * sn, c.y, c.x * sn + c.z * cs);
}

class EzekielVisionModel extends WalkModel {
  EzekielVisionModel._();

  @override
  String get id => 'ezekielVision';
  @override
  String get title => 'The vision of the glory';
  @override
  String get indexTitle => 'Ezekiel\'s vision of the glory';
  @override
  String get summary =>
      'The whirlwind out of the north, the four living creatures and their '
      'wheels, the firmament, and the likeness of a man upon the throne, '
      'with what each stands for.';
  @override
  List<WalkPart> get parts => ezekielVisionParts;
  @override
  List<WalkLayer> get layers => EzekielVisionLayer.values;
  @override
  double get extent => 700;
  @override
  double get ceiling => 300;

  /// The vision is seen by night, the fire and the brightness about it
  /// shining out of the dark.
  @override
  bool get night => true;

  @override
  late final List<WalkStation> stations = [
    const WalkStation(
      title: 'By the river Chebar',
      parts: ['chebar', 'ezekiel'],
      eye: V3(16, 3.4, 52),
      target: V3(0, 3, 8),
      intro:
          '"As I was among the captives by the river of Chebar, that the '
          'heavens were opened, and I saw visions of God" (Ezekiel 1:1).',
    ),
    const WalkStation(
      title: 'A whirlwind out of the north',
      parts: ['cloud'],
      eye: V3(9, 4.5, 40),
      target: V3(0, 21, -60),
      night: true,
      intro:
          '"And I looked, and, behold, a whirlwind came out of the north, a '
          'great cloud, and a fire infolding itself, and a brightness was '
          'about it" (Ezekiel 1:4).',
    ),
    const WalkStation(
      title: 'Four living creatures',
      parts: ['creatures'],
      eye: V3(9.6, 3.6, 12.0),
      target: V3(0.0, 2.8, 0.0),
      intro:
          '"Also out of the midst thereof came the likeness of four living '
          'creatures. And this was their appearance; they had the likeness '
          'of a man" (Ezekiel 1:5).',
    ),
    const WalkStation(
      title: 'Four faces',
      parts: ['faces'],
      eye: V3(0.64, 3.76, 4.88),
      target: V3(0.0, 3.52, 2.4),
      intro:
          '"They four had the face of a man, and the face of a lion, on the '
          'right side: and they four had the face of an ox on the left side; '
          'they four also had the face of an eagle" (Ezekiel 1:10).',
    ),
    const WalkStation(
      title: 'Their wings joined one to another',
      parts: ['wings'],
      eye: V3(-6.8, 6.0, 6.8),
      target: V3(0.0, 4.4, 0.0),
      intro:
          '"Their wings were stretched upward; two wings of every one were '
          'joined one to another, and two covered their bodies" (Ezekiel '
          '1:11).',
    ),
    const WalkStation(
      title: 'Coals of fire, and lightning',
      parts: ['fire'],
      eye: V3(0.0, 5.0, 1.36),
      target: V3(0.0, 1.0, 0.0),
      intro:
          '"Their appearance was like burning coals of fire, and like the '
          'appearance of lamps: it went up and down among the living '
          'creatures; and the fire was bright, and out of the fire went '
          'forth lightning" (Ezekiel 1:13).',
    ),
    WalkStation(
      title: 'A wheel upon the earth',
      parts: const ['wheels'],
      eye: wheelAt(0) + const V3(-5.2, 0.6, 5.6),
      target: wheelAt(0),
      intro:
          '"Behold one wheel upon the earth by the living creatures … and '
          'their appearance and their work was as it were a wheel in the '
          'middle of a wheel" (Ezekiel 1:15–16).',
    ),
    WalkStation(
      title: 'Their rings full of eyes',
      parts: const ['eyes'],
      eye: wheelAt(0) + const V3(-2.0, -0.4, 2.4),
      target: wheelAt(0) + const V3(0.0, -0.4, 0.0),
      intro:
          '"As for their rings, they were so high that they were dreadful; '
          'and their rings were full of eyes round about them four" (Ezekiel '
          '1:18).',
    ),
    const WalkStation(
      title: 'The firmament',
      parts: ['firmament'],
      eye: V3(9.6, 4.4, 11.2),
      target: V3(0.0, 5.6, 0.0),
      intro:
          '"And the likeness of the firmament upon the heads of the living '
          'creature was as the colour of the terrible crystal, stretched '
          'forth over their heads above" (Ezekiel 1:22).',
    ),
    const WalkStation(
      title: 'The likeness of a throne',
      parts: ['throne'],
      eye: V3(3.6, 9.6, 8.8),
      target: V3(0.0, 7.2, 0.0),
      intro:
          '"And above the firmament that was over their heads was the '
          'likeness of a throne, as the appearance of a sapphire stone" '
          '(Ezekiel 1:26).',
    ),
    const WalkStation(
      title: 'The appearance of a man',
      parts: ['man'],
      eye: V3(1.2, 8.8, 4.8),
      target: V3(0.0, 7.8, 0.0),
      intro:
          '"And upon the likeness of the throne was the likeness as the '
          'appearance of a man above upon it … as the colour of amber … and '
          'from the appearance of his loins even downward, I saw as it were '
          'the appearance of fire" (Ezekiel 1:26–27).',
    ),
    const WalkStation(
      title: 'As the bow in the cloud',
      parts: ['bow'],
      eye: V3(0, 4, 30),
      target: V3(0, 7.2, 0),
      intro:
          '"As the appearance of the bow that is in the cloud in the day of '
          'rain, so was the appearance of the brightness round about. This '
          'was the appearance of the likeness of the glory of Yahweh" '
          '(Ezekiel 1:28).',
    ),
    const WalkStation(
      title: 'I fell upon my face',
      parts: ['man', 'bow'],
      eye: V3(.5, .9, 32.5),
      target: V3(0, 6.8, 0),
      intro:
          '"And when I saw it, I fell upon my face, and I heard a voice of '
          'one that spake" (Ezekiel 1:28).',
    ),
  ];

  /// The chariot comes down out of the north and stands, its wheels
  /// turning as it comes and still when it stands: "when those went,
  /// these went; and when those stood, these stood" (Ezekiel 1:21).
  /// The whirlwind comes with it and never stands, turning about it.
  @override
  List<WalkMotion> get motions => [
    const WalkMotion(
      plays: {'A whirlwind out of the north': 1},
      pivot: V3.zero,
      pose: _coming,
    ),
    for (var k = 0; k < 4; k++)
      WalkMotion(
        plays: const {'A whirlwind out of the north': 1},
        pivot: wheelAt(k),
        pose: _rolling,
      ),
    WalkMotion(
      plays: const {'A whirlwind out of the north': 1},
      pivot: V3.zero,
      pose: _whirling,
      ever: (p, clock) => Pose(offset: p.offset, yaw: _turned(p, clock)),
    ),
    for (var k = 0; k < _sectors; k++)
      WalkMotion(
        plays: const {'A whirlwind out of the north': 1},
        pivot: _sectorPivot(k),
        pose: _whirling,
        ever: (p, clock) => _sectorPose(k, p, clock),
      ),
  ];

  @override
  Mesh buildMesh() {
    final b = MeshBuilder();
    int p(String id) => partIndex(id);

    // The ground first, then the river on it.
    b.scoped(() {
      b
        ..ground = true
        ..layer = EzekielVisionLayer.ground.index
        ..tex = Tex.silt
        ..color = 0xFFD6C595;
      for (var x = -700.0; x < 700; x += 100) {
        for (var z = -700.0; z < 700; z += 100) {
          final near = x.abs() < 200 && z.abs() < 200;
          // The river runs through the north half of one row, which is
          // laid with its bed ([_chebarBed]).
          final river = z == 0;
          b.grid(
            V3(x, 0, river ? _bedSouth : z),
            V3(0, 0, river ? 100 - _bedSouth : 100),
            const V3(100, 0, 0),
            (near ? 8 : 3) ~/ (river ? 2 : 1),
            near ? 8 : 3,
            normal: V3.up,
          );
        }
      }
      _chebarBed(b);
    });
    b.scoped(() {
      b
        ..layer = EzekielVisionLayer.river.index
        ..part = p('chebar');
      _chebar(b);
    });
    b.scoped(() {
      b
        ..layer = EzekielVisionLayer.river.index
        ..part = p('ezekiel');
      _captives(b);
    });

    // The chariot, built standing; it moves as a whole, and its wheels
    // turn as they go.
    // The cloud by day and by night, each with its bands of wind; each
    // piece of it turns in the motion [_windMotion] gives it.
    for (final (layer, night) in [
      (EzekielVisionLayer.cloud, false),
      (EzekielVisionLayer.fire, true),
    ]) {
      b.scoped(() {
        b
          ..layer = layer.index
          ..part = p('cloud')
          ..motion = EzekielVisionMotion.whirl.number;
        night ? _fire(b) : _cloud(b);
      });
      b.scoped(() {
        b
          ..layer = layer.index
          ..part = p('cloud')
          ..motion = EzekielVisionMotion.whirl.number;
        _whirl(b, night: night);
      });
    }
    b.scoped(() {
      b
        ..layer = EzekielVisionLayer.chariot.index
        ..motion = EzekielVisionMotion.chariot.number
        ..yaw = chariotYaw;
      gloryChariot(
        b,
        parts: GloryParts(
          creatures: p('creatures'),
          faces: p('faces'),
          wings: p('wings'),
          fire: p('fire'),
          wheels: p('wheels'),
          eyes: p('eyes'),
          firmament: p('firmament'),
          throne: p('throne'),
          man: p('man'),
          bow: p('bow'),
        ),
        wheelMotions: [
          EzekielVisionMotion.wheel0.number,
          EzekielVisionMotion.wheel1.number,
          EzekielVisionMotion.wheel2.number,
          EzekielVisionMotion.wheel3.number,
        ],
      );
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
    // The cloud by day; by night, the fire in it.
    hiddenLayers:
        hidden |
        (hidden & EzekielVisionLayer.cloud.bit != 0
            ? EzekielVisionLayer.fire.bit
            : night
            ? EzekielVisionLayer.cloud.bit
            : EzekielVisionLayer.fire.bit),
    highlightPart: highlightPart,
    dark: night,
    // The fire in the cloud, which stands about the chariot and lights it
    // from every side: "a fire infolding itself, and a brightness was
    // about it" (Ezekiel 1:4).
    glow: night && hidden & EzekielVisionLayer.chariot.bit == 0
        ? const V3(0, 16, 0)
        : null,
    glowAcross: 44,
    fogStart: 300,
    fogRange: 2500,
    fogMost: .4,
  );

  @override
  List<String> itemParts(String part) => switch (part) {
    'creatures' || 'faces' || 'wings' => ['creatures', 'faces', 'wings'],
    'wheels' || 'eyes' => ['wheels', 'eyes'],
    'throne' || 'man' || 'bow' => ['throne', 'man', 'bow'],
    _ => [part],
  };

  @override
  String get about =>
      'The vision Ezekiel saw by the river Chebar in the land of the '
      'Chaldeans, in the fifth year of Jehoiachin\'s captivity (Ezekiel '
      '1), drawn as he describes it, with what each part stands for.\n\n'
      'The readings taken:\n'
      '• In Ezekiel\'s day the glory of Yahweh comes out of the north, the '
      'way Babylon came, to judge Jerusalem; it leaves the temple and the '
      'city before they fall (10:18–19; 11:22–23).\n'
      '• In the age to come, as John Thomas read it, the vision is "the '
      'Messiah upon his throne, surrounded by his saints": the living '
      'creatures and their wheels the saints glorified, the chariot of the '
      'cherubim; the four faces the standards of the four camps of Israel; '
      'the eyes the multitude of the saints; the man upon the throne the '
      'Lord Jesus; the bow the covenant.\n\n'
      'Daniel saw the same throne upon its wheels with another focus, '
      'its throne like the fiery flame and its wheels as burning fire '
      '(Daniel 7:9); each is drawn as its prophet describes it.\n\n'
      'Those seen in the vision are of a man\'s size, as the Lord Jesus '
      'was and as the angels were who were taken for men: the man upon the '
      'throne is life-size, the living creatures four cubits high, and the '
      'wheels higher than they, some four and a half cubits across. Royal '
      'cubits of about 52.5 cm give the scale.\n\n'
      'After John Thomas, Elpis Israel ch. 5 and Eureka vol. 2 ch. 4.\n\n'
      'Tap a part to see what the text says, what it stands for, and what '
      'the text leaves open.';
}

final ezekielVisionModel = EzekielVisionModel._();

/// How far along the chariot's coming is, [t] seconds on, 0 to 1: swift
/// at first, slowing as it comes down to stand.
const _comeFor = 9.0;
double _come(double t) {
  final u = (t / _comeFor).clamp(0.0, 1.0);
  return 1 - (1 - u) * (1 - u) * (1 - u);
}

Pose _coming(double t) {
  if (t >= _comeFor) return Pose.rest;
  return Pose(offset: chariotFrom * (1 - _come(t)));
}

/// The bands of wind come with the chariot, turning about it east by
/// north twice over as it comes, and slowing as it stands.
Pose _whirling(double t) {
  if (t >= _comeFor) return Pose.rest;
  final left = 1 - _come(t);
  return Pose(offset: chariotFrom * left, yaw: math.pi * 4 * left);
}

/// A wheel goes with the chariot and turns as it rolls on toward the
/// south: by the ground it covers over its radius.
Pose _rolling(double t) {
  if (t >= _comeFor) return Pose.rest;
  final left = 1 - _come(t);
  return Pose(
    offset: chariotFrom * left,
    pitch: -chariotFrom.z.abs() * left / (gloryWheelRadius * gloryScale),
  );
}

/// The river's middle at [x] along it, and half its breadth there: it
/// winds across the plain, broadening and narrowing as it goes, and is as
/// [chebarZ] and [chebarHalf] have it over against Ezekiel.
double _chebarMid(double x) =>
    chebarZ +
    math.sin(x / 160) * 4 +
    math.sin(x / 37) * 1.3 +
    math.sin(x / 13) * .4;
double _chebarHalf(double x) =>
    chebarHalf * (1 + .16 * math.sin(x / 53) + .08 * math.sin(x / 17));

/// How broad the bank is at [x], from its top down to the water's edge,
/// on the south side or the north.
double _bankBreadth(double x, bool south) =>
    3.4 + 1.1 * math.sin(x / 29 + (south ? 1.3 : 4.1));

/// The water lies so far below the plain, and is so deep in midstream.
const _waterBelow = .6, _chebarDeep = 2.4;

/// How far [x], [z] is from the water's edge: less than nothing in the
/// river.
double _fromWater(double x, double z) =>
    (z - _chebarMid(x)).abs() - _chebarHalf(x);

/// The lie of the land by the river: the plain, the bank falling to the
/// water's edge, a little uneven, and the bed deepening to midstream.
double _chebarLand(double x, double z) {
  final s = _fromWater(x, z);
  final bank = _bankBreadth(x, z > _chebarMid(x));
  if (s >= bank) return 0;
  if (s >= 0) {
    final u = 1 - s / bank;
    return -_waterBelow * math.pow(u, 1.5) +
        .05 * math.sin(x * 1.7 + z * .9) * u * (1 - u) * 4;
  }
  final u = 1 + s / _chebarHalf(x);
  return -_waterBelow - _chebarDeep * (1 - u * u);
}

/// The row of the ground the river runs through is laid with its bed from
/// its north edge to [_bedSouth], cut finest near Ezekiel and coarser
/// beyond: the size of its cells out to each distance along the river.
const _bedSouth = 50.0;
const _bedCuts = [(150.0, 1.25), (350.0, 3.125), (700.0, 6.25)];

/// The ground's texture is laid once in so many cubits, as its tiles
/// about the chariot have it.
const _siltCell = 12.5;

/// The lie of the land at a corner of the bed's mesh: as [_chebarLand],
/// but where the fine mesh meets the coarse, on the line between the
/// coarse corners, so no gap opens between them.
double _bedHeight(double x, double z) {
  for (var k = 0; k + 1 < _bedCuts.length; k++) {
    if (x.abs() != _bedCuts[k].$1) continue;
    final coarse = _bedCuts[k + 1].$2;
    final z0 = (z / coarse).floorToDouble() * coarse;
    final t = (z - z0) / coarse;
    if (t == 0) break;
    return _chebarLand(x, z0) * (1 - t) + _chebarLand(x, z0 + coarse) * t;
  }
  return _chebarLand(x, z);
}

int _mix(int a, int b, double t) {
  t = t.clamp(0.0, 1.0);
  int ch(int shift) =>
      (((a >> shift) & 0xFF) * (1 - t) + ((b >> shift) & 0xFF) * t).round();
  return ch(24) << 24 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// Every cell of the bed's mesh, and of the water's over it: its corner
/// least in x and z, and how far across it is.
Iterable<(double, double, double)> _bedCells() sync* {
  var from = 0.0;
  for (final (to, step) in _bedCuts) {
    for (final side in [-1, 1]) {
      for (var x = from; x < to; x += step) {
        for (var z = 0.0; z < _bedSouth; z += step) {
          yield (side < 0 ? -x - step : x, z, step);
        }
      }
    }
    from = to;
  }
}

/// The ground the river runs through: the silt of the plain, greener
/// toward the river, where it is watered; the bank, wet earth at the
/// water's edge; and the bed under the water.
void _chebarBed(MeshBuilder b) {
  const silt = 0xFFD6C595, green = 0xFF96A468, lush = 0xFF7C9452;
  const wet = 0xFF7C7250, deep = 0xFF5E5844;
  // The same number, 0 to 1, for the same cell every time.
  double chance(double x, double z) {
    final v = math.sin(x * 12.9898 + z * 78.233) * 43758.5453;
    return v - v.floorToDouble();
  }

  for (final (x, z, step) in _bedCells()) {
    final x1 = x + step, z1 = z + step;
    final fx = (x / _siltCell - (x / _siltCell).floorToDouble());
    final fz = (z / _siltCell - (z / _siltCell).floorToDouble());
    final d = step / _siltCell;
    V3 at(double x, double z) => V3(x, _bedHeight(x, z), z);
    // A cell is of one colour, taken at its middle.
    final mx = x + step / 2, mz = z + step / 2;
    final s = _fromWater(mx, mz);
    final bank = _bankBreadth(mx, mz > _chebarMid(mx));
    // How far the green reaches from the bank's top: uneven.
    final reach = 8 + 3 * math.sin(mx / 11 + mz / 7) + 2 * math.sin(mx / 3.1);
    // Earth on the bank, where the silt is never dry enough to crack; its
    // edge ragged.
    final earth = s < bank + (chance(x, z) - .5) * 1.5;
    final colour = s < 0
        ? _mix(wet, deep, -s / _chebarHalf(mx) * 1.4)
        : s < bank
        ? _mix(wet, lush, s / bank * 1.3)
        : _mix(green, silt, (s - bank) / reach);
    // Earth is a little darker than silt: made up, so the one gives way to
    // the other unseen.
    int lifted(int c) {
      int ch(int shift, double by) =>
          (((c >> shift) & 0xFF) * by).round().clamp(0, 255);
      return 0xFF000000 | ch(16, 1.05) << 16 | ch(8, 1.12) << 8 | ch(0, 1.13);
    }

    void tri(double ax, double az, double bx, double bz, double cx, double cz) {
      b
        ..color = earth ? lifted(colour) : colour
        ..tex = earth ? Tex.earth : Tex.silt;
      (double, double) uv(double px, double pz) =>
          (fz + (pz - z) / _siltCell, fx + (px - x) / _siltCell);
      b.tri(
        at(ax, az),
        at(bx, bz),
        at(cx, cz),
        ua: uv(ax, az),
        ub: uv(bx, bz),
        uc: uv(cx, cz),
      );
    }

    assert(fx + d <= 1.0001 && fz + d <= 1.0001);
    tri(x, z, x, z1, x1, z1);
    tri(x, z, x1, z1, x1, z);
  }
}

/// The river Chebar, a canal across the plain: its water, clear at the
/// edge and deepening to midstream, and the reeds and rushes that stand
/// along it. Its banks and bed are of the ground ([_chebarBed]).
void _chebar(MeshBuilder b) {
  // The water, every piece of it cut off at the water's edge.
  b.scoped(() {
    b
      ..ground = true
      ..color = 0xD03C6A66;
    for (final (x, z, step) in _bedCells()) {
      final x1 = x + step, z1 = z + step;
      (V3, double) at(double x, double z) =>
          (V3(x, -_waterBelow, z), -_waterBelow - _bedHeight(x, z));
      final a = at(x, z), c = at(x, z1), d = at(x1, z1), e = at(x1, z);
      for (final corners in [
        [a, c, d],
        [a, d, e],
      ]) {
        if (corners.every((p) => p.$2 <= 0)) continue;
        // What of the piece lies over water: cut along where its depth
        // comes to nothing.
        final kept = <(V3, double)>[];
        for (var k = 0; k < 3; k++) {
          final p = corners[k], q = corners[(k + 1) % 3];
          if (p.$2 > 0) kept.add(p);
          if ((p.$2 > 0) != (q.$2 > 0)) {
            final t = p.$2 / (p.$2 - q.$2);
            kept.add((lerp3(p.$1, q.$1, t), 0));
          }
        }
        for (var k = 1; k + 1 < kept.length; k++) {
          b.water(
            kept[0].$1,
            kept[k].$1,
            kept[k + 1].$1,
            kept[0].$2,
            kept[k].$2,
            kept[k + 1].$2,
          );
        }
      }
    }
  });
  // Reeds and rushes in stands along the water's edge, some in the water
  // and some on the bank; none in the way of Ezekiel's sight across it.
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 4;
    final r = math.Random(7);
    for (var k = 0; k < 150; k++) {
      final cx = -150 + r.nextDouble() * 300;
      final south = r.nextBool();
      final off = -.9 + r.nextDouble() * 1.7;
      final stems = 4 + r.nextInt(7);
      final tall = 1.6 + r.nextDouble() * 1.8;
      if (cx.abs() < 8) continue;
      for (var j = 0; j < stems; j++) {
        final x = cx + (r.nextDouble() - .5) * 1.6;
        final z =
            _chebarMid(x) +
            (south ? 1 : -1) *
                (_chebarHalf(x) + off + (r.nextDouble() - .5) * .9);
        final foot = V3(x, _chebarLand(x, z) - .05, z);
        final h = tall * (.6 + r.nextDouble() * .5);
        final lean = V3(r.nextDouble() - .5, 0, r.nextDouble() - .5) * .35;
        final knee = foot + V3.up * (h * .55) + lean * (h * .3);
        final tip = foot + V3.up * h + lean * h;
        final hue = r.nextDouble();
        b
          ..color = _mix(0xFF5E7A3A, 0xFF8A9A4E, hue)
          ..cylinder(foot, knee, .05, r2: .035, segments: 3)
          ..color = _mix(0xFF7A9244, 0xFFA8A85A, hue)
          ..cylinder(knee, tip, .035, r2: .012, segments: 3);
        // A reed's plume, on the taller.
        if (h > 2.2 && r.nextDouble() < .5) {
          b
            ..color = 0xFFB89A62
            ..cylinder(
              tip,
              tip + (V3.up + lean) * .45,
              .06,
              r2: .02,
              segments: 3,
            );
        }
      }
    }
  });
}

/// Ezekiel on the south bank, looking north, and a few of the captives
/// behind him by their tents.
void _captives(MeshBuilder b) {
  b.scoped(() {
    b
      ..origin = ezekielAt
      ..yaw = -math.pi / 2;
    robedFigure(b, robe: 0xFFE8DCC0, hair: 0xFF3A2A1E, skin: 0xFFC08E68);
  });
  final r = math.Random(9);
  for (final (x, z) in [
    (-14.0, 50.0),
    (-9.0, 56.0),
    (8.0, 53.0),
    (15.0, 60.0),
    (-20.0, 64.0),
    (22.0, 48.0),
  ]) {
    b.scoped(() {
      b
        ..origin = V3(x, 0, z)
        ..yaw = -math.pi / 2 + (r.nextDouble() - .5) * 1.2;
      robedFigure(
        b,
        robe: [0xFF9A7A58, 0xFF7A6A5A, 0xFFB09070][r.nextInt(3)],
        hair: 0xFF2E2218,
        skin: 0xFFB8865E,
      );
    });
  }
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..doubleSided = true;
    for (final (x, z) in [
      (-30.0, 72.0),
      (-12.0, 78.0),
      (6.0, 74.0),
      (24.0, 80.0),
      (40.0, 70.0),
    ]) {
      final c = V3(x, 0, z);
      b.color = 0xFF5A4636;
      const w = 4.0, d = 3.0, h = 3.2;
      b
        ..tri(
          c + const V3(-w, 0, -d),
          c + const V3(0, h, -d),
          c + const V3(w, 0, -d),
        )
        ..tri(
          c + const V3(-w, 0, d),
          c + const V3(w, 0, d),
          c + const V3(0, h, d),
        )
        ..color = 0xFF4A382A
        ..quad(
          c + const V3(-w, 0, -d),
          c + const V3(-w, 0, d),
          c + const V3(0, h, d),
          c + const V3(0, h, -d),
        )
        ..quad(
          c + const V3(w, 0, -d),
          c + const V3(0, h, -d),
          c + const V3(0, h, d),
          c + const V3(w, 0, d),
        );
    }
  });
}

/// How high the pillar of the whirlwind stands over the chariot.
const _pillarTop = 58.0;

/// The pillar's radius at height [y]: wide enough at its foot to hold the
/// chariot, broadening as it rises, and spreading out at its head.
double _pillarRadius(double y) => 12 + y * .1 + math.max(0.0, y - 44) * .55;

/// The whirlwind turns about the chariot always, a turn in twelve
/// seconds, the way it turned as it came.
const _whirlSpin = -2 * math.pi / 12;

/// Its turn after [clock] seconds, over where [p] puts it.
double _turned(Pose p, double clock) =>
    (p.yaw + _whirlSpin * clock) % (math.pi * 2);

/// The whirlwind is open low on the south, toward the river, so the
/// chariot shows "out of the midst thereof" (Ezekiel 1:5). As it turns
/// the opening stays where it is: below [_openBelow] it is cut in
/// [_sectors] sectors about the chariot, each drawn in to nothing as it
/// turns through the opening and out again beyond it.
const _openBelow = 16.0, _sectors = 16;

/// The first sector's motion number, after [EzekielVisionMotion]'s.
final _footMotion = EzekielVisionMotion.values.length + 1;

double _sectorAngle(int k) => (k + .5) * math.pi * 2 / _sectors;

V3 _sectorPivot(int k) =>
    _around(_sectorAngle(k), _pillarRadius(_openBelow / 2), _openBelow / 2);

/// The motion of the piece of cloud at [at]: its sector, low down, or the
/// whirlwind's upper part.
int _windMotion(V3 at) {
  if (at.y >= _openBelow || at.x * at.x + at.z * at.z < 25) {
    return EzekielVisionMotion.whirl.number;
  }
  final a = math.atan2(at.z, at.x) % (math.pi * 2);
  return _footMotion + (a / (math.pi * 2) * _sectors).floor() % _sectors;
}

/// Sector [k] turned about the chariot with the rest, drawn in about its
/// middle while it passes the opening toward the river.
Pose _sectorPose(int k, Pose p, double clock) {
  final turn = _turned(p, clock);
  final c = _sectorPivot(k);
  final cs = math.cos(turn), sn = math.sin(turn);
  final off =
      (_sectorAngle(k) + turn - math.pi / 2 + math.pi) % (math.pi * 2) -
      math.pi;
  final u = ((off.abs() - 1.1) / .4).clamp(0.0, 1.0);
  return Pose(
    offset:
        p.offset + V3(c.x * cs - c.z * sn - c.x, 0, c.x * sn + c.z * cs - c.z),
    yaw: turn,
    scale: u * u * (3 - 2 * u),
  );
}

V3 _around(double a, double d, double y) =>
    V3(math.cos(a) * d, y, math.sin(a) * d);

/// The puffs of the great cloud: where each is, how big, and how thick
/// (an alpha). A whirlwind standing as a pillar about the chariot, as a
/// whirlwind looks from afar and as the cloud of the glory stood over the
/// tabernacle, wound about in arms of cloud that rise as they turn.
final List<(V3, double, int)> _cloudPuffs = () {
  final out = <(V3, double, int)>[];
  final r = math.Random(13);
  double jitter(double s) => (r.nextDouble() * 2 - 1) * s;
  void puff(double a, double d, double y, double size, int alpha) {
    out.add((_around(a, d, y), size, alpha));
  }

  // Three arms of cloud wound about the pillar, each rising as it turns.
  for (var y = 0.5; y < _pillarTop; y += 2.4) {
    final d = _pillarRadius(y);
    for (var arm = 0; arm < 3; arm++) {
      final a0 = arm * math.pi * 2 / 3 - y * .11;
      for (var k = 0; k < 3; k++) {
        puff(
          a0 + k * .32 + jitter(.08),
          d + jitter(1.2),
          y + jitter(.6),
          3.0 + y * .045 + r.nextDouble() * 1.2,
          0x6C,
        );
      }
    }
  }
  // Thinner cloud between the arms.
  for (var k = 0; k < 70; k++) {
    final y = r.nextDouble() * _pillarTop;
    puff(
      r.nextDouble() * math.pi * 2,
      _pillarRadius(y) - 1 + jitter(1.5),
      y,
      3.2 + r.nextDouble() * 1.5,
      0x48,
    );
  }
  // Over the chariot the pillar is filled, cloud throughout.
  for (var y = 21.0; y < _pillarTop - 2; y += 4.5) {
    final d = _pillarRadius(y) * .45;
    for (var k = 0; k < 4; k++) {
      puff(
        k * math.pi / 2 + y * .2,
        d,
        y + jitter(1),
        _pillarRadius(y) * .5,
        0x50,
      );
    }
  }
  // Its head spreading out, the great cloud.
  for (var k = 0; k < 22; k++) {
    final a = k / 22 * math.pi * 2 + jitter(.1);
    puff(
      a,
      _pillarRadius(_pillarTop) * (.55 + r.nextDouble() * .45),
      _pillarTop - 1 + jitter(2),
      5 + r.nextDouble() * 2,
      0x78,
    );
  }
  return out;
}();

/// The great cloud by day, grey at its foot and whiter as it rises, with
/// a brightness about it within, behind the chariot (Ezekiel 1:4).
void _cloud(MeshBuilder b) {
  b.scoped(() {
    for (final (at, size, alpha) in _cloudPuffs) {
      b.motion = _windMotion(at);
      final v = (0xDE + (at.y / _pillarTop).clamp(0.0, 1.0) * 0x1A).round();
      b
        ..color = alpha << 24 | v << 16 | v << 8 | (v + 6).clamp(0, 255)
        ..puff(at, size, segments: 14, squash: .58);
    }
    final r = math.Random(17);
    b
      ..emissive = true
      ..color = 0x40FFE2A0;
    for (var k = 0; k < 16; k++) {
      final y = 2 + r.nextDouble() * 30;
      final a = math.pi * (.95 + r.nextDouble() * 1.1);
      final at = _around(a, _pillarRadius(y) - 3.5, y);
      b
        ..motion = _windMotion(at)
        ..puff(at, 3 + r.nextDouble() * 1.5, segments: 10, squash: .7);
    }
  });
}

/// The great cloud by night, as the pillar of fire: the cloud dark, and
/// lit by the fire in it; the fire infolding itself burning along the arms
/// of the whirlwind as they wind up, and the heart of it over the chariot,
/// as the colour of amber out of the midst of the fire (Ezekiel 1:4).
void _fire(MeshBuilder b) {
  b.scoped(() {
    // The cloud, which the fire within lights: paler low, where the fire
    // is, and darker toward its head.
    for (final (at, size, alpha) in _cloudPuffs) {
      b.motion = _windMotion(at);
      final up = (at.y / _pillarTop).clamp(0.0, 1.0);
      b
        ..color = _mix(0xFFB89A84, 0xFF6E5E58, up) & 0xFFFFFF | alpha << 24
        ..puff(at, size, segments: 14, squash: .58);
    }
    b.emissive = true;
    // The fire infolding itself: burning along each arm as it winds up.
    final r = math.Random(23);
    for (var y = 1.0; y < 46; y += 1.6) {
      final d = _pillarRadius(y) - 1.2;
      for (var arm = 0; arm < 3; arm++) {
        final a = arm * math.pi * 2 / 3 - y * .11 + .3 + r.nextDouble() * .2;
        final hot = r.nextBool();
        final at = _around(a, d, y);
        b
          ..motion = _windMotion(at)
          ..color = hot ? 0xA6FFB23A : 0x8CFF6A1A
          ..puff(
            at,
            (hot ? 1.6 : 2.4) + r.nextDouble() * .9,
            segments: 10,
            squash: .55,
          );
      }
    }
    // The heart of it, over the chariot and behind it.
    for (var y = 18.0; y < 46; y += 3.2) {
      b
        ..motion = EzekielVisionMotion.whirl.number
        ..color = y < 30 ? 0xA6FFB23A : 0x80FF7A22
        ..puff(
          V3((r.nextDouble() - .5) * 3, y, (r.nextDouble() - .5) * 3),
          4.2 + r.nextDouble() * 1.6,
          segments: 12,
          squash: .8,
        );
    }
    for (var k = 0; k < 14; k++) {
      final y = 1.5 + r.nextDouble() * 16;
      final a = math.pi * (1.0 + r.nextDouble());
      final at = _around(a, _pillarRadius(y) - 3.5, y);
      b
        ..motion = _windMotion(at)
        ..color = 0x66FFA040
        ..puff(at, 3 + r.nextDouble() * 1.5, segments: 10, squash: .7);
    }
  });
}

/// The whirlwind's bands of wind, sweeping about the pillar and rising as
/// they go: cloud torn out long and thin, pale by day and lit by the fire
/// by night; they turn as the whirlwind comes.
void _whirl(MeshBuilder b, {required bool night}) {
  b.scoped(() {
    b.color = night ? 0x20C8A890 : 0x3CF2F4F8;
    final r = math.Random(5);
    for (var w = 0; w < 7; w++) {
      final y0 = 2.0 + w * 6.5 + r.nextDouble() * 2;
      final a0 = r.nextDouble() * math.pi * 2;
      const n = 30;
      final turn = math.pi * (1.1 + r.nextDouble() * .6);
      final rise = 7 + r.nextDouble() * 4;
      final width = 2.0 + r.nextDouble() * 1.0;
      for (var i = 0; i < n; i++) {
        final t = (i + .5) / n;
        final y = y0 + t * rise;
        final a = a0 - t * turn;
        final at = _around(a, _pillarRadius(y) + 3, y);
        // Thin at either end, fullest in the middle; and drawn out long
        // the way the wind goes.
        b
          ..motion = _windMotion(_around(a, _pillarRadius(y), y))
          ..puff(
            at,
            width * (.35 + .65 * math.sin(t * math.pi)) * (1 + y * .012) * .6,
            segments: 8,
            squash: .45,
            along: V3(math.sin(a), 0, -math.cos(a)),
            stretch: 5,
          );
      }
    }
  });
}
