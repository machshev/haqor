import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// A place in a text of items: item [id], from the height [offset] down.
typedef PagePlace = ({int id, double offset});

/// Where a [PagedColumns] starts, and how it turns.
///
/// The columns are a function of the one place the first of them starts at
/// and nothing else: turning on moves that place to where a later column
/// started, turning back to where a column ending there would start.
class PagedColumnsController extends ChangeNotifier {
  /// Where the first column starts.
  PagePlace? get place => _place;
  PagePlace? _place;

  // Columns still to turn back, measured when the columns are next laid out.
  int _back = 0;

  // Where the columns turned on past started, so that turning back shows
  // them again just as they were.
  final List<PagePlace> _trail = [];

  // Whether the text shown has an item, set by the columns.
  bool Function(int id)? _knows;

  /// Where each column started when last laid out, and after them where the
  /// column after the last would, when the text runs on that far.
  List<PagePlace> get starts => _starts;
  List<PagePlace> _starts = const [];

  /// The last item laid out, the one after the last column's included.
  int? get lastId => _lastId;
  int? _lastId;

  /// Whether the text ended before the columns were full.
  bool get ranOut => _ranOut;
  bool _ranOut = false;

  /// Lays the columns out again from the same place, for text that has
  /// joined either end of what there was.
  void refresh() => notifyListeners();

  /// Starts the first column at [place].
  void jumpTo(PagePlace place) {
    _place = place;
    _back = 0;
    _starts = const [];
    _trail.clear();
    notifyListeners();
  }

  /// Turns [columns] columns on, or back when negative: on only as far as
  /// the text was laid out, back only as far as there is text.
  void turn(int columns) {
    if (columns == 0 || _place == null) return;
    if (columns < 0) {
      var back = -columns;
      while (back > 0 && _back == 0 && _trail.isNotEmpty) {
        if (!(_knows?.call(_trail.last.id) ?? true)) {
          // No longer in the text held: measured back instead.
          _trail.clear();
          break;
        }
        _place = _trail.removeLast();
        _starts = const [];
        back--;
      }
      _back += back;
    } else {
      if (_back > 0) {
        // Not yet turned back: the turns cancel.
        final cancelled = math.min(_back, columns);
        _back -= cancelled;
        columns -= cancelled;
        if (columns == 0) return notifyListeners();
      }
      if (_starts.length < 2) return;
      final by = math.min(columns, _starts.length - 1);
      _trail.addAll(_starts.take(by));
      if (_trail.length > 400) _trail.removeRange(0, _trail.length - 400);
      _place = _starts[by];
      // What is left stands until the columns are laid out again, so turns
      // in quick succession add up.
      _starts = _starts.sublist(by);
    }
    notifyListeners();
  }
}

/// Fills [columns] columns of equal width with the items of a text, down each
/// column and then the next, like the pages of a book, from the place its
/// [controller] gives.
///
/// An item that does not fit the rest of a column is split between two of
/// its lines, the rest running on at the top of the next column. Each part
/// is a widget of its own: [itemBuilder] builds part 0 and further copies of
/// the same item for the parts after it, each shown only its lines. Only the
/// items on screen are built, as the columns are laid out.
///
/// Columns run in [textDirection]: right to left puts the first at the right.
class PagedColumns extends RenderObjectWidget {
  const PagedColumns({
    super.key,
    required this.controller,
    required this.columns,
    this.gap = 8,
    required this.textDirection,
    required this.itemBuilder,
    required this.after,
    required this.before,
    this.keepWithNext,
    this.onLayout,
  });

  final PagedColumnsController controller;

  /// How many columns share the width.
  final int columns;

  /// The space between neighbouring columns, half of it at either side.
  final double gap;

  final TextDirection textDirection;

  /// Part [part] of item [id]; null for an item there is none of.
  final Widget? Function(int id, int part) itemBuilder;

  /// The items after and before an item; null where the text ends.
  final int? Function(int id) after;
  final int? Function(int id) before;

  /// Whether an item, such as a heading, should not end a column.
  final bool Function(int id)? keepWithNext;

  /// Called after a frame in which the columns were laid out.
  final VoidCallback? onLayout;

  @override
  RenderObjectElement createElement() => _PagedColumnsElement(this);

  @override
  RenderPagedColumns createRenderObject(BuildContext context) =>
      RenderPagedColumns(
        controller: controller,
        columns: columns,
        gap: gap,
        textDirection: textDirection,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPagedColumns renderObject,
  ) {
    renderObject
      ..controller = controller
      ..columns = columns
      ..gap = gap
      ..textDirection = textDirection;
  }
}

