// Walking on what a model is built of: its floors, steps and stairs to stand
// on and its walls to stop at, read from the mesh's own triangles so every
// model has them without being told. Hangings, doors and the veil are passed
// through, as the priest went in at the screen and through the veil.

import 'dart:math' as math;
import 'dart:typed_data';

import 'scene.dart';
import 'walk_model.dart';

/// The highest step the walker takes in their stride, in cubits.
const stepUp = 1.2;

/// From the feet to the top of the head, in cubits.
const bodyHeight = eyeHeight + .3;

/// How near the walker comes to a wall, in cubits.
const bodyRadius = .45;

/// Textures of what is passed through: hangings and doors, cloud, and
/// water, which is waded on its bed.
const _passableTex = {
  Tex.veil,
  Tex.screen,
  Tex.bronzeDoor,
  Tex.cloud,
  Tex.water,
};

/// Parts passed through by their id: the doors and hangings of the house,
/// what is not solid, the cloud and the fire, and Aaron and his sons in
/// their garments, who stand in the door of the tent.
final _passableId = RegExp(
  r'^(door|doors|gate|veil|curtain|screen|cloud|fire|glory)$'
  r'|^(aaron|sons|tunic|robe|ephod|breastplate|turban|sash)$'
  r'|(Doors|Veil|Curtain|Screen)$',
);

/// The floors and walls of a model's mesh, kept in a grid over the ground
/// for asking what is near.
class WalkCollider {
  WalkCollider(this.mesh, {Set<int> passableParts = const {}}) {
    final keep = <int>[];
    for (var t = 0; t < mesh.length; t++) {
      if (mesh.motions[t] != 0) continue;
      final f = mesh.flags[t];
      if (f & (TriFlag.terrain | TriFlag.overlay | TriFlag.emissive) != 0) {
        continue;
      }
      if (passableParts.contains(mesh.parts[t])) continue;
      if (_passableTex.contains(_texOf(t))) continue;
      keep.add(t);
    }
    var x0 = double.infinity, z0 = double.infinity;
    var x1 = -double.infinity, z1 = -double.infinity;
    for (final t in keep) {
      final p = mesh.positions;
      for (var k = 0; k < 3; k++) {
        final x = p[t * 9 + k * 3], z = p[t * 9 + k * 3 + 2];
        x0 = math.min(x0, x);
        x1 = math.max(x1, x);
        z0 = math.min(z0, z);
        z1 = math.max(z1, z);
      }
    }
    if (keep.isEmpty) x0 = z0 = x1 = z1 = 0;
    _x0 = x0;
    _z0 = z0;
    _nx = ((x1 - x0) / _cell).floor() + 1;
    _nz = ((z1 - z0) / _cell).floor() + 1;
    final cells = <int, List<int>>{};
    final wide = <int>[];
    for (final t in keep) {
      final (ax, az, bx, bz) = _boundsXZ(t);
      final i0 = _ix(ax), i1 = _ix(bx), j0 = _iz(az), j1 = _iz(bz);
      if ((i1 - i0 + 1) * (j1 - j0 + 1) > 256) {
        wide.add(t);
        continue;
      }
      for (var i = i0; i <= i1; i++) {
        for (var j = j0; j <= j1; j++) {
          (cells[j * _nx + i] ??= []).add(t);
        }
      }
    }
    _cells = {
      for (final e in cells.entries) e.key: Int32List.fromList(e.value),
    };
    _wide = Int32List.fromList(wide);
  }

  /// The colliders of each model, built when first walked.
  static final _of = Expando<WalkCollider>();

  /// [model]'s floors and walls, with its doors, hangings and the figures
  /// at its events passed through.
  static WalkCollider of(WalkModel model) => _of[model] ??= WalkCollider(
    model.mesh,
    passableParts: {
      for (final (i, p) in model.parts.indexed)
        if (_passableId.hasMatch(p.id) ||
            model.eventParts.contains(p.id) ||
            model.passableParts.contains(p.id))
          i,
    },
  );

