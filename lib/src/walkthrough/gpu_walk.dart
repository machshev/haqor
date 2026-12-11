// The walkthroughs drawn on the GPU by the Rust core's wgpu renderer
// (native/walk_gpu): a depth buffer in place of the painter's algorithm,
// light worked out per pixel, and, where the GPU traces rays, shadows and
// ambient occlusion. Each frame is drawn off screen in Rust and its pixels
// sent back to be shown here.
//
// A spike, on Linux only, beside the Dart renderer (scene.dart), which still
// picks what is tapped.

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'package:rinf/rinf.dart';

import '../bindings/bindings.dart';
import 'scene.dart';

/// Whether the GPU renderer can be tried on this platform.
bool get gpuWalkAvailable =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

/// Whether walkthroughs open on the GPU renderer: built with
/// `--dart-define=HAQOR_WALK_GPU=true`.
const gpuWalkFirst = bool.fromEnvironment('HAQOR_WALK_GPU');

/// Sends a [Mesh] to the GPU renderer and asks it for frames, one at a time,
/// keeping the last that came back.
class GpuWalkRenderer extends ChangeNotifier {
  GpuWalkRenderer(this.mesh, ui.Image? atlas) {
    _sub = GpuWalkFrameDone.rustSignalStream.listen(_done);
    for (var t = 0; t < mesh.length; t++) {
      if (mesh.motions[t] != 0) _moving.add(t);
    }
    _load(atlas);
  }

  final Mesh mesh;
  final _moving = <int>[];
  late final StreamSubscription<RustSignalPack<GpuWalkFrameDone>> _sub;

  /// The last frame drawn.
  ui.Image? image;

  /// How long the last frame took to draw and read back in Rust, and, with
  /// decoding here, to reach the screen.
  double gpuMillis = 0, roundTripMillis = 0;
  bool rayTracing = false;
  String adapter = '';
  String? error;

  /// Shadows (from the sun, or the lamp indoors) and how many rays each
  /// pixel sends out for ambient occlusion; both need ray tracing. Shadows
  /// are drawn in every frame; the occlusion, too slow for that, once the
  /// view comes to rest.
  bool shadows = true;
  int aoRays = 8;

  /// Whether the last frame came back with ambient occlusion.
  bool occluded = false;

  // The view last asked for, and whether it has been drawn occluded.
  (Camera, ui.Size, RenderOptions)? _view;
  bool _refined = false;

  GpuWalkFrame? _pending;
  bool _inFlight = false;
  final _clock = Stopwatch();
  Object? _lastKey;
  bool _disposed = false;
  bool _sentOccluded = false;

  Future<void> _load(ui.Image? atlas) async {
    final rgba = atlas == null
        ? null
        : await atlas.toByteData(format: ui.ImageByteFormat.rawRgba);
    final m = mesh;
    final b = BytesBuilder(copy: false)
      ..add(
        m.positions.buffer.asUint8List(
          m.positions.offsetInBytes,
          m.positions.lengthInBytes,
        ),
      )
      ..add(m.uvs.buffer.asUint8List(m.uvs.offsetInBytes, m.uvs.lengthInBytes))
      ..add(
        m.normals.buffer.asUint8List(
          m.normals.offsetInBytes,
          m.normals.lengthInBytes,
        ),
      )
      ..add(
        m.colors.buffer.asUint8List(
          m.colors.offsetInBytes,
          m.colors.lengthInBytes,
        ),
      )
      ..add(
        m.parts.buffer.asUint8List(
          m.parts.offsetInBytes,
          m.parts.lengthInBytes,
        ),
      )
      ..add(m.layers)
      ..add(m.flags)
      ..add(m.motions);
    if (rgba != null) b.add(rgba.buffer.asUint8List());
    if (_disposed) return;
    GpuWalkLoad(
      triangles: m.length,
      atlasWidth: rgba == null ? 0 : atlas!.width,
      atlasHeight: rgba == null ? 0 : atlas!.height,
    ).sendSignalToRust(b.takeBytes());
  }

  /// Sends where the moving triangles are now, after [MovingPiece.set].
  void moved() {
    if (_moving.isEmpty) return;
    final n = _moving.length;
    final out = Float32List(n * 12);
    for (final (i, t) in _moving.indexed) {
      out.setRange(i * 9, i * 9 + 9, mesh.positions, t * 9);
      out.setRange(n * 9 + i * 3, n * 9 + i * 3 + 3, mesh.normals, t * 3);
    }
    GpuWalkMoved().sendSignalToRust(out.buffer.asUint8List());
    _lastKey = null;
  }

