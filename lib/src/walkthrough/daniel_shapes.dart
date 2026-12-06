// The shapes of Daniel's visions, shared by the places they are seen
// (daniel.dart and its sites): the beasts and the judgment of Daniel 7, the
// ram and the he-goat of Daniel 8, and the means of drawing them, each at
// its natural shape and drawn great.

import 'dart:math' as math;

import 'cherub.dart';
import 'fire.dart';
import 'glory.dart';
import 'scene.dart';

// --- shapes --------------------------------------------------------------------------

/// A body swept along its rings, each (centre, half-height, half-width),
/// the rings standing across the way the body runs and turned so their
/// width lies along [side]: a beast's trunk, a neck, a tail.
void sweep(
  MeshBuilder b,
  List<(V3, double, double)> rings, {
  int segments = 10,
  V3 side = const V3(0, 0, 1),
  bool caps = true,
}) {
  segments = math.min(segments, b.maxSegments);
  final n = rings.length;
  final frames = <(V3, V3, V3)>[];
  for (var k = 0; k < n; k++) {
    final a = rings[math.max(0, k - 1)].$1,
        c = rings[math.min(n - 1, k + 1)].$1;
    final d = (c - a).unit;
    var up = side.cross(d);
    if (up.length < 1e-6) up = d.perpendicular;
    up = up.unit;
    frames.add((d, up, d.cross(up).unit));
  }
  V3 at(int k, int i) {
    final t = i / segments * math.pi * 2;
    final (_, up, sd) = frames[k];
    final r = rings[k];
    return r.$1 + up * (math.cos(t) * r.$2) + sd * (math.sin(t) * r.$3);
  }

  V3 out(int k, double t) {
    final (_, up, sd) = frames[k];
    final r = rings[k];
    return (up * (math.cos(t) / math.max(r.$2, 1e-6)) +
            sd * (math.sin(t) / math.max(r.$3, 1e-6)))
        .unit;
  }

  for (var k = 0; k + 1 < n; k++) {
    for (var i = 0; i < segments; i++) {
      final t = (i + .5) / segments * math.pi * 2;
      b.quad(
        at(k, i),
        at(k, i + 1),
        at(k + 1, i + 1),
        at(k + 1, i),
        normal: (out(k, t) + out(k + 1, t)).unit,
      );
    }
  }
  if (!caps) return;
  final first = rings.first.$1, last = rings.last.$1;
  for (var i = 0; i < segments; i++) {
    b
      ..tri(first, at(0, i + 1), at(0, i), normal: -frames.first.$1)
      ..tri(last, at(n - 1, i), at(n - 1, i + 1), normal: frames.last.$1);
  }
}

/// Where a piece is laid from where it was shaped: turned by [angle] about
/// [axis] (a unit vector) through [pivot], then carried by [shift]. A beast
/// in a vision is built as the vision leaves it, each piece laid by its own
/// [Rigid], and moves from where it was shaped to there ([back]).
class Rigid {
  const Rigid({
    this.pivot = V3.zero,
    this.axis = const V3(0, 0, 1),
    this.angle = 0,
    this.shift = V3.zero,
  });

  static const none = Rigid();

  final V3 pivot, axis, shift;
  final double angle;

  /// [d] turned.
  V3 turn(V3 d) => turnAbout(d, axis, angle);

  /// [p] laid.
  V3 apply(V3 p) => turn(p - pivot) + pivot + shift;

  /// The same at [s] times the size.
  Rigid scaled(double s) =>
      Rigid(pivot: pivot * s, axis: axis, angle: angle, shift: shift * s);

  /// Where [pivot] is laid: the pivot of the piece's motion.
  V3 get laid => pivot + shift;

  /// The pose that carries what this laid [u] of the way from where it was
  /// shaped (0) to where it lies (1, the rest), moved besides by [also]
  /// and hidden below [sunkBelow].
  Pose back(double u, {V3 also = V3.zero, double? sunkBelow}) => Pose(
    axis: axis,
    angle: (u - 1) * angle,
    offset: shift * (u - 1) + also,
    sunkBelow: sunkBelow,
  );
}

/// [d] turned by [angle] about the unit [axis] (Rodrigues' formula).
V3 turnAbout(V3 d, V3 axis, double angle) {
  if (angle == 0) return d;
  final c = math.cos(angle), s = math.sin(angle);
  return d * c + axis.cross(d) * s + axis * (axis.dot(d) * (1 - c));
}

/// The turn that brings the direction [from] round to [to], about the line
/// square to both, through [pivot], with [shift].
Rigid turnFromTo(V3 from, V3 to, {V3 pivot = V3.zero, V3 shift = V3.zero}) {
  final a = from.unit, c = to.unit;
  var axis = a.cross(c);
  if (axis.length < 1e-9) axis = a.perpendicular;
  return Rigid(
    pivot: pivot,
    axis: axis.unit,
    angle: math.acos(a.dot(c).clamp(-1.0, 1.0)),
    shift: shift,
  );
}

/// Points, radii and rings at a scale, turned about the x axis by [roll]
/// (toward +z rising): a beast built at its natural size and drawn great.
/// Each point is first laid by [place], in the beast's natural size.
class Sc {
  Sc(this.b, this.s, {this.roll = 0});
  final MeshBuilder b;
  final double s, roll;
  Rigid place = Rigid.none;

  V3 v(V3 p) {
    final q = place.apply(p) * s;
    if (roll == 0) return q;
    final c = math.cos(roll), sn = math.sin(roll);
    return V3(q.x, q.y * c + q.z * sn, -q.y * sn + q.z * c);
  }

