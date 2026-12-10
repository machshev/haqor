// Looks for walls seen through: a surface built with one face that the
// walker can see from its other side, where the renderer leaves it out (it
// draws a triangle only from the side its normal faces, unless it is
// [TriFlag.doubleSided]). Run with tool/check-walk-backfaces.sh.
//
// From every point of a grid the walker reaches walking from the stations,
// on every floor it reaches there, it looks four ways, lays everything
// within reach into a depth buffer from both sides, and counts the pixels
// where the nearest surface is a back face with nothing front-facing close
// behind it (a lining within a shell is not seen through). Those are
// reported by part, with the worst view of each, and with WALK_OUT a render
// of it marked magenta.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/collision.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/scene.dart';

const _w = 96, _h = 72;
const _near = .25;

void main() {
  final env = Platform.environment;
  String? value(String name) => (env[name] ?? '').isEmpty ? null : env[name];
  final only = value('WALK_MODEL');
  final out = value('WALK_OUT');
  final step = double.tryParse(env['WALK_STEP'] ?? '') ?? 10;
  final reach = double.tryParse(env['WALK_REACH'] ?? '') ?? 250;
  final threshold = int.tryParse(env['WALK_THRESHOLD'] ?? '') ?? 25;
  final bounds = value('WALK_BOUNDS')?.split(',').map(double.parse).toList();

  testWidgets('walkthrough back-face check', (tester) async {
    await tester.runAsync(() async {
      if (out != null) Directory(out).createSync(recursive: true);
      for (final model in allWalkModels) {
        if (only != null && model.id != only) continue;
        final worst = <String, _View>{};
        final views = <String, int>{};
        var count = 0;
        for (final eye in _standing(model, step, bounds)) {
          for (var k = 0; k < 4; k++) {
            final v = _check(model, eye, k * math.pi / 2, reach);
            count++;
            for (final e in v.parts.entries) {
              if (e.value < threshold) continue;
              views[e.key] = (views[e.key] ?? 0) + 1;
              final w = worst[e.key];
              if (w == null || e.value > w.parts[e.key]!) worst[e.key] = v;
            }
          }
        }
        final keys = views.keys.toList()..sort((a, b) => views[b]! - views[a]!);
        stdout.writeln('${model.id}: $count views, ${keys.length} part(s)');
        for (final key in keys) {
          final v = worst[key]!;
          stdout.writeln(
            '  $key: ${views[key]} view(s); worst ${v.parts[key]} px at '
            'eye ${_p(v.eye)} yaw ${(v.yaw * 180 / math.pi).round()}',
          );
          if (out != null) {
            final name = key.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
            await _save(model, v, '$out/${model.id}_$name.png');
          }
        }
      }
    });
  }, timeout: const Timeout(Duration(hours: 2)));
}

String _p(V3 v) =>
    '${v.x.toStringAsFixed(1)},${v.y.toStringAsFixed(1)},'
    '${v.z.toStringAsFixed(1)}';

