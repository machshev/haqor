import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/people_page.dart';

PersonListEntry _person(
  int id,
  String name, {
  String sort = 'man',
  String origin = '',
  String description = '',
  List<String> otherNames = const [],
  int occurrences = 1,
  (int, int, int) first = (1, 1, 1),
  int family = 0,
  int newTestamentVerses = 0,
}) => PersonListEntry(
  person: NameSummaryEntry(
    id: id,
    key: 'p$id@Gen.1.1',
    name: name,
    kind: 'person',
    description: description,
    origin: origin,
    occurrences: occurrences,
    newTestamentVerses: newTestamentVerses,
  ),
  sort: sort,
  firstBook: first.$1,
  firstChapter: first.$2,
  firstVerse: first.$3,
  otherNames: otherNames,
  family: family,
);

Future<void> _pumpPeople(WidgetTester tester) async {
  final requests = <GetPeople>[];
  tester.view.physicalSize = const Size(600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: PeoplePage(useEnglishBookNames: true, sendRequest: requests.add),
    ),
  );
  assignRustSignal['People']!(
    People(
      requestId: requests.single.requestId,
      people: [
        _person(
          1,
          'David',
          origin: 'Tribe of Judah',
          description: 'Son of Jesse; king of Israel',
          otherNames: const ['דָּוִד'],
          occurrences: 1075,
          first: (31, 4, 17),
          family: 20,
        ),
        _person(
          2,
          'Paul',
          origin: 'Tribe of Benjamin',
          occurrences: 0,
          first: (44, 7, 58),
          newTestamentVerses: 150,
        ),
        _person(
          3,
          'Ruth',
          sort: 'woman',
          origin: 'Moab',
          otherNames: const ['רוּת'],
          occurrences: 12,
          first: (31, 1, 4),
          family: 3,
        ),
        _person(
          4,
          'Kenites',
          sort: 'people',
          origin: 'Tribe of Judah(?)',
          first: (1, 15, 19),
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
  test("a tribe groups its uncertain members with the rest", () {
    expect(personOrigin('Tribe of Judah(?)'), 'Tribe of Judah');
    expect(personOrigin('Moab'), 'Moab');
  });

  testWidgets('people are found by name in English or Hebrew', (tester) async {
    await _pumpPeople(tester);
    expect(_listed(tester), ['David', 'Paul', 'Ruth', 'Kenites']);
    expect(find.text('4 people'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('people-search')), 'רות');
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Ruth']);
    expect(find.textContaining('First named in Ruth 1:4'), findsOneWidget);
  });

  testWidgets('women alone are shown when asked', (tester) async {
    await _pumpPeople(tester);
    await tester.tap(find.byKey(const ValueKey('people-sorts')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'Women'));
    await tester.pumpAndSettle();
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Ruth']);
  });

  testWidgets('the New Testament narrows to those it first names', (
    tester,
  ) async {
    await _pumpPeople(tester);
    await tester.tap(find.byKey(const ValueKey('people-testament')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(
        CheckedPopupMenuItem<PeopleTestament>,
        'First named in the New Testament',
      ),
    );
    await tester.pumpAndSettle();
    expect(_listed(tester), ['Paul']);
    expect(
      find.textContaining('Named in 150 New Testament verses'),
      findsOneWidget,
    );
  });

  testWidgets('a tribe narrows the list, its uncertain members too', (
    tester,
  ) async {
    await _pumpPeople(tester);
    await tester.tap(find.byKey(const ValueKey('people-origin')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Tribe of Judah (2)'),
    );
    await tester.pumpAndSettle();
    expect(_listed(tester), ['David', 'Kenites']);
  });

  testWidgets('orders by mentions or by where the Bible first names them', (
    tester,
  ) async {
    await _pumpPeople(tester);
    Future<void> order(String label) async {
      await tester.tap(find.byKey(const ValueKey('people-order')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<PeopleOrder>, label),
      );
      await tester.pumpAndSettle();
    }

    await order('Most named first');
    // Paul's New Testament verses count, though his words are not tagged.
    expect(_listed(tester), ['David', 'Paul', 'Ruth', 'Kenites']);
    await order('In the order the Bible names them');
    expect(_listed(tester), ['Kenites', 'Ruth', 'David', 'Paul']);
  });
}