  V3 dir(V3 d) {
    d = place.turn(d);
    if (roll == 0) return d;
    final c = math.cos(roll), sn = math.sin(roll);
    return V3(d.x, d.y * c + d.z * sn, -d.y * sn + d.z * c);
  }

  void ball(V3 c, double r, {int seg = 10, double squash = 1}) =>
      b.sphere(v(c), r * s, segments: seg, squash: squash);

  void rod(V3 a, V3 c, double r, {double? r2, int seg = 8, bool caps = true}) =>
      b.cylinder(
        v(a),
        v(c),
        r * s,
        r2: r2 == null ? null : r2 * s,
        segments: seg,
        caps: caps,
        piece: 2.5 * s,
      );

  void body(
    List<(V3, double, double)> rings, {
    int seg = 12,
    V3 side = const V3(0, 0, 1),
    bool caps = true,
  }) => sweep(
    b,
    [for (final r in rings) (v(r.$1), r.$2 * s, r.$3 * s)],
    segments: seg,
    side: dir(side),
    caps: caps,
  );

  void upright(List<(V3, double, double)> rings, {int seg = 12}) => loft(b, [
    for (final r in rings) (v(r.$1), r.$2 * s, r.$3 * s),
  ], segments: seg);

  /// A horn from [root] along [points], tapering from [r] to a point.
  void horn(List<V3> points, double r, {int seg = 6}) {
    for (var i = 0; i + 1 < points.length; i++) {
      final t0 = i / (points.length - 1), t1 = (i + 1) / (points.length - 1);
      b.cylinder(
        v(points[i]),
        v(points[i + 1]),
        r * s * (1 - t0 * .92),
        r2: r * s * (1 - t1 * .92),
        segments: seg,
        caps: i == 0,
        piece: 2.5 * s,
      );
    }
  }

  void wing(
    V3 root,
    V3 span,
    V3 trail,
    double length,
    WingColors colors, {
    double cup = 0,
    double wrap = 0,
  }) => featheredWing(
    b,
    root: v(root),
    span: dir(span),
    trail: dir(trail),
    length: length * s,
    colors: colors,
    cup: cup,
    wrap: wrap,
  );
}

/// A leg from [hip] through [knee] to the ground at [foot], [r] thick at
/// the hip, with a paw or hoof of [paw] colour.
void beastLeg(
  Sc s,
  V3 hip,
  V3 knee,
  V3 foot,
  double r, {
  int? paw,
  double pawR = 1.15,
  bool hoof = false,
}) {
  s
    ..ball(hip, r, seg: 8)
    ..rod(hip, knee, r, r2: r * .7, seg: 8, caps: false)
    ..ball(knee, r * .7, seg: 6)
    ..rod(
      knee,
      foot + const V3(0, .05, 0),
      r * .7,
      r2: r * .55,
      seg: 8,
      caps: false,
    );
  final c = s.b.color;
  if (paw != null) s.b.color = paw;
  if (hoof) {
    s.rod(foot + const V3(0, .14, 0), foot, r * .6, r2: r * .66, seg: 6);
  } else {
    s.ball(foot + V3(r * .35, r * .3, 0), r * .55 * pawR, seg: 8, squash: .6);
  }
  s.b.color = c;
}

/// Two dark eyes either side of [at], [apart] across.
void beastEyes(Sc s, V3 at, double apart, double r, {int color = 0xFF16120E}) {
  final c = s.b.color;
  s.b.color = color;
  for (final k in [-1.0, 1.0]) {
    s.ball(at + V3(0, 0, k * apart), r, seg: 6);
  }
  s.b.color = c;
}

// --- Daniel 7: the beasts -----------------------------------------------------------

/// A cat's head about [c], facing +x: skull, muzzle, nose, eyes and ears.
void catHead(Sc s, V3 c, double r, int fur, {int? muzzle}) {
  final b = s.b;
  b.color = fur;
  s
    ..ball(c, r, seg: 10, squash: .92)
    ..ball(c + V3(r * .78, -r * .3, 0), r * .55, seg: 8, squash: .8);
  b.color = muzzle ?? fur;
  s.ball(c + V3(r * .95, -r * .55, 0), r * .32, seg: 6, squash: .7);
  b.color = 0xFF2A1C14;
  s.ball(c + V3(r * 1.28, -r * .2, 0), r * .14, seg: 6);
  beastEyes(s, c + V3(r * .78, r * .2, 0), r * .38, r * .1);
  b.color = fur;
  for (final k in [-1.0, 1.0]) {
    s.rod(
      c + V3(-r * .1, r * .7, k * r * .5),
      c + V3(-r * .15, r * 1.1, k * r * .62),
      r * .2,
      r2: 0,
      seg: 5,
    );
  }
}

/// How the lion of Daniel 7:4 is laid, at its natural size, facing +x: as
/// the vision leaves it, "lifted up from the earth, and made stand upon the
/// feet as a man", its wings plucked and lying beside it. Each piece is
/// shaped as the beast came up, on four feet with its wings raised, and laid
/// by its own [Rigid]; the hind legs stand where they were.
abstract final class LionLaid {
  static const scale = 6.0;

  /// The hind hip it is lifted about, and how far it is turned up.
  static const hip = V3(-1.35, 1.5, 0);
  static const stand = 1.25;
  static const neck = V3(1.45, 1.95, 0);
  static const shoulder = V3(1.05, 1.5, 0);

  /// The trunk, the tail and the neck's root.
  static const body = Rigid(pivot: hip, angle: stand);

