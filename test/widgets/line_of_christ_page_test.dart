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
    );

LineKinEntry _kin(
  int id,
  String name,
  String relation,
  int generation, {
  String flag = '',
}) => LineKinEntry(
  person: _summary(id, name),
  relation: relation,
  flag: flag,
  generation: generation,
);

Future<void> _pumpLine(WidgetTester tester) async {
  final requests = <GetLineOfChrist>[];
  tester.view.physicalSize = const Size(600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: LineOfChristPage(sendRequest: requests.add)),
  );
  assignRustSignal['LineOfChrist']!(
    LineOfChrist(
      requestId: requests.single.requestId,
      line: [
        _summary(1, 'Adam', description: 'The first man'),
        _summary(2, 'Seth'),
        _summary(3, 'Enosh'),
      ],
      kin: [
        _kin(10, 'Eve', 'partner', 0),
        _kin(11, 'Cain', 'child', 0),
        _kin(12, 'Abel', 'child', 0),
        _kin(13, 'Yahweh', 'father', 0, flag: 'm'),
        _kin(14, 'Kenan', 'child', 2),
      ],
    ).bincodeSerialize(),
    Uint8List(0),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('each generation shows the line and those linked to it', (
    tester,
  ) async {
    await _pumpLine(tester);
    expect(find.text('Adam'), findsOneWidget);
    expect(find.text('The first man'), findsOneWidget);
    expect(find.text('Married to:'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Eve'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Cain'), findsOneWidget);
    expect(
      find.widgetWithText(ActionChip, 'Yahweh (by creation)'),
      findsOneWidget,
    );
    expect(find.textContaining('3 generations'), findsOneWidget);
    expect(find.textContaining('5 people linked'), findsOneWidget);
  });

  testWidgets('a search keeps the generations naming someone', (tester) async {
    await _pumpLine(tester);
    await tester.enterText(find.byKey(const ValueKey('line-search')), 'kenan');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('generation-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('generation-0')), findsNothing);
    expect(find.text('Enosh'), findsOneWidget);
  });
}