  final Mesh mesh;
  static const _cell = 4.0;
  late final double _x0, _z0;
  late final int _nx, _nz;
  late final Map<int, Int32List> _cells;

  /// Triangles too wide to file cell by cell, asked every time.
  late final Int32List _wide;

  int _ix(double x) => ((x - _x0) / _cell).floor().clamp(0, _nx - 1);
  int _iz(double z) => ((z - _z0) / _cell).floor().clamp(0, _nz - 1);

  Tex? _texOf(int t) {
    final u = mesh.uvs[t * 6], v = mesh.uvs[t * 6 + 1];
    final i = (v ~/ atlasCell) * atlasColumns + (u ~/ atlasCell);
    return i >= 0 && i < Tex.values.length ? Tex.values[i] : null;
  }

  (double, double, double, double) _boundsXZ(int t) {
    final p = mesh.positions;
    final o = t * 9;
    return (
      math.min(p[o], math.min(p[o + 3], p[o + 6])),
      math.min(p[o + 2], math.min(p[o + 5], p[o + 8])),
      math.max(p[o], math.max(p[o + 3], p[o + 6])),
      math.max(p[o + 2], math.max(p[o + 5], p[o + 8])),
    );
  }

  /// The triangles filed near the square [r] about ([x], [z]), each once
  /// or more, that are not hidden.
  Iterable<int> _near(
    double x,
    double z,
    double r,
    int hiddenLayers,
    Uint8List? hiddenParts,
  ) sync* {
    bool shown(int t) {
      if (hiddenLayers & (1 << mesh.layers[t]) != 0) return false;
      final part = mesh.parts[t];
      return hiddenParts == null ||
          part < 0 ||
          part >= hiddenParts.length ||
          hiddenParts[part] == 0;
    }

    for (final t in _wide) {
      if (shown(t)) yield t;
    }
    for (var i = _ix(x - r); i <= _ix(x + r); i++) {
      for (var j = _iz(z - r); j <= _iz(z + r); j++) {
        final list = _cells[j * _nx + i];
        if (list == null) continue;
        for (final t in list) {
          if (shown(t)) yield t;
        }
      }
    }
  }