  /// The head turned back near level, looking out as a man does; the
  /// forelegs hanging as arms.
  static final head = _after(neck, stand - 1.08);
  static final arms = _after(shoulder, stand - .95);

  static Rigid _after(V3 joint, double angle) =>
      Rigid(pivot: joint, angle: angle, shift: body.apply(joint) - joint);

  /// Where each wing rises from the shoulders ([k] −1 north, 1 south), and
  /// which way it spans and trails.
  static V3 wingRoot(double k) => V3(.8, 2.25, k * .35);
  static V3 wingSpan(double k) => V3(-.35, .75, k * .8);
  static V3 wingTrail(double k) => V3(-1, -.2, k * .1);

  /// A wing plucked and laid flat on the ground on its own side.
  static Rigid wing(double k) {
    final n = wingSpan(k).cross(wingTrail(k));
    final root = wingRoot(k);
    return turnFromTo(
      n,
      n.y < 0 ? -V3.up : V3.up,
      pivot: root,
      shift: V3(-.6, .14, k * 1.7) - root,
    );
  }
}

/// The motions the lion's pieces move with ([MeshBuilder.motion]), 0 for
/// none.
typedef LionMotions = ({
  int hind,
  int body,
  int head,
  int arms,
  int wingNorth,
  int wingSouth,
});

/// The lion with eagle's wings (Daniel 7:4), at six times a lion's size,
/// facing east, laid as [LionLaid] gives: stood up as a man, its wings
/// plucked. [motions] gives each piece's motion.
void lion(MeshBuilder b, {LionMotions? motions}) {
  const fur = 0xFFC99A4E, mane = 0xFF8C5526, paw = 0xFFB98A44;
  final s = Sc(b, LionLaid.scale);
  void piece(int? motion, Rigid place) {
    if (motions != null) b.motion = motion ?? 0;
    s.place = place;
  }

  // The hind legs, where they stood.
  piece(motions?.hind, Rigid.none);
  b.color = fur;
  for (final z in [-.3, .3]) {
    beastLeg(
      s,
      V3(-1.35, 1.5, z),
      V3(-1.55, .85, z * 1.05),
      V3(-1.4, 0, z * 1.05),
      .22,
      paw: paw,
    );
  }

  // The forelegs, hanging as arms.
  piece(motions?.arms, LionLaid.arms);
  b.color = fur;
  for (final z in [-.3, .3]) {
    beastLeg(
      s,
      V3(1.05, 1.5, z),
      V3(1.15, .8, z * 1.05),
      V3(1.12, 0, z * 1.05),
      .2,
      paw: paw,
    );
  }

  // The trunk, lifted up about the hips, and the tail, its tuft on the
  // ground.
  piece(motions?.body, LionLaid.body);
  b.color = fur;
  s.body([
    (const V3(-1.85, 1.5, 0), .3, .26),
    (const V3(-1.4, 1.56, 0), .52, .42),
    (const V3(-.4, 1.6, 0), .55, .46),
    (const V3(.6, 1.72, 0), .66, .52),
    (const V3(1.25, 1.82, 0), .6, .5),
    (const V3(1.5, 1.84, 0), .3, .3),
  ]);
  s.rod(const V3(-1.85, 1.55, 0), const V3(-2.5, .9, 0), .07, seg: 5);
  s.rod(const V3(-2.5, .9, 0), const V3(-2.85, 1.15, 0), .06, seg: 5);
  b.color = mane;
  s.ball(const V3(-2.9, 1.2, 0), .13, seg: 6);

  // The mane about the neck, and the head.
  piece(motions?.head, LionLaid.head);
  const head = V3(2.0, 2.25, 0);
  b.color = mane;
  for (var k = 0; k < 16; k++) {
    final a = k / 16 * math.pi * 2;
    final y = math.sin(a), z = math.cos(a);
    s.rod(
      head + V3(-.15, y * .2, z * .2),
      head + V3(-.55, y * .78, z * .72),
      .26,
      r2: 0,
      seg: 5,
    );
  }
  s.body([
    (const V3(1.3, 1.9, 0), .55, .5),
    (const V3(1.7, 2.15, 0), .6, .56),
    (const V3(1.95, 2.25, 0), .5, .5),
  ]);
  catHead(s, head, .42, fur, muzzle: 0xFFE2C48C);

  // The eagle's wings, plucked.
  const plumage = (
    bone: 0xFF7A5A34,
    coverts: 0xFF6E4E2C,
    flight: 0xFF5A3F22,
    tips: 0xFFD8C8A8,
  );
  for (final k in [-1.0, 1.0]) {
    piece(k < 0 ? motions?.wingNorth : motions?.wingSouth, LionLaid.wing(k));
    s.wing(
      LionLaid.wingRoot(k),
      LionLaid.wingSpan(k),
      LionLaid.wingTrail(k),
      3.3,
      plumage,
      cup: .05 * k,
    );
  }
  s.place = Rigid.none;
}

/// How far the bear is raised up on its right side, turned about its length.
const bearRoll = -.16;

