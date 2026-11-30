import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../bindings/bindings.dart';
import '../person_sorts.dart';

/// A person's links, fetched when their branch of a [FamilyTree] opens.
typedef FamilyLinks = Future<List<NameLinkEntry>> Function(int id);

/// A person's family drawn as a family tree is: generations in rows, the
/// person's parents above them joined by a line, a line down from the pair
/// to a bar over their children, the person's brothers and sisters beside
/// them under that bar, their partners beside them joined by a line, and
/// their children below.
///
/// An arrow on an ancestor opens their parents above them, with their
/// brothers and sisters, and on a child their children below, as far as the
/// reader goes. Each person drawn has their links fetched ([linksOf]), so an
/// arrow shows only where there is more to open. Everyone is drawn once:
/// where branches meet, a line joins the one already drawn. With several
/// wives, each one's children hang from her own line. The chart pans and
/// zooms, and keeps still where it is when a branch opens.
class FamilyTree extends StatefulWidget {
  const FamilyTree({
    super.key,
    required this.person,
    required this.links,
    required this.linksOf,
    required this.onOpen,
    this.sortOf,
  });

  /// Whether each person is a man or a woman, to colour their box; by
  /// default [PersonSorts], fetched once.
  final String? Function(int id)? sortOf;

  /// The relations the tree draws: the rest are listed apart.
  static const shows = {'father', 'mother', 'child', 'partner', 'sibling'};

  final NameSummaryEntry person;

  /// The person's own links, already known.
  final List<NameLinkEntry> links;
  final FamilyLinks linksOf;
  final ValueChanged<NameSummaryEntry> onOpen;

  @override
  State<FamilyTree> createState() => _FamilyTreeState();
}

// --- layout -------------------------------------------------------------------

const _boxWidth = 156.0;
const _boxHeight = 64.0;
const _gap = 16.0;

/// From one generation's row to the next.
const _rowPitch = 112.0;

/// Round the drawing.
const _margin = 32.0;

/// [_Role.line]: one on the line of Christ, marked like the person of a
/// family tree but opening their page.
enum _Role { person, ancestor, descendant, sibling, partner, line }

class _Box {
  const _Box(this.entry, this.center, this.role);

  final NameSummaryEntry entry;
  final Offset center;
  final _Role role;
}

class _Line {
  const _Line(this.points, {this.couple = false});

  final List<Offset> points;

  /// Joining a couple, drawn stronger.
  final bool couple;
}

/// Where everything goes, the person at the origin: rows above are
/// ancestors, below descendants.
class _Layout {
  _Layout(this.boxes, this.lines) {
    var left = 0.0, top = 0.0, right = 0.0, bottom = 0.0;
    for (final b in boxes) {
      left = math.min(left, b.center.dx - _boxWidth / 2);
      right = math.max(right, b.center.dx + _boxWidth / 2);
      top = math.min(top, b.center.dy - _boxHeight / 2);
      bottom = math.max(bottom, b.center.dy + _boxHeight / 2);
    }
    origin = Offset(_margin - left, _margin - top);
    size = Size(right - left + 2 * _margin, bottom - top + 2 * _margin);
  }

  final List<_Box> boxes;
  final List<_Line> lines;

  /// Where the person is on the canvas.
  late final Offset origin;
  late final Size size;
}

/// An ancestor as drawn: their brothers and sisters beside them and their
/// parents above, once opened.
class _UpNode {
  _UpNode(this.entry);

  final NameSummaryEntry entry;
  final siblings = <NameSummaryEntry>[];
  final parents = <_UpNode>[];
}

/// A descendant as drawn: their children below, once opened.
class _DownNode {
  _DownNode(this.entry);

  final NameSummaryEntry entry;
  final children = <_DownNode>[];
}

class _FamilyTreeState extends State<FamilyTree> {
  /// Each person's links, as far as they have been fetched.
  final Map<int, List<NameLinkEntry>> _links = {};
  final Set<int> _loading = {};

  /// Ancestors whose parents are shown, and descendants whose children are.
  final Set<int> _openUp = {};
  final Set<int> _openDown = {};

  final _view = TransformationController();
  late _Layout _layout;
  bool _centred = false;

  @override
  void initState() {
    super.initState();
    _links[widget.person.id] = widget.links;
    if (widget.sortOf == null) PersonSorts.instance.ensure();
    _layout = _compute();
    _prefetch();
  }

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  int get _root => widget.person.id;