/// The eyes of one standing at the points of a grid [step] apart that the
/// walker reaches from the stations, walking (within [bounds], x0,z0,x1,z1,
/// or the stations' reach): on every floor they come to.
Iterable<V3> _standing(WalkModel model, double step, List<double>? bounds) {
  var x0 = double.infinity, z0 = double.infinity;
  var x1 = -double.infinity, z1 = -double.infinity;
  if (bounds != null) {
    (x0, z0, x1, z1) = (bounds[0], bounds[1], bounds[2], bounds[3]);
  } else {
    for (final s in model.stations) {
      x0 = math.min(x0, s.eye.x - 100);
      x1 = math.max(x1, s.eye.x + 100);
      z0 = math.min(z0, s.eye.z - 100);
      z1 = math.max(z1, s.eye.z + 100);
    }
  }
  final w = Walker(model);
  // From [p] toward [to] in strides as the page takes them; where it ends.
  V3 walk(V3 p, V3 to) {
    for (var i = 0; i < 400; i++) {
      final d = V3(to.x - p.x, 0, to.z - p.z);
      if (d.length < .1) break;
      final q = w.walk(p, d.length < .4 ? d : d.unit * .4);
      if ((q.x - p.x).abs() + (q.z - p.z).abs() < 1e-4) return q;
      p = w.settle(q, 1 / 60) ?? q;
      for (var k = 0; k < 600; k++) {
        final s = w.settle(p, 1 / 60);
        if (s == null) break;
        p = s;
      }
    }
    return p;
  }

  String key(int ix, int iz, double y) => '$ix,$iz,${(y * 2).round()}';
  final seen = <String, V3>{};
  final queue = <(int, int, V3)>[];
  void reach(int ix, int iz, V3 from) {
    final to = V3(x0 + ix * step, 0, z0 + iz * step);
    if (to.x > x1 || to.z > z1 || ix < 0 || iz < 0) return;
    final p = walk(from, to);
    if ((p.x - to.x).abs() + (p.z - to.z).abs() > .2) return;
    final k = key(ix, iz, p.y);
    if (seen.containsKey(k)) return;
    seen[k] = p;
    queue.add((ix, iz, p));
  }

  for (final s in model.stations) {
    final p = w.stand(s.eye);
    if (p.x < x0 || p.x > x1 || p.z < z0 || p.z > z1) continue;
    reach(((p.x - x0) / step).round(), ((p.z - z0) / step).round(), p);
  }
  for (var i = 0; i < queue.length; i++) {
    final (ix, iz, p) = queue[i];
    reach(ix + 1, iz, p);
    reach(ix - 1, iz, p);
    reach(ix, iz + 1, p);
    reach(ix, iz - 1, p);
  }
  return seen.values;
}

class _View {
  _View(this.eye, this.yaw, this.parts, this.mask);
  final V3 eye;
  final double yaw;

  /// Back-face pixels by "layer/part".
  final Map<String, int> parts;
  final Uint8List mask;
}

_View _check(WalkModel model, V3 eye, double yaw, double reach) {
  final m = model.mesh, pos = m.positions, nor = m.normals;
  final o = model.view(eye, 0);
  final cam = Camera(position: eye, yaw: yaw);
  final f = cam.forward, r = cam.right, u = r.cross(f);
  final focal = (_h / 2) / math.tan(cam.fovY / 2);
  final depth = Float64List(_w * _h)..fillRange(0, _w * _h, double.infinity);
  final tri = Int32List(_w * _h)..fillRange(0, _w * _h, -1);
  final back = Uint8List(_w * _h);
  // The nearest front face, what the renderer shows where a back face is
  // left out.
  final front = Float64List(_w * _h)..fillRange(0, _w * _h, double.infinity);
  final c = Float64List(9);
  final reach2 = reach * reach;
  for (var t = 0; t < m.length; t++) {
    if (o.hiddenLayers & (1 << m.layers[t]) != 0) continue;
    if (o.hidesPart(m.parts[t])) continue;
    if (o.hideIndoor && m.flags[t] & TriFlag.indoor != 0) continue;
    final b = t * 9;
    final cx = (pos[b] + pos[b + 3] + pos[b + 6]) / 3 - eye.x;
    final cy = (pos[b + 1] + pos[b + 4] + pos[b + 7]) / 3 - eye.y;
    final cz = (pos[b + 2] + pos[b + 5] + pos[b + 8]) / 3 - eye.z;
    if (cx * cx + cy * cy + cz * cz > reach2) continue;
    var behind = 0;
    for (var k = 0; k < 3; k++) {
      final px = pos[b + k * 3] - eye.x, py = pos[b + k * 3 + 1] - eye.y;
      final pz = pos[b + k * 3 + 2] - eye.z;
      c[k * 3] = px * r.x + py * r.y + pz * r.z;
      c[k * 3 + 1] = px * u.x + py * u.y + pz * u.z;
      c[k * 3 + 2] = px * f.x + py * f.y + pz * f.z;
      if (c[k * 3 + 2] < _near) behind++;
    }
    if (behind == 3) continue;
    final facing =
        -(nor[t * 3] * cx + nor[t * 3 + 1] * cy + nor[t * 3 + 2] * cz);
    final isBack = facing < 0 && m.flags[t] & TriFlag.doubleSided == 0;
    _raster(c, focal, (i, z) {
      if (!isBack && z < front[i]) front[i] = z;
      // Two faces in one plane, back to back: the front one is seen.
      final tie = .02 + z * .002;
      final wasBack = back[i] == 1;
      final limit = isBack == wasBack
          ? depth[i]
          : (isBack ? depth[i] - tie : depth[i] + tie);
      if (z < limit) {
        depth[i] = z;
        tri[i] = t;
        back[i] = isBack ? 1 : 0;
      }
    });
  }
  final parts = <String, int>{};
  for (var i = 0; i < _w * _h; i++) {
    if (back[i] == 0) continue;
    // A shell within a shell (a dome's lining under its roof) shows its
    // inner face close behind: not seen through. A wall seen through shows
    // the sky, or what lies well beyond it.
    if (front[i] < depth[i] * 1.5 + 8) {
      back[i] = 0;
      continue;
    }
    final t = tri[i], p = m.parts[t];
    final key =
        '${model.layers[m.layers[t]].label}/'
        '${p < 0 ? '-' : model.parts[p].id}';
    parts[key] = (parts[key] ?? 0) + 1;
  }
  return _View(eye, yaw, parts, back);
}