/// A bear raised up on one side, three ribs in its mouth between its teeth
/// (Daniel 7:5), at six times a bear's size, facing east.
void bear(MeshBuilder b) {
  const fur = 0xFF5E4330, dark = 0xFF3E2C20, bone = 0xFFEDE4CF;
  // Raised on its right (south) side.
  final s = Sc(b, 6, roll: bearRoll);
  b.color = fur;
  s.body([
    (const V3(-1.5, 1.15, 0), .42, .4),
    (const V3(-1.1, 1.3, 0), .72, .62),
    (const V3(-.2, 1.42, 0), .78, .66),
    (const V3(.7, 1.55, 0), .8, .66),
    (const V3(1.2, 1.5, 0), .6, .52),
    (const V3(1.45, 1.42, 0), .3, .3),
  ]);
  for (final z in [-.42, .42]) {
    // The right foreleg lifted, as one rising.
    final raised = z > 0;
    beastLeg(
      s,
      V3(1.0, 1.2, z),
      raised ? V3(1.5, .95, z * 1.05) : V3(1.05, .6, z * 1.05),
      raised ? V3(1.7, .55, z * 1.05) : V3(1.08, 0, z * 1.05),
      .3,
      paw: dark,
    );
    beastLeg(
      s,
      V3(-1.15, 1.1, z),
      V3(-1.3, .6, z),
      V3(-1.2, 0, z),
      .32,
      paw: dark,
    );
  }
  // The head, low, with round ears and a long muzzle.
  const head = V3(1.75, 1.45, 0);
  b.color = fur;
  s
    ..body([
      (const V3(1.2, 1.5, 0), .5, .45),
      (const V3(1.6, 1.48, 0), .42, .4),
    ])
    ..ball(head, .38, seg: 10)
    ..body([
      (head + const V3(.2, -.06, 0), .24, .24),
      (head + const V3(.5, -.12, 0), .17, .17),
      (head + const V3(.62, -.14, 0), .1, .1),
    ], seg: 8);
  b.color = dark;
  s.ball(head + const V3(.64, -.1, 0), .08, seg: 6);
  beastEyes(s, head + const V3(.26, .14, 0), .16, .045);
  for (final k in [-1.0, 1.0]) {
    b.color = fur;
    s.ball(head + V3(-.08, .32, k * .26), .12, seg: 6, squash: .7);
  }
  // The open jaw, its teeth, and three ribs across it.
  b.color = dark;
  s.body([
    (head + const V3(.15, -.25, 0), .08, .2),
    (head + const V3(.5, -.27, 0), .06, .13),
  ], seg: 6);
  b.color = bone;
  for (var k = 0; k < 3; k++) {
    final x = .32 + k * .1;
    final pts = [
      for (var i = 0; i <= 6; i++)
        head +
            V3(
              x + math.sin(i / 6 * math.pi) * .08,
              -.2 + i * 0,
              -.62 + i / 6 * 1.24,
            ),
    ];
    for (var i = 0; i + 1 < pts.length; i++) {
      s.rod(pts[i], pts[i + 1], .035, seg: 4, caps: false);
    }
  }
}

/// A leopard with four wings of a fowl upon its back and four heads
/// (Daniel 7:6), at six times a leopard's size, facing east.
void leopard(MeshBuilder b) {
  const fur = 0xFFD9A84E, spot = 0xFF2E2216, pale = 0xFFF0DDB0;
  final s = Sc(b, 6);
  const rings = [
    (V3(-1.7, 1.25, 0), .24, .2),
    (V3(-1.3, 1.3, 0), .4, .32),
    (V3(-.3, 1.32, 0), .42, .33),
    (V3(.7, 1.42, 0), .48, .36),
    (V3(1.2, 1.5, 0), .44, .36),
    (V3(1.45, 1.55, 0), .26, .26),
  ];
  b.color = fur;
  s.body(rings);
  for (final z in [-.22, .22]) {
    beastLeg(
      s,
      V3(.95, 1.25, z),
      V3(1.05, .65, z),
      V3(1.02, 0, z),
      .15,
      paw: fur,
    );
    beastLeg(
      s,
      V3(-1.2, 1.2, z),
      V3(-1.4, .7, z),
      V3(-1.25, 0, z),
      .17,
      paw: fur,
    );
  }
  // A long tail, curling up at its end.
  s.rod(const V3(-1.7, 1.28, 0), const V3(-2.4, .8, 0), .07, seg: 5);
  s.rod(const V3(-2.4, .8, 0), const V3(-2.9, .9, .1), .06, seg: 5);
  s.rod(const V3(-2.9, .9, .1), const V3(-3.1, 1.25, .1), .05, seg: 5);
  // Its spots.
  b.color = spot;
  final r = math.Random(5);
  for (var k = 0; k < 70; k++) {
    final x = -1.5 + r.nextDouble() * 2.8;
    final t = (r.nextDouble() - .5) * math.pi * 1.5;
    var ry = .4, rz = .32, y = 1.3;
    for (var i = 0; i + 1 < rings.length; i++) {
      final a = rings[i], c = rings[i + 1];
      if (x >= a.$1.x && x <= c.$1.x) {
        final f = (x - a.$1.x) / (c.$1.x - a.$1.x);
        ry = a.$2 + (c.$2 - a.$2) * f;
        rz = a.$3 + (c.$3 - a.$3) * f;
        y = a.$1.y + (c.$1.y - a.$1.y) * f;
      }
    }
    s.ball(
      V3(x, y + math.cos(t) * ry * .97, math.sin(t) * rz * .97),
      .045,
      seg: 4,
      squash: .6,
    );
  }
  // Four necks and four heads, spreading from the shoulders.
  for (var h = 0; h < 4; h++) {
    final spread = (h - 1.5) * .5;
    final lift = h == 1 || h == 2 ? .3 : 0.0;
    final head = V3(1.95 + lift * .2, 1.85 + lift, spread * 1.5);
    b.color = fur;
    s.body([
      (const V3(1.3, 1.6, 0), .22, .22),
      (V3(1.65, 1.72 + lift * .5, spread * .9), .18, .18),
      (head - const V3(.18, 0, 0), .17, .17),
    ], seg: 8);
    catHead(s, head, .23, fur, muzzle: pale);
  }
  // Four wings of a fowl on its back.
  const plumage = (
    bone: 0xFF8C7A62,
    coverts: 0xFFA89474,
    flight: 0xFF7E6A52,
    tips: 0xFFE6DCCA,
  );
  for (final x in [.75, -.15]) {
    for (final k in [-1.0, 1.0]) {
      s.wing(
        V3(x, 1.68, k * .18),
        V3(-.2, .6, k * .9),
        V3(-1, -.1, 0),
        1.7,
        plumage,
        cup: .06 * k,
      );
    }
  }
}

