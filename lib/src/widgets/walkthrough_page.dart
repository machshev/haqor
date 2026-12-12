import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../bible_data.dart';
import '../study_workspace.dart';
import '../walkthrough/collision.dart';
import '../walkthrough/gpu_walk.dart';
import '../walkthrough/scene.dart';
import '../walkthrough/models.dart';
import '../walkthrough/textures.dart';
import '../walkthrough/walk_refs.dart';
import 'apologetics_page.dart' show NavigateToPassage;
import 'element_actions.dart';
import 'element_preview.dart';
import 'walk_item_page.dart';

/// A walk through one of the 3D models ([walkModels]): a guided way from
/// station to station, free walking (drag to look; keys, the stick or the
/// wheel to move), and every part named, with its sources, by tapping it.
class WalkthroughPage extends StatefulWidget {
  const WalkthroughPage({
    super.key,
    required this.model,
    this.useEnglishBookNames = false,
    this.onNavigateToPassage,
    this.textured = true,
    this.initialStation,
    this.initialCamera,
    this.showOutline = true,
    this.initialHidden,
    this.initialNight,
    this.initialTour,
  });

  final WalkModel model;

  /// The way to walk ([WalkModel.tours]), by title; else the first that
  /// passes the station begun at.
  final String? initialTour;

  /// Where the walk begins: at [initialStation], or at [initialCamera] (with
  /// the layers [initialHidden] lifted away and the time of day
  /// [initialNight]), or at the first station.
  final int? initialStation;
  final Camera? initialCamera;
  final bool showOutline;
  final int? initialHidden;
  final bool? initialNight;
  final bool useEnglishBookNames;
  final NavigateToPassage? onNavigateToPassage;

  /// Whether to paint the woven and skin textures; off in some tests.
  final bool textured;

  static Future<void> open(
    BuildContext context,
    WalkModel model, {
    bool useEnglishBookNames = false,
    NavigateToPassage? onNavigateToPassage,
    int? initialStation,
    Camera? initialCamera,
    int? initialHidden,
    bool? initialNight,
    String? initialTour,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => WalkthroughPage(
        model: model,
        initialStation: initialStation,
        initialCamera: initialCamera,
        initialHidden: initialHidden,
        initialNight: initialNight,
        initialTour: initialTour,
        useEnglishBookNames: useEnglishBookNames,
        onNavigateToPassage: onNavigateToPassage,
      ),
    ),
  );

  @override
  State<WalkthroughPage> createState() => _WalkthroughPageState();
}

/// Every way through [model]: its own, then those of its other grounds
/// ([WalkModel.sites]) that it has not, each once, under the ground.
List<(WalkModel, List<int>)> waysOf(WalkModel model) {
  final seen = {for (final t in model.tours) t.title};
  return [
    (model, [for (var i = 0; i < model.tours.length; i++) i]),
    for (final site in model.sites)
      if (site != model)
        (
          site,
          [
            for (final (i, t) in site.tours.indexed)
              if (seen.add(t.title)) i,
          ],
        ),
  ].where((e) => e.$2.isNotEmpty).toList();
}

/// Every way through the walkthrough [model] is a ground of, in order, as
/// (ground, way): its own ways and its other grounds', which the station
/// arrows walk on into past the end of a way; never into another
/// walkthrough of the index.
List<(WalkModel, int)> walkWays(WalkModel model) => [
  for (final (site, tours) in waysOf(model.sites.first))
    for (final t in tours) (site, t),
];

String scripturePassageLabel(ScripturePassage p, {required bool useEnglish}) {
  final book = bookDisplayName(p.book, useEnglish: useEnglish);
  final last = p.lastVerse == p.verse ? '' : '–${p.lastVerse}';
  return '$book ${p.chapter}:${p.verse}$last';
}

/// Where a walk was left when a verse took the reader from it to the
/// passage: the station, the view or the item, which the reader keeps on
/// its tab bar to come back to. Null until a walk is left so.
final leftWalk = ValueNotifier<ElementRef?>(null);

/// The verses of [p] in a preview over the walk, so they can be read
/// without leaving it; with [onOpen], a button goes on to the passage in
/// the reader.
/// How [showScripturePreview] fetches its verses; a test sets its own.
@visibleForTesting
PreviewVerseFetch? scripturePreviewVerses;

Future<void> showScripturePreview(
  BuildContext context,
  ScripturePassage p, {
  bool useEnglishBookNames = false,
  VoidCallback? onOpen,
}) => showElementPreview(
  context,
  ElementRef.passage(
    StudyPassage(
      bookIndex: p.book,
      chapter: p.chapter,
      verse: p.verse,
      endVerse: p.lastVerse == p.verse ? null : p.lastVerse,
    ),
  ),
  useEnglishBookNames: useEnglishBookNames,
  onOpen: onOpen == null ? null : (_) => onOpen(),
  fetchVerses: scripturePreviewVerses,
);