  /// The highest floor under ([x], [z]) no higher than [top], or null for
  /// none: whatever is more level than steep, as a pavement, a step or the
  /// top of a stair.
  double? floorBelow(
    double x,
    double z,
    double top, {
    int hiddenLayers = 0,
    Uint8List? hiddenParts,
  }) {
    double? best;
    final p = mesh.positions;
    for (final t in _near(x, z, 0, hiddenLayers, hiddenParts)) {
      if (mesh.normals[t * 3 + 1].abs() < .5) continue;
      final o = t * 9;
      final ax = p[o], ay = p[o + 1], az = p[o + 2];
      final bx = p[o + 3], by = p[o + 4], bz = p[o + 5];
      final cx = p[o + 6], cy = p[o + 7], cz = p[o + 8];
      final d = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz);
      if (d.abs() < 1e-9) continue;
      final l1 = ((bz - cz) * (x - cx) + (cx - bx) * (z - cz)) / d;
      final l2 = ((cz - az) * (x - cx) + (ax - cx) * (z - cz)) / d;
      final l3 = 1 - l1 - l2;
      const e = -1e-6;
      if (l1 < e || l2 < e || l3 < e) continue;
      final y = l1 * ay + l2 * by + l3 * cy;
      if (y > top + 1e-6) continue;
      if (best == null || y > best) best = y;
    }
    return best;
  }

  /// Whether a body of radius [r] standing at ([x], [z]) meets anything
  /// between the heights [lo] and [hi]: a wall, a pillar, a vessel, a stair
  /// too high to step on.
  bool blocked(
    double x,
    double z,
    double lo,
    double hi, {
    double r = bodyRadius,
    int hiddenLayers = 0,
    Uint8List? hiddenParts,
  }) =>
      blocker(
        x,
        z,
        lo,
        hi,
        r: r,
        hiddenLayers: hiddenLayers,
        hiddenParts: hiddenParts,
      ) >=
      0;

  /// The triangle that [blocked] meets, or -1.
  int blocker(
    double x,
    double z,
    double lo,
    double hi, {
    double r = bodyRadius,
    int hiddenLayers = 0,
    Uint8List? hiddenParts,
  }) {
    final p = mesh.positions;
    final poly = <double>[];
    for (final t in _near(x, z, r, hiddenLayers, hiddenParts)) {
      final o = t * 9;
      final y0 = math.min(p[o + 1], math.min(p[o + 4], p[o + 7]));
      final y1 = math.max(p[o + 1], math.max(p[o + 4], p[o + 7]));
      if (y1 < lo || y0 > hi) continue;
      final (ax, az, bx, bz) = _boundsXZ(t);
      if (ax > x + r || bx < x - r || az > z + r || bz < z - r) continue;
      poly.clear();
      _clip(p, o, lo, hi, poly);
      if (poly.isEmpty) continue;
      if (_distance2(poly, x, z) <= r * r) return t;
    }
    return -1;
  }

  /// The triangle at [o] cut to the heights [lo]..[hi], as x, z pairs.
  static void _clip(
    Float32List p,
    int o,
    double lo,
    double hi,
    List<double> out,
  ) {
    var pts = <double>[for (var k = 0; k < 9; k++) p[o + k]];
    for (final (h, below) in [(lo, false), (hi, true)]) {
      final next = <double>[];
      final n = pts.length ~/ 3;
      for (var k = 0; k < n; k++) {
        final a = k * 3, b = ((k + 1) % n) * 3;
        final ay = pts[a + 1], by = pts[b + 1];
        final aIn = below ? ay <= h : ay >= h;
        final bIn = below ? by <= h : by >= h;
        if (aIn) next.addAll([pts[a], ay, pts[a + 2]]);
        if (aIn != bIn) {
          final s = (h - ay) / (by - ay);
          next.addAll([
            pts[a] + (pts[b] - pts[a]) * s,
            h,
            pts[a + 2] + (pts[b + 2] - pts[a + 2]) * s,
          ]);
        }
      }
      pts = next;
      if (pts.isEmpty) return;
    }
    for (var k = 0; k < pts.length; k += 3) {
      out
        ..add(pts[k])
        ..add(pts[k + 2]);
    }
  }

  /// The square of the distance across the ground from ([x], [z]) to the
  /// polygon [poly] (x, z pairs): 0 within it.
  static double _distance2(List<double> poly, double x, double z) {
    final n = poly.length ~/ 2;
    if (n == 1) {
      final dx = poly[0] - x, dz = poly[1] - z;
      return dx * dx + dz * dz;
    }
    var inside = n >= 3;
    var sign = 0;
    var best = double.infinity;
    for (var k = 0; k < n; k++) {
      final ax = poly[k * 2], az = poly[k * 2 + 1];
      final bx = poly[(k + 1) % n * 2], bz = poly[(k + 1) % n * 2 + 1];
      final ex = bx - ax, ez = bz - az;
      final cross = ex * (z - az) - ez * (x - ax);
      if (cross.abs() > 1e-9) {
        final s = cross > 0 ? 1 : -1;
        if (sign == 0) {
          sign = s;
        } else if (s != sign) {
          inside = false;
        }
      }
      final len2 = ex * ex + ez * ez;
      final s = len2 == 0
          ? 0.0
          : (((x - ax) * ex + (z - az) * ez) / len2).clamp(0.0, 1.0);
      final dx = ax + ex * s - x, dz = az + ez * s - z;
      best = math.min(best, dx * dx + dz * dz);
    }
    // A polygon seen edge on, as a wall from above, has no inside.
    return inside && sign != 0 ? 0 : best;
  }
}

