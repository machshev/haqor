// The walkthroughs drawn on the GPU by the Rust core's wgpu renderer
// (native/walk_gpu): a depth buffer in place of the painter's algorithm,
// and light worked out per pixel, from the sun or the moon, the sky and
// every flame of the scene, with gold and bronze gleaming in them; where
// the GPU traces rays, the lights cast shadows. A view at rest is drawn
// again and again and the samples gathered, which smooths its edges,
// softens its shadows and darkens its corners. Each frame is drawn off
// screen in Rust and its pixels sent back to be shown here.
//
// WebGPU runs the same pipeline in browsers. The Dart renderer still
// picks what is tapped.

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'package:rinf/rinf.dart';

import '../bindings/bindings.dart';
import 'scene.dart';

/// Whether walkthroughs open on the GPU renderer, where it can be tried:
/// they do, unless built with `--dart-define=HAQOR_WALK_GPU=false`. If the
/// GPU cannot be opened the walkthrough goes back to the Dart renderer.
const gpuWalkFirst = bool.fromEnvironment('HAQOR_WALK_GPU', defaultValue: true);

/// Linux Moab has exhibited whole-frame flicker with ray tracing active.
/// Keep GPU rasterisation, including water and fire. T can opt back in.
/// A null override leaves adaptive night quality in charge on Android.
bool? initialWalkShadows(String modelId) =>
    !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.linux &&
        modelId == 'tabernacle-moab'
    ? false
    : null;

/// Separate thresholds avoid resizing targets for small timing variations.
class NightQuality {
  double scale = 1;
  bool shadows = true;
  int _slow = 0, _fast = 0;

  bool record(double millis, {required bool tracing}) {
    _slow = millis > 60 ? _slow + 1 : 0;
    _fast = millis < 20 ? _fast + 1 : 0;
    if (_slow >= 3) {
      _slow = 0;
      if (tracing && shadows) {
        shadows = false;
      } else if (scale > 0.5) {
        scale -= 0.25;
      } else {
        return false;
      }
      return true;
    }
    if (_fast >= 30 && scale < 1) {
      _fast = 0;
      scale += 0.25;
      return true;
    }
    return false;
  }
}

/// A valid walkthrough has some visible light even at night. The tone
/// shader can dither black up to one byte value. Stop scanning as soon
/// as a single visible pixel rules out a blank readback.
class WalkFrameGuard {
  int _blank = 0;

  bool accepts(Uint8List rgba, int width, int height) {
    if (width > 0 && height > 0 && rgba.length == width * height * 4) {
      for (var i = 0; i < rgba.length; i += 4) {
        if (rgba[i + 3] != 0 && (rgba[i] | rgba[i + 1] | rgba[i + 2]) > 1) {
          _blank = 0;
          return true;
        }
      }
    }
    _blank++;
    return false;
  }

  bool get exhausted => _blank >= 3;
}

/// Sends a [Mesh] to the GPU renderer and asks it for frames, one at a time,
/// keeping the last that came back.
class GpuWalkRenderer extends ChangeNotifier {
  GpuWalkRenderer(this.mesh, ui.Image? atlas, {required String modelId}) {
    _manualShadows = initialWalkShadows(modelId);
    _sub = GpuWalkFrameDone.rustSignalStream.listen(_done);
    for (var t = 0; t < mesh.length; t++) {
      if (mesh.motions[t] != 0) _moving.add(t);
    }
    _load(atlas);
  }

  final Mesh mesh;
  final _moving = <int>[];
  late final StreamSubscription<RustSignalPack<GpuWalkFrameDone>> _sub;
  Timer? _timeout;
  final _guard = WalkFrameGuard();

  /// The last frame drawn.
  ui.Image? image;
  ui.Image? _retiring;

  bool get _linux => !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  /// How long the last frame took to draw and read back in Rust, and, with
  /// decoding here, to reach the screen.
  double gpuMillis = 0, roundTripMillis = 0;
  bool rayTracing = false;
  String adapter = '';
  String? error;

  /// Whether the lights cast shadows, and the corners darken as the view
  /// rests; both need ray tracing.
  bool get shadows => _useShadows(_view?.$3.dark ?? false);
  set shadows(bool value) => _manualShadows = value;
  bool? _manualShadows;
  final _night = NightQuality();
  bool _measureNight = false;
  bool _adaptive(bool dark) =>
      dark && !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool _useShadows(bool dark) =>
      _manualShadows ?? (!_adaptive(dark) || _night.shadows);

  /// How many samples more a view at rest is drawn with, a few at a time:
  /// each shifted within the pixel and across the lights, and all gathered
  /// into their mean, for smoother edges, softer shadows and darker
  /// corners. None: the view as drawn moving is good enough, and the
  /// samples at rest left black dots in it.
  int restSamples = 0;