/// Lays the camera-space triangle [c] into the frame, clipped at the near
/// plane, calling [put] with each pixel it covers and its depth there.
void _raster(Float64List c, double focal, void Function(int i, double z) put) {
  final px = <double>[], py = <double>[], pz = <double>[];
  for (var k = 0; k < 3; k++) {
    final j = (k + 1) % 3;
    final az = c[k * 3 + 2], bz = c[j * 3 + 2];
    if (az >= _near) {
      px.add(c[k * 3]);
      py.add(c[k * 3 + 1]);
      pz.add(az);
    }
    if ((az >= _near) != (bz >= _near)) {
      final s = (_near - az) / (bz - az);
      px.add(c[k * 3] + (c[j * 3] - c[k * 3]) * s);
      py.add(c[k * 3 + 1] + (c[j * 3 + 1] - c[k * 3 + 1]) * s);
      pz.add(_near);
    }
  }
  for (var fan = 1; fan + 1 < px.length; fan++) {
    final ids = [0, fan, fan + 1];
    final sx = [for (final i in ids) _w / 2 + px[i] * focal / pz[i]];
    final sy = [for (final i in ids) _h / 2 - py[i] * focal / pz[i]];
    final iz = [for (final i in ids) 1 / pz[i]];
    final area =
        (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (sy[1] - sy[0]);
    if (area.abs() < 1e-12) continue;
    final x0 = math.max(0, sx.reduce(math.min).floor());
    final x1 = math.min(_w - 1, sx.reduce(math.max).ceil());
    final y0 = math.max(0, sy.reduce(math.min).floor());
    final y1 = math.min(_h - 1, sy.reduce(math.max).ceil());
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final qx = x + .5, qy = y + .5;
        final a =
            ((sx[1] - qx) * (sy[2] - qy) - (sx[2] - qx) * (sy[1] - qy)) / area;
        final b =
            ((sx[2] - qx) * (sy[0] - qy) - (sx[0] - qx) * (sy[2] - qy)) / area;
        final g = 1 - a - b;
        if (a < 0 || b < 0 || g < 0) continue;
        put(y * _w + x, 1 / (a * iz[0] + b * iz[1] + g * iz[2]));
      }
    }
  }
}

/// The view as the renderer draws it, magenta where a back face is nearest.
Future<void> _save(WalkModel model, _View v, String path) async {
  const scale = 8;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  SceneRenderer(model.mesh).paint(
    canvas,
    const ui.Size(_w * scale + .0, _h * scale + .0),
    Camera(position: v.eye, yaw: v.yaw),
    options: model.view(v.eye, 0),
  );
  final paint = ui.Paint()..color = const ui.Color(0x88FF00FF);
  for (var k = 0; k < v.mask.length; k++) {
    if (v.mask[k] == 0) continue;
    canvas.drawRect(
      ui.Rect.fromLTWH(
        (k % _w) * scale + .0,
        (k ~/ _w) * scale + .0,
        scale + .0,
        scale + .0,
      ),
      paint,
    );
  }
  final img = await rec.endRecording().toImage(_w * scale, _h * scale);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}
