import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/widgets/column_flow.dart';

Widget _flow({
  required List<double> heights,
  TextDirection direction = TextDirection.ltr,
  double height = 300,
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
