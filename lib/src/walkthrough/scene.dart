// A small 3D renderer for the tabernacle walkthrough: a triangle mesh built
// once, drawn each frame onto a Flutter canvas by the painter's algorithm
// (far triangles first) in one drawVertices call. Plain Dart over dart:ui, so
// it runs the same on every platform the app ships to, with no GPU API.
//
// World axes, in cubits: x east, y up, z south.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

class V3 {
  const V3(this.x, this.y, this.z);
  final double x, y, z;

  static const zero = V3(0, 0, 0);
  static const up = V3(0, 1, 0);

  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator -() => V3(-x, -y, -z);
  V3 operator *(double s) => V3(x * s, y * s, z * s);
  double dot(V3 o) => x * o.x + y * o.y + z * o.z;
  V3 cross(V3 o) => V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get length => math.sqrt(dot(this));
  V3 get unit {
    final l = length;
    return l == 0 ? this : this * (1 / l);
  }

  /// Some unit vector at right angles to this one.
  V3 get perpendicular {
    final a = x.abs() < .9 ? const V3(1, 0, 0) : const V3(0, 1, 0);
    return cross(a).unit;
  }

  @override
  String toString() =>
      '(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}, '
      '${z.toStringAsFixed(2)})';
}

V3 lerp3(V3 a, V3 b, double t) => a + (b - a) * t;

/// The texture atlas's cells, each a square of [atlasCell] pixels; see
/// textures.dart, which paints them.
enum Tex {
  solid,
  linen,
  veil,
  screen,
  goatHair,
  ramSkin,
  tachash,
  courtLinen,
  sand,
  wood,
  bronzeNet,

  // The camp: the tents, and each tribe's sign (Numbers 2:2).
  tent,
  bannerJudah,
  bannerIssachar,
  bannerZebulun,
  bannerReuben,
  bannerSimeon,
  bannerGad,
  bannerEphraim,
  bannerManasseh,
  bannerBenjamin,
  bannerDan,
  bannerAsher,
  bannerNaphtali,

  // The four faces of the living creatures (Ezekiel 1:10), laid on the
  // ground between the Levites and the tribes.
  faceLion,
  faceMan,
  faceOx,
  faceEagle,

  // The temples: hewn and Herodian stone, paving, carved gold, the
  // windows, and Herod's house's vine, curtain and inscription.
  ashlar,
  herodian,
  paving,
  rock,
  goldCarved,
  goldPlanks,
  lattice,
  bronzeDoor,
  marble,
  goldPlates,
  vine,
  heavens,
  coffer,
  inscription,

  // The city's houses: small coursed limestone, and plastered roofs.
  houseStone,
  plaster,

  // The mosques' carpet, in rows.
  carpet,

  // Ezekiel's house: carved wood of two-faced cherubim and palms, and
  // the palm trees on the gates' posts.
  carvedWood,
  palmStone,

  // The ground: loam, the hill country's stony red earth, the desert's
  // gravel, and the dried silt of the rivers' plains.
  earth,
  stony,
  gravel,
  silt,

  // A house's upper wall, twelve cubits to the cell, with one small
  // window; and a lamp's light in such a window by night, which glows
  // (drawn [MeshBuilder.emissive]) but, to the GPU renderer, lights
  // nothing about it as a flame does.
  houseWall,
  lamplight,

  // A tongue of flame: plain, as [solid], to the Dart renderer. To the GPU
  // renderer the cell marks the tongue, whose corners then carry, in place
  // of a texture's, how tall it is (u, as a part of [flameMost] cubits)
  // and how far up it each corner is (v), for it to move and glow by.
  flame,

  // A puff of cloud ([MeshBuilder.puff]): plain, as [solid], to the Dart
  // renderer, which draws it as thin as its colour is. To the GPU renderer
  // the cell marks no surface but a thickness of cloud, seen through and
  // thinning to nothing at its edge, whose corners carry, in place of a
  // texture's, how the puff's round face leans there from the triangle's
  // flat one. Drawn [MeshBuilder.emissive] it is fire in the cloud.
  cloud,

  // Water ([MeshBuilder.water]): plain to the Dart renderer. To the GPU
  // renderer its corners carry how deep it is there (u, as a part of
  // [waterMost] cubits): it is clear where it is shallow, ripples, and
  // mirrors the sky and the fires.
  water,
  tiledBay,
  blindBay,
  feather,
  burnishedBrass,
}

/// The tallest tongue of flame [Tex.flame] can tell of, in cubits.
const flameMost = 8.0;

/// How far a puff's round face can lean from its triangle's flat one, as
/// [Tex.cloud] tells of it: the tangent of the angle between them, either
/// way.
const cloudSpread = 2.0;

/// The deepest water [Tex.water] can tell of, in cubits.
const waterMost = 4.0;

const atlasCell = 256;
const atlasColumns = 6;
const atlasSize = atlasCell * atlasColumns;

/// What a triangle's flags hold.
abstract final class TriFlag {
  static const doubleSided = 1;

  /// Lit by the lampstand when the eye is inside the tent.
  static const indoor = 2;

  /// Drawn before everything else, in mesh order: the ground.
  static const ground = 4;

  /// Unshaded: flames.
  static const emissive = 8;

  /// The lie of the land: drawn before even the ground, sorted far to near
  /// among itself, for everything built stands on it.
  static const terrain = 16;

  /// Laid on the land and sorted with it, as if [overlayLead] cubits nearer
  /// than it is: rivers, trees and whatever else stands on the land far off,
  /// so it shows over the ground beneath it but not through a ridge before
  /// it.
  static const overlay = 32;
  static const overlayLead = 220.0;

  /// Set into the land where the land is not cut away for it, as a pool
  /// or a tunnel: never hidden by the land or the ground
  /// ([RenderOptions.landHides], [RenderOptions.groundHides]), which would
  /// otherwise take it as lying behind them.
  static const sunk = 64;

  /// Gold, silver or bronze: the GPU renderer has it gleam in the lights
  /// and mirror the sky. Set by [MeshBuilder] from the texture and colour.
  static const metal = 128;
}

/// The textures that are of metal, and the colours that are when laid on
/// plain ([Tex.solid]): the models' golds, silvers, bronzes and brasses.
const _metalTex = {
  Tex.burnishedBrass,
  Tex.goldCarved,
  Tex.goldPlanks,
  Tex.goldPlates,
  Tex.bronzeDoor,
  Tex.bronzeNet,
  Tex.vine,
};
const _metalColors = {
  0xFFE3B649, 0xFFE5B84A, 0xFFAF8126, // gold
  0xFFD2D6DC, 0xFFD2D6DB, 0xFF9DA3AA, // silver
  0xFFB27A42, 0xFFC08A3E, 0xFF8C6128, 0xFFC8963E, // bronze and brass
  0xFFC99B4E, 0xFFDDB466, 0xFF9A7236,
};

/// The triangles of a scene, flat in typed arrays.
class Mesh {
  Mesh._(
    this.positions,
    this.uvs,
    this.normals,
    this.colors,
    this.parts,
    this.layers,
    this.flags,
    this.motions,
  );

  /// Nine per triangle.
  final Float32List positions;

  /// Six per triangle, in atlas pixels.
  final Float32List uvs;

  /// Three per triangle.
  final Float32List normals;

  /// ARGB, one per triangle.
  final Int32List colors;

  /// Index into the scene's parts, or -1 for none (the ground).
  final Int16List parts;
  final Uint8List layers;
  final Uint8List flags;

  /// The motion each triangle moves with ([MeshBuilder.motion]), or 0 for
  /// none.
  final Uint8List motions;

  int get length => colors.length;

  /// The triangles of every part but [parts], as they were: a model with
  /// some of what it was built from taken away.
  Mesh without(Set<int> parts) => _only([
    for (var t = 0; t < length; t++)
      if (!parts.contains(this.parts[t])) t,
  ], keepFlags: true);

  /// Only the triangles of [parts]: one thing of a model, to be seen on its
  /// own.
  Mesh subset(Set<int> parts) => _only([
    for (var t = 0; t < length; t++)
      if (parts.contains(this.parts[t])) t,
  ]);

  Mesh _only(List<int> keep, {bool keepFlags = false}) {
    final n = keep.length;
    final out = Mesh._(
      Float32List(n * 9),
      Float32List(n * 6),
      Float32List(n * 3),
      Int32List(n),
      Int16List(n),
      Uint8List(n),
      Uint8List(n),
      Uint8List(n),
    );
    for (final (i, t) in keep.indexed) {
      out.positions.setRange(i * 9, i * 9 + 9, positions, t * 9);
      out.uvs.setRange(i * 6, i * 6 + 6, uvs, t * 6);
      out.normals.setRange(i * 3, i * 3 + 3, normals, t * 3);
      out.colors[i] = colors[t];
      out.parts[i] = parts[t];
      out.layers[i] = layers[t];
      out.motions[i] = motions[t];
      // Seen on its own, nothing stands on it and it lies on nothing: what
      // was land or ground is sorted with the rest.
      out.flags[i] = keepFlags
          ? flags[t]
          : flags[t] & ~(TriFlag.terrain | TriFlag.ground | TriFlag.overlay);
    }
    return out;
  }

