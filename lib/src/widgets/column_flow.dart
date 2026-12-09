import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lays its children out one after another down columns of [columnWidth],
/// filling each column to the height it is given before starting the next,
/// like the pages of a book; it is as wide as the columns it fills, and no
/// width at all with no children.
///
/// Columns run in [textDirection]: right to left puts the first column at the
/// right. A child is never split between columns: one that does not fit the
/// rest of a column starts the next, and one taller than a whole column is
/// laid out wider and scaled down to fit it.
///
/// The columns are filled greedily, so each one starts afresh with a child at
/// its top: the columns from any one on are laid out the same whatever came
/// before them. [fromEnd] fills them from the last child back instead, each
/// column's children down to its bottom and any shortfall in its first
/// column, which is how content that grows at its start keeps everything
/// already laid out where it was.
///
/// Meant for a horizontal scroll view, which gives it a fixed height and lets
/// it be as wide as it needs.
class ColumnFlow extends MultiChildRenderObjectWidget {
  const ColumnFlow({
    super.key,
    required this.columnWidth,
    this.gap = 32,
    required this.textDirection,
    this.fromEnd = false,
    super.children,
  });

  /// How wide each column is, its share of [gap] included.
  final double columnWidth;

  /// The space between neighbouring columns, half of it at either side.
  final double gap;

  /// Which way the columns run.
  final TextDirection textDirection;

  /// Whether the columns are filled from the last child back.
  final bool fromEnd;

  @override
  RenderColumnFlow createRenderObject(BuildContext context) => RenderColumnFlow(
    columnWidth: columnWidth,
    gap: gap,
    textDirection: textDirection,
    fromEnd: fromEnd,
  );

  @override
  void updateRenderObject(BuildContext context, RenderColumnFlow renderObject) {
    renderObject
      ..columnWidth = columnWidth
      ..gap = gap
      ..textDirection = textDirection
      ..fromEnd = fromEnd;
  }
}

class ColumnFlowParentData extends ContainerBoxParentData<RenderBox> {
  /// The scale the child is painted at: below one only for a child taller
  /// than a column.
  double scale = 1;

  /// The column the child is in, counted from the end it was filled from:
  /// the first column 0, or with [ColumnFlow.fromEnd] the last.
  int column = 0;
}

class RenderColumnFlow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, ColumnFlowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, ColumnFlowParentData> {
  RenderColumnFlow({
    required double columnWidth,
    required double gap,
    required TextDirection textDirection,
    bool fromEnd = false,
  }) : _columnWidth = columnWidth,
       _gap = gap,
       _textDirection = textDirection,
       _fromEnd = fromEnd;

  double get columnWidth => _columnWidth;
  double _columnWidth;
  set columnWidth(double value) {
    if (value == _columnWidth) return;
    _columnWidth = value;
    markNeedsLayout();
  }

  double get gap => _gap;
  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  bool get fromEnd => _fromEnd;
  bool _fromEnd;
  set fromEnd(bool value) {
    if (value == _fromEnd) return;
    _fromEnd = value;
    markNeedsLayout();
  }

  /// How many columns the children fill.
  int get columnCount => _columnCount;
  int _columnCount = 0;

