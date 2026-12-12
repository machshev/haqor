// Renders the walkthrough index's thumbnails into assets/walkthroughs/: sites,
// narrative stations and isolated items. Run with
// tool/build-walk-thumbnails.sh after changing a model or its first station.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/catalogue.dart';
import 'package:haqor/src/widgets/walk_item_page.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/textures.dart';

const width = 800;

void main() {
  final only = Platform.environment['WALK_MODEL'] ?? '';
  testWidgets('walkthrough thumbnails', (tester) async {
    await tester.runAsync(() async {
      final atlas = walkAtlas();
      for (final entry in walkCatalogue(allWalkModels)) {
        final m = entry.model;
        final file = File(entry.asset);
        if (Platform.environment['WALK_MISSING'] == '1' && file.existsSync()) {
          continue;
        }
        if (only.isNotEmpty && m.id != only) continue;
        // The trees span miles. At icon size their isolated bounds
        // reduce every tree to less than one pixel.
        final landscape = entry.id == 'ezekiel-item-trees';
        final s = landscape
            ? m.stations.firstWhere((s) => s.parts.contains('trees'))
            : entry.stop ?? m.stations.first;
        final part = entry.part;
        final item = landscape || part == null
            ? null
            : WalkItemScene.of(m, part.id);
        final w = item != null
            ? 192
            : entry.stop != null
            ? 400
            : width;
        final h = item != null ? 192 : w ~/ 2;
        // What moves at every moment, as it is when the walk opens.
        for (final (i, mo) in m.motions.indexed) {
          final ever = mo.ever;
          if (ever == null) continue;
          MovingPiece(m.mesh, i + 1, mo.pivot).set(ever(Pose.rest, 0));
        }
        final rec = ui.PictureRecorder();
        SceneRenderer(item?.mesh ?? m.mesh).paint(
          ui.Canvas(rec),
          ui.Size(w.toDouble(), h.toDouble()),
          item == null ? s.camera : item.camera(item.firstOrbit),
          options: item != null
              ? WalkItemScene.options
              : m
                    .view(s.eye, m.hiddenMask(s), night: s.night ?? m.night)
                    .withHiddenParts(m.hiddenPartsMask(s)),
          atlas: atlas,
        );
        final picture = rec.endRecording();
        final image = await picture.toImage(w, h);
        picture.dispose();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        file.writeAsBytesSync(png!.buffer.asUint8List());
        // ignore: avoid_print
        print('${file.path}: ${file.lengthSync() ~/ 1024} KB');
      }
    });
  });
}