/// An item's part: the item and which of its parts.
typedef _Slot = (int id, int part);

class _PagedColumnsElement extends RenderObjectElement {
  _PagedColumnsElement(PagedColumns super.widget);

  final Map<_Slot, Element> _children = {};

  @override
  PagedColumns get widget => super.widget as PagedColumns;

  @override
  RenderPagedColumns get renderObject =>
      super.renderObject as RenderPagedColumns;

  @override
  void mount(Element? parent, Object? newSlot) {
    super.mount(parent, newSlot);
    renderObject._element = this;
  }

  @override
  void update(PagedColumns newWidget) {
    super.update(newWidget);
    // The parts shown are built again; laying out then builds what else is
    // wanted and drops the rest.
    for (final slot in _children.keys.toList()) {
      _set(slot, newWidget.itemBuilder(slot.$1, slot.$2));
    }
    renderObject.markNeedsLayout();
  }

  @override
  void unmount() {
    renderObject._element = null;
    super.unmount();
  }

  void _set(_Slot slot, Widget? child) {
    final element = updateChild(_children[slot], child, slot);
    if (element == null) {
      _children.remove(slot);
    } else {
      _children[slot] = element;
    }
  }

  /// Builds the part at [slot], while the columns are laid out.
  void _build(_Slot slot) {
    owner!.buildScope(this, () {
      _set(slot, widget.itemBuilder(slot.$1, slot.$2));
    });
  }

  /// Drops every part not among [used].
  void _retain(Set<_Slot> used) {
    owner!.buildScope(this, () {
      for (final slot in _children.keys.toList()) {
        if (!used.contains(slot)) _set(slot, null);
      }
    });
  }

  @override
  void visitChildren(ElementVisitor visitor) {
    _children.values.toList().forEach(visitor);
  }

  @override
  void forgetChild(Element child) {
    _children.removeWhere((_, element) => identical(element, child));
    super.forgetChild(child);
  }

  @override
  void insertRenderObjectChild(RenderBox child, _Slot slot) =>
      renderObject._adopt(slot, child);

  @override
  void moveRenderObjectChild(RenderBox child, _Slot oldSlot, _Slot newSlot) {
    renderObject
      .._drop(oldSlot)
      .._adopt(newSlot, child);
  }

  @override
  void removeRenderObjectChild(RenderBox child, _Slot slot) =>
      renderObject._drop(slot);
}

/// Something in an item that is not to be cut through: a line of text, a
/// child of a [Wrap] (an interlinear word and its gloss), or a box with
/// nothing in it.
class _Atom {
  const _Atom(this.rect, {this.leaf = false});

  final Rect rect;
  final bool leaf;

  double get top => rect.top;
  double get bottom => rect.bottom;

  bool crosses(double y) => top < y - 0.5 && bottom > y + 0.5;
}

class _PartData extends BoxParentData {
  /// The part shown lies between the cuts [from] and [to], counting to it
  /// whatever a cut at [from] goes through ([kept]) and not what a cut at
  /// [to] goes through ([left]), which the next part shows whole.
  double from = 0;
  double to = double.infinity;
  List<Rect> kept = const [];
  List<Rect> left = const [];

  /// Whether the whole box is shown.
  bool whole = true;

  bool shows(Offset point) =>
      whole ||
      kept.any((r) => r.contains(point)) ||
      (point.dy >= from &&
          point.dy < to &&
          !left.any((r) => r.contains(point)));
}

class RenderPagedColumns extends RenderBox {
  RenderPagedColumns({
    required PagedColumnsController controller,
    required int columns,
    required double gap,
    required TextDirection textDirection,
  }) : _controller = controller,
       _columns = columns,
       _gap = gap,
       _textDirection = textDirection;

  _PagedColumnsElement? _element;

  PagedColumnsController get controller => _controller;
  PagedColumnsController _controller;
  set controller(PagedColumnsController value) {
    if (identical(value, _controller)) return;
    if (attached) {
      _controller.removeListener(markNeedsLayout);
      value
        ..addListener(markNeedsLayout)
        .._knows = _knows;
    }
    _controller = value;
    markNeedsLayout();
  }

