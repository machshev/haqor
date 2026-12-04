import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/widgets/idioms_page.dart';
import 'package:haqor/src/widgets/element_summary.dart' show idiomSummary;

IdiomOccurrenceEntry _place(
  int book,
  int chapter,
  int verse,
  String meaning, {
  String hebrew = 'כָּרַת בְּרִית',
  List<int> positions = const [3, 4],
}) => IdiomOccurrenceEntry(
  book: book,
  chapter: chapter,
  verse: verse,
  hebrew: hebrew,
  meaning: meaning,
  positions: positions,
);

final _idioms = [
  IdiomEntry(
    id: 1,
    expression: 'cut a covenant',
    occurrences: [
      _place(1, 15, 18, 'made a covenant'),
      _place(1, 21, 27, 'made a treaty'),
      _place(6, 9, 6, 'make a treaty'),
    ],
  ),
  IdiomEntry(
    id: 2,
    expression: 'one’s nose burns',
    occurrences: [
      _place(
        1,
        30,
        2,
        'became angry',
        hebrew: 'וַיִּחַר־אַף',
        positions: [0, 1],
      ),
    ],
  ),
];

Future<List<GetIdioms>> _pump(
  WidgetTester tester, {
  Size size = const Size(400, 800),
  void Function(int, int, int)? onNavigate,
  String? initialElementId,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final requests = <GetIdioms>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => IdiomsPage(
                  initialElementId: initialElementId,
                  useEnglishBookNames: true,
                  onNavigateToPassage: onNavigate,
                  sendRequest: requests.add,
                  sendVerseTextsRequest: (_) {},
                ),
              ),
            ),
            child: const Text('reader'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('reader'));
  // The page opens on its spinner, which never settles.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  return requests;
}

void _deliver(GetIdioms request, List<IdiomEntry> entries) {
  assignRustSignal['Idioms']!(
    Idioms(
      requestId: request.requestId,
      total: entries.length,
      entries: entries,
    ).bincodeSerialize(),
    Uint8List(0),
  );
}

void main() {
  test('an idiom is an element, summarised for its preview', () {
    final element = idiomElement(_idioms[0]);
    expect(element.key, 'idiom:cut-a-covenant');
    expect(element.label, 'cut a covenant');
    expect(element.detail, 'made a covenant; made a treaty; make a treaty');
    final summary = idiomSummary(_idioms[0]);
    expect(summary.lead, 'cut a covenant');
    expect(summary.hebrew, 'כָּרַת בְּרִית');
    expect(summary.facts, contains(('Places', '3 places')));
    expect(summary.passages, ['Genesis 15:18', 'Genesis 21:27', 'Joshua 9:6']);
  });

  testWidgets('lists every idiom with its meanings and places', (tester) async {
    final requests = await _pump(tester);
    final request = requests.single;
    expect((request.query, request.book, request.byFrequency), ('', 0, false));
    expect(request.limit, greaterThan(10000));

    _deliver(request, _idioms);
    await tester.pumpAndSettle();
    expect(find.text('2 idioms · 4 places'), findsOneWidget);
    expect(find.text('cut a covenant'), findsOneWidget);
    expect(
      find.text('made a covenant; made a treaty; make a treaty'),
      findsOneWidget,
    );

    // On a phone an idiom opens on a page of its own.
    await tester.tap(find.text('one’s nose burns'));
    await tester.pumpAndSettle();
    expect(find.text('became angry'), findsOneWidget);
    expect(find.text('וַיִּחַר־אַף'), findsOneWidget);
    expect(find.text('1 place'), findsOneWidget);
  });

  testWidgets('search, book and order ask again; stale replies are ignored', (
    tester,
  ) async {
    final requests = await _pump(tester);
    _deliver(requests.single, _idioms);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('idiom-search')), 'nos');
    await tester.enterText(find.byKey(const ValueKey('idiom-search')), 'nose');
    await tester.pump(const Duration(milliseconds: 300));
    // One request for the word, once typing pauses.
    expect(requests.length, 2);
    expect(requests.last.query, 'nose');

    await tester.tap(find.text('Most used'));
    await tester.pumpAndSettle();
    expect((requests.last.query, requests.last.byFrequency), ('nose', true));

    await tester.tap(find.byKey(const ValueKey('idiom-book')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Genesis').last);
    await tester.pumpAndSettle();
    expect(requests.last.book, 1);

    // A reply to an earlier filter does not replace the list.
    _deliver(requests[1], const []);
    await tester.pumpAndSettle();
    expect(find.text('cut a covenant'), findsOneWidget);
    _deliver(requests.last, [_idioms[1]]);
    await tester.pumpAndSettle();
    expect(find.text('cut a covenant'), findsNothing);
    expect(find.text('1 idiom · 1 place'), findsOneWidget);

    _deliver(requests.last, const []);
    await tester.pumpAndSettle();
    expect(find.text('No idioms match.'), findsOneWidget);
  });

  testWidgets('a wide screen shows the idiom beside the list, and a verse '
      'opens in the reader', (tester) async {
    final navigated = <(int, int, int)>[];
    final requests = await _pump(
      tester,
      size: const Size(1200, 900),
      onNavigate: (b, c, v) => navigated.add((b, c, v)),
    );
    _deliver(requests.single, _idioms);
    await tester.pumpAndSettle();
    expect(find.text('Choose an idiom.'), findsOneWidget);

    await tester.tap(find.text('cut a covenant'));
    await tester.pumpAndSettle();
    expect(find.text('3 places'), findsOneWidget);
    expect(find.text('made a treaty'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('idiom-verse-6-9-6-3.4-false')));
    await tester.pumpAndSettle();
    expect(navigated, [(5, 9, 6)]);
    // The page has closed onto the reader.
    expect(find.text('reader'), findsOneWidget);
  });

  testWidgets('opens on the idiom a verse mark chose', (tester) async {
    final requests = await _pump(tester, initialElementId: 'ones-nose-burns');
    _deliver(requests.single, _idioms);
    await tester.pumpAndSettle();
    // On a phone, its own page over the list.
    expect(find.text('became angry'), findsOneWidget);
    expect(find.text('1 place'), findsOneWidget);
    // A later reply (a new search) does not open it again.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Most used'));
    await tester.pumpAndSettle();
    _deliver(requests.last, _idioms);
    await tester.pumpAndSettle();
    expect(find.text('1 place'), findsNothing);
  });

  testWidgets('a database without idioms says so', (tester) async {
    final requests = await _pump(tester);
    _deliver(requests.single, const []);
    await tester.pumpAndSettle();
    expect(find.textContaining('no idioms'), findsOneWidget);
  });
}