  /// How strongly a relation places someone, strongest first: a person
  /// recorded twice over (Eve as Adam's wife and his sister, Lot's
  /// daughters as his children and his partners) is drawn once, where the
  /// strongest puts them.
  static const _precedence = [
    'father',
    'mother',
    'child',
    'partner',
    'sibling',
  ];

  /// [id]'s links of [relations], each person once, by the strongest
  /// relation they have; a father before a mother.
  List<NameLinkEntry> _of(int id, Set<String> relations) {
    final strongest = <int, NameLinkEntry>{};
    for (final l in _links[id] ?? const <NameLinkEntry>[]) {
      final rank = _precedence.indexOf(l.relation);
      if (rank < 0) continue;
      final had = strongest[l.other.id];
      if (had == null || rank < _precedence.indexOf(had.relation)) {
        strongest[l.other.id] = l;
      }
    }
    final kept = [
      for (final l in strongest.values)
        if (relations.contains(l.relation)) l,
    ];
    // By relation, then in the order recorded (sort is not stable).
    final order = {for (final (i, l) in kept.indexed) l: i};
    return kept..sort((a, b) {
      final byRelation =
          _precedence.indexOf(a.relation) - _precedence.indexOf(b.relation);
      return byRelation != 0 ? byRelation : order[a]! - order[b]!;
    });
  }