  /// The same triangles, each cut in two across its longest edge till no
  /// edge is longer than [maxEdge]: seen near and turned, a long piece
  /// (a wing, a slab's face) sorted by its middle alone would flick in front
  /// of what it passes and behind it again.
  Mesh refined(double maxEdge) {
    final max2 = maxEdge * maxEdge;
    final pos = <double>[], uv = <double>[];
    final from = <int>[];
    // A triangle being cut: its corners and their texture places.
    final stack = <List<double>>[];
    for (var t = 0; t < length; t++) {
      stack.add([
        for (var k = 0; k < 3; k++) ...[
          positions[t * 9 + k * 3],
          positions[t * 9 + k * 3 + 1],
          positions[t * 9 + k * 3 + 2],
          uvs[t * 6 + k * 2],
          uvs[t * 6 + k * 2 + 1],
        ],
      ]);
      while (stack.isNotEmpty) {
        final c = stack.removeLast();
        double len2(int a, int b) {
          final dx = c[a * 5] - c[b * 5];
          final dy = c[a * 5 + 1] - c[b * 5 + 1];
          final dz = c[a * 5 + 2] - c[b * 5 + 2];
          return dx * dx + dy * dy + dz * dz;
        }

        final e0 = len2(0, 1), e1 = len2(1, 2), e2 = len2(2, 0);
        final longest = e0 >= e1 && e0 >= e2 ? 0 : (e1 >= e2 ? 1 : 2);
        if (math.max(e0, math.max(e1, e2)) <= max2) {
          for (var k = 0; k < 3; k++) {
            pos.addAll([c[k * 5], c[k * 5 + 1], c[k * 5 + 2]]);
            uv.addAll([c[k * 5 + 3], c[k * 5 + 4]]);
          }
          from.add(t);
          continue;
        }
        // Corners a, b across the longest edge, o opposite; m between a, b.
        final a = longest, b = (longest + 1) % 3, o = (longest + 2) % 3;
        List<double> corner(int i) => c.sublist(i * 5, i * 5 + 5);
        final m = [
          for (var k = 0; k < 5; k++) (c[a * 5 + k] + c[b * 5 + k]) / 2,
        ];
        // Both halves keep the winding of the whole.
        stack
          ..add([...corner(a), ...m, ...corner(o)])
          ..add([...m, ...corner(b), ...corner(o)]);
      }
    }
    final n = from.length;
    final out = Mesh._(
      Float32List.fromList(pos),
      Float32List.fromList(uv),
      Float32List(n * 3),
      Int32List(n),
      Int16List(n),
      Uint8List(n),
      Uint8List(n),
      Uint8List(n),
    );
    for (final (i, t) in from.indexed) {
      out.normals.setRange(i * 3, i * 3 + 3, normals, t * 3);
      out.colors[i] = colors[t];
      out.parts[i] = parts[t];
      out.layers[i] = layers[t];
      out.flags[i] = flags[t];
      out.motions[i] = motions[t];
    }
    return out;
  }

  /// The least and greatest corner of a box about every triangle, or null
  /// for an empty mesh.
  (V3, V3)? get bounds {
    if (length == 0) return null;
    var lx = double.infinity, ly = double.infinity, lz = double.infinity;
    var hx = -double.infinity, hy = -double.infinity, hz = -double.infinity;
    for (var i = 0; i < positions.length; i += 3) {
      final x = positions[i], y = positions[i + 1], z = positions[i + 2];
      if (x < lx) lx = x;
      if (y < ly) ly = y;
      if (z < lz) lz = z;
      if (x > hx) hx = x;
      if (y > hy) hy = y;
      if (z > hz) hz = z;
    }
    return (V3(lx, ly, lz), V3(hx, hy, hz));
  }
}

/// Builds a [Mesh]: set the current [part], [layer], [color], [tex] and
/// flags, then add shapes.
class MeshBuilder {
  final _pos = <double>[];
  final _uv = <double>[];
  final _n = <double>[];
  final _color = <int>[];
  final _part = <int>[];
  final _layer = <int>[];
  final _flags = <int>[];
  final _motion = <int>[];

  int part = -1;

  /// The motion the triangles added now move with, 1 and up, as the
  /// model numbers its motions; 0 for none.
  int motion = 0;
  int layer = 0;
  int color = 0xFFFFFFFF;
  Tex tex = Tex.solid;
  bool doubleSided = false;
  bool indoor = false;
  bool ground = false;
  bool emissive = false;
  bool terrain = false;
  bool overlay = false;
  bool sunk = false;

  /// Added to every point: builds a shape somewhere else.
  V3 origin = V3.zero;

  /// The most sides a cylinder or sphere is given: lowered for vessels
  /// drawn many times over.
  int maxSegments = 64;

  /// Quarter turns about the vertical, east toward south, applied before
  /// [origin]: builds a shape turned to face another way.
  int turns = 0;

  /// A turn of so many radians about the vertical, east toward south,
  /// applied after [turns] and before [origin].
  double yaw = 0;

  int get length => _color.length;

  /// Runs [build] with the current state restored after.
  void scoped(void Function() build) {
    final saved = (
      part,
      layer,
      color,
      tex,
      doubleSided,
      indoor,
      ground,
      emissive,
      origin,
      maxSegments,
      turns,
      terrain,
      overlay,
      yaw,
      sunk,
      motion,
    );
    build();
    part = saved.$1;
    layer = saved.$2;
    color = saved.$3;
    tex = saved.$4;
    doubleSided = saved.$5;
    indoor = saved.$6;
    ground = saved.$7;
    emissive = saved.$8;
    origin = saved.$9;
    maxSegments = saved.$10;
    turns = saved.$11;
    terrain = saved.$12;
    overlay = saved.$13;
    yaw = saved.$14;
    sunk = saved.$15;
    motion = saved.$16;
  }

  (double, double) _atlas(double u, double v) {
    final cell = tex.index;
    // The land is seen far off and at a slant, from the atlas's smaller
    // mipmaps, where a narrow margin is less than a texel and the next
    // cell bleeds in along every edge of the land's cells: it keeps to the
    // middle of its cell.
    final inset = terrain && !overlay ? 48.0 : 3.0;
    final ox = (cell % atlasColumns) * atlasCell + inset;
    final oy = (cell ~/ atlasColumns) * atlasCell + inset;
    final span = atlasCell - 2 * inset;
    return (ox + u.clamp(0.0, 1.0) * span, oy + v.clamp(0.0, 1.0) * span);
  }

  /// A triangle facing [normal], or the way its winding gives.
  void tri(
    V3 a,
    V3 b,
    V3 c, {
    V3? normal,
    (double, double) ua = (0, 0),
    (double, double) ub = (1, 0),
    (double, double) uc = (1, 1),
  }) {
    var n = (normal ?? (b - a).cross(c - a)).unit;
    if (turns % 4 != 0) {
      a = _turn(a);
      b = _turn(b);
      c = _turn(c);
      n = _turn(n);
    }
    if (yaw != 0) {
      a = _yaw(a);
      b = _yaw(b);
      c = _yaw(c);
      n = _yaw(n);
    }
    final o = origin;
    _pos.addAll([
      a.x + o.x,
      a.y + o.y,
      a.z + o.z,
      b.x + o.x,
      b.y + o.y,
      b.z + o.z,
      c.x + o.x,
      c.y + o.y,
      c.z + o.z,
    ]);
    for (final (u, v) in [ua, ub, uc]) {
      final (x, y) = _atlas(u, v);
      _uv
        ..add(x)
        ..add(y);
    }
    _n.addAll([n.x, n.y, n.z]);
    _color.add(color);
    _part.add(part);
    _layer.add(layer);
    _motion.add(motion);
    _flags.add(
      (doubleSided ? TriFlag.doubleSided : 0) |
          (indoor ? TriFlag.indoor : 0) |
          (ground ? TriFlag.ground : 0) |
          (emissive ? TriFlag.emissive : 0) |
          (terrain ? TriFlag.terrain : 0) |
          (overlay ? TriFlag.terrain | TriFlag.overlay : 0) |
          (sunk ? TriFlag.sunk : 0) |
          (!emissive &&
                  (_metalTex.contains(tex) ||
                      (tex == Tex.solid && _metalColors.contains(color)))
              ? TriFlag.metal
              : 0),
    );
  }

  V3 _yaw(V3 p) {
    final c = math.cos(yaw), s = math.sin(yaw);
    return V3(p.x * c - p.z * s, p.y, p.x * s + p.z * c);
  }

  V3 _turn(V3 p) => switch (turns % 4) {
    1 => V3(-p.z, p.y, p.x),
    2 => V3(-p.x, p.y, -p.z),
    3 => V3(p.z, p.y, -p.x),
    _ => p,
  };

  /// Keep an opaque bed at walking height to mask the terrain in sunken
  /// pools. Lift the surface just enough to separate it from the bed.
  void pool(int tint, void Function() draw) {
    scoped(() {
      tex = Tex.solid;
      color = 0xFF385D59;
      draw();
      origin = origin + const V3(0, .06, 0);
      tex = Tex.water;
      color = tint;
      draw();
    });
  }

  /// A quad a, b, c, d going round, with the texture corners in order.
  void quad(V3 a, V3 b, V3 c, V3 d, {V3? normal}) {
    if (tex == Tex.water) {
      // Uniform optical depth avoids repeating clear seams between tiles.
      const depth = 1.2;
      water(a, b, c, depth, depth, depth);
      water(a, c, d, depth, depth, depth);
      return;
    }
    tri(a, b, c, normal: normal, ua: (0, 0), ub: (1, 0), uc: (1, 1));
    tri(a, c, d, normal: normal, ua: (0, 0), ub: (1, 1), uc: (0, 1));
  }

