import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lays its children out one after another down columns of [columnWidth],
/// filling each column to the height it is given before starting the next,
/// like the pages of a book; it is as wide as the columns it fills, and no
/// width at all with no children.
///
/// A child that [canSplit] and does not fit the rest of a column is cut
/// between two of its lines (never through a line of text, nor between the
/// stacked parts of a child of a [Wrap], such as an interlinear word), the
/// rest running on at the top of the next column, as a book's paragraph runs
/// on over the page. Each further part is another copy of the child, built
/// by [pieceBuilder] when it is needed and shown only its part. A child that
/// cannot split starts the next column; one taller than a whole column is
/// laid out wider and scaled down to fit it.
///
/// Columns run in [textDirection]: right to left puts the first column at the
/// right. They are filled greedily, so each starts afresh where the one
/// before ended: the columns from any one on are laid out the same whatever
/// came before them ([columnStarts] says where each starts). [fromEnd] fills
/// them from the last child back instead, each up from its bottom, any
/// shortfall in the first column; content added at the start then leaves
/// everything laid out where it was.
///
/// [edge] shows only part of the child at the edge the columns are filled
/// from: the first child from that height down, or with [fromEnd] the last
/// child down to that height, moved to the nearest place it can be cut.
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
    this.canSplit,
    this.pieceBuilder,
    this.edge,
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

  /// Whether the child at an index may be cut across columns; none may
  /// without [pieceBuilder].
  final bool Function(int index)? canSplit;

  /// Another copy of the child at an index, for a part of it running on into
  /// another column: the same child without its keys.
  final Widget Function(int index)? pieceBuilder;

  /// Where the edge child is cut, if it is.
  final double? edge;

  @override
  MultiChildRenderObjectElement createElement() => _ColumnFlowElement(this);

  @override
  RenderColumnFlow createRenderObject(BuildContext context) => RenderColumnFlow(
    columnWidth: columnWidth,
    gap: gap,
    textDirection: textDirection,
    fromEnd: fromEnd,
    edge: edge,
    canSplit: pieceBuilder == null ? null : canSplit,
  );

  @override
  void updateRenderObject(BuildContext context, RenderColumnFlow renderObject) {
    renderObject
      ..columnWidth = columnWidth
      ..gap = gap
      ..textDirection = textDirection
      ..fromEnd = fromEnd
      ..edge = edge
      ..canSplit = pieceBuilder == null ? null : canSplit;
  }
}

/// Where a further part of a child goes: the child's index and which of its
/// parts, the first being the child itself.
@immutable
class _PieceSlot {
  const _PieceSlot(this.index, this.part);

  final int index;
  final int part;

  @override
  bool operator ==(Object other) =>
      other is _PieceSlot && other.index == index && other.part == part;

  @override
  int get hashCode => Object.hash(index, part);
}

/// Builds the copies of children that run on into further columns while the
/// columns are laid out, as a [LayoutBuilder] builds while it is laid out.
class _ColumnFlowElement extends MultiChildRenderObjectElement {
  _ColumnFlowElement(ColumnFlow super.widget);

  final Map<_PieceSlot, Element> _pieces = {};

  @override
  RenderColumnFlow get renderObject => super.renderObject as RenderColumnFlow;

  @override
  void mount(Element? parent, Object? newSlot) {
    super.mount(parent, newSlot);
    renderObject._buildPieces = _buildPieces;
  }

  @override
  void update(ColumnFlow newWidget) {
    super.update(newWidget);
    renderObject._buildPieces = _buildPieces;
    // The children may have changed: the parts shown follow them, and the
    // columns are laid out again to see which are wanted.
    final builder = newWidget.pieceBuilder;
    for (final slot in _pieces.keys.toList()) {
      final keep = builder != null && slot.index < newWidget.children.length;
      final element = updateChild(
        _pieces[slot],
        keep ? builder(slot.index) : null,
        slot,
      );
      if (element == null) {
        _pieces.remove(slot);
      } else {
        _pieces[slot] = element;
      }
    }
    renderObject.markNeedsLayout();
  }