  /// Lays the tree out with each person once: the person's row (brothers
  /// and sisters to the left, partners to the right), ancestors above as
  /// far as opened, each opened one with their brothers and sisters, and
  /// descendants below. Someone reached a second time, where branches
  /// meet, is not drawn again but joined to where they already are.
  _Layout _compute() {
    final boxes = <_Box>[];
    final lines = <_Line>[];
    final at = <int, Offset>{};
    // Joins from a parent to a child drawn under another branch.
    final joins = <(int, int)>[];
    double y(int row) => row * _rowPitch;
    void place(NameSummaryEntry entry, double x, int row, _Role role) {
      boxes.add(_Box(entry, Offset(x, y(row)), role));
      at[entry.id] = Offset(x, y(row));
    }

    /// A line down from [from] to a bar at [bar], along it, and down from
    /// it to the top of each box at [xs] on the row whose tops are at
    /// [childTop].
    void drop(Offset from, List<double> xs, double childTop, {double? bar}) {
      if (xs.isEmpty) return;
      final barY = bar ?? childTop - (_rowPitch - _boxHeight) / 2;
      lines.add(_Line([from, Offset(from.dx, barY)]));
      final left = math.min(from.dx, xs.reduce(math.min));
      final right = math.max(from.dx, xs.reduce(math.max));
      if (right > left) {
        lines.add(_Line([Offset(left, barY), Offset(right, barY)]));
      }
      for (final x in xs) {
        lines.add(_Line([Offset(x, barY), Offset(x, childTop)]));
      }
    }

    final drawn = <int>{_root};
    final root = widget.person;
    final siblings = [
      for (final l in _of(_root, const {'sibling'}))
        if (drawn.add(l.other.id)) l.other,
    ];
    final partners = [
      for (final l in _of(_root, const {'partner'}))
        if (drawn.add(l.other.id)) l.other,
    ];

    // Ancestors. A node's parents are claimed before any of them is
    // followed, so a mother is drawn as the mother and not as her
    // husband's sister.
    _UpNode upTree(NameSummaryEntry entry, {bool isRoot = false}) {
      final node = _UpNode(entry);
      final id = entry.id;
      if (!isRoot && !_openUp.contains(id)) return node;
      if (!isRoot) {
        for (final l in _of(id, const {'sibling'})) {
          if (drawn.add(l.other.id)) node.siblings.add(l.other);
        }
      }
      final fresh = <NameSummaryEntry>[];
      for (final l in _of(id, const {'father', 'mother'})) {
        if (drawn.add(l.other.id)) {
          fresh.add(l.other);
        } else {
          joins.add((l.other.id, id));
        }
      }
      node.parents.addAll(fresh.map(upTree));
      return node;
    }

    final rootUp = upTree(root, isRoot: true);

    // Descendants.
    _DownNode downTree(NameSummaryEntry entry, {bool isRoot = false}) {
      final node = _DownNode(entry);
      final id = entry.id;
      if (!isRoot && !_openDown.contains(id)) return node;
      final fresh = <NameSummaryEntry>[];
      for (final l in _of(id, const {'child'})) {
        if (drawn.add(l.other.id)) {
          fresh.add(l.other);
        } else {
          joins.add((id, l.other.id));
        }
      }
      node.children.addAll(fresh.map(downTree));
      return node;
    }

    final rootDown = downTree(root, isRoot: true);

    double block(int siblings) => (1 + siblings) * _boxWidth + siblings * _gap;
    double upWidth(_UpNode n) {
      final own = block(n.siblings.length);
      if (n.parents.isEmpty) return own;
      final parents =
          n.parents.map(upWidth).fold(0.0, (a, b) => a + b) +
          _gap * (n.parents.length - 1);
      return math.max(own, parents);
    }

    double downWidth(_DownNode n) {
      if (n.children.isEmpty) return _boxWidth;
      final sum =
          n.children.map(downWidth).fold(0.0, (a, b) => a + b) +
          _gap * (n.children.length - 1);
      return math.max(_boxWidth, sum);
    }

    // The person's row.
    place(root, 0, 0, _Role.person);
    final siblingXs = [
      for (var i = 0; i < siblings.length; i++)
        -(siblings.length - i) * (_boxWidth + _gap),
    ];
    for (final (i, s) in siblings.indexed) {
      place(s, siblingXs[i], 0, _Role.sibling);
    }
    for (final (i, p) in partners.indexed) {
      place(p, (i + 1) * (_boxWidth + _gap), 0, _Role.partner);
    }

    /// [n]'s parents above it, [n] at [x] on [row] among its brothers and
    /// sisters at [blockXs]: each parent in a slot as wide as their own
    /// ancestors, their brothers and sisters on the outer side so the
    /// couple stays side by side.
    void up(_UpNode n, int row, List<double> blockXs) {
      if (n.parents.isEmpty) return;
      final centre = (blockXs.reduce(math.min) + blockXs.reduce(math.max)) / 2;
      final widths = [for (final p in n.parents) upWidth(p)];
      final total =
          widths.fold(0.0, (a, b) => a + b) + _gap * (n.parents.length - 1);
      var start = centre - total / 2;
      final centres = <double>[];
      for (final (i, p) in n.parents.indexed) {
        final slot = start + widths[i] / 2;
        final outerLeft = i == 0;
        final own = block(p.siblings.length);
        final px = outerLeft
            ? slot + own / 2 - _boxWidth / 2
            : slot - own / 2 + _boxWidth / 2;
        place(p.entry, px, row - 1, _Role.ancestor);
        final xs = [px];
        for (final (k, s) in p.siblings.indexed) {
          final sx = outerLeft
              ? px - (k + 1) * (_boxWidth + _gap)
              : px + (k + 1) * (_boxWidth + _gap);
          place(s, sx, row - 1, _Role.sibling);
          xs.add(sx);
        }
        centres.add(px);
        up(p, row - 1, xs);
        start += widths[i] + _gap;
      }
      final py = y(row - 1);
      final Offset from;
      if (centres.length >= 2) {
        // The couple joined, the line down from between them.
        lines.add(
          _Line([
            Offset(centres.first + _boxWidth / 2, py),
            Offset(centres.last - _boxWidth / 2, py),
          ], couple: true),
        );
        from = Offset((centres.first + centres.last) / 2, py);
      } else {
        from = Offset(centres.single, py + _boxHeight / 2);
      }
      drop(from, blockXs, y(row) - _boxHeight / 2);
    }

    up(rootUp, 0, [...siblingXs, 0]);

    /// [n]'s children centred under [x] on [row], each under their own.
    void down(_DownNode n, double x, int row) {
      if (n.children.isEmpty) return;
      final widths = [for (final c in n.children) downWidth(c)];
      final total =
          widths.fold(0.0, (a, b) => a + b) + _gap * (n.children.length - 1);
      var start = x - total / 2;
      final xs = <double>[];
      for (final (i, c) in n.children.indexed) {
        final cx = start + widths[i] / 2;
        xs.add(cx);
        place(c.entry, cx, row + 1, _Role.descendant);
        down(c, cx, row + 1);
        start += widths[i] + _gap;
      }
      drop(Offset(x, y(row) + _boxHeight / 2), xs, y(row + 1) - _boxHeight / 2);
    }

    // The person's children, each under the couple they were born to: with
    // one partner all under the line joining them, with more each wife's
    // under her own line, and those of no partner drawn under the person.
    final half = (_boxWidth + _gap) / 2;
    final groups = <(Offset, List<_DownNode>)>[];
    if (partners.length <= 1) {
      groups.add((
        partners.isEmpty ? const Offset(0, _boxHeight / 2) : Offset(half, 0),
        rootDown.children,
      ));
    } else {
      final byPartner = <int, List<_DownNode>>{};
      for (final c in rootDown.children) {
        final parents = {
          for (final l in _links[c.entry.id] ?? const <NameLinkEntry>[])
            if (l.relation == 'father' || l.relation == 'mother') l.other.id,
        };
        final i = partners.indexWhere((p) => parents.contains(p.id));
        (byPartner[i] ??= []).add(c);
      }
      if (byPartner[-1] case final alone?) {
        groups.add((const Offset(0, _boxHeight / 2), alone));
      }
      for (var i = 0; i < partners.length; i++) {
        final px = (i + 1) * (_boxWidth + _gap);
        final Offset anchor;
        if (i == 0) {
          anchor = Offset(half, 0);
        } else {
          // A later wife joined below the row, under any between.
          final depth = _boxHeight / 2 + 5.0 * i;
          lines.add(
            _Line([
              const Offset(0, _boxHeight / 2),
              Offset(0, depth),
              Offset(px, depth),
              Offset(px, _boxHeight / 2),
            ], couple: true),
          );
          anchor = Offset(px / 2, depth);
        }
        if (byPartner[i] case final children?) groups.add((anchor, children));
      }
    }
    // Each group under its couple where there is room, else beside the one
    // before; each with its own bar, so the groups' lines stay apart.
    var right = double.negativeInfinity;
    final childTop = y(1) - _boxHeight / 2;
    for (final (k, (anchor, children)) in groups.indexed) {
      if (children.isEmpty) continue;
      final widths = [for (final c in children) downWidth(c)];
      final total =
          widths.fold(0.0, (a, b) => a + b) + _gap * (children.length - 1);
      var start = math.max(anchor.dx - total / 2, right + _gap);
      right = start + total;
      final xs = <double>[];
      for (final (i, c) in children.indexed) {
        final cx = start + widths[i] / 2;
        xs.add(cx);
        place(c.entry, cx, 1, _Role.descendant);
        down(c, cx, 1);
        start += widths[i] + _gap;
      }
      drop(
        anchor,
        xs,
        childTop,
        bar: groups.length == 1 ? null : childTop - 8 - 5.0 * k,
      );
    }

    // Where branches meet: from the parent down to the child drawn
    // elsewhere.
    for (final (parent, child) in joins) {
      final p = at[parent], c = at[child];
      if (p == null || c == null) continue;
      final top = c.dy - _boxHeight / 2;
      final bar = top - 12;
      lines.add(
        _Line([
          Offset(p.dx, p.dy + _boxHeight / 2),
          Offset(p.dx, bar),
          Offset(c.dx, bar),
          Offset(c.dx, top),
        ]),
      );
    }
    return _Layout(boxes, lines);
  }