  /// The parallelogram from [origin] along [u] and [v], cut into [nu] by
  /// [nv] cells, each showing the whole texture once.
  void grid(V3 origin, V3 u, V3 v, int nu, int nv, {V3? normal}) {
    final du = u * (1 / nu), dv = v * (1 / nv);
    final n = normal ?? u.cross(v);
    for (var i = 0; i < nu; i++) {
      for (var j = 0; j < nv; j++) {
        final a = origin + du * i.toDouble() + dv * j.toDouble();
        quad(a, a + du, a + du + dv, a + dv, normal: n);
      }
    }
  }

  /// Like [grid], with the cell count chosen so each cell is about [cell]
  /// cubits across.
  void panel(V3 origin, V3 u, V3 v, {double cell = 2, V3? normal}) => grid(
    origin,
    u,
    v,
    math.max(1, (u.length / cell).round()),
    math.max(1, (v.length / cell).round()),
    normal: normal,
  );

  /// The box at [c] with half-extent axes [ax], [ay], [az], its faces cut
  /// into cells of about [cell] cubits. [open] leaves out faces: 'top',
  /// 'bottom', '+x', '-x', '+z', '-z' (along the box's own axes).
  void frameBox(
    V3 c,
    V3 ax,
    V3 ay,
    V3 az, {
    double cell = 2.5,
    Set<String> open = const {},
  }) {
    void face(String name, V3 centre, V3 a, V3 b, V3 n) {
      if (open.contains(name)) return;
      panel(centre - a - b, a * 2, b * 2, cell: cell, normal: n);
    }

    face('+x', c + ax, az, ay, ax);
    face('-x', c - ax, ay, az, -ax);
    face('top', c + ay, ax, az, ay);
    face('bottom', c - ay, az, ax, -ay);
    face('+z', c + az, ay, ax, az);
    face('-z', c - az, ax, ay, -az);
  }

  /// The axis-aligned box from [min] to [max].
  void box(V3 min, V3 max, {double cell = 2.5, Set<String> open = const {}}) {
    final h = (max - min) * .5;
    frameBox(
      min + h,
      V3(h.x, 0, 0),
      V3(0, h.y, 0),
      V3(0, 0, h.z),
      cell: cell,
      open: open,
    );
  }

  /// A cylinder, or a cone's frustum with [r2], from [a] to [b]. Long ones
  /// are cut into pieces of at most [piece], so each sorts against what is
  /// near it.
  void cylinder(
    V3 a,
    V3 b,
    double r, {
    double? r2,
    int segments = 10,
    bool caps = true,
    bool inward = false,
    double piece = 2.5,
  }) {
    segments = math.min(segments, maxSegments);
    final rb = r2 ?? r;
    final pieces = math.max(1, ((b - a).length / piece).ceil());
    final axis = (b - a).unit;
    final p = axis.perpendicular, q = axis.cross(p);
    // Slope of the side, for the normals of a frustum.
    final slope = (r - rb) / math.max((b - a).length, 1e-6);
    V3 ring(V3 centre, double radius, int i) {
      final t = i / segments * math.pi * 2;
      return centre + (p * math.cos(t) + q * math.sin(t)) * radius;
    }

    for (var k = 0; k < pieces; k++) {
      final t0 = k / pieces, t1 = (k + 1) / pieces;
      final c0 = lerp3(a, b, t0), c1 = lerp3(a, b, t1);
      final r0 = r + (rb - r) * t0, r1 = r + (rb - r) * t1;
      for (var i = 0; i < segments; i++) {
        final t = (i + .5) / segments * math.pi * 2;
        final out = p * math.cos(t) + q * math.sin(t);
        final side = (out + axis * slope).unit;
        // The inside of a vessel faces in.
        final n = inward ? -side : side;
        quad(
          ring(c0, r0, i),
          ring(c0, r0, i + 1),
          ring(c1, r1, i + 1),
          ring(c1, r1, i),
          normal: n,
        );
      }
    }
    if (caps) {
      for (var i = 0; i < segments; i++) {
        if (r > 0) tri(a, ring(a, r, i + 1), ring(a, r, i), normal: -axis);
        if (rb > 0) tri(b, ring(b, rb, i), ring(b, rb, i + 1), normal: axis);
      }
    }
  }

  /// A flat ring about the vertical axis at [c], from radius [r0] to [r1]
  /// (a disc when [r0] is 0), facing up, or down with [down].
  void annulus(
    V3 c,
    double r0,
    double r1, {
    int segments = 16,
    bool down = false,
  }) {
    V3 at(double r, int i) {
      final t = i / segments * math.pi * 2;
      return c + V3(math.cos(t) * r, 0, math.sin(t) * r);
    }

    final n = down ? const V3(0, -1, 0) : V3.up;
    for (var i = 0; i < segments; i++) {
      if (r0 <= 0) {
        tri(c, at(r1, i), at(r1, i + 1), normal: n);
      } else {
        quad(at(r0, i), at(r1, i), at(r1, i + 1), at(r0, i + 1), normal: n);
      }
    }
  }

  void sphere(V3 c, double r, {int segments = 8, double squash = 1}) {
    segments = math.max(4, math.min(segments, maxSegments));
    final rings = math.max(3, segments ~/ 2);
    V3 at(int i, int j) {
      final phi = math.pi * j / rings - math.pi / 2;
      final th = math.pi * 2 * i / segments;
      return V3(
        math.cos(phi) * math.cos(th),
        math.sin(phi) * squash,
        math.cos(phi) * math.sin(th),
      );
    }

    for (var i = 0; i < segments; i++) {
      for (var j = 0; j < rings; j++) {
        final a = at(i, j), b = at(i + 1, j);
        final cc = at(i + 1, j + 1), d = at(i, j + 1);
        final n = (a + b + cc + d).unit;
        quad(c + a * r, c + b * r, c + cc * r, c + d * r, normal: n);
      }
    }
  }

  /// A puff of cloud about [c], [r] across and [squash] as high as it is
  /// broad, as thick through its middle as [color] is opaque: a [sphere]
  /// of [Tex.cloud], each corner telling how the puff's round face leans
  /// there. Drawn out [stretch] times as long [along] a level line, it is
  /// a streak of cloud. It may be turned about the vertical after, but not
  /// tipped.
  void puff(
    V3 c,
    double r, {
    int segments = 8,
    double squash = 1,
    V3 along = const V3(1, 0, 0),
    double stretch = 1,
  }) {
    segments = math.max(4, math.min(segments, maxSegments));
    final rings = math.max(3, segments ~/ 2);
    V3 at(int i, int j) {
      final phi = math.pi * j / rings - math.pi / 2;
      final th = math.pi * 2 * i / segments;
      final p = V3(
        math.cos(phi) * math.cos(th),
        math.sin(phi) * squash,
        math.cos(phi) * math.sin(th),
      );
      return p + along * (p.dot(along) * (stretch - 1));
    }

    // The round face at a point of the puff: square to it there.
    V3 round(V3 p) {
      final q = p - along * (p.dot(along) * (1 - 1 / (stretch * stretch)));
      return V3(q.x, q.y / (squash * squash), q.z).unit;
    }

    scoped(() {
      tex = Tex.cloud;
      for (var i = 0; i < segments; i++) {
        for (var j = 0; j < rings; j++) {
          final a = at(i, j), bb = at(i + 1, j);
          final cc = at(i + 1, j + 1), d = at(i, j + 1);
          final n = round(a + bb + cc + d);
          // As the GPU renderer finds them again from the flat face.
          final t = n.cross(n.y.abs() > .9999 ? const V3(1, 0, 0) : V3.up).unit;
          final s = n.cross(t);
          (double, double) lean(V3 p) {
            final m = round(p);
            final along = m.dot(n);
            // What faces away from the flat face leans as far as can be told.
            final k = 1 / math.max(along, .05);
            return (
              .5 + m.dot(t) * k / cloudSpread,
              .5 + m.dot(s) * k / cloudSpread,
            );
          }

          final pa = c + a * r, pb = c + bb * r;
          final pc = c + cc * r, pd = c + d * r;
          final la = lean(a), lb = lean(bb), lc = lean(cc), ld = lean(d);
          // At a pole two corners are one, and one triangle is none.
          if (j > 0) tri(pa, pb, pc, normal: n, ua: la, ub: lb, uc: lc);
          if (j + 1 < rings) tri(pa, pc, pd, normal: n, ua: la, ub: lc, uc: ld);
        }
      }
    });
  }

  /// A piece of water's face, a, b, c going round as seen from above, the
  /// water [da], [db] and [dc] cubits deep at each: of [Tex.water], and as
  /// deep in colour, where it is deep, as [color] is opaque.
  void water(V3 a, V3 b, V3 c, double da, double db, double dc) {
    (double, double) deep(double d) => ((d / waterMost).clamp(0.0, 1.0), 0);
    scoped(() {
      tex = Tex.water;
      tri(a, b, c, normal: V3.up, ua: deep(da), ub: deep(db), uc: deep(dc));
    });
  }

