import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/widgets/column_flow.dart';

Widget _flow({
  required List<double> heights,
  TextDirection direction = TextDirection.ltr,
  double height = 300,
  bool fromEnd = false,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      height: height,
      child: UnconstrainedBox(
        constrainedAxis: Axis.vertical,
        alignment: Alignment.topLeft,
        child: ColumnFlow(
          columnWidth: 200,
          gap: 20,
          textDirection: direction,
          fromEnd: fromEnd,
          children: [
            for (var i = 0; i < heights.length; i++)
              SizedBox(key: ValueKey(i), height: heights[i]),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('children fill a column before starting the next', (
    tester,
  ) async {
    await tester.pumpWidget(_flow(heights: [100, 100, 100, 100, 150]));
    final flow = tester.renderObject<RenderColumnFlow>(find.byType(ColumnFlow));
    expect(flow.columnCount, 2);
    expect(flow.size, const Size(400, 300));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(0))),
      const Offset(10, 0),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(2))),
      const Offset(10, 200),
    );
    // Too tall for what is left of the first column: it starts the second.
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(3))),
      const Offset(210, 0),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(4))),
      const Offset(210, 100),
    );
    expect(tester.getSize(find.byKey(const ValueKey(0))).width, 180);
  });

  testWidgets('right-to-left columns start at the right', (tester) async {
    await tester.pumpWidget(
      _flow(heights: [200, 200], direction: TextDirection.rtl),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(0))),
      const Offset(210, 0),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(1))),
      const Offset(10, 0),
    );
  });

  testWidgets('a child taller than a column is scaled into one', (
    tester,
  ) async {
    await tester.pumpWidget(_flow(heights: [50, 600]));
    final rect = tester.getRect(find.byKey(const ValueKey(1)));
    expect(rect.top, 0);
    expect(rect.left, greaterThanOrEqualTo(210));
    expect(rect.right, lessThanOrEqualTo(390));
    expect(rect.height, closeTo(300, 0.01));
  });

  testWidgets('filled from the end, the last column is full and the first '
      'takes the shortfall, all down to their bottoms', (tester) async {
    await tester.pumpWidget(
      _flow(heights: [150, 100, 100, 100, 100], fromEnd: true),
    );
    final flow = tester.renderObject<RenderColumnFlow>(find.byType(ColumnFlow));
    expect(flow.columnCount, 2);
    expect(flow.childColumns.map((c) => c.first), [1, 1, 0, 0, 0]);
    // Read in order, each column down to its bottom: the first has 50 to
    // spare above.
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(0))),
      const Offset(10, 50),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(1))),
      const Offset(10, 200),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(2))),
      const Offset(210, 0),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey(4))),
      const Offset(210, 200),
    );
  });

  testWidgets('with no children it takes no width', (tester) async {
    await tester.pumpWidget(_flow(heights: []));
    final flow = tester.renderObject<RenderColumnFlow>(find.byType(ColumnFlow));
    expect(flow.columnCount, 0);
    expect(flow.size.width, 0);
  });

  group('a child that can split', () {
    const lines = 'a\nb\nc\nd\ne\nf\ng\nh\ni\nj';
    const style = TextStyle(fontSize: 10, height: 1);
    Widget text({Key? key}) => Text(lines, key: key, style: style);
    Widget flow({required bool fromEnd}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          height: 300,
          child: UnconstrainedBox(
            constrainedAxis: Axis.vertical,
            alignment: Alignment.topLeft,
            child: ColumnFlow(
              columnWidth: 200,
              gap: 20,
              textDirection: TextDirection.ltr,
              fromEnd: fromEnd,
              canSplit: (index) => index == (fromEnd ? 0 : 1),
              pieceBuilder: (index) => text(),
              children: fromEnd
                  ? [
                      text(key: const ValueKey('text')),
                      const SizedBox(height: 250),
                    ]
                  : [
                      const SizedBox(height: 250),
                      text(key: const ValueKey('text')),
                    ],
            ),
          ),
        ),
      ),
    );

    testWidgets('runs on at the top of the next column, cut between lines', (
      tester,
    ) async {
      await tester.pumpWidget(flow(fromEnd: false));
      final render = tester.renderObject<RenderColumnFlow>(
        find.byType(ColumnFlow),
      );
      expect(render.columnCount, 2);
      expect(render.childColumns[1], (first: 0, last: 1));
      // Five lines fit under the box; the rest is a copy in the next column,
      // moved up by the five lines it does not show.
      expect(find.text(lines), findsNWidgets(2));
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('text'))),
        const Offset(10, 250),
      );
      final copy = find
          .text(lines)
          .evaluate()
          .firstWhere((e) => e.widget.key == null);
      expect(
        (copy.renderObject! as RenderBox).localToGlobal(Offset.zero),
        const Offset(210, -50),
      );
      expect(render.columnStarts[1], (child: 1, at: 50.0, whole: false));
    });

    testWidgets('filled from the end, its start runs back into the column '
        'before', (tester) async {
      await tester.pumpWidget(flow(fromEnd: true));
      final render = tester.renderObject<RenderColumnFlow>(
        find.byType(ColumnFlow),
      );
      expect(render.columnCount, 2);
      // The last column is full: the box at its bottom, the text's last five
      // lines above it; the first five end at the bottom of the column before.
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('text'))),
        const Offset(10, 250),
      );
      final copy = find
          .text(lines)
          .evaluate()
          .firstWhere((e) => e.widget.key == null);
      expect(
        (copy.renderObject! as RenderBox).localToGlobal(Offset.zero),
        const Offset(210, -50),
      );
      expect(render.columnStarts[1], (child: 0, at: 50.0, whole: false));
    });
  });

  test('a flick settles one column on, a slow release on the nearest', () {
    const physics = ColumnSnapPhysics(columnWidth: 100);
    ScrollMetrics at(double pixels) => FixedScrollMetrics(
      minScrollExtent: -1000,
      maxScrollExtent: 1000,
      pixels: pixels,
      viewportDimension: 300,
      axisDirection: AxisDirection.right,
      devicePixelRatio: 1,
    );
    expect(physics.targetFor(at(300), 800), 400);
    expect(physics.targetFor(at(330), 800), 400);
    expect(physics.targetFor(at(330), -800), 300);
    expect(physics.targetFor(at(300), -800), 200);
    expect(physics.targetFor(at(-130), 0), -100);
    expect(physics.targetFor(at(160), 0), 200);
    expect(physics.targetFor(at(990), 800), 1000);
  });
}
