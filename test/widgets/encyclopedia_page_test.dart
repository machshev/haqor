import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/encyclopedia_page.dart';

EncyclopediaEntry _entry(
  int id,
  String name,
  String category, {
  List<String> otherNames = const [],
  int occurrences = 1,
  (int, int, int) first = (1, 1, 1),
}) => EncyclopediaEntry(
  name: NameSummaryEntry(
    id: id,
    key: 'e$id@Gen.1.1',
    name: name,
    kind: 'other',
    description: '',
    origin: '',
    occurrences: occurrences,
    newTestamentVerses: 0,
  ),
  category: category,
  firstBook: first.$1,
  firstChapter: first.$2,
  firstVerse: first.$3,
  otherNames: otherNames,
);

Future<void> _pump(WidgetTester tester) async {
  final requests = <GetEncyclopedia>[];
  tester.view.physicalSize = const Size(600, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: EncyclopediaPage(
        useEnglishBookNames: true,
        sendRequest: requests.add,
      ),
    ),
  );
  assignRustSignal['Encyclopedia']!(
    Encyclopedia(
      requestId: requests.single.requestId,
      entries: [
        _entry(1, 'Baal', 'False god', occurrences: 89, first: (4, 25, 3)),
        _entry(2, 'Passover', 'Time', occurrences: 49, first: (2, 12, 11)),
        _entry(3, 'Selah', 'Musical', occurrences: 74, first: (27, 3, 2)),
        _entry(4, 'Urim', 'Other', occurrences: 7, first: (2, 28, 30)),
        _entry(
          5,
          'Yahweh',
          'God',
          otherNames: const ['יהוה'],
          occurrences: 10292,
        ),
      ],
    ).bincodeSerialize(),
    Uint8List(0),
  );
  await tester.pumpAndSettle();
}

List<String> _listed(WidgetTester tester) => [
  for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
    (tile.title as Text).data!,
];

void main() {
  test('a category without a section falls among the other things', () {
    expect(EncyclopediaSection.of('False god'), EncyclopediaSection.falseGods);
    expect(EncyclopediaSection.of('Unheard of'), EncyclopediaSection.other);
  });

  testWidgets('entries stand under their sections, Yahweh apart from Baal', (
    tester,
  ) async {
    await _pump(tester);
    expect(_listed(tester), ['Yahweh', 'Baal', 'Passover', 'Selah', 'Urim']);
    expect(find.text('God'), findsOneWidget);
    expect(find.text('False gods'), findsOneWidget);
    expect(find.text('Months and feasts'), findsOneWidget);
    // A section with nothing in it has no heading.
    expect(find.text('Stars'), findsNothing);
    expect(find.text('5 entries'), findsOneWidget);
  });

  testWidgets('entries are found by name in English or Hebrew', (tester) async {
    await _pump(tester);
    final search = find.byKey(const ValueKey('encyclopedia-search'));
    await tester.enterText(search, 'יהוה');
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Yahweh']);
    await tester.enterText(search, 'pass');
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Passover']);
  });

  testWidgets('one section alone is shown when asked', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('encyclopedia-sections')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'False gods'));
    await tester.pumpAndSettle();
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Baal']);
  });

  testWidgets('orders in one list by name, mentions or first naming', (
    tester,
  ) async {
    await _pump(tester);
    Future<void> order(String label) async {
      await tester.tap(find.byKey(const ValueKey('encyclopedia-order')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<EncyclopediaOrder>, label),
      );
      await tester.pumpAndSettle();
    }

    await order('By name');
    expect(_listed(tester), ['Baal', 'Passover', 'Selah', 'Urim', 'Yahweh']);
    expect(find.text('False gods'), findsNothing);
    await order('Most named first');
    expect(_listed(tester), ['Yahweh', 'Baal', 'Selah', 'Passover', 'Urim']);
    await order('In the order the Bible names them');
    expect(_listed(tester), ['Yahweh', 'Passover', 'Urim', 'Baal', 'Selah']);
  });
}