  /// A small eight-sided bead at [c]: pomegranates, knops.
  void bead(V3 c, double r) {
    const axes = [V3(1, 0, 0), V3(0, 0, 1), V3(-1, 0, 0), V3(0, 0, -1)];
    for (var i = 0; i < 4; i++) {
      final a = c + axes[i] * r, d = c + axes[(i + 1) % 4] * r;
      tri(
        c + V3(0, r, 0),
        d,
        a,
        normal: (axes[i] + axes[(i + 1) % 4] + V3.up).unit,
      );
      tri(
        c - V3(0, r, 0),
        a,
        d,
        normal: (axes[i] + axes[(i + 1) % 4] - V3.up).unit,
      );
    }
  }

  /// A rod along [points].
  void tube(List<V3> points, double r, {int segments = 8}) {
    for (var i = 0; i + 1 < points.length; i++) {
      cylinder(points[i], points[i + 1], r, segments: segments, caps: false);
    }
    // Close the knees and ends.
    for (final p in points) {
      sphere(p, r, segments: segments ~/ 2 * 2);
    }
  }

  /// A thin cord from [a] to [b], two crossed strips so it shows from any
  /// side.
  void cord(V3 a, V3 b, double w) {
    scoped(() {
      doubleSided = true;
      tex = Tex.solid;
      final d = (b - a).unit;
      final p = d.perpendicular * (w / 2), q = d.cross(p).unit * (w / 2);
      quad(a - p, a + p, b + p, b - p);
      quad(a - q, a + q, b + q, b - q);
    });
  }

  /// The axis-aligned rectangle from [min] to [max] (equal in one
  /// coordinate) facing [n], one of the six axis directions, cut into
  /// cells of about [cell]. Each of [holes], a rectangle (min, max) on the
  /// face, is left open and lined to [depth] behind the face, and closed
  /// there by [back] (given the hole's corner and sides, facing [n]) or a
  /// plain quad, unless [through]. A hole is a real opening, so what fills
  /// it never has to sort against the face round it.
  void rect(
    V3 n,
    V3 min,
    V3 max, {
    double cell = 2.5,
    List<(V3, V3)> holes = const [],
    double depth = .5,
    bool through = false,
    void Function(V3 corner, V3 du, V3 dv)? back,
  }) {
    final (V3 u, V3 v, V3 o) = switch ((n.x, n.y, n.z)) {
      (1, 0, 0) => (const V3(0, 0, -1), V3.up, V3(min.x, min.y, max.z)),
      (-1, 0, 0) => (const V3(0, 0, 1), V3.up, V3(min.x, min.y, min.z)),
      (0, 1, 0) => (
        const V3(1, 0, 0),
        const V3(0, 0, -1),
        V3(min.x, min.y, max.z),
      ),
      (0, -1, 0) => (
        const V3(1, 0, 0),
        const V3(0, 0, 1),
        V3(min.x, min.y, min.z),
      ),
      (0, 0, 1) => (const V3(1, 0, 0), V3.up, V3(min.x, min.y, min.z)),
      (0, 0, -1) => (const V3(-1, 0, 0), V3.up, V3(max.x, min.y, min.z)),
      _ => throw ArgumentError('rect faces an axis, not $n'),
    };
    double along(V3 p, V3 axis) => (p - o).dot(axis);
    final lu = (max - min).dot(V3(u.x.abs(), u.y.abs(), u.z.abs()));
    final lv = (max - min).dot(V3(v.x.abs(), v.y.abs(), v.z.abs()));
    final cuts = [
      for (final (a, c) in holes)
        (
          math.min(along(a, u), along(c, u)),
          math.max(along(a, u), along(c, u)),
          math.min(along(a, v), along(c, v)),
          math.max(along(a, v), along(c, v)),
        ),
    ];
    List<double> breaks(double length, Iterable<double> at) {
      final fixed = {
        0.0,
        length,
        ...at.where((t) => t > 0 && t < length),
      }.toList()..sort();
      final out = <double>[fixed.first];
      for (var i = 0; i + 1 < fixed.length; i++) {
        final span = fixed[i + 1] - fixed[i];
        if (span < 1e-6) continue;
        final k = math.max(1, (span / cell).round());
        for (var j = 1; j <= k; j++) {
          out.add(fixed[i] + span * j / k);
        }
      }
      return out;
    }

    final us = breaks(lu, [
      for (final h in cuts) ...[h.$1, h.$2],
    ]);
    final vs = breaks(lv, [
      for (final h in cuts) ...[h.$3, h.$4],
    ]);
    for (var i = 0; i + 1 < us.length; i++) {
      for (var j = 0; j + 1 < vs.length; j++) {
        final mu = (us[i] + us[i + 1]) / 2, mv = (vs[j] + vs[j + 1]) / 2;
        if (cuts.any((h) => mu > h.$1 && mu < h.$2 && mv > h.$3 && mv < h.$4)) {
          continue;
        }
        final a = o + u * us[i] + v * vs[j];
        final du = u * (us[i + 1] - us[i]), dv = v * (vs[j + 1] - vs[j]);
        // From the top, so the texture stands upright on a wall.
        quad(a + dv, a + du + dv, a + du, a, normal: n);
      }
    }
    for (final (u0, u1, v0, v1) in cuts) {
      final a = o + u * u0 + v * v0;
      final du = u * (u1 - u0), dv = v * (v1 - v0);
      final d = -n * depth;
      if (depth <= 0) continue;
      // The lining, facing into the hole.
      quad(a, a + d, a + du + d, a + du, normal: v);
      quad(a + dv, a + dv + du, a + dv + du + d, a + dv + d, normal: -v);
      quad(a, a + dv, a + dv + d, a + d, normal: u);
      quad(a + du, a + du + d, a + du + dv + d, a + du + dv, normal: -u);
      if (through) continue;
      if (back != null) {
        back(a + d, du, dv);
      } else {
        quad(a + d + dv, a + d + du + dv, a + d + du, a + d, normal: n);
      }
    }
  }

  Mesh build() => Mesh._(
    Float32List.fromList(_pos),
    Float32List.fromList(_uv),
    Float32List.fromList(_n),
    Int32List.fromList(_color),
    Int16List.fromList(_part),
    Uint8List.fromList(_layer),
    Uint8List.fromList(_flags),
    Uint8List.fromList(_motion),
  );
}

/// Where a moving piece is, from where it was built: turned by [angle]
/// about [axis] (a unit vector) through its pivot, then by [yaw] about the
/// vertical and [pitch] about the east–west line through it, and carried
/// by [offset]. Triangles that would lie wholly below [sunkBelow] are not
/// drawn, as a beast still under the sea. It is first drawn at [scale] times its
/// size.
class Pose {
  const Pose({
    this.offset = V3.zero,
    this.yaw = 0,
    this.pitch = 0,
    this.sunkBelow,
    this.axis = const V3(0, 0, 1),
    this.angle = 0,
    this.scale = 1,
  });

  /// Where it was built.
  static const rest = Pose();

  /// Not drawn at all.
  static const gone = Pose(sunkBelow: double.infinity);

  final V3 offset;
  final double yaw, pitch;
  final V3 axis;
  final double angle;

  /// How many times its built size it is drawn, about its pivot, before it
  /// is turned: a stone grown to a mountain.
  final double scale;
  final double? sunkBelow;

  bool get isRest =>
      offset.x == 0 &&
      offset.y == 0 &&
      offset.z == 0 &&
      yaw == 0 &&
      pitch == 0 &&
      angle == 0 &&
      scale == 1 &&
      sunkBelow == null;
}

/// The triangles of one motion of a mesh, moved in place: [set] lays them
/// where a [Pose] puts them, from where they were built.
class MovingPiece {
  MovingPiece(this.mesh, int motion, this.pivot) {
    for (var t = 0; t < mesh.length; t++) {
      if (mesh.motions[t] == motion) _tris.add(t);
    }
    _pos = Float32List(_tris.length * 9);
    _nor = Float32List(_tris.length * 3);
    for (final (i, t) in _tris.indexed) {
      _pos.setRange(i * 9, i * 9 + 9, mesh.positions, t * 9);
      _nor.setRange(i * 3, i * 3 + 3, mesh.normals, t * 3);
    }
  }

  final Mesh mesh;
  final V3 pivot;
  final _tris = <int>[];
  late final Float32List _pos, _nor;
  Pose _pose = Pose.rest;

  bool get isEmpty => _tris.isEmpty;