  /// Asks for the view of [camera] in [size] device pixels, unless that is
  /// the last asked for.
  void request(Camera camera, ui.Size size, RenderOptions o) {
    final lamp = o.lamp, glow = o.glow;
    final key = Object.hashAll([
      camera.position.x,
      camera.position.y,
      camera.position.z,
      camera.yaw,
      camera.pitch,
      camera.fovY,
      size.width.round(),
      size.height.round(),
      o.hiddenLayers,
      o.highlightPart,
      o.dark,
      o.hideIndoor,
      lamp?.x,
      lamp?.y,
      lamp?.z,
      glow?.x,
      glow?.z,
      o.fogStart,
      shadows,
      aoRays,
      o.hiddenParts == null ? null : Object.hashAll(o.hiddenParts!),
    ]);
    if (key == _lastKey) return;
    _lastKey = key;
    _view = (camera.copy(), size, o);
    _refined = false;
    final f = _frame(camera, size, o, 0);
    // A frame not back in a second is taken as lost.
    if (_inFlight && _clock.elapsedMilliseconds < 1000) {
      _pending = f;
    } else {
      _send(f);
    }
  }

  GpuWalkFrame _frame(Camera camera, ui.Size size, RenderOptions o, int ao) {
    final lamp = o.lamp, glow = o.glow;
    return GpuWalkFrame(
      width: size.width.round(),
      height: size.height.round(),
      eyeX: camera.position.x,
      eyeY: camera.position.y,
      eyeZ: camera.position.z,
      yaw: camera.yaw,
      pitch: camera.pitch,
      fovY: camera.fovY,
      hiddenLayersLo: o.hiddenLayers & 0xFFFFFFFF,
      hiddenLayersHi: (o.hiddenLayers >> 32) & 0xFFFFFFFF,
      hiddenParts: o.hiddenParts ?? Uint8List(0),
      highlightPart: o.highlightPart ?? -1,
      hasLamp: lamp != null,
      lampX: lamp?.x ?? 0,
      lampY: lamp?.y ?? 0,
      lampZ: lamp?.z ?? 0,
      hasGlow: glow != null,
      glowX: glow?.x ?? 0,
      glowY: glow?.y ?? 0,
      glowZ: glow?.z ?? 0,
      dark: o.dark,
      hideIndoor: o.hideIndoor,
      fogStart: o.fogStart,
      fogRange: o.fogRange,
      fogMost: o.fogMost,
      shadows: shadows,
      aoRays: ao,
    );
  }

  void _send(GpuWalkFrame f) {
    _inFlight = true;
    _sentOccluded = f.aoRays > 0;
    _clock
      ..reset()
      ..start();
    f.sendSignalToRust();
  }

  void _done(RustSignalPack<GpuWalkFrameDone> pack) {
    final d = pack.message;
    if (_disposed) return;
    if (d.error.isNotEmpty) {
      error = d.error;
      _next();
      notifyListeners();
      return;
    }
    error = null;
    gpuMillis = d.millis;
    rayTracing = d.rayTracing;
    adapter = d.adapter;
    ui.decodeImageFromPixels(
      pack.binary,
      d.width,
      d.height,
      ui.PixelFormat.rgba8888,
      (img) {
        if (_disposed) {
          img.dispose();
          return;
        }
        roundTripMillis = _clock.elapsedMicroseconds / 1000;
        occluded = _sentOccluded;
        image?.dispose();
        image = img;
        _next();
        notifyListeners();
      },
    );
  }

  void _next() {
    _inFlight = false;
    final p = _pending;
    _pending = null;
    final view = _view;
    if (p != null) {
      _send(p);
    } else if (!_refined &&
        view != null &&
        rayTracing &&
        shadows &&
        aoRays > 0) {
      // At rest: the same view again, occluded.
      _refined = true;
      _send(_frame(view.$1, view.$2, view.$3, aoRays));
    }
  }

  /// Asks again for the last view, as after changing [shadows].
  void invalidate() => _lastKey = null;

  @override
  void dispose() {
    _disposed = true;
    _sub.cancel();
    image?.dispose();
    super.dispose();
  }
}

/// Shows the GPU renderer's frames, asking for a new one whenever the view
/// changes.
class GpuWalkPainter extends CustomPainter {
  GpuWalkPainter({
    required this.renderer,
    required this.camera,
    required this.options,
    required this.pixelRatio,
    required Listenable repaint,
  }) : super(repaint: Listenable.merge([repaint, renderer]));

  final GpuWalkRenderer renderer;
  final Camera Function() camera;
  final RenderOptions Function() options;
  final double pixelRatio;

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    if (size.isEmpty) return;
    renderer.request(camera(), size * pixelRatio, options());
    final img = renderer.image;
    if (img == null) return;
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      ui.Offset.zero & size,
      ui.Paint()..filterQuality = ui.FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(GpuWalkPainter old) => true;
}
