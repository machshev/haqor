import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../bindings/bindings.dart';

/// A person's links, fetched when their branch of a [FamilyTree] opens.
typedef FamilyLinks = Future<List<NameLinkEntry>> Function(int id);

/// A person's family drawn as a family tree is: generations in rows, the
/// person's parents above them joined by a line, a line down from the pair
/// to a bar over their children, the person's brothers and sisters beside
/// them under that bar, their partners beside them joined by a line, and
/// their children below.
///
/// An arrow on an ancestor opens their parents above them, and on a child
/// their children below, as far as the reader goes; each is fetched
/// ([linksOf]) only when first opened. The chart pans and zooms, and keeps
/// still where it is when a branch opens.
class FamilyTree extends StatefulWidget {
  const FamilyTree({
    super.key,
    required this.person,
    required this.links,
    required this.linksOf,
    required this.onOpen,
  });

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

enum _Role { person, ancestor, descendant, sibling, partner }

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
    _layout = _compute();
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

  /// [id]'s parents as drawn: the person's always, an ancestor's once
  /// opened; none already on the way to them.
  List<NameLinkEntry> _parents(int id, Set<int> path) =>
      id == _root || _openUp.contains(id)
      ? [
          for (final l in _of(id, const {'father', 'mother'}))
            if (!path.contains(l.other.id)) l,
        ]
      : const [];

  List<NameLinkEntry> _children(int id, Set<int> path) =>
      id == _root || _openDown.contains(id)
      ? [
          for (final l in _of(id, const {'child'}))
            if (!path.contains(l.other.id)) l,
        ]
      : const [];