  /// Change what is open and lay the tree out again, keeping the person
  /// where they were on the screen; then fetch the links of anyone newly
  /// drawn, to know whether they have more to show.
  void _relayout(VoidCallback change) {
    setState(() {
      change();
      final before = _layout.origin;
      _layout = _compute();
      final shift = _layout.origin - before;
      if (shift != Offset.zero) {
        _view.value = _view.value.clone()
          ..translateByDouble(-shift.dx, -shift.dy, 0, 1);
      }
    });
    _prefetch();
  }

  /// Fetches the links of each ancestor and descendant drawn, so an arrow
  /// shows only where there is more to open, and a person's children can
  /// be put under the wife who bore them.
  void _prefetch() {
    for (final box in _layout.boxes) {
      if (box.role != _Role.ancestor && box.role != _Role.descendant) {
        continue;
      }
      final id = box.entry.id;
      if (_links.containsKey(id) || !_loading.add(id)) continue;
      widget
          .linksOf(id)
          .then(
            (links) {
              if (!mounted) return;
              _loading.remove(id);
              _relayout(() => _links[id] = links);
            },
            onError: (Object _) {
              if (mounted) setState(() => _loading.remove(id));
            },
          );
    }
  }

  void _toggle(int id, {required bool up}) {
    final open = up ? _openUp : _openDown;
    _relayout(() => open.contains(id) ? open.remove(id) : open.add(id));
  }