  int get columns => _columns;
  int _columns;
  set columns(int value) {
    if (value == _columns) return;
    _columns = value;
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

  /// How wide each column is, its share of [gap] included.
  double get columnWidth => hasSize ? size.width / columns : 0;

  final Map<_Slot, RenderBox> _boxes = {};

  // The parts shown, in the order laid out.
  List<RenderBox> _shown = const [];

  void _adopt(_Slot slot, RenderBox box) {
    _drop(slot);
    _boxes[slot] = box;
    adoptChild(box);
  }

  void _drop(_Slot slot) {
    final box = _boxes.remove(slot);
    if (box != null) dropChild(box);
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PartData) child.parentData = _PartData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller
      ..addListener(markNeedsLayout)
      .._knows = _knows;
    for (final box in _boxes.values) {
      box.attach(owner);
    }
  }

  @override
  void detach() {
    _controller.removeListener(markNeedsLayout);
    super.detach();
    for (final box in _boxes.values) {
      box.detach();
    }
  }

  @override
  void redepthChildren() => _boxes.values.forEach(redepthChild);

  @override
  void visitChildren(RenderObjectVisitor visitor) =>
      _boxes.values.toList().forEach(visitor);

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  // What one layout works out about each item's first part.
  final Map<RenderBox, List<_Atom>> _atomCache = {};

  /// The part at [slot], built if it is not yet and laid out [width] wide;
  /// null when there is no such item.
  RenderBox? _part(_Slot slot, double width) {
    if (!_boxes.containsKey(slot)) {
      invokeLayoutCallback<BoxConstraints>((_) => _element?._build(slot));
    }
    final box = _boxes[slot];
    box?.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    return box;
  }

  List<_Atom> _atomsOf(RenderBox box) => _atomCache.putIfAbsent(box, () {
    // In a layout callback, where the sizes of a child's own descendants
    // may be read.
    late List<_Atom> atoms;
    invokeLayoutCallback<BoxConstraints>((_) => atoms = _findAtoms(box));
    return atoms;
  });

