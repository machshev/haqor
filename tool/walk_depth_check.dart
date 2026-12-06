// Checks the walkthroughs' stations for what the renderer paints over land
// or ground that lies nearer it, and for what it leaves out though nothing
// hides it. Run with tool/check-walk-depth.sh, which explains its options.
//
// The renderer draws the land, then the ground, then everything built
// sorted far to near, leaving out what [RenderOptions.landHides] or
// [RenderOptions.groundHides] say the land or the ground hides. Here every
// station is also laid into a true depth buffer, at a low resolution, and
// the two are compared:
//
// - "shows": a pixel where land or ground is nearest, but something built
//   behind it is drawn there anyway (seen through a hill or a floor).
// - "lost": a pixel where something built is nearest, but the renderer
//   leaves it out as hidden.
//
// What is marked [TriFlag.sunk] (a pool, a tunnel) is meant to show over
// the land, which is not cut away for it, and is not counted.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/scene.dart';

const _w = 200, _h = 150;
const _near = .25;

/// How far behind the land, as the renderer judges it, a point must lie to
/// be hidden: a little leeway for what stands on the land.
bool _behind(double z, double land) => land.isFinite && z > land * 1.02 + 1.5;

void main() {
  final env = Platform.environment;
  String? value(String name) => (env[name] ?? '').isEmpty ? null : env[name];
  final only = value('WALK_MODEL');
  final station = int.tryParse(env['WALK_STATION'] ?? '');
  final threshold = int.tryParse(env['WALK_THRESHOLD'] ?? '') ?? 120;
  final out = value('WALK_OUT');

  testWidgets('walkthrough depth check', (tester) async {
    await tester.runAsync(() async {
      if (out != null) Directory(out).createSync(recursive: true);
      var flagged = 0;
      for (final model in allWalkModels) {
        if (only != null && model.id != only) continue;
        for (var i = 0; i < model.stations.length; i++) {
          if (station != null && i + 1 != station) continue;
          final r = _check(model, i);
          final over = r.shows >= threshold || r.lost >= threshold;
          if (over) flagged++;
          final parts = r.parts.entries.toList()
            ..sort((a, b) => b.value - a.value);
          stdout.writeln(
            '${over ? '!' : ' '} ${model.id} ${i + 1} '
            '"${model.stations[i].title}" shows=${r.shows} lost=${r.lost}'
            '${parts.isEmpty ? '' : '  '}'
            '${parts.take(4).map((e) => '${e.key}:${e.value}').join(' ')}',
          );
          if (over && out != null) {
            await _save(model, i, r.mask, '$out/${model.id}_${i + 1}.png');
          }
        }
      }
      stdout.writeln(
        '$flagged station(s) with $threshold or more pixels wrong'
        '${out == null ? '' : '; marked renders in $out'}',
      );
    });
  }, timeout: const Timeout(Duration(minutes: 30)));
}

class _Result {
  _Result(this.shows, this.lost, this.parts, this.mask);
  final int shows, lost;

  /// Pixels shown wrongly, by "layer/part".
  final Map<String, int> parts;

  /// Per pixel: 0 right, 1 shown through, 2 lost.
  final Uint8List mask;
}