class _WalkthroughPageState extends State<WalkthroughPage>
    with SingleTickerProviderStateMixin {
  WalkModel get _m => widget.model;
  late final SceneRenderer _renderer = SceneRenderer(_m.mesh);
  ui.Image? _atlas;

  /// G switches renderers and T toggles ray tracing.
  GpuWalkRenderer? _gpu;

  /// How long the Dart renderer took over its last frame.
  final _dartMillis = ValueNotifier<double>(0);

  final _frame = ValueNotifier<int>(0);
  late int _station = (widget.initialStation ?? 0).clamp(
    0,
    _m.stations.length - 1,
  );

  /// The way being walked, an index into [WalkModel.tours].
  late int _tour = () {
    final i = _m.tours.indexWhere((t) => t.title == widget.initialTour);
    if (i >= 0 && _m.tourStations(_m.tours[i]).contains(_station)) return i;
    return _m.tourOf(_station);
  }();

  /// The stations of the way, as indices into [WalkModel.stations].
  List<int> get _stops => _m.tourStations(_m.tours[_tour]);

  late Camera _camera =
      widget.initialCamera?.copy() ?? _m.stations[_station].camera;
  bool _fullScreen = false;
  bool _showDescription = false;
  final _viewportKey = GlobalKey();
  int? _selected;
  late bool _showOutline = widget.showOutline;
  late int _hidden =
      widget.initialHidden ?? _m.hiddenMask(_m.stations[_station]);

  /// The parts the station leaves out, as work not yet done or another
  /// event's figures; kept while walking on, until another station is
  /// chosen or the reader shows the finished work.
  late Uint8List? _hiddenParts = widget.initialCamera == null
      ? _m.hiddenPartsMask(_m.stations[_station])
      : _m.restingPartsMask;

  /// Whether the station leaves out work not yet done, which the reader can
  /// show.
  late bool _unfinished =
      widget.initialCamera == null &&
      _m.stations[_station].hiddenParts.isNotEmpty;

  /// The time of day the reader has chosen, kept from station to station.
  late bool _chosenNight = widget.initialNight ?? _m.night;

  /// The time of day shown: the chosen one, except at a station that is
  /// by day or by night of itself (the cloud, the fire).
  late bool _night = widget.initialCamera != null
      ? _chosenNight
      : _m.stations[_station].night ?? _chosenNight;

  /// Whether the eye is where the station put it: a reference to the view
  /// is then to the station.
  late bool _atStation = widget.initialCamera == null;

  // A flight to a station.
  Camera? _from, _to;
  Duration? _flightStart;
  static const _flight = Duration(milliseconds: 1400);

  /// What moves in the model, each laid in the mesh where it is now.
  late final List<MovingPiece> _pieces = [
    for (final (i, m) in _m.motions.indexed)
      MovingPiece(_m.mesh, i + 1, m.pivot),
  ];

  /// When the eye came to rest at the station, for what moves there.
  Duration? _arrived;

  /// When the walk opened, for what moves at every moment.
  Duration? _opened;

  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  /// How long movement has been held, in seconds: walking gathers pace.
  double _heldFor = 0;

  /// Keys held through the on-screen buttons; the keyboard's own are read
  /// from [HardwareKeyboard] each frame, so a key let go while focus was
  /// elsewhere cannot stick.
  final _held = <LogicalKeyboardKey>{};

  static final _movementKeys = {
    LogicalKeyboardKey.keyW,
    LogicalKeyboardKey.keyA,
    LogicalKeyboardKey.keyS,
    LogicalKeyboardKey.keyD,
    LogicalKeyboardKey.keyQ,
    LogicalKeyboardKey.keyE,
    LogicalKeyboardKey.keyR,
    LogicalKeyboardKey.keyF,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.pageUp,
    LogicalKeyboardKey.pageDown,
  };
  Offset _stick = Offset.zero;
  final _focus = FocusNode(debugLabel: 'walkthrough');

  @override
  void initState() {
    super.initState();
    if (widget.textured) _atlas = walkAtlas();
    if (gpuWalkFirst) {
      _gpu = _openGpu(fallBack: true);
    }
    _ticker.start();
  }

  @override
  void dispose() {
    _gpu?.dispose();
    _dartMillis.dispose();
    _restPieces();
    _ticker.dispose();
    _focus.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _redraw() => _frame.value++;

  void _tick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, .1);
    _last = now;
    var moved = false;

    if (_to != null) {
      _flightStart ??= now;
      final t = ((now - _flightStart!).inMicroseconds / _flight.inMicroseconds)
          .clamp(0.0, 1.0);
      _camera = Camera.between(
        _from!,
        _to!,
        Curves.easeInOutCubic.transform(t),
      );
      // A straight flight between stations may cut through a hill.
      final at = _camera.position;
      _camera.position = V3(at.x, math.max(at.y, _lowest(at.x, at.z)), at.z);
      if (t >= 1) {
        _from = _to = null;
        _flightStart = null;
        _arrived = now;
      }
      moved = true;
    }

    var forward = 0.0, strafe = 0.0, turn = 0.0, rise = 0.0;
    final pressed = _focus.hasFocus
        ? HardwareKeyboard.instance.logicalKeysPressed
        : const <LogicalKeyboardKey>{};
    bool down(LogicalKeyboardKey k) => _held.contains(k) || pressed.contains(k);
    if (down(LogicalKeyboardKey.keyW) || down(LogicalKeyboardKey.arrowUp)) {
      forward += 1;
    }
    if (down(LogicalKeyboardKey.keyS) || down(LogicalKeyboardKey.arrowDown)) {
      forward -= 1;
    }
    if (down(LogicalKeyboardKey.keyD)) strafe += 1;
    if (down(LogicalKeyboardKey.keyA)) strafe -= 1;
    if (down(LogicalKeyboardKey.arrowRight) || down(LogicalKeyboardKey.keyE)) {
      turn += 1;
    }
    if (down(LogicalKeyboardKey.arrowLeft) || down(LogicalKeyboardKey.keyQ)) {
      turn -= 1;
    }
    if (down(LogicalKeyboardKey.keyR) || down(LogicalKeyboardKey.pageUp)) {
      rise += 1;
    }
    if (down(LogicalKeyboardKey.keyF) || down(LogicalKeyboardKey.pageDown)) {
      rise -= 1;
    }
    forward -= _stick.dy;
    strafe += _stick.dx;
    // Rising or going down takes the walker off their feet.
    if (rise != 0 && _walking) setState(() => _walking = false);
    if (forward != 0 || strafe != 0 || turn != 0 || rise != 0) {
      _cancelFlight();
      _heldFor += dt;
      final fast = HardwareKeyboard.instance.isShiftPressed ? 3.0 : 1.0;
      final speed = _walkSpeed() * fast * dt;
      _camera.yaw += turn * 1.6 * dt;
      _move(
        _camera.heading * (forward * speed) +
            _camera.right * (strafe * speed) +
            V3.up * (rise * speed),
      );
      moved = true;
    } else {
      _heldFor = 0;
    }
    if (_walking && _to == null && _settle(dt)) moved = true;
    if (_pieces.isNotEmpty) {
      if (_atStation && _to == null) _arrived ??= now;
      final arrived = _arrived;
      final title = _m.stations[_station].title;
      // On the way to a station what moves there waits where it begins,
      // not where it rests: much is built as it is left at the end, as a
      // stone that has struck or a beast come up on the land.
      final t = !_atStation
          ? null
          : arrived == null
          ? 0.0
          : (now - arrived).inMicroseconds / 1e6;
      final clock = (now - (_opened ??= now)).inMicroseconds / 1e6;
      for (final (i, piece) in _pieces.indexed) {
        final m = _m.motions[i];
        var pose = t == null ? Pose.rest : m.at(title, t);
        final ever = m.ever;
        if (ever != null) pose = ever(pose, clock);
        if (piece.set(pose)) moved = true;
      }
      if (moved) _gpu?.moved();
    }
    if (moved) _redraw();
  }

  /// Cubits a second: brisker the higher the eye, so the camp can be
  /// crossed from above, and up to three times as fast after two seconds'
  /// holding.
  double _walkSpeed() {
    final gather = 1 + 2 * (_heldFor / 2).clamp(0.0, 1.0);
    // On foot: a brisk walk, gathering to a run.
    if (_walking) return 6 * gather;
    final p = _camera.position;
    final height = math.max(0.0, p.y - _m.floorAt(p.x, p.z));
    return 8 * (1 + height / 8) * gather;
  }

  /// Whether the reader walks on the floors of what is built, climbing its
  /// stairs and stopped by its walls, rather than flying.
  bool _walking = false;

  /// The reader on foot, built when first walking: the model's floors and
  /// walls are read from its mesh then.
  late final Walker _walker = Walker(_m);

  /// [_walker] seeing what the reader sees: what is lifted away is not
  /// walked on or stopped at.
  Walker get _feet => _walker
    ..hiddenLayers = _hidden
    ..hiddenParts = _hiddenParts;

  /// Stands on the floor beneath the eye, at eye height, and walks on: the
  /// building's floor where the eye is within one, the ground elsewhere.
  void _stand() {
    _cancelFlight();
    _camera
      ..position = _feet.stand(_camera.position)
      ..pitch = 0;
    setState(() => _walking = true);
    _redraw();
  }

  void _walk(V3 by) => _camera.position = _feet.walk(_camera.position, by);

  /// Lets the walker fall to the floor beneath them; whether they moved.
  bool _settle(double dt) {
    final to = _feet.settle(_camera.position, dt);
    if (to == null) return false;
    _camera.position = to;
    return true;
  }

  void _cancelFlight() {
    _atStation = false;
    _arrived = null;
    _from = _to = null;
    _flightStart = null;
  }

  void _move(V3 by) {
    if (_walking) return _walk(by);
    final p = _camera.position + by;
    final x = p.x.clamp(-_m.extent, _m.extent);
    final z = p.z.clamp(-_m.extent, _m.extent);
    _camera.position = V3(x, p.y.clamp(_lowest(x, z), _m.ceiling), z);
  }

  /// The lowest the eye may go at ([x], [z]): just over the ground, which
  /// rises and falls about the temples, and never beneath the floor.
  double _lowest(double x, double z) =>
      math.min(_m.floorAt(x, z) + .6, _m.ceiling);

  void _goTo(int station, {int? tour}) {
    final s = _m.stations[station];
    setState(() {
      _walking = false;
      _station = station;
      if (tour != null) {
        _tour = tour;
      } else if (!_stops.contains(station)) {
        _tour = _m.tourOf(station);
      }
      _selected = null;
      _hidden = _m.hiddenMask(s);
      _hiddenParts = _m.hiddenPartsMask(s);
      _unfinished = s.hiddenParts.isNotEmpty;
      _night = s.night ?? _chosenNight;
      _atStation = true;
      _from = _camera.copy();
      _arrived = null;
      _to = s.camera;
      _flightStart = null;
    });
    _redraw();
  }

  /// The same work on other ground ([WalkModel.sites]), on that ground's
  /// first way: its own stations, where it has them.
  void _moveTo(WalkModel site, [WalkTour? way, bool atEnd = false]) {
    if (site == _m) return;
    // The same place at another time: the eye stays where it is, at the
    // station nearest it.
    if (way == null && site.frame != null && site.frame == _m.frame) {
      final eye = _camera.position;
      var near = 0;
      for (var i = 1; i < site.stations.length; i++) {
        if ((site.stations[i].eye - eye).length <
            (site.stations[near].eye - eye).length) {
          near = i;
        }
      }
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => WalkthroughPage(
            model: site,
            useEnglishBookNames: widget.useEnglishBookNames,
            onNavigateToPassage: widget.onNavigateToPassage,
            textured: widget.textured,
            initialStation: near,
            initialCamera: _camera,
            showOutline: _showOutline,
            initialNight: _chosenNight,
          ),
        ),
      );
      return;
    }
    final tour = way ?? site.tours.first;
    final stations = site.tourStations(tour);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => WalkthroughPage(
          model: site,
          useEnglishBookNames: widget.useEnglishBookNames,
          onNavigateToPassage: widget.onNavigateToPassage,
          textured: widget.textured,
          initialStation: atEnd ? stations.last : stations.first,
          initialNight: _chosenNight,
          initialTour: tour.title,
        ),
      ),
    );
  }

  /// The first station of the way [tour].
  void _walkWay(int tour) =>
      _goTo(_m.tourStations(_m.tours[tour]).first, tour: tour);

  /// Every way through the work: this ground's, then those of the other
  /// grounds ([WalkModel.sites]) that this one has not, each once, under
  /// the ground's name.
  List<(WalkModel, List<int>)> get _allWays => waysOf(_m);

  /// The way [step] on from this one through the walkthrough ([walkWays]):
  /// the next (1) or the one before (-1); null at either end, or where
  /// this way is not among them.
  (WalkModel, int)? _wayBeside(int step) {
    final ways = walkWays(_m);
    var i = ways.indexWhere((w) => w.$1 == _m && w.$2 == _tour);
    if (i < 0) {
      // A way another ground shares, listed under the first.
      final title = _m.tours[_tour].title;
      i = ways.indexWhere(
        (w) => _m.sites.contains(w.$1) && w.$1.tours[w.$2].title == title,
      );
    }
    if (i < 0) return null;
    final j = i + step;
    return j < 0 || j >= ways.length ? null : ways[j];
  }

  /// What the arrow onto [way] names it.
  String _wayName((WalkModel, int) way) => way.$1.tours[way.$2].title;

  /// Walks [way] from its first station, or from its last if [atEnd],
  /// moving to its ground first if it is another.
  void _walkInto((WalkModel, int) way, {bool atEnd = false}) {
    final (site, tour) = way;
    if (site == _m) {
      final stations = _m.tourStations(_m.tours[tour]);
      _goTo(atEnd ? stations.last : stations.first, tour: tour);
    } else {
      _moveTo(site, site.tours[tour], atEnd);
    }
  }

  /// Walks [tour] of [site], moving there first if it is other ground.
  void _chooseWay((WalkModel, int) way) {
    final (site, tour) = way;
    if (site == _m) {
      _walkWay(tour);
    } else {
      _moveTo(site, site.tours[tour]);
    }
  }

  /// Everything that moves laid back where it was built, as the mesh is
  /// shared with the model's other views.
  void _restPieces() {
    for (final p in _pieces) {
      p.set(Pose.rest);
    }
  }

  void _showAllParts() {
    setState(() {
      // The work, and the figures of the station's own event.
      final shown = _m.stations[_station].parts;
      _hiddenParts = _m.hiddenPartsMask(
        WalkStation(title: '', parts: shown, eye: V3.zero, target: V3.zero),
      );
      _unfinished = false;
      _atStation = false;
    });
    _redraw();
  }

  void _toggleLayer(WalkLayer layer) {
    setState(() {
      _hidden ^= layer.bit;
      _atStation = false;
    });
    _redraw();
  }

  /// Keeps the movement keys from moving focus or scrolling; what is held
  /// is read in [_tick].
  void _toggleFullScreen() {
    setState(() {
      _fullScreen = !_fullScreen;
      _showDescription = false;
    });
    _focus.requestFocus();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyDownEvent) {
      if (_fullScreen && e.logicalKey == LogicalKeyboardKey.escape) {
        _toggleFullScreen();
        return KeyEventResult.handled;
      }
      if (e.logicalKey == LogicalKeyboardKey.keyG) {
        _toggleGpu();
        return KeyEventResult.handled;
      }
      final gpu = _gpu;
      if (gpu != null &&
          gpu.rayTracing &&
          e.logicalKey == LogicalKeyboardKey.keyT) {
        final on = !gpu.shadows;
        gpu
          ..shadows = on
          ..invalidate();
        setState(() {});
        _redraw();
        return KeyEventResult.handled;
      }
    }
    return _movementKey(e);
  }

  /// Automatic GPU selection falls back to Dart on failure. When the user
  /// explicitly selects the GPU with G, show the error instead.
  GpuWalkRenderer _openGpu({bool fallBack = false}) {
    final gpu = GpuWalkRenderer(_m.mesh, _atlas, modelId: _m.id)..moved();
    if (fallBack) {
      void check() {
        if (!mounted || _gpu != gpu) return;
        if (gpu.error != null) {
          gpu.removeListener(check);
          setState(() => _gpu = null);
          // Not disposed here: this runs inside its notifyListeners.
          scheduleMicrotask(gpu.dispose);
        }
      }

      gpu.addListener(check);
    }
    return gpu;
  }

  void _toggleGpu() {
    setState(() {
      if (_gpu == null) {
        _gpu = _openGpu();
      } else {
        _gpu!.dispose();
        _gpu = null;
      }
    });
  }

  RenderOptions _viewOptions() => _m
      .view(_camera.position, _hidden, highlightPart: _highlight, night: _night)
      .withHiddenParts(_hiddenParts);

  /// Which renderer draws and how long it takes: G to switch, T for rays.
  String _rendererLabel() {
    final gpu = _gpu;
    if (gpu == null) {
      return 'Dart ${_dartMillis.value.toStringAsFixed(1)} ms · G: GPU';
    }
    if (gpu.error != null) return 'GPU failed: ${gpu.error} · G: Dart';
    final rays = !gpu.rayTracing
        ? 'no ray tracing'
        : gpu.shadows
        ? 'ray-traced shadows · T: off'
        : 'T: ray trace';
    return 'GPU ${gpu.adapter}, $rays · '
        '${gpu.gathered > 0 ? '${gpu.gathered} samples · ' : ''}'
        '${gpu.gpuMillis.toStringAsFixed(1)} ms drawn, '
        '${gpu.roundTripMillis.toStringAsFixed(1)} ms to screen · G: Dart';
  }

  KeyEventResult _movementKey(KeyEvent e) =>
      _movementKeys.contains(e.logicalKey)
      ? KeyEventResult.handled
      : KeyEventResult.ignored;

  void _look(Offset delta) {
    _cancelFlight();
    _camera.yaw += delta.dx * .005;
    _camera.pitch = (_camera.pitch - delta.dy * .005).clamp(-1.45, 1.45);
    _redraw();
  }

  void _tap(Offset at) {
    // The GPU draws no frame here to pick from: draw one, unseen.
    if (_gpu != null) {
      final recorder = ui.PictureRecorder();
      _renderer.paint(
        ui.Canvas(recorder),
        _viewportKey.currentContext?.size ?? Size.zero,
        _camera,
        options: _viewOptions(),
        atlas: _atlas,
      );
      recorder.endRecording().dispose();
    }
    final part = _renderer.pick(at);
    setState(() {
      _selected = part;
      if (_fullScreen && part != null) _showDescription = true;
    });
    _redraw();
  }

  void _scroll(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      _cancelFlight();
      _move(_camera.forward * (-e.scrollDelta.dy * _walkSpeed() * .004));
      _redraw();
    }
  }

  /// Leaves the walk for the passage in the reader, which keeps where the
  /// walk was left ([leftWalk]) to come back to.
  void _openPassage(ScripturePassage p) {
    final go = widget.onNavigateToPassage;
    if (go == null) return;
    leftWalk.value = _here;
    Navigator.of(context).pop();
    go(p.book, p.chapter, p.verse);
  }

  /// The passage's verses over the walk, with a way on to the reader.
  void _previewPassage(ScripturePassage p) => showScripturePreview(
    context,
    p,
    useEnglishBookNames: widget.useEnglishBookNames,
    onOpen: widget.onNavigateToPassage == null ? null : () => _openPassage(p),
  );

  int? get _highlight =>
      _selected ??
      (_m.stations[_station].parts.isEmpty
          ? null
          : _m.partIndex(_m.stations[_station].parts.first));

  /// Offers the view to keep, write on or share: the station while the eye
  /// is where it put it, else the eye as it stands, with the station and
  /// the walkthrough besides.
  void _reference() {
    final station = walkStationElement(_m, _station);
    final model = walkthroughElement(_m);
    final here = _here;
    showWalkReferenceSheet(
      context,
      view: here,
      others: [if (here.key != station.key) station, model],
    );
  }

  /// Where the walk is: the station while the eye is where it put it (or
  /// on its way there), else the eye as it stands.
  ElementRef get _here => _atStation
      ? walkStationElement(_m, _station)
      : walkViewElement(
          _m,
          _camera,
          hidden: _hidden,
          night: _night,
          label: 'Near ${_lowerFirst(_m.stations[_station].title)}',
        );

  static String _lowerFirst(String s) =>
      s.startsWith('The ') ? 'the ${s.substring(4)}' : s;

  void _seeOnItsOwn(WalkPart part) {
    final go = widget.onNavigateToPassage;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WalkItemPage(
          model: _m,
          part: part.id,
          useEnglishBookNames: widget.useEnglishBookNames,
          textured: widget.textured,
          onNavigateToPassage: go == null
              ? null
              : (book, chapter, verse) {
                  // Back to the walk, not the item, from the reader.
                  leftWalk.value = _here;
                  Navigator.of(context).pop();
                  go(book, chapter, verse);
                },
        ),
      ),
    );
  }

  AppBar _appBar(ThemeData theme) => AppBar(
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(_m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        if (_m.tours.length > 1)
          Text(
            _m.tours[_tour].title,
            key: const Key('walk-way-title'),
            style: theme.textTheme.labelMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    ),
    actions: [
      if (_m.tours.length > 1 || _m.sites.length > 1)
        PopupMenuButton<(WalkModel, int)>(
          key: const Key('walk-ways'),
          tooltip: 'Ways through it',
          icon: const Icon(Icons.route_outlined),
          onSelected: _chooseWay,
          itemBuilder: (_) => [
            for (final (site, tours) in _allWays) ...[
              if (_m.sites.length > 1)
                PopupMenuItem(
                  enabled: false,
                  height: 36,
                  child: Text(
                    site == _m ? 'Here: ${site.siteName}' : site.siteName,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              for (final i in tours)
                CheckedPopupMenuItem(
                  value: (site, i),
                  checked: site == _m && i == _tour,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(site.tours[i].title),
                    subtitle: site.tours[i].summary == null
                        ? null
                        : Text(site.tours[i].summary!),
                  ),
                ),
            ],
          ],
        ),
      if (_m.sites.length > 1)
        PopupMenuButton<WalkModel>(
          key: const Key('walk-sites'),
          tooltip: 'Where it stands',
          icon: const Icon(Icons.terrain_outlined),
          onSelected: _moveTo,
          itemBuilder: (_) => [
            for (final site in _m.sites)
              CheckedPopupMenuItem(
                value: site,
                checked: site == _m,
                child: Text(site.siteName),
              ),
          ],
        ),
      PopupMenuButton<Object>(
        key: const Key('walk-layers'),
        tooltip: 'Show and hide',
        icon: const Icon(Icons.layers_outlined),
        onSelected: (v) {
          if (v is WalkOutline) {
            setState(() => _showOutline = !_showOutline);
          } else if (v is WalkLayer) {
            _toggleLayer(v);
          } else {
            _showAllParts();
          }
        },
        itemBuilder: (_) => [
          if (_m.stations[_station].outline case final outline?)
            CheckedPopupMenuItem(
              key: const Key('walk-outline'),
              value: outline,
              checked: _showOutline,
              child: Text(outline.label),
            ),
          if (_unfinished)
            const PopupMenuItem(
              key: Key('walk-show-all'),
              value: 'all',
              child: Text('Show the finished work'),
            ),
          for (final layer in _m.layers.skip(1))
            if (layer.menu && _m.drawnLayers.contains(layer.index))
              CheckedPopupMenuItem(
                value: layer,
                checked: _hidden & layer.bit == 0,
                child: Text(layer.label),
              ),
        ],
      ),
      IconButton(
        key: const Key('walk-night'),
        tooltip: _night ? 'Day' : 'Night',
        icon: Icon(
          _night ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        ),
        onPressed: () {
          setState(() {
            _night = _chosenNight = !_night;
            _atStation = false;
          });
          _redraw();
        },
      ),
      IconButton(
        key: const Key('walk-reference'),
        tooltip: 'Reference this view',
        icon: const Icon(Icons.bookmark_add_outlined),
        onPressed: _reference,
      ),
      IconButton(
        tooltip: 'About this model',
        icon: const Icon(Icons.info_outline),
        onPressed: () => _showAbout(context),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: _fullScreen ? null : _appBar(theme),
      body: SafeArea(
        top: _fullScreen,
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 900;
            final view = _viewport(theme);
            final showPanel = !_fullScreen || _showDescription;
            final panel = _panel(theme);
            if (wide) {
              return Row(
                children: [
                  Expanded(child: view),
                  if (showPanel) const VerticalDivider(width: 1),
                  if (showPanel) SizedBox(width: 380, child: panel),
                ],
              );
            }
            return Column(
              children: [
                Expanded(flex: 3, child: view),
                if (showPanel) const Divider(height: 1),
                if (showPanel) Expanded(flex: 2, child: panel),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _viewport(ThemeData theme) {
    final station = _m.stations[_station];
    final stops = _stops;
    final stop = stops.indexOf(_station);
    // The ways either side, which the arrows go on into at either end, in
    // their own colour.
    final before = stop <= 0 ? _wayBeside(-1) : null;
    final after = stop >= stops.length - 1 ? _wayBeside(1) : null;
    final crossing = theme.colorScheme.tertiary;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            key: _viewportKey,
            onPointerSignal: _scroll,
            onPointerDown: (_) => _focus.requestFocus(),
            child: GestureDetector(
              key: const Key('walk-view'),
              onPanUpdate: (d) => _look(d.delta),
              onTapUp: (d) => _tap(d.localPosition),
              child: ClipRect(
                child: CustomPaint(
                  foregroundPainter: _showOutline && station.outline != null
                      ? _OutlinePainter(station.outline!, () => _camera, _frame)
                      : null,
                  painter: _gpu != null
                      ? GpuWalkPainter(
                          renderer: _gpu!,
                          camera: () => _camera,
                          options: _viewOptions,
                          pixelRatio: MediaQuery.devicePixelRatioOf(context),
                          repaint: _frame,
                        )
                      : WalkScenePainter(
                          renderer: _renderer,
                          camera: () => _camera,
                          options: _viewOptions,
                          atlas: _atlas,
                          repaint: _frame,
                          timing: _dartMillis,
                        ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            bottom: 8,
            child: IgnorePointer(
              child: ListenableBuilder(
                listenable: Listenable.merge([_dartMillis, ?_gpu]),
                builder: (context, _) => Text(
                  _rendererLabel(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    shadows: const [Shadow(blurRadius: 3)],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            top: 8,
            child: Center(
              child: Material(
                color: theme.colorScheme.surface.withValues(alpha: .88),
                borderRadius: BorderRadius.circular(24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (stop <= 0 && before != null)
                      // At the first station: back into the way before,
                      // at its end.
                      IconButton(
                        key: const Key('walk-previous'),
                        tooltip: 'Back to ${_wayName(before)}',
                        icon: Icon(Icons.chevron_left, color: crossing),
                        onPressed: () => _walkInto(before, atEnd: true),
                      )
                    else
                      IconButton(
                        key: const Key('walk-previous'),
                        tooltip: 'Previous',
                        icon: const Icon(Icons.chevron_left),
                        onPressed: stop <= 0
                            ? null
                            : () => _goTo(stops[stop - 1], tour: _tour),
                      ),
                    Flexible(
                      child: PopupMenuButton<(int, int)>(
                        key: const Key('walk-stations'),
                        tooltip: 'Go to',
                        onSelected: (v) => _goTo(v.$2, tour: v.$1),
                        // Each way under its title; one alone needs none.
                        itemBuilder: (_) => [
                          for (final (t, tour) in _m.tours.indexed) ...[
                            if (_m.tours.length > 1)
                              PopupMenuItem(
                                enabled: false,
                                height: 36,
                                child: Text(
                                  tour.title,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                            for (final (n, i) in _m.tourStations(tour).indexed)
                              PopupMenuItem(
                                value: (t, i),
                                child: Text(
                                  '${n + 1}. ${_m.stations[i].title}',
                                ),
                              ),
                          ],
                        ],
                        // Every title is laid out, only the current one
                        // shown, so the label is as wide as the longest and
                        // the arrows either side stay put between stations.
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              for (var i = 0; i < _m.stations.length; i++)
                                if (i != _station)
                                  ExcludeSemantics(
                                    child: Opacity(
                                      opacity: 0,
                                      child: Text(
                                        '00/00 ${_m.stations[i].title}',
                                        style: theme.textTheme.titleSmall,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                              Text(
                                '${stop + 1}/${stops.length} '
                                '${station.title}',
                                style: theme.textTheme.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (stop >= stops.length - 1 && after != null)
                      // At the last station: on into the next way.
                      IconButton(
                        key: const Key('walk-next'),
                        tooltip: 'On to ${_wayName(after)}',
                        icon: Icon(Icons.chevron_right, color: crossing),
                        onPressed: () => _walkInto(after),
                      )
                    else
                      IconButton(
                        key: const Key('walk-next'),
                        tooltip: 'Next',
                        icon: const Icon(Icons.chevron_right),
                        onPressed: stop >= stops.length - 1
                            ? null
                            : () => _goTo(stops[stop + 1], tour: _tour),
                      ),
                    if (_fullScreen)
                      IconButton(
                        tooltip: _showDescription
                            ? "Hide description"
                            : "Show description",
                        icon: Icon(
                          _showDescription
                              ? Icons.menu_book
                              : Icons.menu_book_outlined,
                        ),
                        onPressed: () => setState(
                          () => _showDescription = !_showDescription,
                        ),
                      ),
                    IconButton(
                      tooltip: _fullScreen ? "Exit full screen" : "Full screen",
                      icon: Icon(
                        _fullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
                      ),
                      onPressed: _toggleFullScreen,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            bottom: 16,
            child: _Stick(onChanged: (v) => _stick = v),
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _RoundButton(
                  icon: Icons.keyboard_arrow_up,
                  tooltip: 'Rise',
                  onHeld: (held) => _hold(LogicalKeyboardKey.keyR, held),
                ),
                const SizedBox(height: 8),
                _RoundButton(
                  icon: Icons.keyboard_arrow_down,
                  tooltip: 'Descend',
                  onHeld: (held) => _hold(LogicalKeyboardKey.keyF, held),
                ),
                const SizedBox(height: 8),
                _RoundButton(
                  icon: Icons.directions_walk,
                  tooltip: _walking ? 'Fly' : 'Walk on the floor at eye height',
                  selected: _walking,
                  onHeld: (held) {
                    if (!held) return;
                    if (_walking) {
                      setState(() => _walking = false);
                    } else {
                      _stand();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _hold(LogicalKeyboardKey key, bool held) =>
      held ? _held.add(key) : _held.remove(key);

  Widget _panel(ThemeData theme) {
    final station = _m.stations[_station];
    final parts = _selected != null
        ? [_m.parts[_selected!]]
        : [for (final id in station.parts) _m.parts[_m.partIndex(id)]];
    return ListView(
      key: const Key('walk-panel'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (_selected == null) ...[
          Text(station.title, style: theme.textTheme.titleLarge),
          if (station.intro != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(station.intro!, style: theme.textTheme.bodyMedium),
            ),
        ] else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.arrow_back, size: 18),
              label: Text('Back to ${station.title.toLowerCase()}'),
              onPressed: () {
                setState(() => _selected = null);
                _redraw();
              },
            ),
          ),
        for (final part in parts)
          WalkPartCard(
            part: part,
            useEnglishBookNames: widget.useEnglishBookNames,
            onOpenPassage: _previewPassage,
            footer: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  key: ValueKey('walk-on-its-own-${part.id}'),
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.threed_rotation, size: 18),
                  label: const Text('See it on its own'),
                  onPressed: () => _seeOnItsOwn(part),
                ),
                ElementActions(
                  element: walkItemElement(_m, part.id),
                  compact: true,
                  notes: false,
                ),
              ],
            ),
          ),
        if (_selected == null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Tap any part to read of it. Drag to look; walk with W A S D '
              'or the stick, turn with the arrows, rise and descend with R '
              'and F, and hold Shift to go faster.',
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  void _showAbout(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('About this model'),
      content: SingleChildScrollView(child: Text(_m.about)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

/// A part as its sources give it: its Hebrew name, what scripture says of
/// it with the passages, what the text leaves open, other sources, and
/// [footer] (what can be done with it) below.
class WalkPartCard extends StatelessWidget {
  const WalkPartCard({
    super.key,
    required this.part,
    this.useEnglishBookNames = false,
    this.onOpenPassage,
    this.footer,
  });

  final WalkPart part;
  final bool useEnglishBookNames;

  /// Opens a passage: its preview, from which the reader; the passages are
  /// not buttons without it.
  final void Function(ScripturePassage passage)? onOpenPassage;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final open = onOpenPassage;
    Widget chips(List<ScripturePassage> passages) => Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final p in passages)
          ActionChip(
            visualDensity: VisualDensity.compact,
            label: Text(
              scripturePassageLabel(p, useEnglish: useEnglishBookNames),
            ),
            onPressed: open == null ? null : () => open(p),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            children: [
              Text(
                part.hebrew,
                textDirection: TextDirection.rtl,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontFamily: 'Cardo',
                ),
              ),
              Text(
                part.transliteration,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          Text(part.name, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(part.text),
          const SizedBox(height: 6),
          chips(part.passages),
          if (part.meaning != null) ...[
            const SizedBox(height: 8),
            Text(
              'Its meaning',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            Text(part.meaning!),
          ],
          if (part.notStated != null) ...[
            const SizedBox(height: 8),
            Text(
              'Not stated in the text',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            Text(part.notStated!, style: theme.textTheme.bodySmall),
          ],
          if (part.sources.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Other sources', style: theme.textTheme.labelMedium),
            const SizedBox(height: 2),
            Text(part.sources.join('; '), style: theme.textTheme.bodySmall),
          ],
          if (part.seeAlso.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('See also', style: theme.textTheme.labelMedium),
            const SizedBox(height: 2),
            chips(part.seeAlso),
          ],
          if (footer != null) ...[const SizedBox(height: 4), footer!],
        ],
      ),
    );
  }
}

class _OutlinePainter extends CustomPainter {
  _OutlinePainter(this.outline, this.camera, Listenable frames)
    : super(repaint: frames);

  final WalkOutline outline;
  final Camera Function() camera;

  @override
  void paint(Canvas canvas, Size size) => outline.paint(canvas, size, camera());

  @override
  bool shouldRepaint(_OutlinePainter old) => old.outline != outline;
}

class WalkScenePainter extends CustomPainter {
  WalkScenePainter({
    required this.renderer,
    required this.camera,
    required this.options,
    required this.atlas,
    required Listenable repaint,
    this.timing,
  }) : super(repaint: repaint);

  final SceneRenderer renderer;
  final Camera Function() camera;
  final RenderOptions Function() options;
  final ui.Image? atlas;

  /// Given the milliseconds each frame took, when wanted.
  final ValueNotifier<double>? timing;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final clock = timing == null ? null : (Stopwatch()..start());
    renderer.paint(canvas, size, camera(), options: options(), atlas: atlas);
    if (clock != null) {
      final ms = clock.elapsedMicroseconds / 1000;
      // Told after the frame, not during its paint.
      scheduleMicrotask(() => timing!.value = ms);
    }
  }

  @override
  bool shouldRepaint(WalkScenePainter old) => true;
}

/// A thumb stick: reports where it is pushed, each axis −1…1, down and
/// right positive.
class _Stick extends StatefulWidget {
  const _Stick({required this.onChanged});
  final ValueChanged<Offset> onChanged;

  @override
  State<_Stick> createState() => _StickState();
}

class _StickState extends State<_Stick> {
  static const _radius = 48.0;
  Offset _at = Offset.zero;

  void _set(Offset local) {
    var v = local - const Offset(_radius, _radius);
    if (v.distance > _radius) v = v / v.distance * _radius;
    setState(() => _at = v);
    widget.onChanged(v / _radius);
  }

  void _release() {
    setState(() => _at = Offset.zero);
    widget.onChanged(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      key: const Key('walk-stick'),
      onPanStart: (d) => _set(d.localPosition),
      onPanUpdate: (d) => _set(d.localPosition),
      onPanEnd: (_) => _release(),
      onPanCancel: _release,
      child: Container(
        width: _radius * 2,
        height: _radius * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.surface.withValues(alpha: .45),
          border: Border.all(color: scheme.onSurface.withValues(alpha: .3)),
        ),
        child: Center(
          child: Transform.translate(
            offset: _at,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.primary.withValues(alpha: .8),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A button that reports being held down and let go.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onHeld,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final ValueChanged<bool> onHeld;

  /// Shown as on: a mode the button turns on and off.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Listener(
        onPointerDown: (_) => onHeld(true),
        onPointerUp: (_) => onHeld(false),
        onPointerCancel: (_) => onHeld(false),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected
                ? scheme.primaryContainer.withValues(alpha: .9)
                : scheme.surface.withValues(alpha: .7),
          ),
          child: Icon(
            icon,
            semanticLabel: tooltip,
            color: selected ? scheme.onPrimaryContainer : null,
          ),
        ),
      ),
    );
  }
}

/// The index of 3D models: the tabernacle and the temples, each with a view
/// from its first station.
class WalkthroughIndexPage extends StatelessWidget {
  const WalkthroughIndexPage({
    super.key,
    this.useEnglishBookNames = false,
    this.onNavigateToPassage,
    this.models,
    this.textured = true,
  });

  final bool useEnglishBookNames;
  final NavigateToPassage? onNavigateToPassage;

  /// The models listed; [walkModels] when null.
  final List<WalkModel>? models;

  /// Whether to paint the textures; off in some tests.
  final bool textured;

  static Future<void> open(
    BuildContext context, {
    bool useEnglishBookNames = false,
    NavigateToPassage? onNavigateToPassage,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => WalkthroughIndexPage(
        useEnglishBookNames: useEnglishBookNames,
        onNavigateToPassage: onNavigateToPassage,
      ),
    ),
  );

  void _open(BuildContext context, WalkModel model) {
    final go = onNavigateToPassage;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WalkthroughPage(
          model: model,
          useEnglishBookNames: useEnglishBookNames,
          textured: textured,
          // A verse leaves the model and the index for the reader.
          onNavigateToPassage: go == null
              ? null
              : (book, chapter, verse) {
                  Navigator.of(context).pop();
                  go(book, chapter, verse);
                },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = models ?? walkModels;
    return Scaffold(
      appBar: AppBar(title: const Text('Bible walkthroughs')),
      body: ListView(
        key: const Key('walk-index'),
        padding: const EdgeInsets.all(12),
        children: [
          for (final model in list)
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: Key('walk-model-${model.id}'),
                onTap: () => _open(context, model),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final wide = box.maxWidth >= 560;
                    final picture = SizedBox(
                      width: wide ? 240 : double.infinity,
                      height: wide ? 150 : 170,
                      child: _Thumbnail(model: model),
                    );
                    final words = Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            model.indexTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(model.summary),
                          const SizedBox(height: 6),
                          Text(
                            '${model.stations.length} stations · '
                            '${model.parts.length} parts named',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                    return wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              picture,
                              Expanded(child: words),
                            ],
                          )
                        : Column(children: [picture, words]);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A model seen from its first station: an image rendered ahead of time by
/// tool/build-walk-thumbnails.sh, so the index builds no model to show it.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.model});
  final WalkModel model;

  /// Where [model]'s thumbnail is kept.
  static String asset(WalkModel model) => 'assets/walkthroughs/${model.id}.png';

  @override
  Widget build(BuildContext context) => Image.asset(
    asset(model),
    fit: BoxFit.cover,
    gaplessPlayback: true,
    errorBuilder: (context, _, _) =>
        ColoredBox(color: Theme.of(context).colorScheme.surfaceContainer),
  );
}
