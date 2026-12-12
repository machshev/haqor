import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../bindings/bindings.dart';
import 'scene.dart';

extension type _Module(JSObject _) implements JSObject {
  external WalkGl createWalk(JSObject mesh);
}

extension type WalkGl(JSObject _) implements JSObject {
  static Future<WalkGl> open(Mesh mesh, ui.Image? atlas, ByteData? rgba) async {
    final module = _Module(await importModule('./walk_gl.js'.toJS).toDart);
    return module.createWalk(
      {
            'positions': mesh.positions.toJS,
            'normals': mesh.normals.toJS,
            'uvs': mesh.uvs.toJS,
            'colors': mesh.colors.toJS,
            'flags': mesh.flags.toJS,
            'layers': mesh.layers.toJS,
            'parts': mesh.parts.toJS,
            'motions': mesh.motions.toJS,
            'atlas': rgba?.buffer
                .asUint8List(rgba.offsetInBytes, rgba.lengthInBytes)
                .toJS,
            'width': atlas?.width,
            'height': atlas?.height,
            'cell': atlasCell,
            'columns': atlasColumns,
            'flame': Tex.flame.index,
            'glow': Tex.lamplight.index,
            'cloud': Tex.cloud.index,
            'water': Tex.water.index,
          }.jsify()
          as JSObject,
    );
  }

  external bool get animated;
  external bool get rayTracing;
  external void dispose();
  @JS('move')
  external void _move(JSFloat32Array changes);
  void moved(Float32List changes) => _move(changes.toJS);

  @JS('render')
  external JSUint8Array _render(JSObject view);
  Uint8List draw(GpuWalkFrame f) => _render(
    {
          'width': f.width,
          'height': f.height,
          'eye': [f.eyeX, f.eyeY, f.eyeZ],
          'yaw': f.yaw,
          'pitch': f.pitch,
          'fov': f.fovY,
          'layers': [f.hiddenLayersLo, f.hiddenLayersHi],
          'hidden': Uint8List.fromList(f.hiddenParts).toJS,
          'highlight': f.highlightPart,
          'indoor': f.hideIndoor,
          'groundHides': f.groundHides,
          'shadows': f.shadows,
          'dark': f.dark,
          'fog': [f.fogStart, f.fogRange, f.fogMost],
          'lamp': [f.lampX, f.lampY, f.lampZ, f.hasLamp ? 1 : 0],
          'glow': [
            f.glowX,
            f.glowY,
            f.glowZ,
            f.hasGlow ? (f.glowAcross > 0 ? f.glowAcross : 2.5) : 0,
          ],
          'time': f.time,
        }.jsify()
        as JSObject,
  ).toDart;
}