/// The fourth beast: heavy, dark as iron, with great iron teeth, nails of
/// brass, and ten horns, three of them plucked up before the little horn,
/// which has the eyes of a man and a mouth (Daniel 7:7–8, 19–20); at about
/// seven times a beast's size, facing east.
void fourthBeast(
  MeshBuilder b, {
  required int body,
  required int horns,
  required int little,
  FourthMotions? motions,
}) {
  const hide = 0xFF3F4347, deep = 0xFF26292C, iron = 0xFFA8AEB4;
  const brass = 0xFFC8963E, horn = 0xFFD8CFBE;
  final s = Sc(b, FourthLaid.scale);
  if (motions != null) b.motion = motions.body;
  b
    ..part = body
    ..color = hide;
  s.body([
    (const V3(-1.9, 1.3, 0), .3, .3),
    (const V3(-1.4, 1.45, 0), .7, .62),
    (const V3(-.4, 1.5, 0), .78, .7),
    (const V3(.6, 1.7, 0), .9, .74),
    (const V3(1.25, 1.75, 0), .72, .62),
    (const V3(1.6, 1.8, 0), .4, .4),
  ]);
  // Ridged plates down its back.
  b.color = deep;
  for (var k = 0; k < 9; k++) {
    final x = -1.6 + k * .38;
    final y = 1.45 + (x > 0 ? .3 : .08) + .55;
    s.rod(V3(x, y - .2, 0), V3(x - .12, y + .32, 0), .14, r2: 0, seg: 4);
  }
  // A heavy tail.
  b.color = hide;
  s.body([
    (const V3(-1.85, 1.35, 0), .26, .26),
    (const V3(-2.6, 1.0, 0), .16, .16),
    (const V3(-3.3, .6, .2), .08, .08),
  ], seg: 8);
  // Legs that stamp the residue, with claws of brass.
  for (final z in [-.48, .48]) {
    for (final (hip, knee, foot) in [
      (V3(1.1, 1.35, z), V3(1.3, .75, z * 1.08), V3(1.25, 0, z * 1.1)),
      (V3(-1.2, 1.3, z), V3(-1.45, .75, z * 1.08), V3(-1.3, 0, z * 1.1)),
    ]) {
      b.color = hide;
      beastLeg(s, hip, knee, foot, .3, paw: deep);
      b.color = brass;
      for (var c = -1; c <= 1; c++) {
        final at = foot + V3(.28, .08, c * .12);
        s.rod(at, at + const V3(.2, -.07, 0), .05, r2: 0, seg: 4);
      }
    }
  }
  // A thick neck and a long head, its jaws open on great iron teeth.
  const head = V3(2.15, 2.0, 0);
  b.color = hide;
  s
    ..body([
      (const V3(1.4, 1.85, 0), .55, .5),
      (const V3(1.85, 2.0, 0), .42, .4),
      (head, .36, .36),
    ])
    ..body([
      (head, .36, .36),
      (head + const V3(.45, .02, 0), .28, .3),
      (head + const V3(.8, -.02, 0), .16, .22),
    ], seg: 10)
    ..body([
      (head + const V3(.05, -.35, 0), .14, .3),
      (head + const V3(.7, -.42, 0), .08, .2),
    ], seg: 8);
  beastEyes(s, head + const V3(.28, .2, 0), .26, .07, color: 0xFFE04018);
  b.color = iron;
  for (var k = 0; k < 6; k++) {
    final x = .2 + k * .11;
    for (final z in [-.17, .17]) {
      final zz = z * (1 - k * .08);
      s
        ..rod(
          head + V3(x, -.12, zz),
          head + V3(x + .02, -.36, zz),
          .045,
          r2: 0,
          seg: 4,
        )
        ..rod(
          head + V3(x, -.32, zz * .9),
          head + V3(x - .02, -.12, zz * .9),
          .04,
          r2: 0,
          seg: 4,
        );
    }
  }

  // The ten horns, in two rows on the head; three of the first plucked up
  // by the roots before the little horn and lying at its feet, laid by
  // [FourthLaid.plucked].
  b
    ..part = horns
    ..color = horn;
  for (var k = 0; k < 10; k++) {
    final j = FourthLaid.pluckedFrom.indexOf(k);
    if (j >= 0) {
      if (motions != null) b.motion = motions.plucked[j];
      s.place = FourthLaid.plucked(j);
    }
    final root = FourthLaid.root(k);
    s.horn([
      root,
      root + FourthLaid.rise(k) * .5 + V3(.03, 0, 0),
      root + FourthLaid.rise(k),
    ], .065);
    if (j >= 0) {
      // The roots, torn.
      b.color = 0xFF7A6552;
      s.ball(root, .07, seg: 5);
      b
        ..color = horn
        ..motion = motions?.body ?? b.motion;
      s.place = Rigid.none;
    }
  }
  // The little horn, among them, stouter than its fellows, with eyes like
  // a man's and a mouth speaking great things.
  if (motions != null) b.motion = motions.little;
  b
    ..part = little
    ..color = 0xFFE4D8C2;
  const root = FourthLaid.littleRoot;
  s.horn(
    [
      root,
      root + const V3(.02, .42, 0),
      root + const V3(-.04, .82, 0),
      root + const V3(-.14, 1.12, 0),
    ],
    .11,
    seg: 8,
  );
  final face = root + const V3(.07, .46, 0);
  b.color = 0xFFF6F0E4;
  for (final k in [-1.0, 1.0]) {
    s.ball(face + V3(0, .06, k * .045), .03, seg: 6);
  }
  b.color = 0xFF2A1C14;
  for (final k in [-1.0, 1.0]) {
    s.ball(face + V3(.022, .06, k * .045), .015, seg: 4);
  }
  b.color = 0xFF5A1E18;
  s.ball(face + const V3(.02, -.06, 0), .028, seg: 6, squash: .6);
}

