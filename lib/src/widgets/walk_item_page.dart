import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../element_link.dart';
import '../element_ref.dart';
import '../walkthrough/models.dart';
import '../walkthrough/scene.dart';
import '../walkthrough/textures.dart';
import '../walkthrough/walk_refs.dart';
import 'apologetics_page.dart' show NavigateToPassage;
import 'element_actions.dart';
import 'element_summary.dart' show ElementSummary;
import 'walkthrough_page.dart';

/// One thing of a model on its own, as the item viewer shows it: its
/// triangles alone, their middle, and how far off it fits the view.
class WalkItemScene {
  WalkItemScene._(this.model, this.part, this.parts, this.mesh) {
    final b = mesh.bounds;
    if (b == null) {
      centre = V3.zero;
      radius = 1;
    } else {
      centre = (b.$1 + b.$2) * .5;
      radius = math.max((b.$2 - b.$1).length / 2, .2);
    }
  }

  /// The scene of [part] of [model] (with what is seen with it), made once.
  factory WalkItemScene.of(WalkModel model, String part) =>
      _scenes['${model.id}:$part'] ??= () {
        final parts = {
          for (final id in model.itemParts(part))
            if (model.parts.any((p) => p.id == id)) model.partIndex(id),
        };
        final mesh = model.mesh.subset(parts);
        final b = mesh.bounds;
        // Cut fine for its size, so turned near the eye each piece sorts
        // against what is by it.
        final size = b == null ? 1.0 : (b.$2 - b.$1).length;
        return WalkItemScene._(
          model,
          part,
          parts,
          mesh.refined(math.max(size / itemPieces, .02)),
        );
      }();
  static final _scenes = <String, WalkItemScene>{};

  /// How many of its longest pieces would reach across it.
  static const itemPieces = 24;

  final WalkModel model;
  final String part;

  /// The indices of the parts shown, [part] and those seen with it.
  final Set<int> parts;
  final Mesh mesh;
  late final V3 centre;
  late final double radius;

  static const fovY = 50 * math.pi / 180;

  /// The side it is first seen from: before it and to its right, from a
  /// little above, near enough to fill the view.
  WalkOrbit get firstOrbit =>
      WalkOrbit(-3 * math.pi / 4, .42, radius / math.sin(fovY / 2) * .9);

  double get nearest => radius * .25;
  double get farthest => radius * 10;

  Camera camera(WalkOrbit o) {
    final c = Camera(yaw: o.yaw, pitch: -o.pitch, fovY: fovY);
    c.position = centre - c.forward * o.distance;
    return c;
  }

  /// The parts, as the panel lists them: [part] first.
  List<WalkPart> get walkParts => [
    model.parts[model.partIndex(part)],
    for (final i in parts)
      if (model.parts[i].id != part) model.parts[i],
  ];

  /// The first station that shows it, or null.
  int? get station {
    final ids = {for (final i in parts) model.parts[i].id};
    final i = model.stations.indexWhere((s) => s.parts.any(ids.contains));
    return i < 0 ? null : i;
  }

  static const options = RenderOptions(fogStart: 1e9);
}

/// One thing of a model seen on its own, the eye held on its middle: drag
/// to turn it, pinch or scroll to come near or go back. Opened from a part
/// in a walkthrough, from the verses that speak of it, and from any
/// reference to it.
class WalkItemPage extends StatefulWidget {
  const WalkItemPage({
    super.key,
    required this.model,
    required this.part,
    this.orbit,
    this.useEnglishBookNames = false,
    this.onNavigateToPassage,
    this.textured = true,
  });

  final WalkModel model;
  final String part;

  /// Where it is first seen from; [WalkItemScene.firstOrbit] when null.
  final WalkOrbit? orbit;
  final bool useEnglishBookNames;
  final NavigateToPassage? onNavigateToPassage;
  final bool textured;

  static Future<void> open(
    BuildContext context,
    WalkModel model,
    String part, {
    WalkOrbit? orbit,
    bool useEnglishBookNames = false,
    NavigateToPassage? onNavigateToPassage,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => WalkItemPage(
        model: model,
        part: part,
        orbit: orbit,
        useEnglishBookNames: useEnglishBookNames,
        onNavigateToPassage: onNavigateToPassage,
      ),
    ),
  );

  @override
  State<WalkItemPage> createState() => _WalkItemPageState();
}

