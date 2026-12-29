import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/bible_data.dart';
import 'package:haqor/src/apologetics.dart';
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/commentary.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/outlines.dart';
import 'package:haqor/src/widgets/archaeology_page.dart';
import 'package:haqor/src/widgets/chapter_context_sheet.dart';
import 'package:haqor/src/widgets/chapter_span.dart';
import 'package:haqor/src/widgets/name_details.dart';

/// Where the sheet's probes number their requests from: whether a tab has
/// anything.
const _probes = 1 << 30;

/// The requests a tab sent for its contents, not the probes.
List<T> _fetches<T>(List<T> requests) => [
  for (final r in requests)
    if ((r as dynamic).requestId < _probes) r,
];

void main() {
  _commentaryTests();
  testWidgets('a chapter sheet holds places, people and archaeology as tabs', (
    tester,
  ) async {
    final places = <GetChapterPlaces>[];
    final people = <GetChapterPeople>[];
    final finds = <GetChapterArtifacts>[];
    final shown = <ChapterContextTab>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChapterContextSheet(
            bookIndex: 30,
            chapter: 4,
            useEnglishBookNames: true,
            initialTab: ChapterContextTab.people,
            onTabChanged: shown.add,
            sendPlacesRequest: places.add,
            sendPeopleRequest: people.add,
            sendArtifactsRequest: finds.add,
          ),
        ),
      ),
    );

    // One heading for the chapter; the tabs do not repeat it.
    expect(find.text('Ruth 4'), findsOneWidget);
    expect(find.text('People in Ruth 4'), findsNothing);
    // It opens on the tab last read, fetching only that one's, and asks of
    // each of the others only whether it has anything.
    expect(find.byType(ChapterPeopleSheet), findsOneWidget);
    expect(_fetches(people).single.book, 31);
    expect(_fetches(places), isEmpty);
    expect(_fetches(finds), isEmpty);
    expect(places.single.requestId, greaterThanOrEqualTo(_probes));
    expect(finds.single.requestId, greaterThanOrEqualTo(_probes));

    await tester.tap(find.byKey(const ValueKey('chapter-context-archaeology')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ChapterArtifactsSheet), findsOneWidget);
    expect(_fetches(finds).single.chapter, 4);
    expect(find.text('Archaeology in Ruth 4'), findsNothing);
    expect(shown, [ChapterContextTab.archaeology]);

    // Going back keeps the people already fetched.
    await tester.tap(find.byKey(const ValueKey('chapter-context-people')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(_fetches(people), hasLength(1));
    expect(shown.last, ChapterContextTab.people);
  });

  testWidgets('the sheet widens to nearby chapters and the whole book', (
    tester,
  ) async {
    final people = <GetChapterPeople>[];
    final scopes = <ChapterContextScope>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChapterContextSheet(
            // Genesis 12, of 50.
            bookIndex: 0,
            chapter: 12,
            useEnglishBookNames: true,
            initialTab: ChapterContextTab.people,
            onScopeChanged: scopes.add,
            sendPeopleRequest: people.add,
          ),
        ),
      ),
    );
    expect(find.text('Genesis 12'), findsOneWidget);
    expect((people.last.chapter, people.last.lastChapter), (12, 12));

    await tester.tap(find.text('Nearby'));
    await tester.pump();
    expect(find.text('Genesis 10–14'), findsOneWidget);
    expect((people.last.chapter, people.last.lastChapter), (10, 14));

    await tester.tap(find.text('Book'));
    await tester.pump();
    expect(find.text('Genesis'), findsOneWidget);
    expect((people.last.chapter, people.last.lastChapter), (1, 50));
    expect(scopes, [ChapterContextScope.nearby, ChapterContextScope.book]);
  });

  testWidgets('the sheet looks at an exact range of chapters', (tester) async {
    // Not pumpAndSettle: an unanswered tab's spinner never settles.
    Future<void> settle() async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    final people = <GetChapterPeople>[];
    ChapterContextRange? kept;
    Widget host({int bookIndex = 0, int chapter = 12}) => MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 340,
          child: ChapterContextSheet(
            bookIndex: bookIndex,
            chapter: chapter,
            useEnglishBookNames: true,
            initialTab: ChapterContextTab.people,
            onRangeChanged: (range) => kept = range,
            sendPlacesRequest: (_) {},
            sendArtifactsRequest: (_) {},
            sendPeopleRequest: people.add,
          ),
        ),
      ),
    );
    (int, int) asked() => (people.last.chapter, people.last.lastChapter);
    Future<void> pick(String end, int chapter) async {
      await tester.tap(find.byKey(ValueKey('chapter-range-$end')));
      await settle();
      await tester.tap(find.text('$chapter').last);
      await settle();
    }

    await tester.pumpWidget(host());
    // Cancelled, nothing changes.
    await tester.tap(find.text('Range'));
    await settle();
    await tester.tap(find.text('Cancel'));
    await settle();
    expect(asked(), (12, 12));

    await tester.tap(find.text('Range'));
    await settle();
    await pick('to', 13);
    await tester.tap(find.text('Show'));
    await settle();
    expect(find.text('Genesis 12–13'), findsOneWidget);
    expect(asked(), (12, 13));
    expect(kept, (bookIndex: 0, first: 12, last: 13));

    // It stays as the reader moves about the book.
    await tester.pumpWidget(host(chapter: 40));
    expect(find.text('Genesis 12–13'), findsOneWidget);

    // Tapped again it can be changed, one end carrying the other along.
    await tester.tap(find.text('Range'));
    await settle();
    await pick('to', 11);
    await tester.tap(find.text('Show'));
    await settle();
    expect(asked(), (11, 11));

    // Another book has its own chapters; back in this one it is as it was.
    await tester.pumpWidget(host(bookIndex: 1, chapter: 3));
    expect(find.text('Exodus 3'), findsOneWidget);
    await tester.pumpWidget(host(chapter: 40));
    expect(find.text('Genesis 11'), findsOneWidget);
    // Tapping the scope already in force leaves it.
    await tester.tap(find.text('Chapter'));
    await settle();
    await tester.tap(find.text('Chapter'));
    await settle();
    expect(asked(), (40, 40));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a one-chapter book offers no wider scope', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChapterContextSheet(
            bookIndex: kBooks.indexWhere((b) => b.chapters == 1),
            chapter: 1,
            initialTab: ChapterContextTab.people,
            sendPeopleRequest: (_) {},
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('chapter-context-scope')), findsNothing);
  });

  testWidgets('cross references come first, over the span picked', (
    tester,
  ) async {
    final spans = <(int, int)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChapterContextSheet(
            bookIndex: 0,
            chapter: 12,
            crossReferencesBuilder: (context, first, last) {
              spans.add((first, last));
              return Text('links $first–$last');
            },
          ),
        ),
      ),
    );
    expect(find.byTooltip('Cross refs'), findsOneWidget);
    expect(find.text('links 12–12'), findsOneWidget);
    await tester.tap(find.text('Nearby'));
    await tester.pump();
    expect(find.text('links 10–14'), findsOneWidget);
    expect(spans.last, (10, 14));
  });

  test('verses read by chapter across a run of chapters', () {
    List<ChapterVerseEntry> at(List<(int, int)> refs) => [
      for (final (chapter, verse) in refs)
        ChapterVerseEntry(chapter: chapter, verse: verse),
    ];
    expect(
      namedVersesLabel(at([(4, 1), (4, 2), (4, 19)]), oneChapter: true),
      'verses 1, 2, 19',
    );
    expect(
      namedVersesLabel(at([(1, 1), (1, 2), (4, 11)]), oneChapter: false),
      'verses 1:1, 2; 4:11',
    );
    expect(
      namedVersesLabel(
        at([(1, 1), (1, 2), (1, 3)]),
        oneChapter: false,
        limit: 2,
      ),
      'verses 1:1, 2 and 1 more',
    );
    expect(
      coveredVersesLabel(at([(18, 13), (18, 14), (18, 15)]), oneChapter: true),
      'Verses 13–15',
    );
    expect(
      coveredVersesLabel(
        at([(18, 36), (18, 37), (19, 1), (19, 2), (19, 9)]),
        oneChapter: false,
      ),
      'Verses 18:36–19:2 and 19:9',
    );
    expect(
      coveredVersesLabel(at([(18, 13), (18, 14)]), oneChapter: false),
      'Verses 18:13–14',
    );
  });

  testWidgets('tabs with nothing over the span are greyed out', (tester) async {
    final places = <GetChapterPlaces>[];
    OutlinesStore.instance.set(const []);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChapterContextSheet(
            bookIndex: 30,
            chapter: 4,
            useEnglishBookNames: true,
            initialTab: ChapterContextTab.people,
            sendPlacesRequest: places.add,
            sendPeopleRequest: (_) {},
            sendArtifactsRequest: (_) {},
          ),
        ),
      ),
    );
    // No outline covers Ruth; the places are not known yet.
    expect(find.byTooltip('Structure: none here'), findsOneWidget);
    expect(find.byTooltip('Places'), findsOneWidget);

    final probe = places.single;
    assignRustSignal['ChapterPlaces']!(
      ChapterPlaces(
        requestId: probe.requestId,
        book: probe.book,
        chapter: probe.chapter,
        lastChapter: probe.lastChapter,
        places: const [],
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pump();
    expect(find.byTooltip('Places: none here'), findsOneWidget);
    // Greyed out, but still there to open.
    await tester.tap(find.byKey(const ValueKey('chapter-context-places')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ChapterPlacesSheet), findsOneWidget);
  });

  testWidgets('the sheet moves between side panel layouts', (tester) async {
    // Every tab is built at no width, so the stores must already be held.
    OutlinesStore.instance.set(const []);
    ApologeticsStore.instance.set(const [], const []);
    // As the reader docks it: under a global key, with an overlay of its own
    // for its tooltips, moved whole as other panels open beside it.
    final key = GlobalKey();
    final panel = KeyedSubtree(
      key: key,
      child: Overlay.wrap(
        child: Material(
          child: ChapterContextSheet(
            bookIndex: 30,
            chapter: 4,
            initialTab: ChapterContextTab.people,
            sendPlacesRequest: (_) {},
            sendPeopleRequest: (_) {},
            sendArtifactsRequest: (_) {},
          ),
        ),
      ),
    );
    Widget host({required bool switcher, double width = 360}) => MaterialApp(
      home: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              const Expanded(child: SizedBox()),
              SizedBox(
                width: width,
                child: switcher
                    ? Column(
                        children: [
                          const SizedBox(height: 48),
                          Expanded(child: panel),
                        ],
                      )
                    : panel,
              ),
            ],
          ),
        ),
      ),
    );
    for (final (switcher, width) in [
      (false, 0.0),
      (false, 360.0),
      (true, 1.0),
      (true, 360.0),
      (true, 200.0),
      (false, 400.0),
      (true, 150.0),
    ]) {
      await tester.pumpWidget(host(switcher: switcher, width: width));
      expect(tester.takeException(), isNull, reason: "$switcher at $width");
    }
    expect(find.byTooltip('People'), findsOneWidget);
  });
}