  /// How many samples the frame last shown was gathered from, past the
  /// first.
  int gathered = 0;

  // The view last asked for, and how many samples of it at rest have been
  // asked for.
  (Camera, ui.Size, RenderOptions)? _view;
  int _asked = 0;

  GpuWalkFrame? _pending;
  bool _inFlight = false;
  final _clock = Stopwatch();
  Object? _lastKey;
  bool _disposed = false;
  bool _loaded = false;
  bool _motionPending = false;
  int _sentThrough = 0;

  // By which the flames move; and whether the last frame had a fire
  // burning in it, to be drawn again as time goes on.
  final _time = Stopwatch()..start();
  bool _burning = false;
  Timer? _again;

  // The atlas is immutable and shared between walkthroughs. Keep one
  // readback per image when switching between WebGPU and Flutter.
  static final _atlasBytes = Expando<Future<ByteData?>>();

  Future<void> _load(ui.Image? atlas) async {
    try {
      await _upload(atlas);
    } catch (e) {
      _fail(e);
    }
  }

  Future<void> _upload(ui.Image? atlas) async {
    ByteData? rgba;
    if (atlas != null) {
      try {
        rgba = kIsWeb
            ? await (_atlasBytes[atlas] ??= atlas.toByteData())
            : await atlas.toByteData();
      } catch (e) {
        if (!kIsWeb) rethrow;
        _atlasBytes[atlas] = null;
        rethrow;
      }
    }
    if (_disposed) return;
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
    if (rgba != null) {
      b.add(rgba.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes));
    }
    GpuWalkLoad(
      triangles: m.length,
      atlasWidth: rgba == null ? 0 : atlas!.width,
      atlasHeight: rgba == null ? 0 : atlas!.height,
      flameCellX: (Tex.flame.index % atlasColumns) * atlasCell,
      flameCellY: (Tex.flame.index ~/ atlasColumns) * atlasCell,
      glowCellX: (Tex.lamplight.index % atlasColumns) * atlasCell,
      glowCellY: (Tex.lamplight.index ~/ atlasColumns) * atlasCell,
      cloudCellX: (Tex.cloud.index % atlasColumns) * atlasCell,
      cloudCellY: (Tex.cloud.index ~/ atlasColumns) * atlasCell,
      waterCellX: (Tex.water.index % atlasColumns) * atlasCell,
      waterCellY: (Tex.water.index ~/ atlasColumns) * atlasCell,
    ).sendSignalToRust(b.takeBytes());
    _loaded = true;
    _next();
  }

  /// Sends where the moving triangles are now, after [MovingPiece.set].
  void moved() {
    // Before the scene is sent there is none to move, and Rust would call
    // it an error; the scene goes with its pieces where they then are.
    if (_moving.isEmpty || !_loaded) return;
    _lastKey = null;
    if (_inFlight) {
      _motionPending = true;
      return;
    }
    _motionPending = false;
    final n = _moving.length;
    final out = Float32List(n * 12);
    for (final (i, t) in _moving.indexed) {
      out.setRange(i * 9, i * 9 + 9, mesh.positions, t * 9);
      out.setRange(n * 9 + i * 3, n * 9 + i * 3 + 3, mesh.normals, t * 3);
    }
    GpuWalkMoved().sendSignalToRust(out.buffer.asUint8List());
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
      glow?.y,
      glow?.z,
      o.glowAcross,
      o.fogStart,
      _useShadows(o.dark),
      o.groundHides,
      o.hiddenParts == null ? null : Object.hashAll(o.hiddenParts!),
    ]);
    if (key == _lastKey) return;
    _lastKey = key;
    _view = (camera.copy(), size, o);
    _asked = 0;
    final f = _frame(camera, size, o, 0, 1);
    if (!_loaded || _inFlight) {
      _pending = f;
    } else {
      _send(f);
    }
  }

  /// The frame of [samples] samples of the view from [sample] on: 0 the
  /// view drawn plain, the rest those gathered while it rests.
  GpuWalkFrame _frame(
    Camera camera,
    ui.Size size,
    RenderOptions o,
    int sample,
    int samples,
  ) {
    final lamp = o.lamp, glow = o.glow;
    if (_adaptive(o.dark)) size *= _night.scale;
    final shadows = _useShadows(o.dark);
    return GpuWalkFrame(
      width: math.max(1, size.width.round()),
      height: math.max(1, size.height.round()),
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
      glowAcross: o.glowAcross,
      dark: o.dark,
      hideIndoor: o.hideIndoor,
      fogStart: o.fogStart,
      fogRange: o.fogRange,
      fogMost: o.fogMost,
      shadows: shadows,
      groundHides: o.groundHides,
      aoRays: shadows ? 1 : 0,
      sample: sample,
      samples: samples,
      time: _time.elapsedMicroseconds / 1e6,
    );
  }

  void _send(GpuWalkFrame f) {
    if (_motionPending) moved();
    _inFlight = true;
    _measureNight = _adaptive(f.dark) && f.sample == 0;
    _sentThrough = f.sample == 0 ? 0 : f.sample + f.samples - 1;
    _clock
      ..reset()
      ..start();
    _timeout = Timer(
      const Duration(seconds: 15),
      () => _fail('GPU frame timed out'),
    );
    try {
      f.sendSignalToRust();
    } catch (e) {
      scheduleMicrotask(() => _fail(e));
    }
  }

  void _fail(Object cause) {
    if (_disposed) return;
    _timeout?.cancel();
    _again?.cancel();
    _pending = null;
    _inFlight = false;
    _loaded = false;
    error = cause.toString();
    notifyListeners();
  }

  void _done(RustSignalPack<GpuWalkFrameDone> pack) {
    final d = pack.message;
    if (_disposed || !_inFlight) return;
    _timeout?.cancel();
    if (d.error.isNotEmpty) {
      _fail(d.error);
      return;
    }
    if (_linux && !_guard.accepts(pack.binary, d.width, d.height)) {
      // Leave the displayed image alone. Retry the newest camera even
      // when there is no fire or water to schedule the next frame.
      final view = _view;
      if (_guard.exhausted || view == null) {
        _fail('Repeated blank GPU frames on ${d.adapter}');
        return;
      }
      _asked = 0;
      _pending = _frame(view.$1, view.$2, view.$3, 0, 1);
      _next();
      return;
    }
    error = null;
    gpuMillis = d.millis;
    _burning = d.burning;
    rayTracing = d.rayTracing;
    adapter = d.adapter;
    _decode(pack.binary, d.width, d.height);
  }

  void _decode(Uint8List pixels, int width, int height) {
    ui.decodeImageFromPixels(pixels, width, height, ui.PixelFormat.rgba8888, (
      img,
    ) {
      if (_disposed) {
        img.dispose();
        return;
      }
      roundTripMillis = _clock.elapsedMicroseconds / 1000;
      final view = _view;
      if (_measureNight &&
          view != null &&
          view.$3.dark &&
          _night.record(
            roundTripMillis,
            tracing: rayTracing && _manualShadows == null,
          )) {
        // Rebuild even a queued camera move at the new quality.
        _asked = 0;
        _pending = _frame(view.$1, view.$2, view.$3, 0, 1);
      }
      gathered = _sentThrough;
      // Keep the previous image alive until Flutter has painted its
      // replacement. A decode can finish between two display frames.
      final old = image;
      image = img;
      if (_linux && old != null && _retiring == null) {
        _retiring = old;
        SchedulerBinding.instance.addPostFrameCallback((_) {
          _retiring?.dispose();
          _retiring = null;
        });
      } else {
        // If several decodes arrive before paint (e.g. minimised), only
        // the first superseded image could still be on screen.
        old?.dispose();
      }
      _next();
      notifyListeners();
    });
  }

  void _next() {
    _inFlight = false;
    final p = _pending;
    _pending = null;
    final view = _view;
    if (p != null) {
      _send(p);
    } else if (view != null) {
      // At rest: more samples of the same view, a couple at first so the
      // shadows soon soften, then a few at a time, each lot shown as it
      // comes. Without rays there are only the edges to smooth, which a
      // few samples do.
      final most = rayTracing && shadows
          ? restSamples
          : math.min(restSamples, 8);
      if (_asked < most) {
        final n = math.min(_asked < 2 ? 2 : 4, most - _asked);
        _send(_frame(view.$1, view.$2, view.$3, _asked + 1, n));
        _asked += n;
      }
    }
    if (!_inFlight && view != null && _burning) {
      // A fire burns in the view: drawn again a little later, at most
      // twenty-five times a second, for its flames to move.
      final wait = _frameEvery - _clock.elapsed;
      _again?.cancel();
      _again = Timer(wait.isNegative ? Duration.zero : wait, () {
        if (_disposed || _inFlight) return;
        final v = _view;
        if (v != null) _send(_frame(v.$1, v.$2, v.$3, 0, 1));
      });
    }
  }

  /// Asks again for the last view, as after changing [shadows].
  void invalidate() => _lastKey = null;

  static const _frameEvery = Duration(milliseconds: 40);

  @override
  void dispose() {
    _disposed = true;
    _again?.cancel();
    _timeout?.cancel();
    _sub.cancel();
    _retiring?.dispose();
    _retiring = null;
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