_Result _check(WalkModel model, int index) {
  final s = model.stations[index];
  final m = model.mesh, pos = m.positions, nor = m.normals;
  final o = model
      .view(s.eye, model.hiddenMask(s))
      .withHiddenParts(model.hiddenPartsMask(s));
  final cam = s.camera;
  final f = cam.forward, r = cam.right, u = r.cross(f);
  final eye = cam.position;
  final focal = (_h / 2) / math.tan(cam.fovY / 2);
  Float64List buffer() =>
      Float64List(_w * _h)..fillRange(0, _w * _h, double.infinity);
  // Nearest land or ground; nearest of what hides (as the renderer has
  // it); nearest built, as drawn and as it truly is.
  final under = buffer(), hider = buffer(), drawn = buffer(), every = buffer();
  final drawnTri = Int32List(_w * _h)..fillRange(0, _w * _h, -1);
  final c = Float64List(9);

  // Into camera space in [c]; false when the renderer would not draw it.
  bool prepare(int t) {
    if (o.hiddenLayers & (1 << m.layers[t]) != 0) return false;
    if (o.hidesPart(m.parts[t])) return false;
    if (o.hideIndoor && m.flags[t] & TriFlag.indoor != 0) return false;
    var behind = 0;
    var cx = 0.0, cy = 0.0, cz = 0.0;
    for (var k = 0; k < 3; k++) {
      final x = pos[t * 9 + k * 3], y = pos[t * 9 + k * 3 + 1];
      final z = pos[t * 9 + k * 3 + 2];
      cx += x;
      cy += y;
      cz += z;
      final px = x - eye.x, py = y - eye.y, pz = z - eye.z;
      c[k * 3] = px * r.x + py * r.y + pz * r.z;
      c[k * 3 + 1] = px * u.x + py * u.y + pz * u.z;
      c[k * 3 + 2] = px * f.x + py * f.y + pz * f.z;
      if (c[k * 3 + 2] < _near) behind++;
    }
    if (behind == 3) return false;
    final facing =
        nor[t * 3] * (eye.x - cx / 3) +
        nor[t * 3 + 1] * (eye.y - cy / 3) +
        nor[t * 3 + 2] * (eye.z - cz / 3);
    return facing >= 0 || m.flags[t] & TriFlag.doubleSided != 0;
  }

  final hides = TriFlag.terrain | (o.groundHides ? TriFlag.ground : 0);
  final built = <int>[];
  for (var t = 0; t < m.length; t++) {
    if (!prepare(t)) continue;
    final flags = m.flags[t];
    if (flags & (TriFlag.terrain | TriFlag.ground) == 0) {
      built.add(t);
      continue;
    }
    final hiding = flags & hides != 0 && flags & TriFlag.overlay == 0;
    _raster(c, focal, (i, z) {
      if (z < under[i]) under[i] = z;
      if (hiding && z < hider[i]) hider[i] = z;
    });
  }

  final culling = o.landHides || o.groundHides;
  for (final t in built) {
    prepare(t);
    _raster(c, focal, (i, z) {
      if (z < every[i]) every[i] = z;
    });
    // As the renderer: left out when the land hides every corner; cut finer
    // and left out where it hides it when it hides some.
    var partial = false;
    if (culling && m.flags[t] & TriFlag.sunk == 0) {
      var hidden = 0;
      for (var k = 0; k < 3; k++) {
        final z = c[k * 3 + 2];
        if (z < _near) continue;
        final sx = (_w / 2 + c[k * 3] * focal / z).floor().clamp(0, _w - 1);
        final sy = (_h / 2 - c[k * 3 + 1] * focal / z).floor().clamp(0, _h - 1);
        if (_behind(z, hider[sy * _w + sx])) hidden++;
      }
      if (hidden == 3) continue;
      partial = hidden > 0;
    }
    _raster(c, focal, (i, z) {
      if (partial && _behind(z, hider[i])) return;
      if (z < drawn[i]) {
        drawn[i] = z;
        drawnTri[i] = t;
      }
    });
  }

  var shows = 0, lost = 0;
  final parts = <String, int>{};
  final mask = Uint8List(_w * _h);
  for (var i = 0; i < _w * _h; i++) {
    final t = drawnTri[i];
    final sunk = t >= 0 && m.flags[t] & TriFlag.sunk != 0;
    if (t >= 0 &&
        !sunk &&
        under[i].isFinite &&
        drawn[i] > under[i] * 1.03 + .5) {
      shows++;
      mask[i] = 1;
      final p = m.parts[t];
      final key =
          '${model.layers[m.layers[t]].label}/'
          '${p < 0 ? '-' : model.parts[p].id}';
      parts[key] = (parts[key] ?? 0) + 1;
    } else if (every[i].isFinite &&
        every[i] < under[i] * .97 - .5 &&
        drawn[i] > every[i] * 1.03 + .5) {
      lost++;
      mask[i] = 2;
    }
  }
  return _Result(shows, lost, parts, mask);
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

/// The station as the renderer draws it, red where something shows through
/// and blue where something is lost.
Future<void> _save(WalkModel model, int i, Uint8List mask, String path) async {
  const scale = 4;
  final s = model.stations[i];
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  SceneRenderer(model.mesh).paint(
    canvas,
    const ui.Size(_w * scale + .0, _h * scale + .0),
    s.camera,
    options: model
        .view(s.eye, model.hiddenMask(s))
        .withHiddenParts(model.hiddenPartsMask(s)),
  );
  final shows = ui.Paint()..color = const ui.Color(0x88FF0000);
  final lost = ui.Paint()..color = const ui.Color(0x880000FF);
  for (var k = 0; k < mask.length; k++) {
    if (mask[k] == 0) continue;
    canvas.drawRect(
      ui.Rect.fromLTWH(
        (k % _w) * scale + .0,
        (k ~/ _w) * scale + .0,
        scale + .0,
        scale + .0,
      ),
      mask[k] == 1 ? shows : lost,
    );
  }
  final img = await rec.endRecording().toImage(_w * scale, _h * scale);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}