/// Someone on foot in a model: standing on its floors, stepping up and down
/// its stairs, falling from a ledge, and stopped by its walls. Positions
/// are the eye's.
class Walker {
  Walker(this.model) : collider = WalkCollider.of(model);

  final WalkModel model;
  final WalkCollider collider;

  /// What the reader has lifted away, which is not walked on or stopped at.
  int hiddenLayers = 0;
  Uint8List? hiddenParts;

  /// How fast the walker falls, in cubits a second.
  double fallSpeed = 0;

  /// The highest floor under ([x], [z]) no higher than [top]: what is built
  /// there, or the ground.
  double groundAt(double x, double z, double top) {
    final land = model.floorAt(x, z);
    final built = collider.floorBelow(
      x,
      z,
      top,
      hiddenLayers: hiddenLayers,
      hiddenParts: hiddenParts,
    );
    return built == null ? land : math.max(land, built);
  }

  /// Whether the walker may stand at ([x], [z]) with their feet at [feet].
  bool clear(double x, double z, double feet) => !collider.blocked(
    x,
    z,
    feet + stepUp,
    feet + bodyHeight,
    hiddenLayers: hiddenLayers,
    hiddenParts: hiddenParts,
  );

  V3 _eye(double x, double feet, double z) =>
      V3(x, math.min(feet + eyeHeight, model.ceiling), z);

  /// The eye of one standing on the floor beneath [eye]: the building's
  /// where the eye is within one, the ground elsewhere.
  V3 stand(V3 eye) {
    fallSpeed = 0;
    return _eye(eye.x, groundAt(eye.x, eye.z, eye.y), eye.z);
  }

  /// Where the eye at [eye] comes walking [by] across the ground, in
  /// strides shorter than the body is wide so as not to pass through a
  /// wall: sliding along what stops it, and stepping up a stair or down one.
  V3 walk(V3 eye, V3 by) {
    final steps = (math.sqrt(by.x * by.x + by.z * by.z) / (bodyRadius * .8))
        .ceil()
        .clamp(1, 256);
    final dx = by.x / steps, dz = by.z / steps;
    var p = eye;
    for (var i = 0; i < steps; i++) {
      var feet = p.y - eyeHeight;
      var x = (p.x + dx).clamp(-model.extent, model.extent);
      var z = (p.z + dz).clamp(-model.extent, model.extent);
      // Where the walker already stands in something, as set down there by
      // a station, they may walk out of it.
      if (!clear(x, z, feet) && clear(p.x, p.z, feet)) {
        if (clear(x, p.z, feet)) {
          z = p.z;
        } else if (clear(p.x, z, feet)) {
          x = p.x;
        } else {
          return p;
        }
      }
      final ground = groundAt(x, z, feet + stepUp);
      // Up a step, or down one while on the floor; anything deeper is a
      // fall ([settle]).
      if (ground > feet || (fallSpeed == 0 && feet - ground <= stepUp)) {
        feet = ground;
      }
      p = _eye(x, feet, z);
    }
    return p;
  }

  /// Where the eye at [eye] is after falling [dt] seconds toward the floor
  /// beneath, or null when the walker stands on it.
  V3? settle(V3 eye, double dt) {
    final feet = eye.y - eyeHeight;
    final ground = groundAt(eye.x, eye.z, feet + 1e-3);
    if (feet <= ground + 1e-4) {
      fallSpeed = 0;
      return ground - feet <= 1e-4 ? null : _eye(eye.x, ground, eye.z);
    }
    // Gravity, 9.8 m/s², in cubits.
    fallSpeed += 9.8 / cubitMetres * dt;
    final to = math.max(ground, feet - fallSpeed * dt);
    if (to == ground) fallSpeed = 0;
    return _eye(eye.x, to, eye.z);
  }
}