  /// Lays the piece where [p] puts it; whether that moved it.
  bool set(Pose p) {
    if (identical(p, _pose) || (p.isRest && _pose.isRest)) return false;
    _pose = p;
    final cy = math.cos(p.yaw), sy = math.sin(p.yaw);
    final cp = math.cos(p.pitch), sp = math.sin(p.pitch);
    final turn = p.angle != 0;
    final ca = math.cos(p.angle), sa = math.sin(p.angle);
    final kx = p.axis.x, ky = p.axis.y, kz = p.axis.z;
    // Turned about the axis, by Rodrigues' formula.
    (double, double, double) about(double x, double y, double z) {
      if (!turn) return (x, y, z);
      final d = (kx * x + ky * y + kz * z) * (1 - ca);
      return (
        x * ca + (ky * z - kz * y) * sa + kx * d,
        y * ca + (kz * x - kx * z) * sa + ky * d,
        z * ca + (kx * y - ky * x) * sa + kz * d,
      );
    }

    final pos = mesh.positions, nor = mesh.normals;
    final sunk = p.sunkBelow;
    for (final (i, t) in _tris.indexed) {
      var below = 0;
      for (var k = 0; k < 3; k++) {
        final o = i * 9 + k * 3;
        var (x, y, z) = about(
          (_pos[o] - pivot.x) * p.scale,
          (_pos[o + 1] - pivot.y) * p.scale,
          (_pos[o + 2] - pivot.z) * p.scale,
        );
        final x1 = x * cy - z * sy, z1 = x * sy + z * cy;
        final y2 = y * cp - z1 * sp, z2 = y * sp + z1 * cp;
        x = x1 + pivot.x + p.offset.x;
        y = y2 + pivot.y + p.offset.y;
        z = z2 + pivot.z + p.offset.z;
        pos[t * 9 + k * 3] = x;
        pos[t * 9 + k * 3 + 1] = y;
        pos[t * 9 + k * 3 + 2] = z;
        if (sunk != null && y < sunk) below++;
      }
      if (below == 3) {
        // Out of sight: every corner at the first, a triangle of no size.
        for (var k = 1; k < 3; k++) {
          pos.setRange(t * 9 + k * 3, t * 9 + k * 3 + 3, pos, t * 9);
        }
      }
      final (x, y, z) = about(_nor[i * 3], _nor[i * 3 + 1], _nor[i * 3 + 2]);
      final x1 = x * cy - z * sy, z1 = x * sy + z * cy;
      nor[t * 3] = x1;
      nor[t * 3 + 1] = y * cp - z1 * sp;
      nor[t * 3 + 2] = y * sp + z1 * cp;
    }
    return true;
  }
}

/// Where the eye is and which way it looks.
class Camera {
  Camera({
    this.position = const V3(80, 3.3, 0),
    this.yaw = math.pi,
    this.pitch = 0,
    this.fovY = 68 * math.pi / 180,
  });

  V3 position;

  /// Radians: 0 looks east, π/2 south.
  double yaw;

  /// Radians, up positive.
  double pitch;
  double fovY;

  V3 get forward => V3(
    math.cos(pitch) * math.cos(yaw),
    math.sin(pitch),
    math.cos(pitch) * math.sin(yaw),
  );

  /// Level, ignoring pitch: the way a walker steps.
  V3 get heading => V3(math.cos(yaw), 0, math.sin(yaw));
  V3 get right => forward.cross(V3.up).unit;

  Camera copy() =>
      Camera(position: position, yaw: yaw, pitch: pitch, fovY: fovY);

  /// Looks from [eye] at [target].
  static Camera looking(V3 eye, V3 target) {
    final d = (target - eye).unit;
    return Camera(
      position: eye,
      yaw: math.atan2(d.z, d.x),
      pitch: math.asin(d.y.clamp(-1.0, 1.0)),
    );
  }

  static double _angle(double a, double b, double t) {
    var d = (b - a) % (math.pi * 2);
    if (d > math.pi) d -= math.pi * 2;
    return a + d * t;
  }

  static Camera between(Camera a, Camera b, double t) => Camera(
    position: lerp3(a.position, b.position, t),
    yaw: _angle(a.yaw, b.yaw, t),
    pitch: a.pitch + (b.pitch - a.pitch) * t,
    fovY: a.fovY + (b.fovY - a.fovY) * t,
  );
}

/// How a frame is lit and what it leaves out.
class RenderOptions {
  const RenderOptions({
    this.hiddenLayers = 0,
    this.highlightPart,
    this.lamp,
    this.dark = false,
    this.hideIndoor = false,
    this.backdropLayers = 0,
    this.glow,
    this.glowAcross = 2.5,
    this.biasLayers = 0,
    this.fogStart = 150,
    this.fogRange = 1100,
    this.fogMost = .65,
    this.landHides = false,
    this.groundHides = false,
    this.hiddenParts,
  });

  /// These options with the parts [hidden] (a flag per part index) left
  /// out as well as those they already leave out.
  RenderOptions withHiddenParts(Uint8List? hidden) => hidden == null
      ? this
      : RenderOptions(
          hiddenLayers: hiddenLayers,
          highlightPart: highlightPart,
          lamp: lamp,
          dark: dark,
          hideIndoor: hideIndoor,
          backdropLayers: backdropLayers,
          glow: glow,
          glowAcross: glowAcross,
          biasLayers: biasLayers,
          fogStart: fogStart,
          fogRange: fogRange,
          fogMost: fogMost,
          landHides: landHides,
          groundHides: groundHides,
          hiddenParts: _merge(hiddenParts, hidden),
        );

  static Uint8List _merge(Uint8List? a, Uint8List b) {
    if (a == null) return b;
    final out = Uint8List(math.max(a.length, b.length));
    for (var i = 0; i < out.length; i++) {
      out[i] = (i < a.length ? a[i] : 0) | (i < b.length ? b[i] : 0);
    }
    return out;
  }

  /// A flag for each part index left out, as a station that shows the
  /// work part done: nothing is hidden past its end.
  final Uint8List? hiddenParts;

  bool hidesPart(int part) {
    final h = hiddenParts;
    return h != null && part >= 0 && part < h.length && h[part] != 0;
  }

  /// Whether the land ([TriFlag.terrain]) hides what lies behind it. The
  /// land is drawn before everything built, which would otherwise show
  /// through a ridge or a slope before it; with this, a triangle whose
  /// every corner the land hides, or buries, is left out.
  final bool landHides;

  /// Whether the ground ([TriFlag.ground]) hides what lies behind it as the
  /// land does with [landHides]: for a floor built up above the land, as a
  /// temple mount's paving, which is drawn before everything built and
  /// would otherwise show what lies below it beyond its walls.
  final bool groundHides;

  /// A bit for each layer index left out.
  final int hiddenLayers;
  final int? highlightPart;

  /// When the eye is inside the tent, the lampstand's flames: indoor
  /// triangles are lit from here rather than by the sun.
  final V3? lamp;
  final bool dark;

  /// Leave out the triangles flagged [TriFlag.indoor]: the eye is outside
  /// a covered tent and cannot see them.
  final bool hideIndoor;

  /// Layers drawn behind everything but the ground, whatever their depth:
  /// walls the eye is inside.
  final int backdropLayers;

  /// A light outdoors besides the sun, as the fire over the tent by night.
  final V3? glow;

  /// How far across that fire is, in cubits. The GPU renderer lights what
  /// stands within a great fire from every side, as the chariot within
  /// the cloud of fire about it.
  final double glowAcross;

  /// Layers drawn as if [bias] nearer than they are: outer coverings seen
  /// from outside, which nothing stands just in front of, but which hang
  /// close before what they cover.
  final int biasLayers;
  static const bias = .6;

  /// Haze: none within [fogStart], deepening over [fogRange] beyond it,
  /// to at most [fogMost].
  final double fogStart, fogRange, fogMost;
}

/// Draws a [Mesh] and remembers what it drew where, for picking.
class SceneRenderer {
  SceneRenderer(this.mesh)
    : _cam = Float64List(mesh.length * 9),
      _shade = Int32List(mesh.length),
      _visible = Uint8List(mesh.length),
      // Room besides for the land cut finer near the eye.
      _maxOut = mesh.length * 2 + 32768 {
    _outPos = Float32List(_maxOut * 6);
    _outUv = Float32List(_maxOut * 6);
    _outColor = Int32List(_maxOut);
    _outPart = Int16List(_maxOut);
    _keys = Uint32List(_maxOut);
    _scratch = Uint32List(_maxOut);
    _order = Uint32List(_maxOut);
    _sortedPos = Float32List(_maxOut * 6);
    _sortedUv = Float32List(_maxOut * 6);
    _sortedColor = Int32List(_maxOut * 3);
    _sortedPart = Int16List(_maxOut);
  }

  final Mesh mesh;
  final Float64List _cam;
  final Int32List _shade;
  final Uint8List _visible;
  final int _maxOut;
  late final Float32List _outPos, _outUv, _sortedPos, _sortedUv;
  late final Int32List _outColor, _sortedColor;
  late final Int16List _outPart, _sortedPart;
  late final Uint32List _keys, _scratch, _order;
  final _bins = Uint32List(1024);

  // Depth keys are in 0..1,000,000. Two stable ten-bit passes preserve
  // insertion order for ties without packing a triangle index into a double
  // (the largest city scenes can emit more than 2^20 triangles).
  void _sortDepth(int start, int end) {
    if (start == end) return;
    for (var shift = 0; shift <= 10; shift += 10) {
      _bins.fillRange(0, 1024, 0);
      for (var i = start; i < end; i++) {
        _bins[(_keys[i] >> shift) & 1023]++;
      }
      var offset = start;
      for (var i = 0; i < 1024; i++) {
        final count = _bins[i];
        _bins[i] = offset;
        offset += count;
      }
      final dest = shift == 0 ? _scratch : _order;
      for (var i = start; i < end; i++) {
        final src = shift == 0 ? i : _scratch[i];
        dest[_bins[(_keys[src] >> shift) & 1023]++] = src;
      }
    }
  }

  int _drawn = 0;
  static final _glowColumn = Tex.lamplight.index % atlasColumns;
  static final _glowRow = Tex.lamplight.index ~/ atlasColumns;

  static const near = 0.04;
  static final _sun = const V3(.35, .85, .45).unit;
  static const _highlight = 0xFFFFC940;

