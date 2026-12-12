import 'dart:typed_data';
import 'dart:ui' as ui;

import '../bindings/bindings.dart';
import 'scene.dart';

// Native builds send frames over Rinf instead.
abstract interface class WalkGl {
  static Future<WalkGl> open(Mesh mesh, ui.Image? atlas, ByteData? rgba) =>
      throw UnsupportedError('WebGL requires a browser');
  bool get animated;
  bool get rayTracing;
  void moved(Float32List changes);
  Uint8List draw(GpuWalkFrame frame);
  void dispose();
}
