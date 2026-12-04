import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../bible_data.dart';
import '../tabernacle/scene.dart';
import '../tabernacle/tabernacle_model.dart';
import '../tabernacle/textures.dart';
import 'apologetics_page.dart' show NavigateToPassage;

/// A walk through the mishkan (the tabernacle) and its court, built from the
/// measures of Exodus: a guided way from the gate to the ark, free walking
/// (drag to look; keys, the stick or the wheel to move), and every part
/// named, with its verses, by tapping it.
class TabernaclePage extends StatefulWidget {
  const TabernaclePage({
    super.key,
    this.useEnglishBookNames = false,
    this.onNavigateToPassage,
    this.textured = true,
  });

  final bool useEnglishBookNames;
  final NavigateToPassage? onNavigateToPassage;

  /// Whether to paint the woven and skin textures; off in some tests.
  final bool textured;

  static Future<void> open(
    BuildContext context, {
    bool useEnglishBookNames = false,
    NavigateToPassage? onNavigateToPassage,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TabernaclePage(
        useEnglishBookNames: useEnglishBookNames,
        onNavigateToPassage: onNavigateToPassage,
      ),
    ),
  );

  @override
  State<TabernaclePage> createState() => _TabernaclePageState();
}

String tabernaclePassageLabel(TabernaclePassage p, {required bool useEnglish}) {
  final book = bookDisplayName(p.book, useEnglish: useEnglish);
  final last = p.lastVerse == p.verse ? '' : '–${p.lastVerse}';
  return '$book ${p.chapter}:${p.verse}$last';
}