/// Where the fourth beast's horns stand and lie, at its natural size
/// ([scale] times smaller than drawn), facing +x.
abstract final class FourthLaid {
  static const scale = 7.0;
  static const head = V3(2.15, 2.0, 0);

  /// The root of the [k]th of the ten horns, in two rows across the head,
  /// and the line it rises along to its tip.
  static V3 root(int k) => head + V3(-.1 + (k % 2) * .16, .3, (k - 4.5) * .085);
  static V3 rise(int k) => V3(-.18, .78, (k - 4.5) * .1);

  /// The three of the first horns plucked up by the roots (Daniel 7:8):
  /// those the little horn came up among.
  static const pluckedFrom = [4, 5, 6];

  /// Where the [j]th plucked horn lies on the ground before the beast,
  /// pointing every way.
  static Rigid plucked(int j) {
    final k = pluckedFrom[j];
    final a = j * 1.9 + .4;
    return turnFromTo(
      rise(k),
      V3(math.cos(a), .02, math.sin(a)),
      pivot: root(k),
      shift: V3(2.45 + j * .32, .09, -.6 + j * .5) - root(k),
    );
  }

  /// The little horn's root, and the top of the head it comes up through.
  static const littleRoot = V3(2.21, 2.32, 0);
  static const littleHeight = 1.12;
}

/// The motions the fourth beast's pieces move with: its body and the seven
/// horns that stand, each plucked horn, and the little horn.
typedef FourthMotions = ({int body, List<int> plucked, int little});

// --- Daniel 7: the judgment -------------------------------------------------------

/// The throne like the fiery flame, its wheels as burning fire, and the
/// Ancient of days upon it, his garment white as snow and his hair like
/// the pure wool (Daniel 7:9), as Daniel describes it and no more
/// (glory.dart), facing +x; and the book opened on a stand before it.
void throneOfFlame(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 12;
    gloryChariot(b, style: GloryStyle.daniel);
    // The book opened, on a stand before the throne.
    b.color = 0xFF8A6A44;
    b.cylinder(const V3(7, 0, 0), const V3(7, 1.9, 0), .12, segments: 6);
    b.color = 0xFF6A4A2A;
    b.box(const V3(6.6, 1.9, -.7), const V3(7.4, 2.0, .7));
    b
      ..color = 0xFFF4EEDC
      ..doubleSided = true;
    for (final side in [-1.0, 1.0]) {
      b.quad(
        const V3(7, 2.1, 0),
        V3(7, 2.1, side * .6),
        V3(6.6, 2.3, side * .6),
        const V3(6.6, 2.3, 0),
        normal: const V3(.5, .8, 0),
      );
    }
  });
}

/// [p] in the builder's own frame, turned by its yaw: to move the origin
/// of a shape built within it.
V3 turnedBy(MeshBuilder b, V3 p) {
  final c = math.cos(b.yaw), s = math.sin(b.yaw);
  return V3(p.x * c - p.z * s, p.y, p.x * s + p.z * c);
}

/// Ranks of those who minister, either side of and behind the throne.
void ministers(MeshBuilder b) {
  final r = math.Random(17);
  for (final side in [-1.0, 1.0]) {
    for (var row = 0; row < 6; row++) {
      for (var col = 0; col < 8; col++) {
        final at = V3(
          -6 - row * 4.5 + (col.isOdd ? 1 : 0),
          0,
          side * (21 + col * 3.2),
        );
        b.scoped(() {
          b
            ..origin = b.origin + turnedBy(b, at)
            ..maxSegments = 6;
          // Facing the throne's front.
          b.yaw = b.yaw + side * .5;
          final shade = 0xFFF2F0EA - (r.nextInt(3) * 0x00060606);
          b
            ..color = shade
            ..cylinder(V3.zero, const V3(0, 2.8, 0), .55, r2: .3, segments: 6)
            ..color = 0xFFE8D8C0
            ..sphere(const V3(0, 3.1, 0), .24, segments: 6);
        });
      }
    }
  }
}