  /// Put the person in the middle of [viewport].
  void _centre(Size viewport) {
    // The whole tree where it fits, else the person in the middle.
    double along(double view, double size, double at) =>
        size <= view ? (view - size) / 2 : view / 2 - at;
    _view.value = Matrix4.translationValues(
      along(viewport.width, _layout.size.width, _layout.origin.dx),
      along(viewport.height, _layout.size.height, _layout.origin.dy),
      0,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.sortOf == null ? PersonSorts.instance : _never,
    builder: (context, _) => LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        if (!_centred && viewport.isFinite) {
          _centred = true;
          _centre(viewport);
        }
        return Stack(
          children: [
            Positioned.fill(
              child: _treeCanvas(
                context,
                key: const ValueKey('family-tree'),
                layout: _layout,
                view: _view,
                sortOf: widget.sortOf ?? PersonSorts.instance.of,
                toggleFor: _toggleFor,
                onOpen: (box) => box.role == _Role.person
                    ? null
                    : () => widget.onOpen(box.entry),
              ),
            ),
            const PositionedDirectional(
              start: 8,
              bottom: 8,
              child: FamilyLegend(),
            ),
            PositionedDirectional(
              top: 4,
              end: 4,
              child: IconButton.filledTonal(
                key: const ValueKey('family-centre'),
                tooltip: 'Back to ${widget.person.name}',
                icon: const Icon(Icons.center_focus_strong),
                onPressed: () => _centre(viewport),
              ),
            ),
          ],
        );
      },
    ),
  );

  /// The arrow on [box]: an ancestor's opens their parents and their
  /// brothers and sisters, a child's their children; none until their
  /// links are known, nor where there is nothing more to show.
  _Toggle? _toggleFor(_Box box) {
    final id = box.entry.id;
    final up = switch (box.role) {
      _Role.ancestor => true,
      _Role.descendant => false,
      _ => null,
    };
    if (up == null) return null;
    final open = (up ? _openUp : _openDown).contains(id);
    if (!open) {
      if (!_links.containsKey(id)) return null;
      final drawn = {for (final b in _layout.boxes) b.entry.id};
      final more = up
          ? _of(id, const {'father', 'mother'}).isNotEmpty ||
                _of(id, const {
                  'sibling',
                }).any((l) => !drawn.contains(l.other.id))
          : _of(id, const {'child'}).isNotEmpty;
      if (!more) return null;
    }
    return _Toggle(
      up: up,
      open: open,
      loading: false,
      onTap: () => _toggle(id, up: up),
    );
  }
}

/// A listenable that never changes, for a tree given its own sorts.
final _never = ValueNotifier<int>(0);

/// The pannable, zoomable drawing of a laid-out tree: its lines, then a box
/// for each person, coloured by [sortOf].
Widget _treeCanvas(
  BuildContext context, {
  required Key key,
  required _Layout layout,
  required TransformationController view,
  required String? Function(int id) sortOf,
  _Toggle? Function(_Box box)? toggleFor,
  required VoidCallback? Function(_Box box) onOpen,
}) {
  final scheme = Theme.of(context).colorScheme;
  return InteractiveViewer(
    key: key,
    transformationController: view,
    constrained: false,
    boundaryMargin: const EdgeInsets.all(double.infinity),
    minScale: 0.1,
    maxScale: 2.5,
    child: SizedBox.fromSize(
      size: layout.size,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _LinesPainter(
                lines: layout.lines,
                origin: layout.origin,
                line: scheme.outline,
                couple: scheme.primary,
              ),
            ),
          ),
          for (final box in layout.boxes)
            Positioned(
              left: layout.origin.dx + box.center.dx - _boxWidth / 2,
              top: layout.origin.dy + box.center.dy - _boxHeight / 2,
              width: _boxWidth,
              height: _boxHeight,
              child: _PersonBox(
                box: box,
                sort: sortOf(box.entry.id),
                toggle: toggleFor?.call(box),
                onOpen: onOpen(box),
              ),
            ),
        ],
      ),
    ),
  );
}