  /// The column each child is in, in the children's order, counted from the
  /// end the columns were filled from (see [ColumnFlowParentData.column]).
  List<int> get filledColumns => [
    for (var child = firstChild; child != null; child = childAfter(child))
      (child.parentData! as ColumnFlowParentData).column,
  ];

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! ColumnFlowParentData) {
      child.parentData = ColumnFlowParentData();
    }
  }

  /// Lays [child] out a column wide, or wider and scaled down when it is
  /// taller than [height], and gives the height it shows at.
  double _layoutChild(RenderBox child, double inner, double height) {
    final data = child.parentData! as ColumnFlowParentData;
    child.layout(BoxConstraints.tightFor(width: inner), parentUsesSize: true);
    var scale = 1.0;
    if (child.size.height > height && height > 0) {
      // Too tall for any column: lay it out wider, so its lines reflow into
      // fewer, then scale it down to the column.
      final width = math.min(inner * child.size.height / height, inner * 4);
      child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
      scale = math.min(inner / child.size.width, height / child.size.height);
    }
    data.scale = scale;
    return child.size.height * scale;
  }

  @override
  void performLayout() {
    final height = constraints.maxHeight;
    assert(height.isFinite, 'ColumnFlow needs a bounded height.');
    final inner = math.max(0.0, columnWidth - gap);
    if (childCount == 0) {
      _columnCount = 0;
      size = constraints.constrain(Size(0, height));
      return;
    }
    // Which column each child goes in, filling from the chosen end.
    var column = 0;
    var used = 0.0;
    var child = fromEnd ? lastChild : firstChild;
    while (child != null) {
      final shown = _layoutChild(child, inner, height);
      if (used > 0 && used + shown > height) {
        column++;
        used = 0;
      }
      final data = child.parentData! as ColumnFlowParentData;
      data.column = column;
      used += shown;
      child = fromEnd ? data.previousSibling : data.nextSibling;
    }
    _columnCount = column + 1;
    size = constraints.constrain(Size(_columnCount * columnWidth, height));

    // Each column's children in their order, from its top; filled from the
    // end, down to its bottom, so children joining a column at its start
    // take the space above and none already there moves.
    final filled = List<double>.filled(_columnCount, 0);
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final data = child.parentData! as ColumnFlowParentData;
      filled[data.column] += child.size.height * data.scale;
    }
    final rtl = textDirection == TextDirection.rtl;
    var lastColumn = -1;
    var y = 0.0;
    child = firstChild;
    while (child != null) {
      final data = child.parentData! as ColumnFlowParentData;
      // The column's place counting from the first, the way the text reads.
      final place = fromEnd ? _columnCount - 1 - data.column : data.column;
      if (place != lastColumn) {
        lastColumn = place;
        y = fromEnd ? math.max(0.0, height - filled[data.column]) : 0;
      }
      final start = rtl
          ? size.width - (place + 1) * columnWidth
          : place * columnWidth;
      // A scaled child is centred in its column.
      final slack = inner - child.size.width * data.scale;
      data.offset = Offset(start + gap / 2 + slack / 2, y);
      y += child.size.height * data.scale;
      child = data.nextSibling;
    }
  }

  Matrix4 _transformOf(ColumnFlowParentData data) =>
      Matrix4.translationValues(data.offset.dx, data.offset.dy, 0)
        ..scaleByDouble(data.scale, data.scale, 1, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    var child = firstChild;
    while (child != null) {
      final data = child.parentData! as ColumnFlowParentData;
      if (data.scale == 1) {
        context.paintChild(child, offset + data.offset);
      } else {
        final paintee = child;
        context.pushTransform(
          needsCompositing,
          offset,
          _transformOf(data),
          (context, offset) => context.paintChild(paintee, offset),
        );
      }
      child = data.nextSibling;
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    var child = lastChild;
    while (child != null) {
      final data = child.parentData! as ColumnFlowParentData;
      final paintee = child;
      final hit = result.addWithPaintTransform(
        transform: _transformOf(data),
        position: position,
        hitTest: (result, position) =>
            paintee.hitTest(result, position: position),
      );
      if (hit) return true;
      child = data.previousSibling;
    }
    return false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transformOf(child.parentData! as ColumnFlowParentData));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(Size(columnWidth, constraints.maxHeight));
}

/// Settles a scroll on the nearest multiple of [columnWidth], and a flick on
/// the next one in the direction flicked: one column a flick.
class ColumnSnapPhysics extends ScrollPhysics {
  const ColumnSnapPhysics({required this.columnWidth, super.parent});

  final double columnWidth;

  @override
  ColumnSnapPhysics applyTo(ScrollPhysics? ancestor) => ColumnSnapPhysics(
    columnWidth: columnWidth,
    parent: buildParent(ancestor),
  );

  /// The column edge a scroll at [pixels] moving at [velocity] settles on.
  double targetFor(ScrollMetrics position, double velocity) {
    final page = position.pixels / columnWidth;
    final double column;
    if (velocity.abs() >= minFlingVelocity) {
      // Small rounding slop so a scroll resting on an edge flicks one on.
      column = velocity > 0
          ? (page + 1e-6).floorToDouble() + 1
          : (page - 1e-6).ceilToDouble() - 1;
    } else {
      column = page.roundToDouble();
    }
    return (column * columnWidth).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (columnWidth <= 0 || position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final target = targetFor(position, velocity);
    if ((target - position.pixels).abs() < tolerance.distance) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  /// Refused: every drag, wheel and touchpad scroll comes through
  /// [ColumnDragListener] and the reader's column turns, which settle on a
  /// column. The scroll view would otherwise move by however far a wheel or
  /// touchpad pushed it, part way across a column.
  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) => false;

  @override
  bool get allowImplicitScrolling => false;
}

/// Drags the horizontal scroll view under [controller] with a finger, a
/// stylus or a touchpad's two-finger pan, from the raw pointer events: a
/// finger's sideways drag turns the columns even over selectable text, whose
/// own recognizers would otherwise claim every horizontal drag before the
/// scroll view saw it. A finger drag that starts mostly downwards is left
/// alone.
///
/// The scroll view under it takes no drags of its own ([ColumnSnapPhysics]
/// refuses them), so nothing moves it twice.
class ColumnDragListener extends StatefulWidget {
  const ColumnDragListener({
    super.key,
    required this.controller,
    this.onPointerSignal,
    required this.child,
  });

