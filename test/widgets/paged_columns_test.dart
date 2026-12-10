import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/widgets/paged_columns.dart';

/// Text in the test font: every glyph a square [size] wide and tall, so
/// [lines] lines of it in a column are `lines * size` tall.
Widget _text(int id, int lines, {double size = 20, int part = 0}) => Text(
  // Each "word" fills a 100px line at size 20.
  List.filled(lines, 'xxxxx').join(' '),
  key: part == 0 ? ValueKey('item-$id') : null,
  style: TextStyle(fontSize: size, height: 1),
  textDirection: TextDirection.ltr,
);

Future<PagedColumnsController> _pump(
  WidgetTester tester, {
  required Widget? Function(int id, int part) itemBuilder,
  int count = 1000,
  int columns = 3,
  Size size = const Size(300, 200),
  TextDirection direction = TextDirection.ltr,
  bool Function(int id)? keepWithNext,
  PagedColumnsController? controller,
}) async {
  final paged = controller ?? PagedColumnsController()
    ..jumpTo((id: 0, offset: 0));
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox.fromSize(
          size: size,
          child: PagedColumns(
            controller: paged,
            columns: columns,
            gap: 0,
            textDirection: direction,
            itemBuilder: (id, part) =>
                id < 0 || id >= count ? null : itemBuilder(id, part),
            after: (id) => id + 1 < count && id >= 0 ? id + 1 : null,
            before: (id) => id > 0 && id < count ? id - 1 : null,
            keepWithNext: keepWithNext,
          ),
        ),
      ),
    ),
  );
  return paged;
}

Rect _rect(WidgetTester tester, int id) =>
    tester.getRect(find.byKey(ValueKey('item-$id')));

void main() {
  testWidgets('fills each column down and then the next, building no more', (
    tester,
  ) async {
    final built = <int>{};
    final paged = await _pump(
      tester,
      itemBuilder: (id, part) {
        built.add(id);
        return _text(id, 2, part: part);
      },
    );
    // Five two-line items a 200px column, three columns.
    expect(_rect(tester, 0), const Rect.fromLTWH(0, 0, 100, 40));
    expect(_rect(tester, 4), const Rect.fromLTWH(0, 160, 100, 40));
    expect(_rect(tester, 5), const Rect.fromLTWH(100, 0, 100, 40));
    expect(_rect(tester, 14), const Rect.fromLTWH(200, 160, 100, 40));
    expect(find.byKey(const ValueKey('item-15')), findsNothing);
    expect(built.length, lessThan(20));
    expect(paged.starts, [
      (id: 0, offset: 0.0),
      (id: 5, offset: 0.0),
      (id: 10, offset: 0.0),
      (id: 15, offset: 0.0),
    ]);
    expect(paged.ranOut, isFalse);
  });

  testWidgets('right to left puts the first column at the right', (
    tester,
  ) async {
    await _pump(
      tester,
      direction: TextDirection.rtl,
      itemBuilder: (id, part) => _text(id, 2, part: part),
    );
    expect(_rect(tester, 0).left, 200);
    expect(_rect(tester, 5).left, 100);
    expect(_rect(tester, 10).left, 0);
  });

  testWidgets('an item runs on between two of its lines', (tester) async {
    final paged = await _pump(
      tester,
      itemBuilder: (id, part) => _text(id, 7, part: part),
    );
    // 10 lines a column: item 0 whole, three lines of item 1, its other four
    // at the top of the next column as a copy moved up by those three.
    expect(_rect(tester, 1).top, 140);
    final copies = find.byWidgetPredicate(
      (w) => w is Text && w.key == null,
      skipOffstage: false,
    );
    expect(
      tester.getRect(copies.first),
      const Rect.fromLTWH(100, -60, 100, 140),
    );
    expect(paged.starts[1], (id: 1, offset: 60.0));
    // Item 2 follows the four lines.
    expect(_rect(tester, 2), const Rect.fromLTWH(100, 80, 100, 140));
    // A tap lands on the part shown there, not on what is cut away.
    final hit = tester.hitTestOnBinding(const Offset(150, 30));
    expect(
      hit.path.any((e) => e.target == tester.renderObject(copies.first)),
      isTrue,
    );
    final above = tester.hitTestOnBinding(const Offset(50, 150));
    expect(
      above.path.any(
        (e) =>
            e.target ==
            tester.renderObject(find.byKey(const ValueKey('item-1'))),
      ),
      isTrue,
    );
  });

  testWidgets('turns on to a later column and back to where it was', (
    tester,
  ) async {
    final paged = await _pump(
      tester,
      itemBuilder: (id, part) => _text(id, 3 + id % 5, part: part),
    );
    final first = paged.starts;
    paged.turn(1);
    await tester.pump();
    expect(paged.place, first[1]);
    expect(paged.starts.take(3), first.skip(1));
    paged.turn(3);
    await tester.pump();
    final later = paged.place;
    paged.turn(-3);
    await tester.pump();
    expect(paged.place, first[1]);
    paged.turn(-1);
    await tester.pump();
    expect(paged.place, first[0]);
    // The start of the text: nowhere further back.
    paged.turn(-1);
    await tester.pump();
    expect(paged.place, first[0]);

    // Come to afresh, turning back measures the column that ends there.
    paged.jumpTo(later!);
    await tester.pump();
    paged.turn(-1);
    await tester.pump();
    expect(paged.starts[1], later);
    expect(tester.takeException(), isNull);
  });

  testWidgets('texts side by side whose lines do not meet still run on', (
    tester,
  ) async {
    // 12 lines of 20 beside 8 of 30: 240 tall, with no cut through neither
    // but every 60.
    await _pump(
      tester,
      columns: 2,
      size: const Size(500, 130),
      itemBuilder: (id, part) => Row(
        key: part == 0 ? ValueKey('item-$id') : null,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: _text(-1, 12)),
          SizedBox(width: 150, child: _text(-1, 8, size: 30)),
        ],
      ),
    );
    // The first column holds the lines that fit it whole on either side
    // (six and four), not just those above the last shared line.
    final copy = find.byWidgetPredicate(
      (w) => w is Row && w.key == null,
      skipOffstage: false,
    );
    expect(copy, findsOneWidget);
    expect(tester.getRect(copy).top, -120);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a heading does not end a column', (tester) async {
    await _pump(
      tester,
      keepWithNext: (id) => id == 3,
      itemBuilder: (id, part) => _text(id, 3, part: part),
    );
    // Three items fill 180 of 200; the heading would fit only alone.
    expect(_rect(tester, 2).bottom, 180);
    expect(_rect(tester, 3).topLeft, const Offset(100, 0));
  });

  testWidgets('the end of the text leaves the last columns short', (
    tester,
  ) async {
    final paged = await _pump(
      tester,
      count: 7,
      itemBuilder: (id, part) => _text(id, 2, part: part),
    );
    expect(paged.ranOut, isTrue);
    expect(paged.starts.length, 2);
    paged.turn(3);
    await tester.pump();
    expect(paged.place, (id: 5, offset: 0.0));
    expect(_rect(tester, 5).topLeft, Offset.zero);
  });
}