/// The hue a man's or a woman's box is tinted with; none for others.
Color? personSortHue(String? sort) => switch (sort) {
  'man' => const Color(0xFF3F7FD9),
  'woman' => const Color(0xFFD9467F),
  _ => null,
};

/// What the colours of a family tree's boxes mean.
class FamilyLegend extends StatelessWidget {
  const FamilyLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget item(String sort, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: personSortHue(sort)!.withValues(alpha: .35),
            border: Border.all(color: personSortHue(sort)!),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
    return Material(
      color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: .9),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            item('man', 'Men'),
            const SizedBox(width: 10),
            item('woman', 'Women'),
          ],
        ),
      ),
    );
  }
}

class _Toggle {
  const _Toggle({
    required this.up,
    required this.open,
    required this.loading,
    required this.onTap,
  });

  final bool up;
  final bool open;
  final bool loading;
  final VoidCallback onTap;
}

class _PersonBox extends StatelessWidget {
  const _PersonBox({
    required this.box,
    required this.toggle,
    this.sort,
    this.onOpen,
  });

  final _Box box;

  /// `man`, `woman` or other, as [PersonListEntry.sort]: the tint.
  final String? sort;
  final _Toggle? toggle;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final person = box.role == _Role.person;
    final marked = person || box.role == _Role.line;
    final entry = box.entry;
    final t = toggle;
    final hue = personSortHue(sort);
    return Material(
      key: ValueKey(person ? 'family-person' : 'family-open-${entry.id}'),
      color: hue != null
          ? Color.alphaBlend(
              hue.withValues(alpha: person ? .3 : .16),
              scheme.surfaceContainerLow,
            )
          : person
          ? scheme.secondaryContainer
          : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: marked
              ? scheme.secondary
              : hue?.withValues(alpha: .6) ?? scheme.outlineVariant,
          width: marked ? 2.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 2, 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (entry.description.isNotEmpty)
                      Text(
                        entry.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (t != null)
                SizedBox(
                  width: 30,
                  child: t.loading
                      ? const Center(
                          child: SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : IconButton(
                          key: ValueKey('family-expand-${entry.id}'),
                          tooltip: t.open
                              ? (t.up
                                    ? 'Hide their parents'
                                    : 'Hide their children')
                              : (t.up
                                    ? 'Show their parents'
                                    : 'Show their children'),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          iconSize: 20,
                          color: scheme.secondary,
                          icon: Icon(
                            t.open
                                ? Icons.unfold_less
                                : t.up
                                ? Icons.keyboard_double_arrow_up
                                : Icons.keyboard_double_arrow_down,
                          ),
                          onPressed: t.onTap,
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  const _LinesPainter({
    required this.lines,
    required this.origin,
    required this.line,
    required this.couple,
  });

  final List<_Line> lines;
  final Offset origin;
  final Color line;
  final Color couple;

  @override
  void paint(Canvas canvas, Size size) {
    final plain = Paint()
      ..color = line
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final joined = Paint()
      ..color = couple
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (final l in lines) {
      final path = Path()
        ..moveTo(origin.dx + l.points.first.dx, origin.dy + l.points.first.dy);
      for (final p in l.points.skip(1)) {
        path.lineTo(origin.dx + p.dx, origin.dy + p.dy);
      }
      canvas.drawPath(path, l.couple ? joined : plain);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) =>
      old.lines != lines ||
      old.origin != origin ||
      old.line != line ||
      old.couple != couple;
}

/// The line from Adam to Christ drawn as a family tree, a generation to a
/// row, Adam at the top and the line straight down the middle: each one on
/// it with their wives to the right, joined to them, and below them their
/// children, the one on the line under them and the others to the left,
/// each hung from the couple who bore them. Brothers and sisters the
/// records give stand with them; parents off the line stand beside the
/// parent on it. Boxes are coloured by man and woman.
class LineOfChristTree extends StatefulWidget {
  const LineOfChristTree({
    super.key,
    required this.line,
    required this.onOpen,
    this.flagLabel,
    this.focus,
  });

  final LineOfChrist line;
  final ValueChanged<NameSummaryEntry> onOpen;

  /// A link's flag in words (`by creation`), shown before a description.
  final String? Function(String flag)? flagLabel;

  /// The one to bring into view, by id: changing it moves the view.
  final int? focus;

  @override
  State<LineOfChristTree> createState() => _LineOfChristTreeState();
}

class _LineOfChristTreeState extends State<LineOfChristTree> {
  final _view = TransformationController();
  final _sorts = <int, String>{};
  late _Layout _layout = _compute();
  Size _viewport = Size.zero;
  bool _placed = false;

  @override
  void didUpdateWidget(LineOfChristTree old) {
    super.didUpdateWidget(old);
    if (old.line != widget.line) _layout = _compute();
    final focus = widget.focus;
    if (focus != null && focus != old.focus) _bringIntoView(focus);
  }

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  _Layout _compute() {
    final data = widget.line;
    final line = data.line;
    final n = line.length;
    final boxes = <_Box>[];
    final lines = <_Line>[];
    double y(int row) => row * _rowPitch;
    const pitch = _boxWidth + _gap;
    _sorts
      ..clear()
      ..addAll({for (final p in line) p.person.id: p.sort})
      ..addAll({for (final k in data.kin) k.person.id: k.sort});

    NameSummaryEntry shown(LineKinEntry k) {
      final flag = widget.flagLabel?.call(k.flag);
      if (flag == null) return k.person;
      return k.person.copyWith(
        description: [
          '($flag)',
          if (k.person.description.isNotEmpty) k.person.description,
        ].join(' '),
      );
    }

    // Who stands where: wives by generation, those above Adam, and the
    // others of each row (the row after the last for any child of his).
    final partners = List.generate(n, (_) => <LineKinEntry>[]);
    final others = List.generate(n + 1, (_) => <LineKinEntry>[]);
    final above = <LineKinEntry>[];
    for (final k in data.kin) {
      final g = k.generation;
      switch (k.relation) {
        case 'partner':
          partners[g].add(k);
        case 'father' || 'mother':
          if (g == 0) {
            above.add(k);
          } else {
            partners[g - 1].add(k);
          }
        case 'child':
          others[g + 1].add(k);
        default:
          others[g].add(k);
      }
    }

    void drop(Offset from, List<double> xs, double childTop, {double? bar}) {
      if (xs.isEmpty) return;
      final barY = bar ?? childTop - (_rowPitch - _boxHeight) / 2;
      lines.add(_Line([from, Offset(from.dx, barY)]));
      final left = math.min(from.dx, xs.reduce(math.min));
      final right = math.max(from.dx, xs.reduce(math.max));
      if (right > left) {
        lines.add(_Line([Offset(left, barY), Offset(right, barY)]));
      }
      for (final x in xs) {
        lines.add(_Line([Offset(x, barY), Offset(x, childTop)]));
      }
    }

    // Above Adam: his maker, side by side if more than one.
    if (above.isNotEmpty) {
      final xs = [
        for (var i = 0; i < above.length; i++)
          (i - (above.length - 1) / 2) * pitch,
      ];
      for (final (i, k) in above.indexed) {
        boxes.add(_Box(shown(k), Offset(xs[i], y(-1)), _Role.ancestor));
      }
      if (above.length >= 2) {
        lines.add(
          _Line([
            Offset(xs.first + _boxWidth / 2, y(-1)),
            Offset(xs.last - _boxWidth / 2, y(-1)),
          ], couple: true),
        );
      }
      drop(
        Offset(
          xs.length >= 2 ? 0 : xs.single,
          above.length >= 2 ? y(-1) : y(-1) + _boxHeight / 2,
        ),
        const [0],
        -_boxHeight / 2,
      );
    }

    for (var r = 0; r <= n; r++) {
      final spine = r < n ? line[r] : null;
      if (spine != null) {
        boxes.add(_Box(spine.person, Offset(0, y(r)), _Role.line));
        // Wives to the right: the first beside him, the others joined below
        // the row, under any between.
        for (final (j, k) in partners[r].indexed) {
          final px = (j + 1) * pitch;
          boxes.add(_Box(shown(k), Offset(px, y(r)), _Role.partner));
          if (j == 0) {
            lines.add(
              _Line([
                Offset(_boxWidth / 2, y(r)),
                Offset(px - _boxWidth / 2, y(r)),
              ], couple: true),
            );
          } else {
            final depth = y(r) + _boxHeight / 2 + 5.0 * j;
            lines.add(
              _Line([
                Offset(0, y(r) + _boxHeight / 2),
                Offset(0, depth),
                Offset(px, depth),
                Offset(px, y(r) + _boxHeight / 2),
              ], couple: true),
            );
          }
        }
      }
      if (r == 0) {
        // Adam's brothers and sisters, if any were recorded.
        for (final (i, k) in others[0].indexed) {
          boxes.add(_Box(shown(k), Offset(-(i + 1) * pitch, 0), _Role.sibling));
        }
        continue;
      }
      // This row's children of the one above, by the wife who bore them.
      final wives = partners[r - 1];
      int groupOf(List<int> parents) =>
          wives.indexWhere((w) => parents.contains(w.person.id));
      final spineGroup = spine == null ? null : groupOf(spine.parentIds);
      final rest = [...others[r]];
      // Those of the line's own mother nearest it, then by wife.
      int order(LineKinEntry k) {
        final g = groupOf(k.parentIds);
        return g == spineGroup ? -2 : g;
      }

      final ranked = [for (final (i, k) in rest.indexed) (i, order(k), k)]
        ..sort((a, b) => a.$2 != b.$2 ? a.$2 - b.$2 : a.$1 - b.$1);
      final groups = <int, List<double>>{};
      if (spine != null) groups[spineGroup!] = [0];
      final firstLeft = spine == null ? 0 : 1;
      for (final (i, (_, _, k)) in ranked.indexed) {
        final x = -(i + firstLeft) * pitch;
        boxes.add(_Box(shown(k), Offset(x, y(r)), _Role.sibling));
        (groups[groupOf(k.parentIds)] ??= []).add(x);
      }
      final childTop = y(r) - _boxHeight / 2;
      final keys = groups.keys.toList()..sort();
      for (final (o, g) in keys.indexed) {
        final Offset anchor;
        if (g < 0) {
          anchor = Offset(0, y(r - 1) + _boxHeight / 2);
        } else if (g == 0) {
          anchor = Offset(pitch / 2, y(r - 1));
        } else {
          anchor = Offset(
            (g + 1) * pitch / 2,
            y(r - 1) + _boxHeight / 2 + 5.0 * g,
          );
        }
        drop(
          anchor,
          groups[g]!,
          childTop,
          bar: keys.length == 1 ? null : childTop - 8 - 5.0 * o,
        );
      }
    }
    return _Layout(boxes, lines);
  }

  /// Puts the box of [id] in the middle of the view, at the scale it is.
  void _bringIntoView(int id) {
    final box = _layout.boxes.where((b) => b.entry.id == id).firstOrNull;
    if (box == null || _viewport.isEmpty) return;
    final scale = _view.value.getMaxScaleOnAxis();
    final at = _layout.origin + box.center;
    _view.value = Matrix4.identity()
      ..translateByDouble(
        _viewport.width / 2 - at.dx * scale,
        _viewport.height / 2 - at.dy * scale,
        0,
        1,
      )
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line.line;
    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = constraints.biggest;
        if (!_placed && _viewport.isFinite && line.isNotEmpty) {
          _placed = true;
          _bringIntoView(widget.focus ?? line.first.person.id);
        }
        return Stack(
          children: [
            Positioned.fill(
              child: _treeCanvas(
                context,
                key: const ValueKey('line-tree'),
                layout: _layout,
                view: _view,
                sortOf: (id) => _sorts[id],
                onOpen: (box) =>
                    () => widget.onOpen(box.entry),
              ),
            ),
            const PositionedDirectional(
              start: 8,
              bottom: 8,
              child: FamilyLegend(),
            ),
            if (line.isNotEmpty)
              PositionedDirectional(
                top: 4,
                end: 4,
                child: Column(
                  children: [
                    IconButton.filledTonal(
                      key: const ValueKey('line-top'),
                      tooltip: 'To ${line.first.person.name}',
                      icon: const Icon(Icons.vertical_align_top),
                      onPressed: () => _bringIntoView(line.first.person.id),
                    ),
                    IconButton.filledTonal(
                      key: const ValueKey('line-bottom'),
                      tooltip: 'To ${line.last.person.name}',
                      icon: const Icon(Icons.vertical_align_bottom),
                      onPressed: () => _bringIntoView(line.last.person.id),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