  /// The part drawn frontmost at [p] in the last frame, or null.
  int? pick(ui.Offset p) {
    for (var i = _drawn - 1; i >= 0; i--) {
      final o = i * 6;
      if (_inside(
        p.dx,
        p.dy,
        _sortedPos[o],
        _sortedPos[o + 1],
        _sortedPos[o + 2],
        _sortedPos[o + 3],
        _sortedPos[o + 4],
        _sortedPos[o + 5],
      )) {
        final part = _sortedPart[i];
        return part < 0 ? null : part;
      }
    }
    return null;
  }

  static bool _inside(
    double px,
    double py,
    double ax,
    double ay,
    double bx,
    double by,
    double cx,
    double cy,
  ) {
    final d1 = (px - bx) * (ay - by) - (ax - bx) * (py - by);
    final d2 = (px - cx) * (by - cy) - (bx - cx) * (py - cy);
    final d3 = (px - ax) * (cy - ay) - (cx - ax) * (py - ay);
    final neg = d1 < 0 || d2 < 0 || d3 < 0;
    final pos = d1 > 0 || d2 > 0 || d3 > 0;
    return !(neg && pos);
  }

  static int _mix(int c, int to, double t) {
    int ch(int shift) {
      final a = (c >> shift) & 0xFF, b = (to >> shift) & 0xFF;
      return (a + (b - a) * t).round().clamp(0, 255);
    }

    return (c & 0xFF000000) | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  static int _scale(int c, double s) {
    int ch(int shift) => (((c >> shift) & 0xFF) * s).round().clamp(0, 255);
    return (c & 0xFF000000) | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  /// Draws the scene from [camera] into [size], the sky first.
  void paint(
    ui.Canvas canvas,
    ui.Size size,
    Camera camera, {
    RenderOptions options = const RenderOptions(),
    ui.Image? atlas,
  }) {
    final w = size.width, h = size.height;
    final dark = options.dark;
    final skyTop = dark ? 0xFF0B1426 : 0xFF6E9FD0;
    final haze = dark ? 0xFF2A2C3A : 0xFFE9DFCB;
    final f = camera.forward, r = camera.right, u = r.cross(f);
    final focal = (h / 2) / math.tan(camera.fovY / 2);
    // Keep the haze on the horizon as the camera pitches.
    final horizon = h / 2 + focal * f.y / math.max(.01, u.y);
    canvas.drawRect(
      ui.Offset.zero & size,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset(0, horizon - focal * .58),
          ui.Offset(0, horizon),
          [ui.Color(skyTop), ui.Color(haze)],
        ),
    );

    final eye = camera.position;
    if (dark) _stars(canvas, w, h, f, r, u, focal);
    final m = mesh, n = m.length;
    final pos = m.positions, nor = m.normals;
    final lamp = options.lamp;
    final landHides = options.landHides || options.groundHides;
    final hides = TriFlag.terrain | (options.groundHides ? TriFlag.ground : 0);
    if (landHides) _drawLandDepth(w, h, eye, f, r, u, focal, options);

    // Camera space and shading, per triangle.
    for (var t = 0; t < n; t++) {
      _visible[t] = 0;
      if (options.hiddenLayers & (1 << m.layers[t]) != 0) continue;
      if (options.hidesPart(m.parts[t])) continue;
      if (options.hideIndoor && m.flags[t] & TriFlag.indoor != 0) continue;
      final o = t * 9;
      var cx = 0.0, cy = 0.0, cz = 0.0;
      var behind = 0;
      for (var k = 0; k < 3; k++) {
        final px = pos[o + k * 3] - eye.x;
        final py = pos[o + k * 3 + 1] - eye.y;
        final pz = pos[o + k * 3 + 2] - eye.z;
        final x = px * r.x + py * r.y + pz * r.z;
        final y = px * u.x + py * u.y + pz * u.z;
        final z = px * f.x + py * f.y + pz * f.z;
        _cam[o + k * 3] = x;
        _cam[o + k * 3 + 1] = y;
        _cam[o + k * 3 + 2] = z;
        if (z < near) behind++;
        cx += pos[o + k * 3];
        cy += pos[o + k * 3 + 1];
        cz += pos[o + k * 3 + 2];
      }
      if (behind == 3) continue;
      cx /= 3;
      cy /= 3;
      cz /= 3;
      var nx = nor[t * 3], ny = nor[t * 3 + 1], nz = nor[t * 3 + 2];
      final tx = eye.x - cx, ty = eye.y - cy, tz = eye.z - cz;
      final facing = nx * tx + ny * ty + nz * tz;
      final flags = m.flags[t];
      if (facing < 0) {
        if (flags & TriFlag.doubleSided == 0) continue;
        nx = -nx;
        ny = -ny;
        nz = -nz;
      }
      // Off screen to the side: every corner beyond the same edge.
      if (behind == 0) {
        var left = 0, rightN = 0, top = 0, bottom = 0;
        for (var k = 0; k < 3; k++) {
          final x = _cam[o + k * 3], y = _cam[o + k * 3 + 1];
          final z = _cam[o + k * 3 + 2];
          final sx = x * focal / z, sy = y * focal / z;
          if (sx < -w / 2) left++;
          if (sx > w / 2) rightN++;
          if (sy > h / 2) top++;
          if (sy < -h / 2) bottom++;
        }
        if (left == 3 || rightN == 3 || top == 3 || bottom == 3) continue;
      }
      // Wholly behind the land, left out; partly, sorted in among it.
      // What is sunk into the land the built ground alone hides.
      final sunk = flags & TriFlag.sunk != 0;
      final hiddenCorners =
          !landHides || flags & hides != 0 || (sunk && !options.groundHides)
          ? 0
          : _cornersBehindLand(o, sunk ? _groundDepth : _landDepth);
      if (hiddenCorners == 3) {
        continue;
      }
      _visible[t] = hiddenCorners == 0 ? 1 : (sunk ? 3 : 2);

      double light;
      if (flags & TriFlag.emissive != 0) {
        // A lamp's glow spread on the wall about its window is the GPU
        // renderer's alone: here the window is drawn, lit.
        if (flags & TriFlag.doubleSided != 0 &&
            m.uvs[t * 6] ~/ atlasCell == _glowColumn &&
            m.uvs[t * 6 + 1] ~/ atlasCell == _glowRow) {
          continue;
        }
        light = 1.15;
      } else if (lamp != null && flags & TriFlag.indoor != 0) {
        final lx = lamp.x - cx, ly = lamp.y - cy, lz = lamp.z - cz;
        final d2 = lx * lx + ly * ly + lz * lz;
        final d = math.sqrt(d2);
        final lambert = math.max(0.0, (nx * lx + ny * ly + nz * lz) / d);
        light = .32 + 1.05 * (.35 + .65 * lambert) / (1 + d2 * .006);
      } else {
        final lambert = math.max(0.0, nx * _sun.x + ny * _sun.y + nz * _sun.z);
        // Skylight above and weaker reflected light under eaves.
        light = dark
            ? .19 + .055 * ny + .22 * lambert
            : .49 + .11 * ny + .49 * lambert;
        if (!dark && flags & TriFlag.metal != 0 && lambert > 0) {
          // Broad sun reflection on polished metal, fading at grazing angles.
          final reflected =
              2 * lambert * facing.abs() -
              (_sun.x * tx + _sun.y * ty + _sun.z * tz);
          if (reflected > 0) {
            final d2 = tx * tx + ty * ty + tz * tz;
            final gloss = reflected * reflected / d2;
            final g4 = gloss * gloss;
            light += .42 * g4 * g4 * g4 * g4;
          }
        }
        final g = options.glow;
        if (g != null) {
          final gx = g.x - cx, gy = g.y - cy, gz = g.z - cz;
          final d2 = gx * gx + gy * gy + gz * gz;
          final towards = math.max(
            0.0,
            (nx * gx + ny * gy + nz * gz) / math.sqrt(d2),
          );
          light += (.25 + .9 * towards) / (1 + d2 * .00012);
        }
      }
      var c = _scale(m.colors[t], light);
      if (options.highlightPart != null &&
          m.parts[t] == options.highlightPart) {
        c = _mix(c, _highlight, .10);
      }
      final dist = math.sqrt(tx * tx + ty * ty + tz * tz);
      final fog = ((dist - options.fogStart) / options.fogRange).clamp(
        0.0,
        options.fogMost,
      );
      if (fog > 0) c = _mix(c, haze, fog);
      _shade[t] = c;
    }

    // Clip at the near plane, project, and key for sorting. The land goes
    // first, sorted far to near among itself; then the ground, unsorted,
    // being under everything built; then the rest, sorted.
    var out = 0;
    final cxs = List<double>.filled(4, 0), cys = List<double>.filled(4, 0);
    final czs = List<double>.filled(4, 0);
    final us = List<double>.filled(4, 0), vs = List<double>.filled(4, 0);
    var terrainEnd = 0, groundEnd = 0;
    for (final pass in const [TriFlag.terrain, TriFlag.ground, 0]) {
      for (var t = 0; t < n; t++) {
        if (_visible[t] == 0) continue;
        final flags = m.flags[t];
        final kind = flags & TriFlag.terrain != 0
            ? TriFlag.terrain
            : flags & TriFlag.ground;
        if (kind != pass) continue;
        final o = t * 9, uo = t * 6;
        final depth = (_cam[o + 2] + _cam[o + 5] + _cam[o + 8]) / 3;
        // What lies near the eye is cut finer as it is drawn: the texture
        // is laid flat on the screen, not in depth, and across a triangle
        // reaching from near the eye to far off it would swim as it moves.
        final partial = _visible[t] > 1;
        final behind = _visible[t] == 3 ? _groundDepth : _landDepth;
        void put(
          double x0,
          double y0,
          double z0,
          double u0,
          double v0,
          double x1,
          double y1,
          double z1,
          double u1,
          double v1,
          double x2,
          double y2,
          double z2,
          double u2,
          double v2,
          int level,
        ) {
          if (out >= _maxOut) return;
          final zMin = math.min(z0, math.min(z1, z2));
          final zMax = math.max(z0, math.max(z1, z2));
          var split = level < 3 && zMin < 200 && zMax > zMin * 1.5;
          if (partial) {
            // Partly behind the land: cut finer, leaving out the pieces
            // it wholly hides, till what is left is a few pixels.
            final hidden =
                _hiddenAt(behind, x0, y0, z0) +
                _hiddenAt(behind, x1, y1, z1) +
                _hiddenAt(behind, x2, y2, z2);
            if (hidden == 3 && level > 0) return;
            // Far off, a sliver left over is small: cut less deep there.
            if (hidden > 0 && level < (zMin < 300 ? 6 : 2)) {
              final reach = math.max(
                (x0 / z0 - x1 / z1).abs() + (y0 / z0 - y1 / z1).abs(),
                math.max(
                  (x1 / z1 - x2 / z2).abs() + (y1 / z1 - y2 / z2).abs(),
                  (x2 / z2 - x0 / z0).abs() + (y2 / z2 - y0 / z0).abs(),
                ),
              );
              if (reach * focal > 6) split = true;
            }
          }
          if (split) {
            final ax = (x0 + x1) / 2, ay = (y0 + y1) / 2, az = (z0 + z1) / 2;
            final au = (u0 + u1) / 2, av = (v0 + v1) / 2;
            final bx = (x1 + x2) / 2, by = (y1 + y2) / 2, bz = (z1 + z2) / 2;
            final bu = (u1 + u2) / 2, bv = (v1 + v2) / 2;
            final cx = (x2 + x0) / 2, cy = (y2 + y0) / 2, cz = (z2 + z0) / 2;
            final cu = (u2 + u0) / 2, cv = (v2 + v0) / 2;
            final l = level + 1;
            put(x0, y0, z0, u0, v0, ax, ay, az, au, av, cx, cy, cz, cu, cv, l);
            put(ax, ay, az, au, av, x1, y1, z1, u1, v1, bx, by, bz, bu, bv, l);
            put(cx, cy, cz, cu, cv, bx, by, bz, bu, bv, x2, y2, z2, u2, v2, l);
            put(ax, ay, az, au, av, bx, by, bz, bu, bv, cx, cy, cz, cu, cv, l);
            return;
          }
          final p = out * 6;
          _outPos[p] = w / 2 + x0 * focal / z0;
          _outPos[p + 1] = h / 2 - y0 * focal / z0;
          _outPos[p + 2] = w / 2 + x1 * focal / z1;
          _outPos[p + 3] = h / 2 - y1 * focal / z1;
          _outPos[p + 4] = w / 2 + x2 * focal / z2;
          _outPos[p + 5] = h / 2 - y2 * focal / z2;
          _outUv[p] = u0;
          _outUv[p + 1] = v0;
          _outUv[p + 2] = u1;
          _outUv[p + 3] = v1;
          _outUv[p + 4] = u2;
          _outUv[p + 5] = v2;
          _outColor[out] = _shade[t];
          _outPart[out] = m.parts[t];
          if (pass == TriFlag.ground) {
            _order[out] = out;
          } else if (pass == TriFlag.terrain) {
            // Far first, with depth kept as far as the mountains go; what
            // lies on the land a little nearer than it is. A piece of land
            // cut finer keys on its own depth.
            final own = level > 0 ? (z0 + z1 + z2) / 3 : depth;
            final d = flags & TriFlag.overlay != 0
                ? math.max(0.0, own - TriFlag.overlayLead)
                : own;
            final q = (1e6 - math.min(d, 1.2e5) * 8).floor();
            _keys[out] = q;
          } else {
            // Far first: a larger key sorts later, so key on nearness.
            // A backdrop keys below everything else.
            final backdrop = options.backdropLayers & (1 << m.layers[t]) != 0;
            final biased = options.biasLayers & (1 << m.layers[t]) != 0
                ? math.max(0.0, depth - RenderOptions.bias)
                : depth;
            // Fine within the courts, coarser out over the city.
            final near = biased < 1500
                ? biased * 64
                : 96000 + math.min(biased - 1500, 10000.0) * 4;
            final q = ((backdrop ? 7e5 : 1e6) - near).floor();
            _keys[out] = q;
          }
          out++;
        }

        // Most triangles are entirely in front. Pass their vertices
        // straight through without copying to the clipping polygon.
        if (_cam[o + 2] >= near && _cam[o + 5] >= near && _cam[o + 8] >= near) {
          put(
            _cam[o],
            _cam[o + 1],
            _cam[o + 2],
            m.uvs[uo],
            m.uvs[uo + 1],
            _cam[o + 3],
            _cam[o + 4],
            _cam[o + 5],
            m.uvs[uo + 2],
            m.uvs[uo + 3],
            _cam[o + 6],
            _cam[o + 7],
            _cam[o + 8],
            m.uvs[uo + 4],
            m.uvs[uo + 5],
            0,
          );
          continue;
        }
        // Sutherland–Hodgman against z = near.
        var count = 0;
        for (var k = 0; k < 3; k++) {
          final k2 = (k + 1) % 3;
          final az = _cam[o + k * 3 + 2], bz = _cam[o + k2 * 3 + 2];
          final aIn = az >= near, bIn = bz >= near;
          if (aIn) {
            cxs[count] = _cam[o + k * 3];
            cys[count] = _cam[o + k * 3 + 1];
            czs[count] = az;
            us[count] = m.uvs[uo + k * 2];
            vs[count] = m.uvs[uo + k * 2 + 1];
            count++;
          }
          if (aIn != bIn) {
            final s = (near - az) / (bz - az);
            cxs[count] =
                _cam[o + k * 3] + (_cam[o + k2 * 3] - _cam[o + k * 3]) * s;
            cys[count] =
                _cam[o + k * 3 + 1] +
                (_cam[o + k2 * 3 + 1] - _cam[o + k * 3 + 1]) * s;
            czs[count] = near;
            us[count] =
                m.uvs[uo + k * 2] +
                (m.uvs[uo + k2 * 2] - m.uvs[uo + k * 2]) * s;
            vs[count] =
                m.uvs[uo + k * 2 + 1] +
                (m.uvs[uo + k2 * 2 + 1] - m.uvs[uo + k * 2 + 1]) * s;
            count++;
          }
        }
        if (count < 3) continue;
        for (var fan = 1; fan + 1 < count; fan++) {
          final i = fan, j = fan + 1;
          put(
            cxs[0],
            cys[0],
            czs[0],
            us[0],
            vs[0], //
            cxs[i],
            cys[i],
            czs[i],
            us[i],
            vs[i],
            cxs[j],
            cys[j],
            czs[j],
            us[j],
            vs[j],
            0,
          );
        }
      }
      if (pass == TriFlag.terrain) terrainEnd = out;
      if (pass == TriFlag.ground) groundEnd = out;
    }

    // Sort the land and the rest far to near; the ground keeps its order.
    _sortDepth(0, terrainEnd);
    _sortDepth(groundEnd, out);
    for (var i = 0; i < out; i++) {
      final src = _order[i];
      for (var k = 0; k < 6; k++) {
        _sortedPos[i * 6 + k] = _outPos[src * 6 + k];
        _sortedUv[i * 6 + k] = _outUv[src * 6 + k];
      }
      for (var k = 0; k < 3; k++) {
        _sortedColor[i * 3 + k] = _outColor[src];
      }
      _sortedPart[i] = _outPart[src];
    }
    _drawn = out;
    if (out == 0) return;

    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.sublistView(_sortedPos, 0, out * 6),
      textureCoordinates: atlas == null
          ? null
          : Float32List.sublistView(_sortedUv, 0, out * 6),
      colors: Int32List.sublistView(_sortedColor, 0, out * 3),
    );
    final paint = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
    if (atlas != null) {
      paint.shader = ui.ImageShader(
        atlas,
        ui.TileMode.clamp,
        ui.TileMode.clamp,
        Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
        filterQuality: ui.FilterQuality.medium,
      );
    }
    canvas.drawVertices(vertices, ui.BlendMode.modulate, paint);
    vertices.dispose();
  }