class _WalkItemPageState extends State<WalkItemPage> {
  WalkItemScene? _scene;
  SceneRenderer? _renderer;
  ui.Image? _atlas;
  late WalkOrbit _orbit;
  final _frame = ValueNotifier<int>(0);
  int? _selected;

  // A pinch's distance as it began.
  double _pinchFrom = 1;

  WalkPart get _part => widget.model.parts[widget.model.partIndex(widget.part)];

  @override
  void initState() {
    super.initState();
    if (widget.textured) _atlas = walkAtlas();
    // The model's mesh may take a moment to build the first time: show the
    // page first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scene = WalkItemScene.of(widget.model, widget.part);
      setState(() {
        _scene = scene;
        _renderer = SceneRenderer(scene.mesh);
        _orbit = widget.orbit ?? scene.firstOrbit;
      });
    });
  }

  @override
  void dispose() {
    _frame.dispose();
    super.dispose();
  }

  void _set(WalkOrbit o) {
    final s = _scene!;
    _orbit = WalkOrbit(
      o.yaw,
      o.pitch.clamp(-1.45, 1.45),
      o.distance.clamp(s.nearest, s.farthest),
    );
    _frame.value++;
  }

  void _turn(Offset delta) => _set(
    WalkOrbit(
      _orbit.yaw + delta.dx * .008,
      _orbit.pitch + delta.dy * .008,
      _orbit.distance,
    ),
  );

  void _zoom(double factor) =>
      _set(WalkOrbit(_orbit.yaw, _orbit.pitch, _orbit.distance * factor));

  void _scroll(PointerSignalEvent e) {
    if (e is PointerScrollEvent && _scene != null) {
      _zoom(math.pow(1.0015, e.scrollDelta.dy).toDouble());
    }
  }

  void _tap(Offset at) {
    final part = _renderer?.pick(at);
    setState(() => _selected = part);
    _frame.value++;
  }

  ElementRef get _element => walkItemElement(widget.model, widget.part);

  void _seeInPlace() {
    final scene = _scene;
    if (scene == null) return;
    final m = widget.model;
    final station = scene.station;
    final go = widget.onNavigateToPassage;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WalkthroughPage(
          model: m,
          useEnglishBookNames: widget.useEnglishBookNames,
          textured: widget.textured,
          initialStation: station,
          initialCamera: station == null ? scene.camera(_orbit) : null,
          // A verse leaves the walkthrough and the item for the reader.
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_part.name),
        actions: [
          IconButton(
            key: const Key('walk-item-reset'),
            tooltip: 'Back to the first view',
            icon: const Icon(Icons.center_focus_strong_outlined),
            onPressed: _scene == null
                ? null
                : () => _set(widget.orbit ?? _scene!.firstOrbit),
          ),
          IconButton(
            key: const Key('walk-item-reference'),
            tooltip: 'Reference this view',
            icon: const Icon(Icons.bookmark_add_outlined),
            onPressed: _scene == null
                ? null
                : () => showWalkReferenceSheet(
                    context,
                    view: walkItemElement(
                      widget.model,
                      widget.part,
                      orbit: _orbit,
                      label: '${_part.name}, as seen here',
                    ),
                    others: [_element, walkthroughElement(widget.model)],
                  ),
          ),
          IconButton(
            key: const Key('walk-item-in-place'),
            tooltip: 'See it in its place',
            icon: const Icon(Icons.view_in_ar_outlined),
            onPressed: _scene == null ? null : _seeInPlace,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final view = _viewport(theme);
          final panel = _panel(theme);
          if (box.maxWidth >= 900) {
            return Row(
              children: [
                Expanded(child: view),
                const VerticalDivider(width: 1),
                SizedBox(width: 380, child: panel),
              ],
            );
          }
          return Column(
            children: [
              Expanded(flex: 3, child: view),
              const Divider(height: 1),
              Expanded(flex: 2, child: panel),
            ],
          );
        },
      ),
    );
  }

  Widget _viewport(ThemeData theme) {
    final scene = _scene, renderer = _renderer;
    if (scene == null || renderer == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Listener(
      onPointerSignal: _scroll,
      child: GestureDetector(
        key: const Key('walk-item-view'),
        onScaleStart: (_) => _pinchFrom = _orbit.distance,
        onScaleUpdate: (d) {
          if (d.pointerCount > 1) {
            _set(
              WalkOrbit(
                _orbit.yaw,
                _orbit.pitch,
                _pinchFrom / math.max(d.scale, .01),
              ),
            );
          } else {
            _turn(d.focalPointDelta);
          }
        },
        onTapUp: (d) => _tap(d.localPosition),
        child: ClipRect(
          child: CustomPaint(
            size: Size.infinite,
            painter: WalkScenePainter(
              renderer: renderer,
              camera: () => scene.camera(_orbit),
              options: () => _selected == null
                  ? WalkItemScene.options
                  : RenderOptions(fogStart: 1e9, highlightPart: _selected),
              atlas: _atlas,
              repaint: _frame,
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(ThemeData theme) {
    final scene = _scene;
    final m = widget.model;
    final parts = scene?.walkParts ?? [_part];
    final selected = _selected == null ? null : m.parts[_selected!];
    return ListView(
      key: const Key('walk-item-panel'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(
          m.indexTitle,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        ElementActions(
          element: _element,
          padding: const EdgeInsets.only(top: 4),
        ),
        for (final part in [
          ?selected,
          ...parts.where((p) => p.id != selected?.id),
        ])
          WalkPartCard(
            part: part,
            useEnglishBookNames: widget.useEnglishBookNames,
            onOpenPassage: (p) => showScripturePreview(
              context,
              p,
              useEnglishBookNames: widget.useEnglishBookNames,
              onOpen: widget.onNavigateToPassage == null
                  ? null
                  : () {
                      // The reader keeps the item to come back to.
                      leftWalk.value = _element;
                      Navigator.of(context).pop();
                      widget.onNavigateToPassage!(p.book, p.chapter, p.verse);
                    },
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            'Drag to turn it; pinch or scroll to come near or go back. Tap a '
            'part to read of it.',
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

/// Offers [view] (a view the reader stands at, which they may name) and
/// [others] (what it is a view of) to be kept in a study, written on, linked
/// or shared.
Future<void> showWalkReferenceSheet(
  BuildContext context, {
  required ElementRef view,
  List<ElementRef> others = const [],
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _WalkReferenceSheet(view: view, others: others),
);

class _WalkReferenceSheet extends StatefulWidget {
  const _WalkReferenceSheet({required this.view, required this.others});
  final ElementRef view;
  final List<ElementRef> others;

  @override
  State<_WalkReferenceSheet> createState() => _WalkReferenceSheetState();
}

class _WalkReferenceSheetState extends State<_WalkReferenceSheet> {
  late final _name = TextEditingController(text: widget.view.label);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  ElementRef get _view {
    final name = _name.text.trim();
    return name.isEmpty ? widget.view : widget.view.relabelled(label: name);
  }

  void _copy(ElementRef e) {
    Clipboard.setData(ClipboardData(text: elementLink(e).toString()));
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        content: Text(
          'Link copied: paste it into a note’s “Link to a verse or '
          'element”, or share it',
        ),
      ),
    );
  }

  Widget _entry(ThemeData theme, ElementRef e, {Widget? title}) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title ?? Text(e.label, style: theme.textTheme.titleMedium),
        Text(e.detail, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ElementActions(element: e, notes: false),
            TextButton.icon(
              key: ValueKey('walk-copy-link-${e.key}'),
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              onPressed: () => _copy(e),
              icon: const Icon(Icons.link, size: 18),
              label: const Text('Copy link'),
            ),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          key: const Key('walk-reference-sheet'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('This view', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            _entry(
              theme,
              _view,
              title: TextField(
                key: const Key('walk-view-name'),
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (widget.others.isNotEmpty) ...[
              Text('Or', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              for (final e in widget.others) _entry(theme, e),
            ],
          ],
        ),
      ),
    );
  }
}

/// A still of what a walkthrough element shows, painted once: the item, or
/// the model from the station or view.
class WalkSnapshot extends StatefulWidget {
  const WalkSnapshot({super.key, required this.element, this.textured = true});
  final ElementRef element;
  final bool textured;

  @override
  State<WalkSnapshot> createState() => _WalkSnapshotState();
}

class _WalkSnapshotState extends State<WalkSnapshot> {
  ({SceneRenderer renderer, Camera camera, RenderOptions options})? _shot;

  @override
  void initState() {
    super.initState();
    // Built after the first frame, so what holds it shows at once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shot = _make());
    });
  }

  ({SceneRenderer renderer, Camera camera, RenderOptions options})? _make() {
    final item = walkItemOf(widget.element);
    if (item != null) {
      final scene = WalkItemScene.of(item.model, item.part);
      return (
        renderer: SceneRenderer(scene.mesh),
        camera: scene.camera(item.orbit ?? scene.firstOrbit),
        options: WalkItemScene.options,
      );
    }
    final view = walkViewOf(widget.element);
    if (view == null) return null;
    final m = view.model;
    final station = m.stations[view.station ?? 0];
    final camera = view.camera ?? station.camera;
    return (
      renderer: SceneRenderer(m.mesh),
      camera: camera,
      options: m
          .view(
            camera.position,
            view.hidden ?? m.hiddenMask(station),
            night: view.night ?? station.night ?? false,
          )
          .withHiddenParts(
            view.camera == null
                ? m.hiddenPartsMask(station)
                : m.restingPartsMask,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shot = _shot;
    if (shot == null) {
      return ColoredBox(color: Theme.of(context).colorScheme.surfaceContainer);
    }
    return ClipRect(
      child: CustomPaint(
        size: Size.infinite,
        painter: WalkScenePainter(
          renderer: shot.renderer,
          camera: () => shot.camera,
          options: () => shot.options,
          atlas: widget.textured ? walkAtlas() : null,
          repaint: const AlwaysStoppedAnimation(0),
        ),
      ),
    );
  }
}

/// What a preview says of a walkthrough, a station or view of one, or an
/// item, with a still of it; null when this version has no such model.
ElementSummary? walkSummary(ElementRef element) {
  String passages(List<ScripturePassage> ps) =>
      ps.map((p) => scripturePassageLabel(p, useEnglish: true)).join('; ');
  final item = walkItemOf(element);
  if (item != null) {
    final part = item.walkPart;
    return ElementSummary(
      kind: 'Seen on its own · ${item.model.indexTitle}',
      hebrew: part.hebrew,
      lead: '${part.name} (${part.transliteration})',
      body: part.text,
      facts: [
        if (part.meaning != null) ('Its meaning', part.meaning!),
        if (part.notStated != null) ('Not stated', part.notStated!),
        if (part.seeAlso.isNotEmpty) ('See also', passages(part.seeAlso)),
      ],
      passages: [
        for (final p in part.passages)
          scripturePassageLabel(p, useEnglish: true),
      ],
      picture: WalkSnapshot(element: element),
    );
  }
  final view = walkViewOf(element);
  if (view == null) return null;
  final m = view.model;
  final station = view.station == null ? null : m.stations[view.station!];
  return ElementSummary(
    kind: station != null
        ? 'A station of ${m.indexTitle}'
        : view.camera != null
        ? 'A view in ${m.indexTitle}'
        : 'A walkthrough',
    lead:
        station?.title ?? (view.camera != null ? element.label : m.indexTitle),
    body: station?.intro ?? (view.camera != null ? '' : m.summary),
    facts: [
      if (station != null)
        for (final id in station.parts.take(4))
          ('Part', m.parts[m.partIndex(id)].name),
    ],
    picture: WalkSnapshot(element: element),
  );
}

/// Opens what a verse's marker offers: the one item spoken of there, or a
/// list to choose from when there are several.
Future<void> openWalkItemsAt(
  BuildContext context,
  List<WalkItemAt> items, {
  required String title,
  bool useEnglishBookNames = false,
  NavigateToPassage? onNavigateToPassage,
}) async {
  if (items.isEmpty) return;
  void open(WalkItemAt i) => WalkItemPage.open(
    context,
    i.model,
    i.part.id,
    useEnglishBookNames: useEnglishBookNames,
    onNavigateToPassage: onNavigateToPassage,
  );
  if (items.length == 1) {
    open(items.single);
    return;
  }
  final chosen = await showModalBottomSheet<WalkItemAt>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: ListView(
        key: const Key('walk-items-at'),
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Seen in 3D at $title',
              style: Theme.of(sheet).textTheme.titleMedium,
            ),
          ),
          for (final i in items)
            ListTile(
              key: ValueKey('walk-item-at-${i.model.id}:${i.part.id}'),
              leading: const Icon(Icons.threed_rotation),
              title: Text(i.part.name),
              subtitle: Text(
                '${i.model.indexTitle} · '
                '${scripturePassageLabel(i.passage, useEnglish: useEnglishBookNames)}',
              ),
              onTap: () => Navigator.pop(sheet, i),
            ),
        ],
      ),
    ),
  );
  if (chosen != null && context.mounted) open(chosen);
}