CommentaryNoteEntry _commentaryEntry(String id, int chapter) =>
    CommentaryNoteEntry(
      id: id,
      noteJson: jsonEncode(
        CommentaryNote(
          id: id,
          anchors: [StudyPassage(bookIndex: 0, chapter: chapter, verse: 1)],
          text: 'On chapter $chapter',
          created: DateTime.fromMillisecondsSinceEpoch(1),
          updated: DateTime.fromMillisecondsSinceEpoch(1),
        ).toJson(),
      ),
    );

void _commentaryTests() {
  testWidgets('commentary is a tab over the span, greyed where there is none', (
    tester,
  ) async {
    final store = CommentaryStore(sendRequest: (_) {});
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChapterContextSheet(
            bookIndex: 0,
            chapter: 12,
            initialTab: ChapterContextTab.commentary,
            commentaryStore: store,
            commentaryBuilder: (context, first, last) => Text(
              '${store.notesInChapters(0, first, last).length} notes '
              '$first–$last',
            ),
          ),
        ),
      ),
    );
    // Not judged before Rust answers.
    expect(find.byTooltip('Commentary'), findsOneWidget);
    expect(find.text('0 notes 12–12'), findsOneWidget);

    store.receive([_commentaryEntry('a', 11)]);
    await tester.pump();
    expect(find.byTooltip('Commentary: none here'), findsOneWidget);

    await tester.tap(find.text('Nearby'));
    await tester.pump();
    expect(find.byTooltip('Commentary'), findsOneWidget);
    expect(find.text('1 notes 10–14'), findsOneWidget);
  });

  testWidgets('without a builder there is no commentary tab', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChapterContextSheet(
            bookIndex: 0,
            chapter: 12,
            initialTab: ChapterContextTab.people,
            sendPlacesRequest: (_) {},
            sendPeopleRequest: (_) {},
            sendArtifactsRequest: (_) {},
          ),
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('chapter-context-commentary')),
      findsNothing,
    );
  });

  test('a note over several chapters is listed once', () {
    final store = CommentaryStore(sendRequest: (_) {})
      ..receive([
        CommentaryNoteEntry(
          id: 'span',
          noteJson: jsonEncode(
            CommentaryNote(
              id: 'span',
              anchors: const [
                StudyPassage(bookIndex: 0, chapter: 2, verse: 1),
                StudyPassage(bookIndex: 0, chapter: 3, verse: 1),
              ],
              text: 'Both',
              created: DateTime.fromMillisecondsSinceEpoch(1),
              updated: DateTime.fromMillisecondsSinceEpoch(1),
            ).toJson(),
          ),
        ),
        _commentaryEntry('later', 5),
      ]);
    expect(store.notesInChapters(0, 1, 4).map((n) => n.id), ['span']);
    expect(store.notesInChapters(0, 1, 5).map((n) => n.id), ['span', 'later']);
    store.dispose();
  });
}