  _Layout _compute() {
    final boxes = <_Box>[_Box(widget.person, Offset.zero, _Role.person)];
    final lines = <_Line>[];
    double y(int row) => row * _rowPitch;

    /// A line down from [from] to a bar half way to the row below, and down
    /// from the bar to the top of each box at [xs] on that row.
    void drop(Offset from, List<double> xs, double childTop) {
      if (xs.isEmpty) return;
      final bar = childTop - (_rowPitch - _boxHeight) / 2;
      lines.add(_Line([from, Offset(from.dx, bar)]));
      final left = math.min(from.dx, xs.reduce(math.min));
      final right = math.max(from.dx, xs.reduce(math.max));
      if (right > left) {
        lines.add(_Line([Offset(left, bar), Offset(right, bar)]));
      }
      for (final x in xs) {
        lines.add(_Line([Offset(x, bar), Offset(x, childTop)]));
      }
    }

    // Ancestors: each one's parents centred over them, as wide as theirs.
    double upWidth(int id, Set<int> path) {
      final parents = _parents(id, path);
      if (parents.isEmpty) return _boxWidth;
      final sum = parents
          .map((p) => upWidth(p.other.id, {...path, p.other.id}))
          .fold(0.0, (a, b) => a + b);
      return math.max(_boxWidth, sum + _gap * (parents.length - 1));
    }

    /// The parents of [id] (centred at [x] on [row]) above it; [xs] the
    /// boxes on [row] their line comes down to.
    void up(int id, double x, int row, Set<int> path, List<double> xs) {
      final parents = _parents(id, path);
      if (parents.isEmpty) return;
      final widths = [
        for (final p in parents) upWidth(p.other.id, {...path, p.other.id}),
      ];
      final total =
          widths.fold(0.0, (a, b) => a + b) + _gap * (parents.length - 1);
      var start = x - total / 2;
      final centres = <double>[];
      for (final (i, p) in parents.indexed) {
        final cx = start + widths[i] / 2;
        centres.add(cx);
        boxes.add(_Box(p.other, Offset(cx, y(row - 1)), _Role.ancestor));
        up(p.other.id, cx, row - 1, {...path, p.other.id}, [cx]);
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
      drop(from, xs, y(row) - _boxHeight / 2);
    }

    // The person's row: brothers and sisters to the left, under the same
    // bar from the parents; partners to the right, joined to them.
    final siblings = _of(_root, const {'sibling'});
    final siblingXs = [
      for (var i = 0; i < siblings.length; i++)
        -(siblings.length - i) * (_boxWidth + _gap),
    ];
    for (final (i, s) in siblings.indexed) {
      boxes.add(_Box(s.other, Offset(siblingXs[i], 0), _Role.sibling));
    }
    final partners = _of(_root, const {'partner'});
    for (final (i, p) in partners.indexed) {
      final x = (i + 1) * (_boxWidth + _gap);
      boxes.add(_Box(p.other, Offset(x, 0), _Role.partner));
      lines.add(
        _Line([
          Offset(x - _boxWidth / 2 - _gap, 0),
          Offset(x - _boxWidth / 2, 0),
        ], couple: true),
      );
    }
    final hasParents = _parents(_root, {_root}).isNotEmpty;
    up(_root, 0, 0, {_root}, [if (hasParents) ...siblingXs, 0]);

    // Descendants: each one's children centred under them.
    double downWidth(int id, Set<int> path) {
      final children = _children(id, path);
      if (children.isEmpty) return _boxWidth;
      final sum = children
          .map((c) => downWidth(c.other.id, {...path, c.other.id}))
          .fold(0.0, (a, b) => a + b);
      return math.max(_boxWidth, sum + _gap * (children.length - 1));
    }

    // [from], where the line to the children starts: below [id], or for
    // the person with a partner, the line joining them.
    void down(int id, double x, int row, Set<int> path, {Offset? from}) {
      final children = _children(id, path);
      if (children.isEmpty) return;
      final widths = [
        for (final c in children) downWidth(c.other.id, {...path, c.other.id}),
      ];
      final total =
          widths.fold(0.0, (a, b) => a + b) + _gap * (children.length - 1);
      var start = x - total / 2;
      final xs = <double>[];
      for (final (i, c) in children.indexed) {
        final cx = start + widths[i] / 2;
        xs.add(cx);
        boxes.add(_Box(c.other, Offset(cx, y(row + 1)), _Role.descendant));
        down(c.other.id, cx, row + 1, {...path, c.other.id});
        start += widths[i] + _gap;
      }
      drop(
        from ?? Offset(x, y(row) + _boxHeight / 2),
        xs,
        y(row + 1) - _boxHeight / 2,
      );
    }

    // The person's children under them and their first partner, from the
    // line between them.
    final couple = partners.isEmpty ? 0.0 : (_boxWidth + _gap) / 2;
    down(_root, couple, 0, {
      _root,
    }, from: partners.isEmpty ? null : Offset(couple, 0));
    return _Layout(boxes, lines);
  }

  /// Change what is open and lay the tree out again, keeping the person
  /// where they were on the screen.
  void _relayout(VoidCallback change) => setState(() {
    change();
    final before = _layout.origin;
    _layout = _compute();
    final shift = _layout.origin - before;
    if (shift != Offset.zero) {
      _view.value = _view.value.clone()
        ..translateByDouble(-shift.dx, -shift.dy, 0, 1);
    }
  });

  Future<void> _toggle(int id, {required bool up}) async {
    final open = up ? _openUp : _openDown;
    if (open.contains(id)) return _relayout(() => open.remove(id));
    if (!_links.containsKey(id)) {
      setState(() => _loading.add(id));
      try {
        final links = await widget.linksOf(id);
        if (!mounted) return;
        _links[id] = links;
      } catch (_) {
        if (mounted) setState(() => _loading.remove(id));
        return;
      } finally {
        _loading.remove(id);
      }
    }
    _relayout(() => open.add(id));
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final layout = _layout;
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        if (!_centred && viewport.isFinite) {
          _centred = true;
          _centre(viewport);
        }
        return Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                key: const ValueKey('family-tree'),
                transformationController: _view,
                constrained: false,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                minScale: 0.3,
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
                          left:
                              layout.origin.dx + box.center.dx - _boxWidth / 2,
                          top:
                              layout.origin.dy + box.center.dy - _boxHeight / 2,
                          width: _boxWidth,
                          height: _boxHeight,
                          child: _PersonBox(
                            box: box,
                            toggle: _toggleFor(box),
                            onOpen: box.role == _Role.person
                                ? null
                                : () => widget.onOpen(box.entry),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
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
    );
  }

  /// The arrow on [box]: an ancestor's opens their parents, a child's their
  /// children; none where they are known to have none.
  _Toggle? _toggleFor(_Box box) {
    final id = box.entry.id;
    final up = switch (box.role) {
      _Role.ancestor => true,
      _Role.descendant => false,
      _ => null,
    };
    if (up == null) return null;
    final open = (up ? _openUp : _openDown).contains(id);
    final known = _links[id];
    if (known != null &&
        _of(id, up ? const {'father', 'mother'} : const {'child'}).isEmpty) {
      return null;
    }
    return _Toggle(
      up: up,
      open: open,
      loading: _loading.contains(id),
      onTap: () => _toggle(id, up: up),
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
  const _PersonBox({required this.box, required this.toggle, this.onOpen});

  final _Box box;
  final _Toggle? toggle;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final person = box.role == _Role.person;
    final entry = box.entry;
    final t = toggle;
    return Material(
      key: ValueKey(person ? 'family-person' : 'family-open-${entry.id}'),
      color: person ? scheme.secondaryContainer : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: person ? scheme.secondary : scheme.outlineVariant,
          width: person ? 2 : 1,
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