  /// The land's nearness (1 / depth) over the frame, in cells of
  /// [_landCell] pixels; 0 where no land is.
  Float32List _landDepth = Float32List(0);

  /// The same for the built ground ([TriFlag.ground]) alone, which hides
  /// what is sunk into the land.
  Float32List _groundDepth = Float32List(0);
  int _landW = 0, _landH = 0;
  double _landFocal = 0, _landHalfW = 0, _landHalfH = 0;
  static const _landCell = 2.0;

  /// Lays the land's triangles into [_landDepth], nearest kept.
  void _drawLandDepth(
    double w,
    double h,
    V3 eye,
    V3 f,
    V3 r,
    V3 u,
    double focal,
    RenderOptions options,
  ) {
    final bw = (w / _landCell).ceil(), bh = (h / _landCell).ceil();
    if (_landDepth.length != bw * bh) {
      _landDepth = Float32List(bw * bh);
      _groundDepth = Float32List(bw * bh);
    }
    _landDepth.fillRange(0, _landDepth.length, 0);
    _groundDepth.fillRange(0, _groundDepth.length, 0);
    _landW = bw;
    _landH = bh;
    _landFocal = focal / _landCell;
    _landHalfW = w / 2 / _landCell;
    _landHalfH = h / 2 / _landCell;
    final m = mesh, pos = m.positions;
    final xs = Float64List(3), ys = Float64List(3), zs = Float64List(3);
    final px = Float64List(4), py = Float64List(4), pz = Float64List(4);
    for (var t = 0; t < m.length; t++) {
      final kind = m.flags[t] & TriFlag.terrain != 0
          ? TriFlag.terrain
          : m.flags[t] & TriFlag.ground;
      if (kind == 0) continue;
      if (kind == TriFlag.terrain && !options.landHides) continue;
      if (kind == TriFlag.ground && !options.groundHides) continue;
      if (m.flags[t] & TriFlag.overlay != 0) continue;
      if (options.hiddenLayers & (1 << m.layers[t]) != 0) continue;
      if (options.hidesPart(m.parts[t])) continue;
      final o = t * 9;
      var behind = 0;
      for (var k = 0; k < 3; k++) {
        final dx = pos[o + k * 3] - eye.x;
        final dy = pos[o + k * 3 + 1] - eye.y;
        final dz = pos[o + k * 3 + 2] - eye.z;
        xs[k] = dx * r.x + dy * r.y + dz * r.z;
        ys[k] = dx * u.x + dy * u.y + dz * u.z;
        zs[k] = dx * f.x + dy * f.y + dz * f.z;
        if (zs[k] < near) behind++;
      }
      if (behind == 3) continue;
      // Clip at the near plane: a triangle, or a quad of two.
      var count = 0;
      for (var k = 0; k < 3; k++) {
        final j = (k + 1) % 3;
        final aIn = zs[k] >= near, bIn = zs[j] >= near;
        if (aIn) {
          px[count] = xs[k];
          py[count] = ys[k];
          pz[count] = zs[k];
          count++;
        }
        if (aIn != bIn) {
          final s = (near - zs[k]) / (zs[j] - zs[k]);
          px[count] = xs[k] + (xs[j] - xs[k]) * s;
          py[count] = ys[k] + (ys[j] - ys[k]) * s;
          pz[count] = near;
          count++;
        }
      }
      for (var fan = 1; fan + 1 < count; fan++) {
        _rasterLand(
          kind == TriFlag.ground,
          px[0],
          py[0],
          pz[0], //
          px[fan],
          py[fan],
          pz[fan],
          px[fan + 1],
          py[fan + 1],
          pz[fan + 1],
        );
      }
    }
  }

