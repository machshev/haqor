// Renders the walkthrough index's thumbnails into assets/walkthroughs/: each
// model's first station as the index shows it. Run with
// tool/build-walk-thumbnails.sh after changing a model or its first station.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/textures.dart';

const width = 800, height = 400;

void main() {
  final only = Platform.environment['WALK_MODEL'] ?? '';
  testWidgets('walkthrough thumbnails', (tester) async {
    await tester.runAsync(() async {
      final atlas = walkAtlas();
      for (final m in walkModels) {
        if (only.isNotEmpty && m.id != only) continue;
        final s = m.stations.first;
        // What moves at every moment, as it is when the walk opens.
        for (final (i, mo) in m.motions.indexed) {
          final ever = mo.ever;
          if (ever == null) continue;
          MovingPiece(m.mesh, i + 1, mo.pivot).set(ever(Pose.rest, 0));
        }
        final rec = ui.PictureRecorder();
        SceneRenderer(m.mesh).paint(
          ui.Canvas(rec),
          const ui.Size(width + 0.0, height + 0.0),
          s.camera,
          options: m
              .view(s.eye, m.hiddenMask(s), night: s.night ?? m.night)
              .withHiddenParts(m.hiddenPartsMask(s)),
          atlas: atlas,
        );
        final image = await rec.endRecording().toImage(width, height);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('assets/walkthroughs/${m.id}.png')
          ..writeAsBytesSync(png!.buffer.asUint8List());
        // ignore: avoid_print
        print('${file.path}: ${file.lengthSync() ~/ 1024} KB');
      }
    });
  });
}