  @override
  void performLayout() {
    final widget = _element?.widget;
    final used = <_Slot>{};
    final shown = <RenderBox>[];
    _atomCache.clear();
    var starts = <PagePlace>[];
    int? lastId;
    var ranOut = false;
    // Columns of another size start elsewhere.
    final geometry = (size, columns, gap);
    if (geometry != _geometry) _controller._trail.clear();
    _geometry = geometry;
    final height = size.height;
    final inner = math.max(0.0, size.width / columns - gap);
    var place = _controller._place;
    if (widget != null && place != null && height > 0 && inner > 0) {
      if (_controller._back > 0) {
        place = _placeBefore(widget, place, _controller._back, inner);
      }
      var column = 0;
      var filled = 0.0;
      var open = false;
      void nextColumn() {
        column++;
        filled = 0;
        open = false;
      }

      // Notes where a column starts; false once the columns are full.
      bool opens(int id, double at) {
        if (open) return true;
        starts.add((id: id, offset: at));
        open = true;
        return column < columns;
      }

      int? id = place.id;
      var from = place.offset;
      var steps = 0;
      fill:
      while (id != null) {
        lastId = id;
        if (column >= columns) {
          opens(id, 0);
          break;
        }
        var part = 0;
        var box = _part((id, part), inner);
        if (box == null) {
          id = null;
          break;
        }
        final full = box.size.height;
        from = from.clamp(0.0, full);
        while (true) {
          if (++steps > 100000) break fill;
          if (!opens(id, from)) break fill;
          box ??= _part((id, part), inner);
          if (box == null) break;
          // Where what it shows starts: at the cut, or at the top of what
          // the cut goes through. A column does not open with blank space.
          var top = _topAfter(_atomsOf(box), from);
          if (from == 0 && filled == 0) {
            top =
                _atomsOf(box)
                    .map((a) => a.top)
                    .fold<double?>(
                      null,
                      (m, t) => m == null ? t : math.min(m, t),
                    )
                    ?.clamp(0.0, full) ??
                0;
          }
          final room = height - filled;
          final rest = full - top;
          double? to;
          // A heading goes whole, and not last in a column.
          final keep = filled > 0 && (widget.keepWithNext?.call(id) ?? false);
          if (keep && room - rest < rest) {
            nextColumn();
            continue;
          }
          if (rest <= room + 0.01) {
            to = full;
          } else {
            to = _cut(_atomsOf(box), from, top + room, fresh: filled == 0);
            if (to == null) {
              nextColumn();
              continue;
            }
          }
          _place(box, column, filled - top, from, to, full, inner);
          used.add((id, part));
          shown.add(box);
          if (to >= full) {
            filled += rest;
            break;
          }
          from = to;
          part++;
          box = null;
          nextColumn();
        }
        id = widget.after(id);
        from = 0;
      }
      ranOut = id == null;
    }
    _shown = shown;
    if (_boxes.keys.any((slot) => !used.contains(slot))) {
      invokeLayoutCallback<BoxConstraints>((_) => _element?._retain(used));
    }
    _controller
      .._place = place
      .._back = 0
      .._starts = starts
      .._lastId = lastId
      .._ranOut = ranOut;
    if (!_reportScheduled && widget?.onLayout != null) {
      _reportScheduled = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _reportScheduled = false;
        if (attached) _element?.widget.onLayout?.call();
      });
    }
  }

  bool _reportScheduled = false;

  bool _knows(int id) {
    final widget = _element?.widget;
    return widget != null &&
        (widget.after(id) != null || widget.before(id) != null);
  }

  Object? _geometry;

  /// Places [box] in [column] with its top at [y], showing what lies between
  /// the cuts [from] and [to].
  void _place(
    RenderBox box,
    int column,
    double y,
    double from,
    double to,
    double full,
    double inner,
  ) {
    final width = size.width / columns;
    final x = textDirection == TextDirection.rtl
        ? size.width - (column + 1) * width
        : column * width;
    final atoms = _atomsOf(box);
    final data = box.parentData! as _PartData
      ..offset = Offset(x + gap / 2, y)
      ..from = from <= 0 ? double.negativeInfinity : from
      ..to = to >= full ? double.infinity : to
      ..kept = from <= 0
          ? const []
          : [
              for (final a in atoms)
                if (a.crosses(from)) a.rect,
            ]
      ..left = to >= full
          ? const []
          : [
              for (final a in atoms)
                if (a.crosses(to)) a.rect,
            ];
    data.whole = from <= 0 && to >= full;
  }

  /// Where the part after a cut at [from] starts: at the cut, or at the top
  /// of whatever the cut goes through, which that part shows whole.
  static double _topAfter(List<_Atom> atoms, double from) {
    if (from <= 0) return 0;
    var top = from;
    for (final a in atoms) {
      if (a.crosses(from)) top = math.min(top, a.top);
    }
    return top;
  }

  /// Where to cut an item shown from the cut [from] so that it ends by
  /// [limit]; null when nothing more of it fits and the column has other
  /// things in it already (not [fresh]).
  ///
  /// A cut going through nothing is best. Where the nearest such would waste
  /// more than a line (two texts side by side, whose lines do not meet), the
  /// cut is at the limit and what it goes through moves on whole.
  static double? _cut(
    List<_Atom> atoms,
    double from,
    double limit, {
    required bool fresh,
  }) {
    bool fits(double at) =>
        atoms.any((a) => a.bottom > from + 0.5 && a.bottom <= at + 0.01);
    if (!fits(limit)) {
      if (!fresh) return null;
      // Nothing fits even a whole column: the first thing in it overflows.
      final over = atoms
          .where((a) => a.bottom > limit)
          .map((a) => a.bottom)
          .fold<double?>(null, (m, b) => m == null ? b : math.min(m, b));
      return atoms.any((a) => a.crosses(limit)) ? over ?? limit : limit;
    }
    final crossed = atoms.where((a) => a.crosses(limit)).toList();
    if (crossed.isEmpty) return limit;
    double? clean;
    for (final a in atoms) {
      for (final at in [a.top, a.bottom]) {
        if (at <= from + 0.5 || at > limit + 0.01) continue;
        if (clean != null && at <= clean) continue;
        if (atoms.any((b) => b.crosses(at)) || !fits(at)) continue;
        clean = at;
      }
    }
    final tallest = crossed.map((a) => a.rect.height).reduce(math.max);
    return clean != null && limit - clean <= tallest ? clean : limit;
  }

  /// The place [back] columns before [place]: where each column ending where
  /// the next starts would itself start.
  PagePlace _placeBefore(
    PagedColumns widget,
    PagePlace place,
    int back,
    double inner,
  ) {
    final height = size.height;
    var start = place;
    var room = height;
    var turned = 0;
    // The item being measured and how far down it the column reaches.
    int? id = place.offset > 0 ? place.id : widget.before(place.id);
    double? end = place.offset > 0 ? place.offset : null;
    var steps = 0;
    measure:
    while (id != null) {
      final box = _part((id, 0), inner);
      if (box == null) break;
      final full = box.size.height;
      final atoms = _atomsOf(box);
      var high = math.min(end ?? full, full);
      while (true) {
        if (++steps > 100000) break measure;
        if (high <= room + 0.01) {
          room -= high;
          start = (id: id, offset: 0);
          break;
        }
        // The highest cut that leaves what is under it fitting.
        double? cut;
        final candidates = <double>{
          for (final a in atoms) ...[a.top, a.bottom],
        }.toList()..sort();
        for (final at in candidates) {
          if (at <= 0.5 || at >= high - 0.5) continue;
          if (high - _topAfter(atoms, at) > room + 0.01) continue;
          if (!atoms.any(
            (a) => a.bottom > at + 0.5 && a.bottom <= high + 0.01,
          )) {
            continue;
          }
          cut = at;
          break;
        }
        if (cut == null && room >= height) {
          // Nothing fits even a whole column.
          cut = math.max(0, high - room);
        }
        if (cut != null) {
          start = (id: id, offset: cut);
          high = cut;
        }
        // The column is full: it starts at [start].
        turned++;
        room = height;
        if (turned >= back) break measure;
        if (high <= 0) break;
      }
      id = widget.before(id);
      end = null;
    }
    return start;
  }

  /// What in [box] is not to be cut through, in its own coordinates.
  static List<_Atom> _findAtoms(RenderBox box) {
    final atoms = <_Atom>[];
    Rect within(RenderBox node, Rect rect) =>
        MatrixUtils.transformRect(node.getTransformTo(box), rect);

    void lines(RenderBox node, List<ui.TextBox> boxes) {
      if (boxes.isEmpty) {
        atoms.add(_Atom(within(node, Offset.zero & node.size)));
        return;
      }
      // The boxes of one line, as tall as the tallest of them and as wide
      // as the text, so a line moves on whole.
      final spans = [for (final b in boxes) (b.top, b.bottom)]
        ..sort((a, b) => a.$1.compareTo(b.$1));
      var (top, bottom) = spans.first;
      void add() => atoms.add(
        _Atom(within(node, Rect.fromLTRB(0, top, node.size.width, bottom))),
      );
      for (final (t, b) in spans.skip(1)) {
        final overlap = math.min(bottom, b) - math.max(top, t);
        if (overlap > math.min(bottom - top, b - t) / 2) {
          top = math.min(top, t);
          bottom = math.max(bottom, b);
        } else {
          add();
          (top, bottom) = (t, b);
        }
      }
      add();
    }

    void visit(RenderObject node) {
      if (node is! RenderBox || !node.hasSize) {
        node.visitChildren(visit);
        return;
      }
      if (node is RenderParagraph) {
        final length = node.text
            .toPlainText(includeSemanticsLabels: false)
            .length;
        lines(
          node,
          node.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: length),
            boxHeightStyle: ui.BoxHeightStyle.max,
          ),
        );
        return;
      }
      if (node is RenderEditable) {
        lines(
          node,
          node.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: node.plainText.length),
          ),
        );
        return;
      }
      var leaf = true;
      node.visitChildren((_) => leaf = false);
      if (node.parent is RenderWrap) {
        if (node.size.height > 0) {
          atoms.add(_Atom(within(node, Offset.zero & node.size)));
        }
        return;
      }
      if (leaf) {
        // A thin rule beside the text runs its whole height: not a line.
        if (node.size.width > 4 && node.size.height > 0) {
          atoms.add(_Atom(within(node, Offset.zero & node.size), leaf: true));
        }
        return;
      }
      node.visitChildren(visit);
    }

    visit(box);
    // A box standing behind several lines, such as a background, is cut
    // with them.
    bool behind(_Atom a) {
      final inside = [
        for (final b in atoms)
          if (!identical(a, b) &&
              b.top >= a.top - 0.5 &&
              b.bottom <= a.bottom + 0.5 &&
              b.rect.height < a.rect.height - 1)
            b,
      ];
      return inside.any((x) => inside.any((y) => x.bottom <= y.top + 0.5));
    }

    return [
      for (final a in atoms)
        if (!(a.leaf && behind(a))) a,
    ];
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final box in _shown) {
      final data = box.parentData! as _PartData;
      final origin = offset + data.offset;
      if (data.whole) {
        context.paintChild(box, origin);
        continue;
      }
      void paintBox(PaintingContext context, Offset offset) =>
          context.paintChild(box, offset);
      // Wide enough for anything the text hangs outside its box.
      final band = Rect.fromLTRB(
        -gap / 2,
        math.max(data.from, -size.height),
        box.size.width + gap / 2,
        math.min(data.to, box.size.height + size.height),
      );
      if (data.kept.isEmpty && data.left.isEmpty) {
        context.pushClipRect(needsCompositing, origin, band, paintBox);
        continue;
      }
      var path = Path()..addRect(band);
      for (final rect in data.kept) {
        path = Path.combine(
          PathOperation.union,
          path,
          Path()..addRect(rect.inflate(1)),
        );
      }
      for (final rect in data.left) {
        path = Path.combine(
          PathOperation.difference,
          path,
          Path()..addRect(rect.inflate(1)),
        );
      }
      context.pushClipPath(
        needsCompositing,
        origin,
        path.getBounds(),
        path,
        paintBox,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final box in _shown.reversed) {
      final data = box.parentData! as _PartData;
      if (!data.shows(position - data.offset)) continue;
      final hit = result.addWithPaintOffset(
        offset: data.offset,
        position: position,
        hitTest: (result, position) => box.hitTest(result, position: position),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final offset = (child.parentData! as _PartData).offset;
    transform.translateByDouble(offset.dx, offset.dy, 0, 1);
  }
}

/// Reports sideways swipes over its child as column turns, from the raw
/// pointer events: a finger's sideways drag turns the columns even over
/// selectable text, whose own recognizers would otherwise claim every
/// horizontal drag. One column a swipe, on or back in the reading direction.
///
/// A touchpad's two-finger pan turns likewise; panning up reads on.
class ColumnSwipeListener extends StatefulWidget {
  const ColumnSwipeListener({
    super.key,
    required this.textDirection,
    required this.onTurn,
    this.onPointerSignal,
    required this.child,
  });

  final TextDirection textDirection;

  /// Turn a column on (1) or back (-1).
  final void Function(int columns) onTurn;
  final PointerSignalEventListener? onPointerSignal;
  final Widget child;

  /// The pointers a drag turns with.
  static const kinds = {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };

  @override
  State<ColumnSwipeListener> createState() => _ColumnSwipeListenerState();
}

class _ColumnSwipeListenerState extends State<ColumnSwipeListener> {
  int? _pointer;
  Offset _start = Offset.zero;
  bool _panSpent = false;

  /// Dragging the text towards the right reads on where it runs right to
  /// left.
  void _turn(double dx) => widget.onTurn(
    (dx > 0) == (widget.textDirection == TextDirection.rtl) ? 1 : -1,
  );

  void _down(PointerDownEvent event) {
    if (_pointer != null || !ColumnSwipeListener.kinds.contains(event.kind)) {
      return;
    }
    _pointer = event.pointer;
    _start = event.position;
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    final moved = event.position - _start;
    final slop = computeHitSlop(event.kind, null) * 2;
    if (moved.dx.abs() > slop && moved.dx.abs() > moved.dy.abs()) {
      _pointer = null;
      _turn(moved.dx);
    } else if (moved.dy.abs() > slop) {
      // A drag up or down is not a turn.
      _pointer = null;
    }
  }

  void _end(PointerEvent event) {
    if (event.pointer == _pointer) _pointer = null;
  }

  void _panUpdate(PointerPanZoomUpdateEvent event) {
    if (_panSpent) return;
    final pan = event.pan;
    if (pan.distance < 24) return;
    _panSpent = true;
    if (pan.dy.abs() > pan.dx.abs()) {
      widget.onTurn(pan.dy < 0 ? 1 : -1);
    } else {
      _turn(pan.dx);
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _end,
    onPointerCancel: _end,
    onPointerPanZoomStart: (_) => _panSpent = false,
    onPointerPanZoomUpdate: _panUpdate,
    onPointerSignal: widget.onPointerSignal,
    // Claims the sideways drags it turns with, which otherwise go to a
    // scroll view around it, such as the phone layout's panels, whenever
    // nothing under the pointer claims them first. The turn itself comes
    // from the raw events above.
    child: RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: {
        HorizontalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<
              HorizontalDragGestureRecognizer
            >(
              () => HorizontalDragGestureRecognizer(
                supportedDevices: {
                  ...ColumnSwipeListener.kinds,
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