  @override
  void unmount() {
    renderObject._buildPieces = null;
    super.unmount();
  }

  void _buildPieces(Set<_PieceSlot> wanted) {
    owner!.buildScope(this, () {
      final builder = (widget as ColumnFlow).pieceBuilder;
      for (final slot in {..._pieces.keys, ...wanted}) {
        final element = updateChild(
          _pieces[slot],
          builder != null && wanted.contains(slot) ? builder(slot.index) : null,
          slot,
        );
        if (element == null) {
          _pieces.remove(slot);
        } else {
          _pieces[slot] = element;
        }
      }
    });
  }

  @override
  void visitChildren(ElementVisitor visitor) {
    super.visitChildren(visitor);
    _pieces.values.forEach(visitor);
  }

  @override
  void forgetChild(Element child) {
    final slot = _pieces.entries
        .where((entry) => identical(entry.value, child))
        .firstOrNull
        ?.key;
    if (slot != null) {
      _pieces.remove(slot);
    }
    super.forgetChild(child);
  }

  @override
  void insertRenderObjectChild(RenderObject child, Object? slot) {
    if (slot is _PieceSlot) {
      renderObject._adoptPiece(slot, child as RenderBox);
    } else {
      super.insertRenderObjectChild(child, slot as IndexedSlot<Element?>);
    }
  }

  @override
  void moveRenderObjectChild(
    RenderObject child,
    Object? oldSlot,
    Object? newSlot,
  ) {
    if (oldSlot is _PieceSlot || newSlot is _PieceSlot) {
      if (oldSlot is _PieceSlot) renderObject._dropPiece(oldSlot);
      if (newSlot is _PieceSlot) {
        renderObject._adoptPiece(newSlot, child as RenderBox);
      }
      return;
    }
    super.moveRenderObjectChild(
      child,
      oldSlot as IndexedSlot<Element?>,
      newSlot as IndexedSlot<Element?>,
    );
  }

  @override
  void removeRenderObjectChild(RenderObject child, Object? slot) {
    if (slot is _PieceSlot) {
      renderObject._dropPiece(slot);
    } else {
      super.removeRenderObjectChild(child, slot as IndexedSlot<Element?>);
    }
  }
}

class ColumnFlowParentData extends ContainerBoxParentData<RenderBox> {
  /// The scale the child is painted at: below one only for a child taller
  /// than a column that cannot be cut.
  double scale = 1;

  /// The part of the column it shows, in the flow's own coordinates; null
  /// when it shows the whole of itself.
  Rect? clip;
}

/// One part of a child, as laid out: the column it is in (counted from the
/// end the columns were filled from), the part of the child it shows, and
/// where in the column that goes.
class _Part {
  _Part(this.column, this.start, this.end, this.top);