  final ScrollController controller;
  final PointerSignalEventListener? onPointerSignal;
  final Widget child;

  /// The pointers this drags with.
  static const kinds = {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };

  @override
  State<ColumnDragListener> createState() => _ColumnDragListenerState();
}

class _ColumnDragListenerState extends State<ColumnDragListener> {
  int? _pointer;
  Offset _start = Offset.zero;
  VelocityTracker? _tracker;
  Drag? _drag;

  void _down(PointerDownEvent event) {
    if (_pointer != null || !ColumnDragListener.kinds.contains(event.kind)) {
      return;
    }
    _pointer = event.pointer;
    _start = event.position;
    _tracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    _tracker?.addPosition(event.timeStamp, event.position);
    if (_drag == null) {
      final moved = event.position - _start;
      final slop = computeHitSlop(event.kind, null);
      if (moved.dx.abs() > slop && moved.dx.abs() > moved.dy.abs()) {
        if (!widget.controller.hasClients) return;
        _drag = widget.controller.position.drag(
          DragStartDetails(
            globalPosition: event.position,
            sourceTimeStamp: event.timeStamp,
            kind: event.kind,
          ),
          () => _drag = null,
        );
      } else if (moved.dy.abs() > slop) {
        _reset();
        return;
      } else {
        return;
      }
    }
    _drag?.update(
      DragUpdateDetails(
        globalPosition: event.position,
        delta: Offset(event.delta.dx, 0),
        primaryDelta: event.delta.dx,
        sourceTimeStamp: event.timeStamp,
      ),
    );
  }

  void _up(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final velocity =
        _tracker?.getVelocity().pixelsPerSecond.dx.clamp(-8000.0, 8000.0) ??
        0.0;
    _drag?.end(
      DragEndDetails(
        velocity: Velocity(pixelsPerSecond: Offset(velocity, 0)),
        primaryVelocity: velocity,
      ),
    );
    _reset();
  }

  void _cancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _drag?.cancel();
    _reset();
  }

  void _reset() {
    _pointer = null;
    _tracker = null;
    _drag = null;
  }

  // A touchpad's two-finger pan, mostly sideways or mostly up and down: up
  // (or towards the start of the text) reads on.
  Offset _panLast = Offset.zero;
  VelocityTracker? _panTracker;
  Drag? _panDrag;
  bool _panVertical = false;
  bool _panReversed = false;

  void _panStart(PointerPanZoomStartEvent event) {
    if (!widget.controller.hasClients) return;
    _panDrag?.cancel();
    _panLast = Offset.zero;
    _panVertical = false;
    _panReversed = axisDirectionIsReversed(
      widget.controller.position.axisDirection,
    );
    _panTracker = VelocityTracker.withKind(PointerDeviceKind.trackpad);
    _panDrag = widget.controller.position.drag(
      DragStartDetails(
        globalPosition: event.position,
        sourceTimeStamp: event.timeStamp,
        kind: PointerDeviceKind.trackpad,
      ),
      () => _panDrag = null,
    );
  }

  /// [pan] as the sideways drag that moves the columns as far.
  double _panAlong(Offset pan) =>
      _panVertical ? (_panReversed ? -pan.dy : pan.dy) : pan.dx;

  void _panUpdate(PointerPanZoomUpdateEvent event) {
    if (_panDrag == null) return;
    if (_panLast == Offset.zero) {
      _panVertical = event.pan.dy.abs() > event.pan.dx.abs();
    }
    final along = _panAlong(event.pan) - _panAlong(_panLast);
    _panLast = event.pan;
    _panTracker?.addPosition(event.timeStamp, Offset(_panAlong(event.pan), 0));
    _panDrag?.update(
      DragUpdateDetails(
        globalPosition: event.position,
        delta: Offset(along, 0),
        primaryDelta: along,
        sourceTimeStamp: event.timeStamp,
      ),
    );
  }

  void _panEnd(PointerPanZoomEndEvent event) {
    final velocity =
        _panTracker?.getVelocity().pixelsPerSecond.dx.clamp(-8000.0, 8000.0) ??
        0.0;
    _panDrag?.end(
      DragEndDetails(
        velocity: Velocity(pixelsPerSecond: Offset(velocity, 0)),
        primaryVelocity: velocity,
      ),
    );
    _panDrag = null;
    _panTracker = null;
  }

  @override
  void dispose() {
    _drag?.cancel();
    _panDrag?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _cancel,
    onPointerPanZoomStart: _panStart,
    onPointerPanZoomUpdate: _panUpdate,
    onPointerPanZoomEnd: _panEnd,
    onPointerSignal: widget.onPointerSignal,
    child: widget.child,
  );
}
