// Exports walkthrough scenes for the GPU renderer's comparison
// (native/walk_gpu/examples/compare.rs), each drawn too by the Dart
// renderer, timed:
//
//   OUT=/some/dir MODELS=herod,tabernacle flutter test test/bench/walk_gpu_export.dart
//
// VIEWS (optional) draws views of one's own in place of the stations:
// "name=ex,ey,ez>tx,ty,tz" joined by ";", "@night" after one for the night.
// NIGHT (set to anything) draws every station by night.
//
// Writes <id>.mesh (the mesh and atlas, laid out as the GpuWalkLoad signal
// is), <id>.json (the stations' views) and <id>-<n>-dart.png.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/textures.dart';

const width = 1280, height = 720;

void main() {
  final out = Platform.environment['OUT'];
  final wanted = (Platform.environment['MODELS'] ?? 'tabernacle,herod').split(
    ',',
  );
  testWidgets('export', (tester) async {
    if (out == null) return;
    await tester.runAsync(() async {
      final atlas = walkAtlas();
      final rgba = (await atlas.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!.buffer.asUint8List();
      for (final m in allWalkModels.where((m) => wanted.contains(m.id))) {
        final mesh = m.mesh;
        Uint8List bytes(TypedData d) =>
            d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
        final b = BytesBuilder(copy: false)
          ..add(bytes(mesh.positions))
          ..add(bytes(mesh.uvs))
          ..add(bytes(mesh.normals))
          ..add(bytes(mesh.colors))
          ..add(bytes(mesh.parts))
          ..add(mesh.layers)
          ..add(mesh.flags)
          ..add(mesh.motions)
          ..add(rgba);
        File('$out/${m.id}.mesh').writeAsBytesSync(b.takeBytes());

        final renderer = SceneRenderer(mesh);
        final views = [];
        final own = Platform.environment['VIEWS'];
        V3 v3(String s) {
          final p = s.split(',').map(double.parse).toList();
          return V3(p[0], p[1], p[2]);
        }

        final stations = own == null
            ? m.stations
            : [
                for (final v in own.split(';').where((v) => v.isNotEmpty))
                  () {
                    final night = v.endsWith('@night');
                    final body = night ? v.substring(0, v.length - 6) : v;
                    final name = body.split('=');
                    final ends = name[1].split('>');
                    return WalkStation(
                      title: name[0],
                      parts: const [],
                      eye: v3(ends[0]),
                      target: v3(ends[1]),
                      night: night,
                    );
                  }(),
              ];
        for (final (i, s) in stations.indexed) {
          final cam = s.camera;
          final o = m
              .view(
                cam.position,
                m.hiddenMask(s),
                night:
                    Platform.environment.containsKey('NIGHT') ||
                    (s.night ?? m.night),
              )
              .withHiddenParts(m.hiddenPartsMask(s));
          // Timed as the app paints it: recording, then rasterising.
          const size = ui.Size(width / 1.0, height / 1.0);
          final paint = Stopwatch()..start();
          final recorder = ui.PictureRecorder();
          renderer.paint(
            ui.Canvas(recorder),
            size,
            cam,
            options: o,
            atlas: atlas,
          );
          final picture = recorder.endRecording();
          paint.stop();
          final raster = Stopwatch()..start();
          final image = await picture.toImage(width, height);
          raster.stop();
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            '$out/${m.id}-$i-dart.png',
          ).writeAsBytesSync(png!.buffer.asUint8List());
          image.dispose();
          picture.dispose();
          views.add({
            'title': s.title,
            'eye': [cam.position.x, cam.position.y, cam.position.z],
            'yaw': cam.yaw,
            'pitch': cam.pitch,
            'fovY': cam.fovY,
            'hiddenLayers': o.hiddenLayers,
            'hiddenParts': o.hiddenParts?.toList() ?? [],
            'lamp': o.lamp == null ? null : [o.lamp!.x, o.lamp!.y, o.lamp!.z],
            'glow': o.glow == null ? null : [o.glow!.x, o.glow!.y, o.glow!.z],
            'glowAcross': o.glowAcross,
            'dark': o.dark,
            'hideIndoor': o.hideIndoor,
            'groundHides': o.groundHides,
            'fog': [o.fogStart, o.fogRange, o.fogMost],
            'dartPaintMs': paint.elapsedMicroseconds / 1000,
            'dartRasterMs': raster.elapsedMicroseconds / 1000,
          });
        }
        File('$out/${m.id}.json').writeAsStringSync(
          jsonEncode({
            'triangles': mesh.length,
            'atlas': [atlas.width, atlas.height],
            'flameCell': [
              (Tex.flame.index % atlasColumns) * atlasCell,
              (Tex.flame.index ~/ atlasColumns) * atlasCell,
            ],
            for (final (name, tex) in [
              ('cloudCell', Tex.cloud),
              ('waterCell', Tex.water),
            ])
              name: [
                (tex.index % atlasColumns) * atlasCell,
                (tex.index ~/ atlasColumns) * atlasCell,
              ],
            'glowCell': [
              (Tex.lamplight.index % atlasColumns) * atlasCell,
              (Tex.lamplight.index ~/ atlasColumns) * atlasCell,
            ],
            'width': width,
            'height': height,
            'views': views,
          }),
        );
      }
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