class _TabernaclePageState extends State<TabernaclePage>
    with SingleTickerProviderStateMixin {
  static final Mesh _mesh = buildTabernacleMesh();
  late final SceneRenderer _renderer = SceneRenderer(_mesh);
  ui.Image? _atlas;

  final _frame = ValueNotifier<int>(0);
  late Camera _camera = tabernacleStations.first.camera;
  int _station = 0;
  int? _selected;
  int _hidden = tabernacleStations.first.hiddenMask;

  /// The time of day the reader has chosen, kept from station to station.
  bool _chosenNight = false;

  /// The time of day shown: the chosen one, except at a station that is
  /// by day or by night of itself (the cloud, the fire).
  bool _night = false;

  // A flight to a station.
  Camera? _from, _to;
  Duration? _flightStart;
  static const _flight = Duration(milliseconds: 1400);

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
  final _focus = FocusNode(debugLabel: 'tabernacle');

  @override
  void initState() {
    super.initState();
    if (widget.textured) _atlas = tabernacleAtlas();
    _ticker.start();
  }

  @override
  void dispose() {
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
      if (t >= 1) {
        _from = _to = null;
        _flightStart = null;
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
    if (moved) _redraw();
  }

  /// Cubits a second: brisker the higher the eye, so the camp can be
  /// crossed from above, and up to three times as fast after two seconds'
  /// holding.
  double _walkSpeed() {
    final height = _camera.position.y;
    final gather = 1 + 2 * (_heldFor / 2).clamp(0.0, 1.0);
    return 8 * (1 + height / 8) * gather;
  }

  void _cancelFlight() {
    _from = _to = null;
    _flightStart = null;
  }

  void _move(V3 by) {
    final p = _camera.position + by;
    _camera.position = V3(
      p.x.clamp(-600.0, 600.0),
      p.y.clamp(.6, 400.0),
      p.z.clamp(-600.0, 600.0),
    );
  }

  void _goTo(int station) {
    final s = tabernacleStations[station];
    setState(() {
      _station = station;
      _selected = null;
      _hidden = s.hiddenMask;
      _night = s.night ?? _chosenNight;
      _from = _camera.copy();
      _to = s.camera;
      _flightStart = null;
    });
    _redraw();
  }

  void _toggleLayer(TabernacleLayer layer) {
    setState(() => _hidden ^= layer.bit);
    _redraw();
  }

  /// Keeps the movement keys from moving focus or scrolling; what is held
  /// is read in [_tick].
  KeyEventResult _onKey(FocusNode node, KeyEvent e) =>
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
    final part = _renderer.pick(at);
    setState(() => _selected = part);
    _redraw();
  }

  void _scroll(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      _cancelFlight();
      _move(_camera.forward * (-e.scrollDelta.dy * _walkSpeed() * .004));
      _redraw();
    }
  }

  void _openPassage(TabernaclePassage p) {
    final go = widget.onNavigateToPassage;
    if (go == null) return;
    Navigator.of(context).pop();
    go(p.book, p.chapter, p.verse);
  }

  int? get _highlight =>
      _selected ??
      (tabernacleStations[_station].parts.isEmpty
          ? null
          : partIndex(tabernacleStations[_station].parts.first));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('The mishkan'),
        actions: [
          PopupMenuButton<TabernacleLayer>(
            key: const Key('tabernacle-layers'),
            tooltip: 'Show and hide',
            icon: const Icon(Icons.layers_outlined),
            onSelected: _toggleLayer,
            itemBuilder: (_) => [
              for (final layer in TabernacleLayer.values.skip(1))
                if (layer.menu)
                  CheckedPopupMenuItem(
                    value: layer,
                    checked: _hidden & layer.bit == 0,
                    child: Text(layer.label),
                  ),
            ],
          ),
          IconButton(
            key: const Key('tabernacle-night'),
            tooltip: _night ? 'Day' : 'Night',
            icon: Icon(
              _night ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () {
              setState(() => _night = _chosenNight = !_night);
              _redraw();
            },
          ),
          IconButton(
            tooltip: 'About this model',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showAbout(context),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 900;
          final view = _viewport(theme);
          final panel = _panel(theme);
          if (wide) {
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
    final station = tabernacleStations[_station];
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerSignal: _scroll,
            onPointerDown: (_) => _focus.requestFocus(),
            child: GestureDetector(
              key: const Key('tabernacle-view'),
              onPanUpdate: (d) => _look(d.delta),
              onTapUp: (d) => _tap(d.localPosition),
              child: ClipRect(
                child: CustomPaint(
                  painter: _ScenePainter(
                    renderer: _renderer,
                    camera: () => _camera,
                    options: () => tabernacleView(
                      _camera.position,
                      _hidden,
                      highlightPart: _highlight,
                      night: _night,
                    ),
                    atlas: _atlas,
                    repaint: _frame,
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
                    IconButton(
                      key: const Key('tabernacle-previous'),
                      tooltip: 'Previous',
                      icon: const Icon(Icons.chevron_left),
                      onPressed: _station == 0
                          ? null
                          : () => _goTo(_station - 1),
                    ),
                    Flexible(
                      child: PopupMenuButton<int>(
                        key: const Key('tabernacle-stations'),
                        tooltip: 'Go to',
                        onSelected: _goTo,
                        itemBuilder: (_) => [
                          for (var i = 0; i < tabernacleStations.length; i++)
                            PopupMenuItem(
                              value: i,
                              child: Text(
                                '${i + 1}. ${tabernacleStations[i].title}',
                              ),
                            ),
                        ],
                        // Every title is laid out, only the current one
                        // shown, so the label is as wide as the longest and
                        // the arrows either side stay put between stations.
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              for (
                                var i = 0;
                                i < tabernacleStations.length;
                                i++
                              )
                                if (i != _station)
                                  ExcludeSemantics(
                                    child: Opacity(
                                      opacity: 0,
                                      child: Text(
                                        '${i + 1}/${tabernacleStations.length} '
                                        '${tabernacleStations[i].title}',
                                        style: theme.textTheme.titleSmall,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                              Text(
                                '${_station + 1}/${tabernacleStations.length} '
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
                    IconButton(
                      key: const Key('tabernacle-next'),
                      tooltip: 'Next',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: _station == tabernacleStations.length - 1
                          ? null
                          : () => _goTo(_station + 1),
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
                  icon: Icons.accessibility_new,
                  tooltip: 'Stand at eye height',
                  onHeld: (held) {
                    if (!held) return;
                    _cancelFlight();
                    final p = _camera.position;
                    _camera
                      ..position = V3(p.x, eyeHeight, p.z)
                      ..pitch = 0;
                    _redraw();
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
    final station = tabernacleStations[_station];
    final parts = _selected != null
        ? [tabernacleParts[_selected!]]
        : [for (final id in station.parts) tabernacleParts[partIndex(id)]];
    return ListView(
      key: const Key('tabernacle-panel'),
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
        for (final part in parts) _partCard(theme, part),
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

  Widget _partCard(ThemeData theme, TabernaclePart part) {
    final english = widget.useEnglishBookNames;
    Widget chips(List<TabernaclePassage> passages) => Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final p in passages)
          ActionChip(
            visualDensity: VisualDensity.compact,
            label: Text(tabernaclePassageLabel(p, useEnglish: english)),
            onPressed: widget.onNavigateToPassage == null
                ? null
                : () => _openPassage(p),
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
          if (part.seeAlso.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('See also', style: theme.textTheme.labelMedium),
            const SizedBox(height: 2),
            chips(part.seeAlso),
          ],
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('About this model'),
      content: const SingleChildScrollView(
        child: Text(
          'Built from the measures of Exodus 25–27 and 35–40, in cubits. A '
          'cubit is drawn as a royal cubit of about 52.5 cm; the court is '
          'then about 52.5 m by 26 m.\n\n'
          'Readings chosen where the text leaves room:\n'
          '• The frames (קְרָשִׁים) are open frames, two hands joined like '
          'rungs (26:17), not solid boards.\n'
          '• The linen, "the mishkan" (26:1, 6), is laid over the frames, '
          'its cherubim seen from within; it falls to a cubit from the '
          'ground, and the goats’ hair covers that cubit (26:13).\n'
          '• The veil hangs under the gold clasps, 20 cubits in (26:33), '
          'making the most holy place a ten-cubit cube.\n'
          '• The rams’ and tachash skins have no measures and are drawn '
          'over the roof.\n'
          '• Where the tent, altar and laver stand in the court, the height '
          'of the lampstand, and the cherubim’s form are not given.\n\n'
          'Tap a part to see what the text says and what it leaves open.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.renderer,
    required this.camera,
    required this.options,
    required this.atlas,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final SceneRenderer renderer;
  final Camera Function() camera;
  final RenderOptions Function() options;
  final ui.Image? atlas;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    renderer.paint(canvas, size, camera(), options: options(), atlas: atlas);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => true;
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
      key: const Key('tabernacle-stick'),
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
  });

  final IconData icon;
  final String tooltip;
  final ValueChanged<bool> onHeld;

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
            color: scheme.surface.withValues(alpha: .7),
          ),
          child: Icon(icon, semanticLabel: tooltip),
        ),
      ),
    );
  }
}
