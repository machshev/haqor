// A rough timing of panning the places map: `flutter test test/bench/map_pan_bench.dart`.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/widgets/place_map.dart';

void main() {
  testWidgets('pan', (tester) async {
    final basemap = Basemap.parse(
      File('assets/map/basemap.json').readAsStringSync(),
    );
    final random = math.Random(1);
    final pins = [
      for (
        var i = 0;
        i < int.parse(Platform.environment["PINS"] ?? "1300");
        i++
      )
        MapPin(
          latitude: 29.5 + random.nextDouble() * 4,
          longitude: 34 + random.nextDouble() * 2.5,
          label: 'Place number $i',
          id: i,
          confidence: 500,
        ),
    ];
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: PlaceMap(basemap: basemap, pins: pins),
        ),
      ),
    );
    await tester.pump();
    final gesture = await tester.startGesture(const Offset(600, 400));
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    const frames = 60;
    final ui = Stopwatch()..start();
    for (var i = 0; i < frames; i++) {
      await gesture.moveBy(Offset(i.isEven ? 3 : -3, 1));
      await tester.pump();
    }
    ui.stop();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final raster = Stopwatch();
    await tester.runAsync(() async {
      for (var i = 0; i < 5; i++) {
        raster.start();
        final image = await boundary.toImage(pixelRatio: 2);
        raster.stop();
        image.dispose();
      }
    });
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 500));
    // ignore: avoid_print
    print(
      'BENCH ui ${(ui.elapsedMicroseconds / frames / 1000).toStringAsFixed(2)} ms/frame, '
      'raster ${(raster.elapsedMicroseconds / 5 / 1000).toStringAsFixed(1)} ms/frame',
    );
  });
}