  void _rasterLand(
    bool ground,
    double x0,
    double y0,
    double z0,
    double x1,
    double y1,
    double z1,
    double x2,
    double y2,
    double z2,
  ) {
    final fo = _landFocal;
    final ax = _landHalfW + x0 * fo / z0, ay = _landHalfH - y0 * fo / z0;
    final bx = _landHalfW + x1 * fo / z1, by = _landHalfH - y1 * fo / z1;
    final cx = _landHalfW + x2 * fo / z2, cy = _landHalfH - y2 * fo / z2;
    final area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
    if (area.abs() < 1e-9) return;
    final ia = 1 / z0, ib = 1 / z1, ic = 1 / z2;
    final i0 = math.max(0, math.min(ax, math.min(bx, cx)).floor());
    final i1 = math.min(_landW - 1, math.max(ax, math.max(bx, cx)).ceil());
    final j0 = math.max(0, math.min(ay, math.min(by, cy)).floor());
    final j1 = math.min(_landH - 1, math.max(ay, math.max(by, cy)).ceil());
    if (i0 > i1 || j0 > j1) return;
    final inv = 1 / area;
    final d = _landDepth, g = _groundDepth;
    for (var j = j0; j <= j1; j++) {
      final sy = j + .5;
      for (var i = i0; i <= i1; i++) {
        final sx = i + .5;
        final wa = ((bx - sx) * (cy - sy) - (by - sy) * (cx - sx)) * inv;
        final wb = ((cx - sx) * (ay - sy) - (cy - sy) * (ax - sx)) * inv;
        final wc = 1 - wa - wb;
        if (wa < 0 || wb < 0 || wc < 0) continue;
        final near = wa * ia + wb * ib + wc * ic;
        final k = j * _landW + i;
        if (near > d[k]) d[k] = near;
        if (ground && near > g[k]) g[k] = near;
      }
    }
  }

  /// 1 when the land hides the point at camera ([x], [y], [z]), else 0:
  /// it lies farther than the land drawn where it falls, with a little
  /// leeway for what stands on the land or follows it, or is set a little
  /// into it. A point beyond the frame's edge is judged by the land at
  /// the edge, so that a triangle reaching past it is not drawn whole
  /// over the land for the sake of a corner no one sees.
  int _hiddenAt(Float32List depth, double x, double y, double z) {
    if (z < near) return 0;
    final sx = _landHalfW + x * _landFocal / z;
    final sy = _landHalfH - y * _landFocal / z;
    if (!sx.isFinite || !sy.isFinite) return 0;
    final i = sx.floor().clamp(0, _landW - 1);
    final j = sy.floor().clamp(0, _landH - 1);
    final land = depth[j * _landW + i];
    return land > 0 && z > 1.02 / land + 1.5 ? 1 : 0;
  }

  /// How many corners of the triangle at [o] in [_cam] the land hides:
  /// those lying farther than the land drawn where they fall.
  int _cornersBehindLand(int o, Float32List depth) {
    var hidden = 0;
    for (var k = 0; k < 3; k++) {
      hidden += _hiddenAt(
        depth,
        _cam[o + k * 3],
        _cam[o + k * 3 + 1],
        _cam[o + k * 3 + 2],
      );
    }
    return hidden;
  }

  static final List<V3> _starDirections = () {
    final rnd = math.Random(40);
    final out = <V3>[];
    while (out.length < 420) {
      final d = V3(
        rnd.nextDouble() * 2 - 1,
        rnd.nextDouble(),
        rnd.nextDouble() * 2 - 1,
      );
      final l = d.length;
      if (l > 1 || l < .1 || d.y / l < .06) continue;
      out.add(d * (1 / l));
    }
    return out;
  }();

  static void _stars(
    ui.Canvas canvas,
    double w,
    double h,
    V3 f,
    V3 r,
    V3 u,
    double focal,
  ) {
    final bright = <ui.Offset>[], dim = <ui.Offset>[];
    for (var i = 0; i < _starDirections.length; i++) {
      final d = _starDirections[i];
      final z = d.dot(f);
      if (z <= .05) continue;
      final p = ui.Offset(
        w / 2 + d.dot(r) * focal / z,
        h / 2 - d.dot(u) * focal / z,
      );
      (i % 5 == 0 ? bright : dim).add(p);
    }
    final paint = ui.Paint()
      ..strokeCap = ui.StrokeCap.round
      ..color = const ui.Color(0x99FFFFFF)
      ..strokeWidth = 1.6;
    canvas.drawPoints(ui.PointMode.points, dim, paint);
    paint
      ..color = const ui.Color(0xEEFFF6E0)
      ..strokeWidth = 2.6;
    canvas.drawPoints(ui.PointMode.points, bright, paint);
  }

  /// How many triangles the last frame drew.
  int get drawn => _drawn;
}

/// A plan drawn over a station at its original elevation, including
/// stretches obscured by later buildings. It does not participate in picking.
class WalkOutline {
  const WalkOutline(this.label, this.height, this.rings);
  final String label;
  final double height;
  final List<List<(double, double)>> rings;

  void paint(ui.Canvas canvas, ui.Size size, Camera camera) {
    // Suppress the guide when walking among the features at ground level.
    if (size.isEmpty || camera.position.y <= height + 10) return;
    final f = camera.forward, r = camera.right, u = r.cross(f);
    final focal = size.height / (2 * math.tan(camera.fovY / 2));
    final path = ui.Path();
    for (final ring in rings) {
      for (final (i, (x, z)) in ring.indexed) {
        final v = V3(x, height, z) - camera.position;
        final depth = v.dot(f);
        if (depth <= SceneRenderer.near) return;
        final sx = size.width / 2 + v.dot(r) * focal / depth;
        final sy = size.height / 2 - v.dot(u) * focal / depth;
        if (i == 0) {
          path.moveTo(sx, sy);
        } else {
          path.lineTo(sx, sy);
        }
      }
      path.close();
    }
    final pen = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeJoin = ui.StrokeJoin.round
      ..color = const ui.Color(0xBB382B13)
      ..strokeWidth = 3.5;
    canvas.drawPath(path, pen);
    canvas.drawPath(
      path,
      pen
        ..color = const ui.Color(0xFFFFD360)
        ..strokeWidth = 1.7,
    );
  }
}
