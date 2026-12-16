// Renders every station of one walkthrough model to PNGs, to look at a
// change without running the app:
//
//   WALK_MODEL=herod WALK_OUT=/tmp/walk flutter test tool/render_walk_stations_test.dart
//
// WALK_STATIONS (optional) is a comma-separated list of station titles;
// WALK_EYE and WALK_TARGET ("x,y,z") render one view of their own, and
// WALK_VIEWS ("name:x,y,z>x,y,z;…") several.
// WALK_NO_LAND and WALK_NO_GROUND (set to anything) turn off the land's and
// the ground's hiding, to see which hides what.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/textures.dart';

const width = 960, height = 600;
var _paintMs = 0.0;

void main() {
  final id = Platform.environment['WALK_MODEL'] ?? 'herod';
  final out = Platform.environment['WALK_OUT'] ?? 'build/walk-stations';
  final only = (Platform.environment['WALK_STATIONS'] ?? '')
      .split(',')
      .where((s) => s.isNotEmpty)
      .toSet();
  testWidgets('walk stations', (tester) async {
    await tester.runAsync(() async {
      final atlas = walkAtlas();
      final m = allWalkModels.firstWhere((m) => m.id == id);
      Directory(out).createSync(recursive: true);
      final eye = Platform.environment['WALK_EYE'];
      final target = Platform.environment['WALK_TARGET'];
      V3 v(String s) {
        final p = s.split(',').map(double.parse).toList();
        return V3(p[0], p[1], p[2]);
      }

      final views = Platform.environment['WALK_VIEWS'];
      final stations = views != null
          ? [
              for (final view in views.split(';').where((s) => s.isNotEmpty))
                WalkStation(
                  title: view.split(':').first,
                  parts: const [],
                  eye: v(view.split(':').last.split('>').first),
                  target: v(view.split(':').last.split('>').last),
                ),
            ]
          : eye != null && target != null
          ? [
              WalkStation(
                title: 'custom',
                parts: const [],
                eye: v(eye),
                target: v(target),
              ),
            ]
          : m.stations;
      for (final (i, s) in stations.indexed) {
        if (eye == null &&
            views == null &&
            only.isNotEmpty &&
            !only.contains(s.title)) {
          continue;
        }
        final rec = ui.PictureRecorder();
        final clock = Stopwatch()..start();
        final canvas = ui.Canvas(rec);
        const size = ui.Size(width + 0.0, height + 0.0);
        SceneRenderer(m.mesh).paint(
          canvas,
          size,
          s.camera,
          options: _debug(
            m
                .view(s.eye, m.hiddenMask(s), night: s.night ?? m.night)
                .withHiddenParts(m.hiddenPartsMask(s)),
          ),
          atlas: atlas,
        );
        s.outline?.paint(canvas, size, s.camera);
        _paintMs += clock.elapsedMicroseconds / 1000;
        final image = await rec.endRecording().toImage(width, height);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final name = s.title.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
        File(
          '$out/${id}_${i.toString().padLeft(2, '0')}_$name.png',
        ).writeAsBytesSync(png!.buffer.asUint8List());
      }
      // ignore: avoid_print
      print('paint: ${_paintMs.toStringAsFixed(0)} ms');
    });
  });
}

RenderOptions _debug(RenderOptions o) {
  final env = Platform.environment;
  final noLand = env.containsKey('WALK_NO_LAND');
  final noGround = env.containsKey('WALK_NO_GROUND');
  if (!noLand && !noGround) return o;
  return RenderOptions(
    hiddenLayers: o.hiddenLayers,
    highlightPart: o.highlightPart,
    lamp: o.lamp,
    dark: o.dark,
    hideIndoor: o.hideIndoor,
    backdropLayers: o.backdropLayers,
    glow: o.glow,
    glowAcross: o.glowAcross,
    biasLayers: o.biasLayers,
    fogStart: o.fogStart,
    fogRange: o.fogRange,
    fogMost: o.fogMost,
    landHides: o.landHides && !noLand,
    groundHides: o.groundHides && !noGround,
    hiddenParts: o.hiddenParts,
  );
}