/// The thrones cast down (Daniel 7:9): the thrones of the ten horns, in a
/// ragged arc before the throne, each tipped over onto its back. A throne
/// stands with its back to -x; tipped a quarter turn about z it lies along
/// the ground, so its pieces are still boxes.
void castThrones(MeshBuilder b) {
  final r = math.Random(41);
  for (var i = 0; i < 10; i++) {
    final a = (i - 4.5) / 9 * math.pi * .85 + (r.nextDouble() - .5) * .12;
    final rr = 30.0 + r.nextDouble() * 8;
    final at = V3(math.cos(a) * rr + 6, 0, math.sin(a) * rr);
    b.scoped(() {
      b
        ..origin = b.origin + turnedBy(b, at)
        ..yaw = b.yaw + a + math.pi + (r.nextDouble() - .5) * 1.4
        ..maxSegments = 8
        ..color = 0xFF6E3F7C;
      // Seat (x -.9….9, y 0…1.3) and back and arms, turned onto the back:
      // (x, y) → (-y, x + 1).
      b
        ..box(const V3(-1.3, .1, -.9), const V3(0, 1.9, .9))
        ..color = 0xFFC99A3A
        ..box(const V3(-3.6, 0, -1.0), const V3(-1.3, .3, 1.0))
        ..box(const V3(-2.0, 0, -1.05), const V3(-1.3, 1.9, -.85))
        ..box(const V3(-2.0, 0, .85), const V3(-1.3, 1.9, 1.05));
    });
  }
}

/// One like the son of man, on the clouds of heaven, brought near before
/// the Ancient of days (Daniel 7:13), facing the throne; built at two and
/// a half times a man's size, and laid in life-size.
void sonOfMan(MeshBuilder b) {
  b.scoped(() {
    b
      ..tex = Tex.solid
      ..maxSegments = 8;
    final r = math.Random(23);
    b.color = 0xFFF4F6F8;
    for (var k = 0; k < 26; k++) {
      final a = r.nextDouble() * math.pi * 2;
      final d = math.sqrt(r.nextDouble()) * 6.5;
      b.sphere(
        V3(math.cos(a) * d * 1.3, -1.5 + r.nextDouble() * 2.2, math.sin(a) * d),
        1.3 + r.nextDouble() * 1.4,
        segments: 8,
        squash: .55,
      );
    }
    b.color = 0xFFDCE2E8;
    for (var k = 0; k < 10; k++) {
      final a = r.nextDouble() * math.pi * 2;
      b.sphere(
        V3(math.cos(a) * 7, -2.2, math.sin(a) * 5),
        2,
        segments: 8,
        squash: .5,
      );
    }
    b.scoped(() {
      b.origin = b.origin + turnedBy(b, const V3(0, .8, 0));
      scaledInto(b, 2.5, (inner) {
        robedFigure(
          inner,
          robe: 0xFFF6F2E8,
          hair: 0xFF4A3424,
          skin: 0xFFC89A74,
        );
      });
    });
  });
}

/// The fiery stream from before the throne to the fourth beast (Daniel
/// 7:10–11), lying on the ground, with flames along it.
void fieryStream(
  MeshBuilder b, {
  required int part,
  required int layer,
  required V3 from,
  required V3 to,
  double Function(double x, double z)? ground,
  int steps = 30,
}) {
  final pts = <V3>[
    for (var i = 0; i <= steps; i++)
      () {
        final p =
            lerp3(from, to, i / steps) +
            V3(0, 0, math.sin(i / steps * math.pi * 3) * 18 * (i / steps));
        return ground == null ? p : V3(p.x, ground(p.x, p.z) + .3, p.z);
      }(),
  ];
  final widen = 6 / steps;
  b.scoped(() {
    b
      ..part = part
      ..layer = layer
      ..tex = Tex.solid
      ..ground = true
      ..emissive = true;
    for (var i = 0; i + 1 < pts.length; i++) {
      final d = (pts[i + 1] - pts[i]).unit;
      final side = V3(-d.z, 0, d.x);
      final w0 = 4 + i * widen, w1 = 4 + (i + 1) * widen;
      b
        ..color = i.isEven ? 0xFFFF7A1C : 0xFFFF9230
        ..quad(
          pts[i] + side * w0,
          pts[i + 1] + side * w1,
          pts[i + 1] - side * w1,
          pts[i] - side * w0,
          normal: V3.up,
        )
        ..color = 0xFFFFD070
        ..quad(
          pts[i] + side * (w0 * .3),
          pts[i + 1] + side * (w1 * .3),
          pts[i + 1] - side * (w1 * .3),
          pts[i] - side * (w0 * .3),
          normal: V3.up,
        );
    }
  });
  b.scoped(() {
    b
      ..part = part
      ..layer = layer;
    for (var i = 1; i < pts.length; i += math.max(2, steps ~/ 15)) {
      flameTongue(
        b,
        pts[i] + const V3(0, .1, 0),
        height: 3 + (i % 3) * 1.5,
        width: 1.6,
        lean: const V3(0, 0, .2),
        phase: i * 1.1,
      );
    }
  });
}

