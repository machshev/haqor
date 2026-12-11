// Run with flutter test test/bench/walk_paint_bench.dart. Reports mesh size,
// triangles drawn and median recording time in microseconds (no rasterization).
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/textures.dart';

void main() => test('bench', () {
  final atlas = walkAtlas();
  for (final m in allWalkModels) {
    final r = SceneRenderer(m.mesh), s = m.stations.first;
    final opt = m
        .view(s.eye, m.hiddenMask(s), night: s.night ?? m.night)
        .withHiddenParts(m.hiddenPartsMask(s));
    final times = <int>[];
    for (int i = 0; i < 7; i++) {
      final rec = ui.PictureRecorder();
      final t = Stopwatch()..start();
      r.paint(
        ui.Canvas(rec),
        const ui.Size(960, 600),
        s.camera,
        options: opt,
        atlas: atlas,
      );
      times.add(t.elapsedMicroseconds);
      rec.endRecording().dispose();
    }
    times.sort();
    // ignore: avoid_print
    print('BENCH ${m.id} ${m.mesh.length} ${r.drawn} ${times[3]}');
  }
});