  final int column;
  final double start;
  final double end;
  final double top;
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
    double? edge,
    bool Function(int index)? canSplit,
  }) : _columnWidth = columnWidth,
       _gap = gap,
       _textDirection = textDirection,
       _fromEnd = fromEnd,
       _edge = edge,
       _canSplit = canSplit;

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

  double? get edge => _edge;
  double? _edge;
  set edge(double? value) {
    if (value == _edge) return;
    _edge = value;
    markNeedsLayout();
  }

  bool Function(int index)? _canSplit;
  set canSplit(bool Function(int index)? value) {
    _canSplit = value;
    markNeedsLayout();
  }

  // The copies showing the further parts of children, by where they go.
  void Function(Set<_PieceSlot> wanted)? _buildPieces;
  final Map<_PieceSlot, RenderBox> _pieces = {};

  void _adoptPiece(_PieceSlot slot, RenderBox piece) {
    final old = _pieces[slot];
    if (old != null) dropChild(old);
    _pieces[slot] = piece;
    adoptChild(piece);
  }

  void _dropPiece(_PieceSlot slot) {
    final piece = _pieces.remove(slot);
    if (piece != null) dropChild(piece);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    for (final piece in _pieces.values) {
      piece.attach(owner);
    }
  }

  @override
  void detach() {
    super.detach();
    for (final piece in _pieces.values) {
      piece.detach();
    }
  }

  @override
  void redepthChildren() {
    super.redepthChildren();
    _pieces.values.forEach(redepthChild);
  }

  @override
  void visitChildren(RenderObjectVisitor visitor) {
    super.visitChildren(visitor);
    _pieces.values.forEach(visitor);
  }

  /// How many columns the children fill.
  int get columnCount => _columnCount;
  int _columnCount = 0;

  /// The columns each child's parts are in, in the children's order, counted
  /// from the end the columns were filled from: from the first column, or
  /// with [fromEnd] from the last.
  List<({int first, int last})> get childColumns => _childColumns;
  List<({int first, int last})> _childColumns = const [];

  /// Where each column's filling starts, counted as [childColumns] count:
  /// the child and the height in it the column starts from (with [fromEnd],
  /// the column's bottom, so the height the child's part there ends at), and
  /// whether that is the whole child's start (or end).
  List<({int child, double at, bool whole})> get columnStarts => _columnStarts;
  List<({int child, double at, bool whole})> _columnStarts = const [];

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! ColumnFlowParentData) {
      child.parentData = ColumnFlowParentData();
    }
  }

  @override
  void performLayout() {
    final height = constraints.maxHeight;
    assert(height.isFinite, 'ColumnFlow needs a bounded height.');
    final inner = math.max(0.0, columnWidth - gap);
    final children = getChildrenAsList();
    final parts = List<List<_Part>>.generate(children.length, (_) => []);
    final starts = <({int child, double at, bool whole})>[];
    var column = 0;
    var used = 0.0;
    void nextColumn() {
      column++;
      used = 0;
    }

    // Each child's parts, filling the columns from the chosen end.
    for (var n = 0; n < children.length; n++) {
      final i = fromEnd ? children.length - 1 - n : n;
      final child = children[i];
      final data = child.parentData! as ColumnFlowParentData;
      child.layout(BoxConstraints.tightFor(width: inner), parentUsesSize: true);
      data.scale = 1;
      final full = child.size.height;
      final split = _canSplit?.call(i) ?? false;
      List<double>? cuts;
      // Read in a layout callback, where the sizes of a child's own
      // descendants may be read.
      List<double> cutsOf() {
        if (cuts == null) {
          invokeLayoutCallback<BoxConstraints>((_) => cuts = _safeCuts(child));
        }
        return cuts!;
      }

      // The part of the child still to place: [low, high).
      var low = 0.0;
      var high = full;
      final atEdge = edge != null && n == 0;
      if (atEdge && split) {
        final at = edge!.clamp(0.0, full);
        if (fromEnd) {
          high = cutsOf().firstWhere((c) => c >= at - 0.5, orElse: () => full);
        } else {
          low = cutsOf().lastWhere((c) => c <= at + 0.5, orElse: () => 0);
        }
      }
      if (!split && full > height && height > 0) {
        // Too tall for any column and not to be cut: lay it out wider, so
        // its lines reflow into fewer, then scale it down to the column.
        final width = math.min(inner * full / height, inner * 4);
        child.layout(
          BoxConstraints.tightFor(width: width),
          parentUsesSize: true,
        );
        data.scale = math.min(
          inner / child.size.width,
          height / child.size.height,
        );
        high = child.size.height;
      }
      final shown = data.scale;
      while (true) {
        if (used == 0) {
          starts.add((
            child: i,
            at: fromEnd ? high : low,
            whole: fromEnd ? high == full : low == 0,
          ));
        }
        final remaining = height - used;
        final rest = (high - low) * shown;
        if (rest <= remaining + 0.01 || height <= 0) {
          parts[i].add(
            _Part(column, low, high, fromEnd ? height - used - rest : used),
          );
          used += rest;
          break;
        }
        // Cut where the column ends, at a line between.
        double? cut;
        if (split) {
          if (fromEnd) {
            cut = cutsOf()
                .where((c) => c >= high - remaining - 0.01 && c < high - 0.5)
                .firstOrNull;
          } else {
            cut = cutsOf()
                .where((c) => c > low + 0.5 && c <= low + remaining + 0.01)
                .lastOrNull;
          }
        }
        if (cut == null) {
          if (used > 0) {
            nextColumn();
            continue;
          }
          // A fresh column and still no line between: cut where it ends.
          cut = fromEnd ? high - remaining : low + remaining;
        }
        final piece = fromEnd ? high - cut : cut - low;
        parts[i].add(
          _Part(
            column,
            fromEnd ? cut : low,
            fromEnd ? high : cut,
            fromEnd ? height - used - piece : used,
          ),
        );
        used += piece;
        if (fromEnd) {
          high = cut;
        } else {
          low = cut;
        }
        nextColumn();
      }
      // In the child's own order, top first.
      if (fromEnd) {
        final reversed = parts[i].reversed.toList();
        parts[i]
          ..clear()
          ..addAll(reversed);
      }
    }
    _columnCount = children.isEmpty
        ? 0
        : parts.expand((list) => list).map((p) => p.column).reduce(math.max) +
              1;
    _columnStarts = starts.take(_columnCount).toList();
    _childColumns = [
      for (final list in parts)
        (
          first: list.map((p) => p.column).reduce(math.min),
          last: list.map((p) => p.column).reduce(math.max),
        ),
    ];
    size = constraints.constrain(Size(_columnCount * columnWidth, height));

    // The copies for the parts after each child's first.
    final wanted = {
      for (var i = 0; i < parts.length; i++)
        for (var part = 1; part < parts[i].length; part++) _PieceSlot(i, part),
    };
    if (_buildPieces != null &&
        (wanted.length != _pieces.length ||
            !wanted.every(_pieces.containsKey))) {
      invokeLayoutCallback<BoxConstraints>((_) => _buildPieces!(wanted));
    }

    final rtl = textDirection == TextDirection.rtl;
    void place(RenderBox box, _Part part, double scale) {
      final data = box.parentData! as ColumnFlowParentData;
      final placeIndex = fromEnd ? _columnCount - 1 - part.column : part.column;
      final start = rtl
          ? size.width - (placeIndex + 1) * columnWidth
          : placeIndex * columnWidth;
      // A scaled child is centred in its column.
      final slack = inner - box.size.width * scale;
      final x = start + gap / 2 + slack / 2;
      data
        ..scale = scale
        ..offset = Offset(x, part.top - part.start * scale);
      final whole = part.start == 0 && part.end >= box.size.height - 0.01;
      data.clip = whole
          ? null
          : Rect.fromLTWH(
              start + gap / 2,
              part.top,
              inner,
              (part.end - part.start) * scale,
            );
    }

    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      final data = child.parentData! as ColumnFlowParentData;
      place(child, parts[i].first, data.scale);
      for (var part = 1; part < parts[i].length; part++) {
        final piece = _pieces[_PieceSlot(i, part)];
        if (piece == null) continue;
        piece.layout(
          BoxConstraints.tightFor(width: inner),
          parentUsesSize: true,
        );
        place(piece, parts[i][part], 1);
      }
    }
  }

  /// The heights [child] can be cut at without cutting through a line of its
  /// text, or between the stacked parts of a child of a [Wrap] (an
  /// interlinear word and its gloss), in order, its top and bottom among
  /// them.
  static List<double> _safeCuts(RenderBox child) {
    final spans = <(double, double)>[];
    void add(RenderBox box, Rect rect) {
      final r = MatrixUtils.transformRect(box.getTransformTo(child), rect);
      if (r.height > 0) spans.add((r.top, r.bottom));
    }

    void visit(RenderObject node) {
      if (node is! RenderBox || !node.hasSize) {
        node.visitChildren(visit);
        return;
      }
      if (node is RenderParagraph || node is RenderEditable) {
        final boxes = node is RenderParagraph
            ? node.getBoxesForSelection(
                TextSelection(
                  baseOffset: 0,
                  extentOffset: node.text
                      .toPlainText(includeSemanticsLabels: false)
                      .length,
                ),
              )
            : (node as RenderEditable).getBoxesForSelection(
                TextSelection(
                  baseOffset: 0,
                  extentOffset: node.plainText.length,
                ),
              );
        for (final box in boxes) {
          add(node, box.toRect());
        }
        if (boxes.isEmpty) add(node, Offset.zero & node.size);
        return;
      }
      var leaf = true;
      node.visitChildren((_) => leaf = false);
      if (node.parent is RenderWrap || leaf) {
        // A thin rule beside the text runs its whole height: not a line.
        if (node.size.width > 4) add(node, Offset.zero & node.size);
        return;
      }
      node.visitChildren(visit);
    }

    visit(child);
    final full = child.size.height;
    final candidates = <double>{
      0,
      full,
      for (final (top, bottom) in spans) ...[top, bottom],
    }.where((c) => c >= 0 && c <= full).toList()..sort();
    return [
      for (final c in candidates)
        if (!spans.any((s) => s.$1 < c - 0.5 && s.$2 > c + 0.5)) c,
    ];
  }

  /// Every box shown, the children and the copies of their further parts.
  Iterable<RenderBox> get _shown sync* {
    var child = firstChild;
    while (child != null) {
      yield child;
      child = childAfter(child);
    }
    yield* _pieces.values;
  }

  Matrix4 _transformOf(ColumnFlowParentData data) =>
      Matrix4.translationValues(data.offset.dx, data.offset.dy, 0)
        ..scaleByDouble(data.scale, data.scale, 1, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final box in _shown) {
      final data = box.parentData! as ColumnFlowParentData;
      void paintBox(PaintingContext context, Offset offset) {
        if (data.scale == 1) {
          context.paintChild(box, offset + data.offset);
        } else {
          context.pushTransform(
            needsCompositing,
            offset,
            _transformOf(data),
            (context, offset) => context.paintChild(box, offset),
          );
        }
      }

      final clip = data.clip;
      if (clip == null) {
        paintBox(context, offset);
      } else {
        context.pushClipRect(needsCompositing, offset, clip, paintBox);
      }
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final box in _shown.toList().reversed) {
      final data = box.parentData! as ColumnFlowParentData;
      if (data.clip != null && !data.clip!.contains(position)) continue;
      final hit = result.addWithPaintTransform(
        transform: _transformOf(data),
        position: position,
        hitTest: (result, position) => box.hitTest(result, position: position),
      );
      if (hit) return true;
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
  const ColumnSnapPhysics({required double columnWidth, super.parent})
    : _columnWidth = columnWidth,
      _columnWidthOf = null;

  /// Snaps to columns as wide as [columnWidth] says at the time. A scroll
  /// position keeps the physics it was made with while their type stays the
  /// same, so physics given a new fixed width as the window or the text
  /// changes would go on snapping to the old one, part way across a column.
  const ColumnSnapPhysics.tracking(
    double Function() columnWidth, {
    super.parent,
  }) : _columnWidth = 0,
       _columnWidthOf = columnWidth;

  final double _columnWidth;
  final double Function()? _columnWidthOf;

  double get columnWidth => _columnWidthOf?.call() ?? _columnWidth;

  @override
  ColumnSnapPhysics applyTo(ScrollPhysics? ancestor) => _columnWidthOf != null
      ? ColumnSnapPhysics.tracking(
          _columnWidthOf,
          parent: buildParent(ancestor),
        )
      : ColumnSnapPhysics(
          columnWidth: _columnWidth,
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
    // Claims the sideways drags it moves the columns with, which otherwise
    // go to a scroll view around it, such as the phone layout's panels,
    // whenever nothing under the pointer claims them first. The drag itself
    // comes from the raw events above.
    child: RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: {
        HorizontalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<
              HorizontalDragGestureRecognizer
            >(
              () => HorizontalDragGestureRecognizer(
                supportedDevices: {
                  ...ColumnDragListener.kinds,
                  PointerDeviceKind.trackpad,
                },
              ),
              (recognizer) => recognizer.onUpdate = _claimed,
            ),
      },
      child: widget.child,
    ),
  );

  static void _claimed(DragUpdateDetails _) {}
}