/// A beast of the flock, facing +x at a sheep's or goat's size scaled by
/// [scale]: body, legs, neck and head, the head's middle returned.
V3 flockBody(Sc s, int wool, int hoof, {bool goat = false}) {
  final b = s.b;
  // A ram in its fleece is broader than a goat.
  final k = goat ? 1.0 : 1.35;
  b.color = wool;
  s.body([
    (const V3(-.75, .78, 0), .2 * k, .18 * k),
    (const V3(-.55, .82, 0), .3 * k, .25 * k),
    (const V3(0, .84, 0), .32 * k, .26 * k),
    (const V3(.45, .88, 0), .3 * k, .25 * k),
    (const V3(.65, .92, 0), .16 * k, .16 * k),
  ]);
  for (final z in [-.15, .15]) {
    beastLeg(
      s,
      V3(.45, .7, z),
      V3(.48, .38, z),
      V3(.47, 0, z),
      .07,
      paw: hoof,
      hoof: true,
    );
    beastLeg(
      s,
      V3(-.55, .7, z),
      V3(-.62, .4, z),
      V3(-.56, 0, z),
      .08,
      paw: hoof,
      hoof: true,
    );
  }
  final head = goat ? const V3(.92, 1.22, 0) : const V3(.92, 1.12, 0);
  b.color = wool;
  s
    ..body([
      (const V3(.55, .95, 0), .17, .16),
      (head - const V3(.1, 0, 0), .11, .1),
    ], seg: 8)
    ..body([
      (head - const V3(.06, -.02, 0), .12, .1),
      (head + const V3(.12, -.05, 0), .1, .08),
      (head + const V3(.24, -.1, 0), .06, .05),
    ], seg: 8);
  beastEyes(s, head + const V3(.05, .04, 0), .08, .018);
  if (goat) {
    // The beard, and a short tail held up.
    s.rod(
      head + const V3(.14, -.1, 0),
      head + const V3(.08, -.3, 0),
      .04,
      r2: .01,
      seg: 5,
    );
    s.rod(const V3(-.74, .85, 0), const V3(-.82, 1.0, 0), .04, r2: .02, seg: 5);
  } else {
    s.ball(const V3(-.78, .74, 0), .1, seg: 6);
  }
  return head;
}

/// The ram which had two high horns, the higher, on its right, come up
/// last (Daniel 8:3), at six times a ram's size, facing +x.
void ram(MeshBuilder b, {List<int>? hornMotions}) {
  final s = Sc(b, ramScale);
  final head = flockBody(s, 0xFFE8DEC8, 0xFF3A2E24);
  b.color = 0xFFCDBB94;
  for (final (i, (z, high)) in [(-1.0, false), (1.0, true)].indexed) {
    if (hornMotions != null) b.motion = hornMotions[i];
    final root = head + V3(-.04, .08, z * .07);
    final h = high ? 1.0 : .62;
    s.horn([
      root,
      root + V3(-.08, .22 * h, z * .1),
      root + V3(-.16, .44 * h, z * .2),
      root + V3(-.12, .64 * h, z * .3),
      root + V3(.0, .74 * h, z * .34),
    ], .07);
  }
}

/// The ram is drawn at six and a half times a ram's size; its head's
/// middle at its natural size, facing +x.
const ramScale = 6.5;
const ramHead = V3(.92, 1.12, 0);

/// The he-goat with a notable horn between his eyes, coming from the west
/// and touching not the ground (Daniel 8:5), facing +x; or, without
/// [notable], the goat grown great, the great horn broken (8:8).
void heGoat(MeshBuilder b, {required bool notable, double scale = 6}) {
  final s = Sc(b, scale);
  final head = flockBody(s, 0xFF6A5A4A, 0xFF2A221C, goat: true);
  b.color = 0xFFD6C8A8;
  if (notable) {
    final root = head + const V3(.04, .08, 0);
    s.horn(
      [
        root,
        root + const V3(.14, .2, 0),
        root + const V3(.3, .32, 0),
        root + const V3(.46, .38, 0),
      ],
      .06,
      seg: 8,
    );
    // The ground beneath, swept by its speed.
    b.color = 0xFFD8CCB2;
    for (var k = 0; k < 6; k++) {
      s.rod(
        V3(-.9 - k * .25, .15 + k * .04, (k - 2.5) * .08),
        V3(-1.6 - k * .3, .25 + k * .05, (k - 2.5) * .1),
        .02,
        r2: 0,
        seg: 4,
      );
    }
  } else {
    // The stump of the great horn, broken.
    s.rod(
      head + const V3(.04, .08, 0),
      head + const V3(.1, .16, 0),
      .055,
      seg: 6,
    );
  }
}

/// The goat grown great is drawn at nine times a goat's size; its four
/// horns rise from [greatGoatHornRoot], the little horn from one of them at
/// [greatGoatLittleRoot], at its natural size.
const greatGoatScale = 9.0;
const greatGoatHornRoot = 1.32, greatGoatLittleRoot = 1.54;

/// The goat's four notable horns toward the four winds, and the little
/// horn out of the foremost, waxing great (Daniel 8:8–9).
void greatGoatHorns(
  MeshBuilder b, {
  required int four,
  required int little,
  int? fourMotion,
  int? littleMotion,
}) {
  final s = Sc(b, greatGoatScale);
  const head = V3(.92, 1.22, 0);
  if (fourMotion != null) b.motion = fourMotion;
  b
    ..part = four
    ..color = 0xFFD6C8A8;
  final roots = <V3>[];
  for (var k = 0; k < 4; k++) {
    final a = k / 4 * math.pi * 2 + math.pi / 4;
    final d = V3(math.cos(a), 0, math.sin(a));
    final root = head + const V3(0, .1, 0) + d * .05;
    roots.add(root);
    s.horn([
      root,
      root + d * .1 + const V3(0, .18, 0),
      root + d * .26 + const V3(0, .32, 0),
      root + d * .55 + const V3(0, .5, 0),
    ], .065);
  }
  if (littleMotion != null) b.motion = littleMotion;
  // The little horn, out of the foremost horn, reaching forward and up.
  b
    ..part = little
    ..color = 0xFFF2DC9C;
  final from = roots.first + const V3(.08, .22, .08);
  s.horn([
    from,
    from + const V3(.12, .16, .04),
    from + const V3(.24, .38, .1),
    from + const V3(.3, .64, .14),
    from + const V3(.3, .86, .16),
  ], .06);
}
