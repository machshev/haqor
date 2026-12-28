import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/line_of_christ_page.dart';

NameSummaryEntry _summary(int id, String name, {String description = ''}) =>
    NameSummaryEntry(
      id: id,
      key: 'p$id@Gen.1.1',
      name: name,
      kind: 'person',
      description: description,
      origin: '',
      occurrences: 1,
      newTestamentVerses: 0,
    );

LinePersonEntry _on(int id, String name, List<int> parents) => LinePersonEntry(
  person: _summary(id, name),
  sort: 'man',
  parentIds: parents,
);

LineKinEntry _kin(
  int id,
  String name,
  String relation,
  int generation, {
  String sort = 'man',
  String flag = '',
  List<int> parents = const [],
}) => LineKinEntry(
  person: _summary(id, name, description: 'About $name'),
  relation: relation,
  flag: flag,
  generation: generation,
  sort: sort,
  parentIds: parents,
);

Future<void> _pumpLine(WidgetTester tester) async {
  final requests = <GetLineOfChrist>[];
  tester.view.physicalSize = const Size(1000, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: LineOfChristPage(sendRequest: requests.add)),
  );
  assignRustSignal['LineOfChrist']!(
    LineOfChrist(
      requestId: requests.single.requestId,
      line: [
        _on(1, 'Adam', const []),
        _on(2, 'Seth', const [1, 10]),
        _on(3, 'Enosh', const [2, 20]),
      ],
      kin: [
        _kin(13, 'Yahweh', 'father', 0, sort: 'other', flag: 'm'),
        _kin(10, 'Eve', 'partner', 0, sort: 'woman'),
        _kin(11, 'Cain', 'child', 0, parents: const [1, 10]),
        _kin(12, 'Abel', 'child', 0, parents: const [1, 10]),
        _kin(20, 'Leah', 'partner', 1, sort: 'woman'),
        _kin(21, 'Zilpah', 'partner', 1, sort: 'woman'),
        _kin(22, 'Gad', 'child', 1, parents: const [2, 21]),
      ],
    ).bincodeSerialize(),
    Uint8List(0),
  );
  await tester.pumpAndSettle();
}

Rect _at(WidgetTester tester, int id) =>
    tester.getRect(find.byKey(ValueKey('family-open-$id')));

void main() {
  testWidgets('the line is drawn as a family tree, Adam at the top', (
    tester,
  ) async {
    await _pumpLine(tester);
    expect(find.byKey(const ValueKey('line-tree')), findsOneWidget);
    Rect at(int id) => _at(tester, id);
    // The line straight down, a generation to a row.
    expect(at(1).center.dx, at(2).center.dx);
    expect(at(2).center.dx, at(3).center.dx);
    expect(at(1).bottom, lessThan(at(2).top));
    expect(at(2).bottom, lessThan(at(3).top));
    // Adam's maker above him, the flag said.
    expect(at(13).bottom, lessThan(at(1).top));
    expect(find.text('(by creation) About Yahweh'), findsOneWidget);
    // Eve beside him; Cain and Abel beside Seth, to the left.
    expect(at(10).center.dy, at(1).center.dy);
    expect(at(10).left, greaterThan(at(1).right));
    expect(at(11).center.dy, at(2).center.dy);
    expect(at(11).right, lessThan(at(2).left));
    expect(at(12).right, lessThan(at(2).left));
    // Seth's two wives to his right, Zilpah's son on Enosh's row.
    expect(at(21).left, greaterThan(at(20).right));
    expect(at(22).center.dy, at(3).center.dy);
    expect(at(22).right, lessThan(at(3).left));
    // Men and women coloured apart.
    Color fill(int id) =>
        tester.widget<Material>(find.byKey(ValueKey('family-open-$id'))).color!;
    expect(fill(10), isNot(fill(11)));
    expect(fill(10), fill(20));
    expect(find.text('Men'), findsOneWidget);
    expect(find.text('Women'), findsOneWidget);
  });

  testWidgets('a search brings the first one it names into view', (
    tester,
  ) async {
    await _pumpLine(tester);
    final tree = tester.getRect(find.byKey(const ValueKey('line-tree')));
    await tester.enterText(find.byKey(const ValueKey('line-search')), 'gad');
    await tester.pumpAndSettle();
    expect(
      _at(tester, 22).center.dx,
      moreOrLessEquals(tree.center.dx, epsilon: 1),
    );
    expect(
      _at(tester, 22).center.dy,
      moreOrLessEquals(tree.center.dy, epsilon: 1),
    );
    await tester.enterText(find.byKey(const ValueKey('line-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No one matches.'), findsOneWidget);
  });
}
