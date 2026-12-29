import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/commentary.dart';
import 'package:haqor/src/element_hub.dart';
import 'package:haqor/src/study_workspace.dart';
import 'package:haqor/src/widgets/bible_timeline_page.dart';
import 'package:haqor/src/widgets/name_details.dart';
import 'package:haqor/src/widgets/people_page.dart';
import 'package:haqor/src/widgets/place_map.dart';
import 'package:haqor/src/widgets/place_photos.dart';
import 'package:haqor/src/widgets/word_info_sheet.dart';

/// A square of land round the Levant, and a lake in it.
final _basemap = Basemap.parse(
  '{"land":[[30,28,40,28,40,36,30,36]],"lakes":[[35.4,31.2,35.6,31.2,35.6,31.6,35.4,31.6]],'
  '"rivers":[[35.6,32.7,35.5,31.8]]}',
);

List<ChapterVerseEntry> _verses(int chapter, List<int> verses) => [
  for (final verse in verses) ChapterVerseEntry(chapter: chapter, verse: verse),
];

NameSummaryEntry _summary(
  int id,
  String name, {
  String kind = 'person',
  String description = '',
  String origin = '',
  int occurrences = 1,
  int newTestamentVerses = 0,
}) => NameSummaryEntry(
  id: id,
  key: 'k$id@Gen.1.1',
  name: name,
  kind: kind,
  description: description,
  origin: origin,
  occurrences: occurrences,
  newTestamentVerses: newTestamentVerses,
);

void _deliverEntity(
  GetNameEntity request,
  NameSummaryEntry summary, {
  List<NameLinkEntry> links = const [],
  List<PlaceLocationEntry> locations = const [],
  List<PlaceImageEntry> images = const [],
  List<ArtifactEntry> artifacts = const [],
  List<ArtifactSourceEntry> artifactSources = const [],
  List<NameVerse> verses = const [],
  List<BibleEventEntry> events = const [],
  List<NameSummaryEntry> namesakes = const [],
  List<NameOtherEntry> otherNames = const [],
  List<HaqorLexiconNameText> haqorNames = const [],
  String text = 'A king of Northern Israel\na son of Jeroboam.',
}) {
  assignRustSignal['NameEntityInfo']!(
    NameEntityInfo(
      requestId: request.requestId,
      found: true,
      summary: summary,
      category: summary.kind == 'place' ? 'Place' : 'Male',
      text: text,
      otherNames: otherNames,
      forms: [
        NameFormEntry(
          hebrew: 'זְכַרְיָהוּ',
          english: const ['Zechariah', 'Zachariah'],
          significance: 'Named',
        ),
      ],
      links: links,
      locations: locations,
      images: images,
      verses: verses,
      events: events,
      artifacts: artifacts,
      artifactSources: artifactSources,
      namesakes: namesakes,
      haqorNames: haqorNames,
    ).bincodeSerialize(),
    Uint8List(0),
  );
}

void main() {
  testWidgets('a person page shows who they are and opens their relatives', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    final verseRequests = <GetVerseTexts>[];
    final navigated = <(int, int, int)>[];
    final bookmarked = <int, StudyName>{};
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 7,
          title: 'Zechariah',
          sendRequest: requests.add,
          sendVerseTextsRequest: verseRequests.add,
          onNavigateToPassage: (book, chapter, verse) =>
              navigated.add((book, chapter, verse)),
          basemap: _basemap,
          bookmarks: NameBookmarks(
            isBookmarked: (key, id) => bookmarked.containsKey(id),
            toggle: (name) async {
              if (bookmarked.remove(name.id) != null) return false;
              bookmarked[name.id] = name;
              return true;
            },
          ),
        ),
      ),
    );
    expect(requests.single.id, 7);
    _deliverEntity(
      requests.single,
      _summary(
        7,
        'Zechariah',
        description: 'King living at the time of Divided Monarchy',
        origin: 'Israel',
        occurrences: 3,
      ),
      links: [
        NameLinkEntry(
          relation: 'father',
          flag: '',
          other: _summary(9, 'Jeroboam', description: 'King'),
        ),
      ],
      verses: [
        NameVerse(
          book: 11,
          chapter: 14,
          verse: 29,
          positions: [8],
          greekPositions: const [],
        ),
        NameVerse(
          book: 11,
          chapter: 15,
          verse: 8,
          positions: [3, 9],
          greekPositions: const [],
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(
      find.text('King living at the time of Divided Monarchy'),
      findsOneWidget,
    );
    // A short summary is shown whole, with nothing to expand.
    expect(find.text('Summary'), findsOneWidget);
    expect(find.textContaining('a son of Jeroboam.'), findsOneWidget);
    expect(find.text('Show more'), findsNothing);
    // The overview names the family in brief; the family has its tab.
    expect(
      find.textContaining('Father  Jeroboam', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Family'), findsWidgets);
    // A person has no map, and no timeline without events.
    expect(find.byType(PlaceMap), findsNothing);
    expect(find.textContaining('Timeline'), findsNothing);
    // The page bookmarks its person in the study, and unbookmarks them.
    await tester.tap(find.byTooltip('Bookmark in the study'));
    await tester.pump();
    expect(bookmarked[7]?.name, 'Zechariah');
    expect(
      bookmarked[7]?.description,
      'King living at the time of Divided Monarchy',
    );
    await tester.tap(find.byTooltip('Remove from the study'));
    await tester.pump();
    expect(bookmarked, isEmpty);
    expect(find.byTooltip('Bookmark in the study'), findsOneWidget);
    // A form of the name, on its tab, links to its word sheet.
    await tester.tap(find.text('Forms (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Zechariah, Zachariah'), findsOneWidget);
    expect(find.byTooltip('Open the word'), findsOneWidget);

    // The verses have a tab of their own.
    expect(find.byType(OccurrenceVerseRow), findsNothing);
    await tester.tap(find.text('Verses (2)'));
    await tester.pumpAndSettle();
    expect(
      find.text('Named 3 times in the Hebrew Bible · 2 verses'),
      findsOneWidget,
    );
    // The verses are listed as the Occurrences tab lists them, the name
    // marked where it stands, and their text asked for in one round-trip.
    final rows = tester
        .widgetList<OccurrenceVerseRow>(find.byType(OccurrenceVerseRow))
        .toList();
    expect(
      [for (final r in rows) r.positions],
      [
        [8],
        [3, 9],
      ],
    );
    expect(verseRequests, hasLength(1));
    // The book filter is the Occurrences tab's, counting each naming word.
    final books = tester.widget<CanonDistribution>(
      find.byType(CanonDistribution),
    );
    expect(books.countsByBook, {11: 3});
    await tester.ensureVisible(find.byType(OccurrenceVerseRow).last);
    await tester.tap(find.byType(OccurrenceVerseRow).last);
    expect(navigated, [(10, 15, 8)]);

    await tester.tap(find.widgetWithText(Tab, 'Family'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('family-tree')), findsOneWidget);
    expect(find.byKey(const ValueKey('family-person')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('family-open-9')));
    // The relative's page waits on its own reply, so it never settles.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(requests.last.id, 9);
    expect(requests.last.requestId, isNot(requests.first.requestId));
    // The tree's own fetches of the relatives' links go unanswered.
    await tester.pump(const Duration(seconds: 21));
  });

  testWidgets('the New Testament names by verse, counted apart', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 3,
          title: 'Jerusalem',
          ntSyriac: true,
          sendRequest: requests.add,
          sendVerseTextsRequest: (_) {},
        ),
      ),
    );
    _deliverEntity(
      requests.single,
      _summary(3, 'Jerusalem', kind: 'place', occurrences: 2),
      verses: [
        NameVerse(
          book: 6,
          chapter: 10,
          verse: 1,
          positions: [4, 12],
          greekPositions: const [],
        ),
        NameVerse(
          book: 40,
          chapter: 2,
          verse: 1,
          positions: const [],
          greekPositions: const [],
        ),
        NameVerse(
          book: 40,
          chapter: 2,
          verse: 3,
          positions: const [],
          greekPositions: const [],
        ),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verses (3)'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Named 2 times in the Hebrew Bible · in 2 New Testament verses',
      ),
      findsOneWidget,
    );
    // Each New Testament verse counts once, and is shown as the reader
    // shows the New Testament.
    final books = tester.widget<CanonDistribution>(
      find.byType(CanonDistribution),
    );
    expect(books.countsByBook, {6: 2, 40: 2});
    final rows = tester
        .widgetList<OccurrenceVerseRow>(find.byType(OccurrenceVerseRow))
        .toList();
    expect([for (final r in rows) r.syriac], [false, true, true]);
  });

  testWidgets(
    'set to the Greek, its NT verses are, and the switch flips them',
    (tester) async {
      final requests = <GetNameEntity>[];
      final switched = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: NameDetailsPage(
            id: 3,
            title: 'Jerusalem',
            ntGreek: true,
            onNtGreekChanged: switched.add,
            sendRequest: requests.add,
            sendVerseTextsRequest: (_) {},
          ),
        ),
      );
      _deliverEntity(
        requests.single,
        _summary(3, 'Jerusalem', kind: 'place', occurrences: 2),
        verses: [
          NameVerse(
            book: 6,
            chapter: 10,
            verse: 1,
            positions: [4, 12],
            greekPositions: const [],
          ),
          NameVerse(
            book: 40,
            chapter: 2,
            verse: 1,
            positions: const [],
            greekPositions: const [],
          ),
        ],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verses (2)'));
      await tester.pumpAndSettle();
      List<bool> greek() => [
        for (final r in tester.widgetList<OccurrenceVerseRow>(
          find.byType(OccurrenceVerseRow),
        ))
          r.greek,
      ];
      expect(greek(), [false, true]);

      await tester.tap(find.byKey(const ValueKey('nt-text-toggle')));
      await tester.pump();
      expect(switched, [false]);
      expect(greek(), [false, false]);
    },
  );

  testWidgets('its words are highlighted in the Greek, and in its English', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final requests = <GetNameEntity>[];
    final verseRequests = <GetVerseTexts>[];
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 3,
          title: 'John',
          ntGreek: true,
          sendRequest: requests.add,
          sendVerseTextsRequest: verseRequests.add,
        ),
      ),
    );
    _deliverEntity(
      requests.single,
      _summary(3, 'John', occurrences: 0),
      verses: [
        // The Peshitta's word is another than the Greek's.
        NameVerse(
          book: 66,
          chapter: 22,
          verse: 8,
          positions: const [2],
          greekPositions: const [1],
        ),
        // Glossed word by word, with no translation.
        NameVerse(
          book: 66,
          chapter: 22,
          verse: 9,
          positions: const [0],
          greekPositions: const [2],
        ),
        // Tagged in the Peshitta alone.
        NameVerse(
          book: 66,
          chapter: 22,
          verse: 10,
          positions: const [0],
          greekPositions: const [],
        ),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verses (3)'));
    await tester.pumpAndSettle();

    Future<void> deliver() async {
      final pending = List.of(verseRequests);
      verseRequests.clear();
      expect(pending, isNotEmpty);
      for (final request in pending) {
        expect(request.greek, isTrue);
        assignRustSignal['VerseTexts']!(
          VerseTexts(
            requestId: request.requestId,
            englishOnly: request.englishOnly,
            verses: [
              for (final ref in request.refs)
                VerseTextEntry(
                  book: ref.book,
                  chapter: ref.chapter,
                  verse: ref.verse,
                  // Two words tagged as one are joined by a no-break space.
                  text: request.englishOnly
                      ? 'And I John saw'
                      : ref.verse == 8
                      ? 'καὶ\u00a0ἐγὼ Ἰωάννης βλέπων'
                      : 'ὁ δὲ Ἰωάννης.',
                  glossWords: request.englishOnly
                      ? const ['the', 'and', 'Johannes']
                      : const [],
                  sourceWords: request.englishOnly
                      ? const ['ὁ', 'δὲ', 'Ἰωάννης.']
                      : const [],
                  translation: request.englishOnly && ref.verse == 8
                      ? [
                          for (final (i, text) in [
                            'And I, ',
                            'John',
                            ', saw',
                          ].indexed)
                            TranslationSpanEntry(
                              text: text,
                              supplied: false,
                              words: [
                                TranslationWordEntry(
                                  chapter: 22,
                                  verse: 8,
                                  position: i,
                                ),
                              ],
                            ),
                        ]
                      : const [],
                ),
            ],
          ).bincodeSerialize(),
          Uint8List(0),
        );
      }
      await tester.pumpAndSettle();
    }

    List<List<String>> highlighted() => [
      for (final row in find.byType(OccurrenceVerseRow).evaluate())
        [
          for (final span
              in tester
                  .widget<SelectableText>(
                    find.descendant(
                      of: find.byWidget(row.widget),
                      matching: find.byType(SelectableText),
                    ),
                  )
                  .textSpan!
                  .children!
                  .cast<TextSpan>())
            if (span.style?.backgroundColor != null) span.text!,
        ],
    ];

    await deliver();
    expect(highlighted(), [
      ['Ἰωάννης'],
      ['Ἰωάννης.'],
      <String>[],
    ]);

    await tester.tap(find.byTooltip('Show English-only verse text'));
    await tester.pumpAndSettle();
    await deliver();
    expect(highlighted(), [
      ['John'],
      ['Johannes'],
      <String>[],
    ]);
  });

  testWidgets('a long summary shows three lines until it is expanded', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 4,
          title: 'Hezekiah',
          sendRequest: requests.add,
          sendVerseTextsRequest: (_) {},
        ),
      ),
    );
    _deliverEntity(
      requests.single,
      _summary(4, 'Hezekiah'),
      text: 'One.\nTwo.\nThree.\nFour.\nFive.',
    );
    await tester.pumpAndSettle();
    final summary = find.byKey(const ValueKey('name-summary'));
    final short = tester.getSize(summary).height;
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    expect(tester.getSize(summary).height, closeTo(short * 5 / 3, 1));
    await tester.tap(find.text('Show less'));
    await tester.pumpAndSettle();
    expect(tester.getSize(summary).height, short);
  });

  testWidgets('one named only in the New Testament says so', (tester) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 4,
          title: 'Peter',
          sendRequest: requests.add,
          sendVerseTextsRequest: (_) {},
        ),
      ),
    );
    _deliverEntity(
      requests.single,
      _summary(4, 'Peter', occurrences: 0),
      verses: [
        NameVerse(
          book: 40,
          chapter: 4,
          verse: 18,
          positions: const [],
          greekPositions: const [],
        ),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verses (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Named in 1 New Testament verse'), findsOneWidget);
  });

  testWidgets('a person page shows what each of their names means', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 5,
          title: 'Israel',
          sendRequest: requests.add,
          sendVerseTextsRequest: (_) {},
        ),
      ),
    );
    HaqorLexiconNameText name(String id, String hebrew, String gloss) =>
        HaqorLexiconNameText(
          id: id,
          json: '{"id":"$id","name":"$hebrew","gloss":"$gloss"}',
          verses: const [],
          uses: 0,
          proseRoots: const [],
          roots: const [],
        );
    _deliverEntity(
      requests.single,
      _summary(5, 'Israel'),
      haqorNames: [
        name('yiceraa2eel', 'יִשְׂרָאֵל', 'God strives'),
        name('ya3eaqob', 'יַעֲקֹב', 'he follows at the heel'),
        name('yexurwwn', 'יְשֻׁרוּן', 'upright one'),
      ],
    );
    await tester.pumpAndSettle();
    // The overview sums them up, and leads to them in full on their own tab.
    await tester.tap(
      find.text(
        'The names: God strives · he follows at the heel · upright one',
      ),
    );
    await tester.pumpAndSettle();
    for (final id in ['yiceraa2eel', 'ya3eaqob', 'yexurwwn']) {
      expect(
        find.byKey(ValueKey('name-etymology-$id'), skipOffstage: false),
        findsOneWidget,
      );
    }
    expect(find.text('God strives'), findsOneWidget);
  });

  testWidgets('a page opened from a word shows what that word means', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 6,
          title: 'Balaam',
          wordName: const HaqorLexiconNameText(
            id: 'bil3aam',
            json:
                '{"id":"bil3aam","name":"בִּלְעָם","gloss":"devourer",'
                '"summary":"From the root to swallow."}',
            verses: [],
            uses: 0,
            proseRoots: [],
            roots: [],
          ),
          sendRequest: requests.add,
          sendVerseTextsRequest: (_) {},
        ),
      ),
    );
    _deliverEntity(requests.single, _summary(6, 'Balaam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Etymology'));
    await tester.pumpAndSettle();
    expect(find.text('devourer'), findsOneWidget);
    expect(
      find.textContaining('From the root to swallow.', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a place page maps its likeliest location and the others', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 3,
          sendRequest: requests.add,
          basemap: _basemap,
        ),
      ),
    );
    _deliverEntity(
      requests.single,
      _summary(3, 'Ur', kind: 'place'),
      locations: [
        PlaceLocationEntry(
          latitude: 30.96,
          longitude: 46.10,
          confidence: 703,
          kind: 'settlement',
          label: 'Tell el-Muqayyar',
          area: const [],
          line: const [],
          estimated: false,
        ),
        PlaceLocationEntry(
          latitude: 37.15,
          longitude: 38.78,
          confidence: 53,
          kind: 'settlement',
          label: 'Urfa',
          area: const [],
          line: const [],
          estimated: false,
        ),
      ],
    );
    await tester.pumpAndSettle();

    final map = tester.widget<PlaceMap>(find.byType(PlaceMap));
    expect(map.pins, hasLength(2));
    expect(map.pins.first.primary, isTrue);
    expect(map.pins.last.primary, isFalse);
    // The overview maps it; the sites are listed on their tab.
    await tester.tap(find.widgetWithText(Tab, 'Where'));
    await tester.pumpAndSettle();
    expect(find.text('Tell el-Muqayyar'), findsOneWidget);
    expect(find.text('settlement · 70% confident'), findsOneWidget);
    expect(find.text('Urfa'), findsOneWidget);

    // Each location opens in Google Maps or Google Earth.
    await tester.tap(
      find.byTooltip('Open in Google Maps or Google Earth').first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Google Maps'), findsOneWidget);
    expect(find.text('Google Earth'), findsOneWidget);
  });

  testWidgets('a place page shows photos of its sites and their Google views', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 4,
          sendRequest: requests.add,
          basemap: _basemap,
        ),
      ),
    );
    PlaceLocationEntry site(String label) => PlaceLocationEntry(
      latitude: 31.56,
      longitude: 34.85,
      confidence: 900,
      kind: 'settlement',
      label: label,
      area: const [],
      line: const [],
      estimated: false,
    );
    PlaceImageEntry image(
      int location,
      String description, {
      bool view = false,
    }) => PlaceImageEntry(
      location: location,
      view: view,
      description: description,
      pageUrl: view
          ? 'https://www.google.com/maps/@31.56,34.85,3a'
          : 'https://commons.wikimedia.org/wiki/File:Lachish.jpg',
      thumbnailUrl: view
          ? ''
          : 'https://upload.wikimedia.org/500px-Lachish.jpg',
      largeUrl: view ? '' : 'https://upload.wikimedia.org/1280px-Lachish.jpg',
      width: view ? 0 : 4000,
      height: view ? 0 : 3000,
      credit: view ? '' : 'Avi1111',
      license: view ? '' : 'CC-BY-SA-4.0',
      placeholder: const ['#80a0bc', '#4c5959'],
    );
    _deliverEntity(
      requests.single,
      _summary(4, 'Lachish', kind: 'place'),
      locations: [site('Tel Lachish'), site('Umm Lakis')],
      images: [
        image(0, 'ruins at Tel Lachish'),
        image(0, 'Google Streetview of Tel Lachish', view: true),
        image(1, 'ruins at Umm Lakis'),
      ],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(Tab, 'Where'));
    await tester.pumpAndSettle();
    // Photos only in the strip: the view is a link.
    expect(find.byType(PlacePhotoStrip), findsOneWidget);
    expect(find.text('ruins at Tel Lachish'), findsOneWidget);
    expect(find.text('ruins at Umm Lakis'), findsOneWidget);
    expect(find.text('Google Streetview of Tel Lachish'), findsNothing);

    // A photo opens large with its credit and licence.
    await tester.tap(find.text('ruins at Tel Lachish'));
    await tester.pumpAndSettle();
    expect(
      find.text('Photo: Avi1111 · CC BY-SA 4.0, via Wikimedia Commons'),
      findsOneWidget,
    );
    expect(find.text('Wikimedia Commons'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // The likeliest site has a Street View; the other does not.
    final menus = find.byTooltip('Open in Google Maps or Google Earth');
    await tester.ensureVisible(menus.first);
    await tester.pumpAndSettle();
    await tester.tap(menus.first);
    await tester.pumpAndSettle();
    expect(find.text('Street View'), findsOneWidget);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.ensureVisible(menus.last);
    await tester.pumpAndSettle();
    await tester.tap(menus.last);
    await tester.pumpAndSettle();
    expect(find.text('Google Earth'), findsOneWidget);
    expect(find.text('Street View'), findsNothing);
  });

  test('licence codes read as people write them', () {
    expect(licenseLabel('CC-BY-SA-4.0'), 'CC BY-SA 4.0');
    expect(licenseLabel('CC-BY-2.5'), 'CC BY 2.5');
    expect(licenseLabel('CC-BY-SA-3.0-IGO'), 'CC BY-SA 3.0-IGO');
    expect(licenseLabel('CC-Zero'), 'CC0');
    expect(licenseLabel('PD'), 'public domain');
    expect(licenseLabel('GFDL'), 'GFDL');
  });

  testWidgets('a person is attested by the finds naming them', (tester) async {
    final requests = <GetNameEntity>[];
    final opened = <(int, int, int)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 5,
          sendRequest: requests.add,
          useEnglishBookNames: true,
          onNavigateToPassage: (b, c, v) => opened.add((b, c, v)),
        ),
      ),
    );
    final hezekiah = _summary(5, 'Hezekiah');
    ArtifactEntry artifact(int id, String name, String how, String strength) =>
        ArtifactEntry(
          id: id,
          key: 'find-$id',
          name: name,
          otherNames: const [],
          kind: 'bulla',
          date: 'c. 710 BC',
          year: -710,
          script: 'Hebrew',
          foundSite: 'Ophel, Jerusalem',
          foundYear: 2009,
          foundPlace: _summary(0, ''),
          museum: '',
          wikipedia: '',
          wikidata: '',
          summary: 'A royal seal impression.',
          attestations: [
            ArtifactAttestationEntry(
              person: _summary(9, 'Ahaz'),
              strength: 'strong',
              how: 'Named as his father.',
              source: 's',
            ),
            ArtifactAttestationEntry(
              person: hezekiah,
              strength: strength,
              how: how,
              source: 's',
            ),
          ],
          passages: [
            ArtifactPassageEntry(
              passage: PassageSpan(
                book: 11,
                chapter: 18,
                verse: 13,
                lastChapter: 18,
                lastVerse: 16,
              ),
              strength: 'strong',
              how: 'His tribute.',
              source: 's',
            ),
          ],
        );
    _deliverEntity(
      requests.single,
      hezekiah,
      artifacts: [
        artifact(1, 'Royal bulla of Hezekiah', 'His own seal.', 'strong'),
        artifact(2, 'A lesser find', 'Perhaps him.', 'possible'),
      ],
      artifactSources: [
        ArtifactSourceEntry(id: 's', citation: 'Mykytiuk 2014', url: ''),
      ],
    );
    await tester.pumpAndSettle();

    // The overview counts the finds; they are listed on their tab.
    expect(find.text('Attested by 2 finds'), findsOneWidget);
    await tester.tap(find.text('Attested by 2 finds'));
    await tester.pumpAndSettle();
    expect(find.text('Royal bulla of Hezekiah'), findsOneWidget);
    // The row gives how it names him, not his father.
    expect(find.text('c. 710 BC · His own seal.'), findsOneWidget);
    expect(find.text('c. 710 BC · Perhaps him.'), findsOneWidget);
    expect(find.text('Possible'), findsOneWidget);

    await tester.tap(find.text('Royal bulla of Hezekiah'));
    await tester.pumpAndSettle();
    expect(find.text('A royal seal impression.'), findsOneWidget);
    expect(find.text('His own seal.\nSource: Mykytiuk 2014'), findsOneWidget);

    // A passage closes the find and the name page, and opens the reader.
    await tester.tap(find.text('2 Kings 18:13–16'));
    await tester.pumpAndSettle();
    expect(opened, [(10, 18, 13)]);
    expect(find.text('A royal seal impression.'), findsNothing);
  });

  testWidgets('a place lists the finds found there or naming it', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 6, sendRequest: requests.add)),
    );
    _deliverEntity(
      requests.single,
      _summary(6, 'Dibon', kind: 'place'),
      artifacts: [
        ArtifactEntry(
          id: 1,
          key: 'mesha-stele',
          name: 'Mesha Stele',
          otherNames: const [],
          kind: 'stele',
          date: 'c. 840 BC',
          year: -840,
          script: 'Moabite',
          foundSite: 'Dhiban',
          foundYear: 1868,
          foundPlace: _summary(6, 'Dibon', kind: 'place'),
          museum: 'Louvre, Paris',
          wikipedia: '',
          wikidata: '',
          summary: 'Mesha of Moab.',
          attestations: [
            ArtifactAttestationEntry(
              person: _summary(6, 'Dibon', kind: 'place'),
              strength: 'strong',
              how: "Named as Mesha's city.",
              source: 's',
            ),
          ],
          passages: const [],
        ),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Finds (1)'));
    await tester.pumpAndSettle();
    expect(find.text("c. 840 BC · Named as Mesha's city."), findsOneWidget);
  });

  testWidgets('a timeline tab draws and lists the events they are in', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    final timelineRequests = <GetBibleEvents>[];
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: NameDetailsPage(
          id: 5,
          useEnglishBookNames: true,
          sendRequest: requests.add,
          sendTimelineRequest: timelineRequests.add,
        ),
      ),
    );
    BibleEventEntry event(int id, String title, int year, {int years = 0}) =>
        BibleEventEntry(
          id: id,
          title: title,
          year: year,
          duration: years,
          unit: years > 0 ? 'years' : '',
          passages: [
            ThematicTarget(
              book: 2,
              chapter: 2,
              verse: 2,
              lastChapter: 2,
              lastVerse: 10,
            ),
          ],
          people: const [],
          places: const [],
          note: '',
          estimated: false,
        );
    _deliverEntity(
      requests.single,
      _summary(5, 'Moses'),
      events: [
        event(121, 'Birth of Moses', -1571),
        event(122, 'Lifetime of Moses', -1571, years: 120),
        event(126, 'Exodus from Egypt', -1491),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('Verses (2)'), findsNothing);
    await tester.tap(find.text('Timeline (3)'));
    await tester.pumpAndSettle();

    expect(find.text('3 events · 1571 BC – 1451 BC'), findsOneWidget);
    expect(find.byKey(const ValueKey('name-timeline-chart')), findsOneWidget);
    final exodus = find.byKey(const ValueKey('name-event-126'));
    expect(
      find.descendant(
        of: exodus,
        matching: find.text('1491 BC · Exodus 2:2–10'),
      ),
      findsOneWidget,
    );

    // An event opens on the Bible timeline, its details shown.
    await tester.tap(exodus);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final timeline = tester.widget<BibleTimelinePage>(
      find.byType(BibleTimelinePage),
    );
    expect(timeline.initialEventId, '126');
    assignRustSignal['BibleEvents']!(
      BibleEvents(
        requestId: timelineRequests.single.requestId,
        events: [
          event(1, 'Creation of all things', -4004),
          event(126, 'Exodus from Egypt', -1491),
        ],
        sequences: const [],
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Exodus from Egypt'),
      ),
      findsOneWidget,
    );
  });

  test('the Google links land on the position', () {
    expect(
      googleMapsUri(31.253928, 35.534184).toString(),
      'https://www.google.com/maps/search/?api=1&query=31.253928%2C35.534184',
    );
    expect(
      googleEarthUri(31.253928, 35.534184).toString(),
      'https://earth.google.com/web/@31.253928,35.534184,0a,5000d,35y,0h,45t,0r',
    );
  });

  testWidgets('a chapter map lists its places and opens them', (tester) async {
    final requests = <GetChapterPlaces>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChapterPlacesSheet(
            bookIndex: 30,
            chapter: 1,
            useEnglishBookNames: true,
            sendRequest: requests.add,
            basemap: _basemap,
          ),
        ),
      ),
    );
    // The reader counts books from 0, the signals from 1.
    expect(requests.single.book, 31);
    assignRustSignal['ChapterPlaces']!(
      ChapterPlaces(
        requestId: requests.single.requestId,
        book: 31,
        chapter: 1,
        lastChapter: 1,
        places: [
          ChapterPlaceEntry(
            place: _summary(
              5,
              'Bethlehem',
              kind: 'place',
              origin: 'Tribe of Judah',
            ),
            location: PlaceLocationEntry(
              latitude: 31.70,
              longitude: 35.21,
              confidence: 1000,
              kind: 'settlement',
              label: 'Bethlehem',
              area: const [],
              line: const [],
              estimated: false,
            ),
            verses: _verses(1, [1, 2, 19]),
          ),
        ],
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tribe of Judah · verses 1, 2, 19'), findsOneWidget);
    final map = tester.widget<PlaceMap>(find.byType(PlaceMap));
    expect(map.pins.single.label, 'Bethlehem');
    expect(map.pins.single.id, 5);
    // It opens full size, as the Bible's places filtered to the chapter's.
    expect(map.onExpand, isNotNull);
    expect(find.byTooltip('Open the full map'), findsOneWidget);
  });

  testWidgets("a chapter's people say who each is to the others", (
    tester,
  ) async {
    final requests = <GetChapterPeople>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChapterPeopleSheet(
            bookIndex: 30,
            chapter: 4,
            useEnglishBookNames: true,
            sendRequest: requests.add,
            sendPeopleRequest: (_) {},
          ),
        ),
      ),
    );
    expect(requests.single.book, 31);
    assignRustSignal['ChapterPeople']!(
      ChapterPeople(
        requestId: requests.single.requestId,
        book: 31,
        chapter: 4,
        lastChapter: 4,
        people: [
          ChapterPersonEntry(
            person: _summary(1, 'Boaz', description: 'Husband of Ruth'),
            verses: _verses(4, [1, 13]),
            relations: [
              ChapterRelationEntry(relation: 'partner', flag: '', otherId: 2),
              ChapterRelationEntry(relation: 'child', flag: '', otherId: 3),
            ],
          ),
          ChapterPersonEntry(
            person: _summary(2, 'Ruth', origin: 'Moab'),
            verses: _verses(4, [13]),
            relations: [
              ChapterRelationEntry(relation: 'partner', flag: '', otherId: 1),
            ],
          ),
          ChapterPersonEntry(
            person: _summary(3, 'Obed'),
            verses: _verses(4, [17, 21, 22]),
            relations: [
              ChapterRelationEntry(relation: 'father', flag: '', otherId: 1),
              ChapterRelationEntry(relation: 'mother', flag: '', otherId: 2),
            ],
          ),
        ],
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pumpAndSettle();

    expect(find.text('People in Ruth 4'), findsOneWidget);
    expect(
      find.text(
        'Husband of Ruth\nMarried to: Ruth · Children: Obed\nverses 1, 13',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Father: Boaz · Mother: Ruth\nverses 17, 21, 22'),
      findsOneWidget,
    );

    // They open in Bible people, filtered to the chapter's.
    await tester.tap(find.byKey(const ValueKey('chapter-people-open-all')));
    // Its spinner turns until Rust answers, so the page never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final page = tester.widget<PeoplePage>(find.byType(PeoplePage));
    expect(page.initialPassage?.label, 'Ruth 4');
    expect(page.initialPassage?.personIds, {1, 2, 3});
  });

  testWidgets('tapping a pin reports it', (tester) async {
    MapPin? tapped;
    const pin = MapPin(latitude: 31.7, longitude: 35.2, label: 'Bethlehem');
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 400,
          height: 300,
          child: PlaceMap(
            basemap: _basemap,
            pins: const [pin],
            onPinTap: (p) => tapped = p,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // A lone pin opens in the middle of the map.
    await tester.tapAt(tester.getCenter(find.byType(PlaceMap)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tapped, pin);
  });

  group('the word sheet', () {
    Future<List<GetWordOccurrences>> pumpSheet(
      WidgetTester tester, {
      WordSenseEntry? sense,
      NameSummaryEntry? name,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final infoRequests = <GetWordInfo>[];
      final occurrenceRequests = <GetWordOccurrences>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 700,
              child: WordInfoSheet(
                word: 'שָׁכַב',
                syriac: false,
                book: 11,
                chapter: 14,
                verse: 29,
                position: 0,
                sendInfoRequest: infoRequests.add,
                sendOccurrencesRequest: occurrenceRequests.add,
                sendVerseTextsRequest: (_) {},
              ),
            ),
          ),
        ),
      );
      assignRustSignal['WordInfo']!(
        WordInfo(
          requestId: infoRequests.single.requestId,
          found: true,
          word: 'שָׁכַב',
          root: 'שכב',
          gloss: 'he lay down',
          partOfSpeech: 'verb',
          vavCon: true,
          lexemes: const [],
          roots: const [],
          sense: sense,
          name: name,
          greekEquivalents: const [],
        ).bincodeSerialize(),
        Uint8List(0),
      );
      await tester.pumpAndSettle();
      return occurrenceRequests;
    }

    testWidgets('filters a word\'s occurrences by sense', (tester) async {
      final requests = await pumpSheet(
        tester,
        sense: WordSenseEntry(
          gloss: 'to lie down',
          meaning: 'be dead',
          key: 'xkb:0:dead',
        ),
      );
      expect(find.text('Haqor sense · be dead'), findsOneWidget);
      // The senses are filters, not header chips.
      expect(find.byType(FilterChip), findsNothing);

      await tester.tap(find.text('Occurrences'));
      // The tab waits on its occurrences, so it never settles.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(requests, isNotEmpty);
      assignRustSignal['WordOccurrences']!(
        WordOccurrences(
          requestId: requests.last.requestId,
          found: true,
          occurrences: const [],
          tokens: [
            for (final (verse, sense) in [(29, 'dead'), (30, 'lie')])
              Occurrence(
                book: 11,
                chapter: 14,
                verse: verse,
                position: 0,
                surface: 'שָׁכַב',
                lexeme: '',
                haqorWord: '',
                haqorLabel: '',
                sense: 'xkb:0:$sense',
                senseLabel: sense == 'dead' ? 'be dead' : 'lay down',
                parse: OccurrenceParse(
                  partOfSpeech: 'Verb',
                  stem: 'Qal',
                  stemFamily: '',
                  tense: 'Perfect',
                  person: 'Third',
                  gender: 'Masculine',
                  number: 'Singular',
                  state: '',
                ),
              ),
          ],
        ).bincodeSerialize(),
        Uint8List(0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ActionChip));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sense'));
      await tester.pumpAndSettle();
      // Each sense without the gloss they share, the one here marked.
      expect(find.text('This occurrence · xkb:0:dead'), findsOneWidget);
      await tester.tap(find.widgetWithText(CheckboxListTile, 'lay down'));
      await tester.pumpAndSettle();
      expect(find.text('Sense (1)'), findsOneWidget);
      Navigator.of(tester.element(find.text('Filter occurrences'))).pop();
      await tester.pumpAndSettle();
      // The Occurrences tab, narrowed to the one verse with that sense.
      expect(find.textContaining('1 verse'), findsWidgets);
    });

    testWidgets('counts a New Testament name by its verses', (tester) async {
      await pumpSheet(
        tester,
        name: _summary(7, 'Paul', occurrences: 0, newTestamentVerses: 182),
      );
      expect(
        find.descendant(
          of: find.byType(NameCard),
          matching: find.text('Named in 182 New Testament verses'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Named 0 times'), findsNothing);
    });

    testWidgets('names the person a word means', (tester) async {
      await pumpSheet(
        tester,
        name: _summary(
          7,
          'Zechariah',
          description: 'King living at the time of Divided Monarchy',
          occurrences: 3,
        ),
      );
      expect(find.byType(NameCard), findsOneWidget);
      expect(find.text('Zechariah'), findsOneWidget);
      expect(find.textContaining('Named 3 times'), findsOneWidget);
      expect(
        find.textContaining('King living at the time of Divided Monarchy'),
        findsOneWidget,
      );
    });
  });

  testWidgets('the commentary on a person has a tab, linked from the '
      'overview, not shown in full there', (tester) async {
    final store = CommentaryStore(sendRequest: (_) {});
    final adam = ElementRef.name(record: 'k3@Gen.1.1', name: 'Adam');
    store.receive([
      for (final i in [1, 2])
        CommentaryNoteEntry(
          id: 'c$i',
          noteJson: jsonEncode(
            CommentaryNote(
              id: 'c$i',
              anchors: const [],
              refs: [adam],
              text: 'Note on Adam $i',
              created: DateTime.fromMillisecondsSinceEpoch(1),
              updated: DateTime.fromMillisecondsSinceEpoch(1),
            ).toJson(),
          ),
        ),
    ]);
    elementHub.value = ElementHub(
      commentary: store,
      changes: store,
      useEnglishBookNames: () => true,
      open: (_) {},
      isInStudy: (_) => false,
      toggleStudy: (_) async => false,
      addCommentary: (_) async => false,
      linkCommentary: (_) async => false,
      onCommentaryAction: (_, _) {},
    );
    addTearDown(() => elementHub.value = null);
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 3, sendRequest: requests.add)),
    );
    _deliverEntity(requests.single, _summary(3, 'Adam'));
    await tester.pumpAndSettle();

    // The overview offers to add commentary and counts the notes.
    expect(find.text('Add commentary'), findsOneWidget);
    expect(find.text('Note on Adam 1'), findsNothing);
    expect(find.text('2 commentary notes'), findsOneWidget);
    await tester.tap(find.text('2 commentary notes'));
    await tester.pumpAndSettle();
    expect(find.text('Note on Adam 1'), findsOneWidget);
    expect(find.text('Note on Adam 2'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Commentary (2)'), findsOneWidget);
  });

  testWidgets('the family is drawn as a family tree: generations in rows, '
      'each opened where there is more to show', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 20, sendRequest: requests.add)),
    );
    NameLinkEntry link(String relation, int id, String name) =>
        NameLinkEntry(relation: relation, flag: '', other: _summary(id, name));
    // Each relative's links as Rust would send them, answered as asked.
    final known = <int, (String, List<NameLinkEntry>)>{
      10: (
        'Abraham',
        [
          link('father', 5, 'Terah'),
          link('sibling', 6, 'Nahor'),
          link('child', 20, 'Isaac'),
        ],
      ),
      // Sarah is Terah's daughter too (Genesis 20:12).
      11: ('Sarah', [link('father', 5, 'Terah'), link('child', 20, 'Isaac')]),
      5: ('Terah', [link('child', 10, 'Abraham'), link('child', 6, 'Nahor')]),
      30: (
        'Jacob',
        [
          link('child', 40, 'Reuben'),
          link('child', 41, 'Judah'),
          link('father', 20, 'Isaac'),
        ],
      ),
      31: ('Esau', [link('father', 20, 'Isaac')]),
      40: ('Reuben', [link('father', 30, 'Jacob')]),
      41: ('Judah', [link('father', 30, 'Jacob')]),
    };
    var answered = 1;
    Future<void> answer() async {
      await tester.pumpAndSettle();
      while (answered < requests.length) {
        final r = requests[answered++];
        final (name, links) =
            known[r.id] ?? ('Someone', const <NameLinkEntry>[]);
        _deliverEntity(r, _summary(r.id, name), links: links);
        await tester.pump();
        await tester.pumpAndSettle();
      }
    }

    _deliverEntity(
      requests.single,
      _summary(20, 'Isaac'),
      links: [
        link('mother', 11, 'Sarah'),
        link('father', 10, 'Abraham'),
        link('sibling', 12, 'Ishmael'),
        link('partner', 21, 'Rebekah'),
        link('child', 30, 'Jacob'),
        link('child', 31, 'Esau'),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Family'));
    await tester.pump();
    // No arrow until the relatives' links are known.
    expect(find.byKey(const ValueKey('family-expand-10')), findsNothing);
    await answer();
    expect(tester.takeException(), isNull);
    Rect at(int id) => tester.getRect(find.byKey(ValueKey('family-open-$id')));
    final isaac = tester.getRect(find.byKey(const ValueKey('family-person')));
    // Father and mother side by side, father first, a row above.
    expect(at(10).center.dy, at(11).center.dy);
    expect(at(10).bottom, lessThan(isaac.top));
    expect(at(10).left, lessThan(at(11).left));
    // His brother beside him, his wife on the other side.
    expect(at(12).center.dy, isaac.center.dy);
    expect(at(12).right, lessThan(isaac.left));
    expect(at(21).center.dy, isaac.center.dy);
    expect(at(21).left, greaterThan(isaac.right));
    // His sons a row below, under him and his wife.
    expect(at(30).top, greaterThan(isaac.bottom));
    expect(at(30).center.dy, at(31).center.dy);
    expect(
      (at(30).center.dx + at(31).center.dx) / 2,
      moreOrLessEquals((isaac.right + at(21).left) / 2, epsilon: 1),
    );
    // An arrow only where there is more: Esau has no children recorded.
    expect(find.byKey(const ValueKey('family-expand-10')), findsOneWidget);
    expect(find.byKey(const ValueKey('family-expand-11')), findsOneWidget);
    expect(find.byKey(const ValueKey('family-expand-30')), findsOneWidget);
    expect(find.byKey(const ValueKey('family-expand-31')), findsNothing);

    // Abraham's father above him, and his brother beside him with him, on
    // the side away from Sarah.
    await tester.tap(find.byKey(const ValueKey('family-expand-10')));
    await answer();
    expect(at(5).bottom, lessThan(at(10).top));
    expect(at(6).center.dy, at(10).center.dy);
    expect(at(6).right, lessThan(at(10).left));
    expect(
      at(5).center.dx,
      moreOrLessEquals((at(6).center.dx + at(10).center.dx) / 2, epsilon: 1),
    );
    // Opening a branch keeps Isaac where he was.
    expect(
      tester.getRect(find.byKey(const ValueKey('family-person'))).center,
      isaac.center,
    );
    // Terah's children are all drawn and he has no parents: no arrow.
    expect(find.byKey(const ValueKey('family-expand-5')), findsNothing);

    // Sarah's father is Terah too: drawn once, joined to her.
    await tester.tap(find.byKey(const ValueKey('family-expand-11')));
    await answer();
    expect(find.byKey(const ValueKey('family-open-5')), findsOneWidget);

    // Down: Jacob's children below him, his father not drawn again.
    await tester.tap(find.byKey(const ValueKey('family-expand-30')));
    await answer();
    expect(at(40).top, greaterThan(at(30).bottom));
    expect(at(40).center.dy, at(41).center.dy);
    // Siblings never overlap their cousins: Esau moved aside for Jacob's.
    expect(at(31).left, greaterThanOrEqualTo(at(41).right));
    expect(find.byKey(const ValueKey('family-person')), findsOneWidget);

    // Closed and opened again, not asked for twice.
    final asked = requests.length;
    await tester.tap(find.byKey(const ValueKey('family-expand-30')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('family-open-40')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('family-expand-30')));
    await tester.pumpAndSettle();
    expect(requests, hasLength(asked));
    expect(find.byKey(const ValueKey('family-open-40')), findsOneWidget);

    // A name opens its own page, still on the family tree, drawn round her.
    await tester.tap(find.byKey(const ValueKey('family-open-21')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(requests.last.id, 21);
    answered = requests.length;
    _deliverEntity(
      requests.last,
      _summary(21, 'Rebekah'),
      links: [link('partner', 20, 'Isaac'), link('child', 30, 'Jacob')],
    );
    await tester.pump();
    await answer();
    expect(find.byKey(const ValueKey('family-tree')), findsOneWidget);
    final tree = find.byKey(const ValueKey('family-tree'));
    expect(
      find.descendant(of: tree, matching: find.text('Rebekah')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('family-open-20')), findsOneWidget);
    // Back is Isaac's tree again.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('family-open-21')), findsOneWidget);
  });

  testWidgets('a sideways drag on a phone pans the family tree, not the '
      'tabs', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 20, sendRequest: requests.add)),
    );
    _deliverEntity(
      requests.single,
      _summary(20, 'Isaac'),
      links: [
        NameLinkEntry(
          relation: 'father',
          flag: '',
          other: _summary(10, 'Abraham'),
        ),
      ],
    );
    await tester.pumpAndSettle();
    final tabs = DefaultTabController.of(
      tester.element(find.byType(TabBarView)),
    );
    // Swiping still leads from the overview to the tree.
    expect(tabs.index, 0);
    await tester.timedDrag(
      find.byType(TabBarView),
      const Offset(-300, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    final tree = find.byKey(const ValueKey('family-tree'));
    expect(tree, findsOneWidget);
    final family = tabs.index;
    expect(family, 1);
    // His father's links, as the tree asks for them.
    for (final r in requests.skip(1).toList()) {
      _deliverEntity(r, _summary(r.id, 'Abraham'));
    }
    await tester.pumpAndSettle();

    final person = find.byKey(const ValueKey('family-person'));
    for (final dx in [-150.0, 150.0]) {
      final before = tester.getCenter(person);
      // In small steps, as a finger moves.
      await tester.timedDrag(
        tree,
        Offset(dx, 0),
        const Duration(milliseconds: 500),
      );
      await tester.pumpAndSettle();
      expect(tabs.index, family);
      expect(
        (tester.getCenter(person).dx - before.dx) * dx.sign,
        greaterThan(50),
      );
    }

    // The tab bar still leaves it.
    await tester.tap(find.widgetWithText(Tab, 'Overview'));
    await tester.pumpAndSettle();
    expect(tabs.index, 0);
    expect(tree, findsNothing);
  });

  testWidgets("a man of several wives has each one's children under her", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 10, sendRequest: requests.add)),
    );
    NameLinkEntry link(String relation, int id, String name) =>
        NameLinkEntry(relation: relation, flag: '', other: _summary(id, name));
    _deliverEntity(
      requests.single,
      _summary(10, 'Abraham'),
      links: [
        link('partner', 11, 'Sarah'),
        link('partner', 13, 'Hagar'),
        link('partner', 14, 'Keturah'),
        link('child', 15, 'Zimran'),
        link('child', 12, 'Ishmael'),
        link('child', 20, 'Isaac'),
        link('child', 16, 'Jokshan'),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Family'));
    await tester.pumpAndSettle();
    final mothers = {15: 14, 12: 13, 20: 11, 16: 14};
    for (final r in requests.skip(1).toList()) {
      _deliverEntity(
        r,
        _summary(r.id, 'Child ${r.id}'),
        links: [
          link('father', 10, 'Abraham'),
          link('mother', mothers[r.id]!, 'Mother'),
        ],
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    double x(int id) =>
        tester.getRect(find.byKey(ValueKey('family-open-$id'))).center.dx;
    // The wives in the order recorded, and the children by mother:
    // Sarah's, then Hagar's, then Keturah's two, in that order.
    expect(x(11), lessThan(x(13)));
    expect(x(13), lessThan(x(14)));
    expect(x(20), lessThan(x(12)));
    expect(x(12), lessThan(x(15)));
    expect(x(15), lessThan(x(16)));
    // Sarah's son under the line joining her to Abraham.
    final abraham = tester.getRect(find.byKey(const ValueKey('family-person')));
    expect(
      x(20),
      moreOrLessEquals(
        (abraham.right +
                tester
                    .getRect(find.byKey(const ValueKey('family-open-11')))
                    .left) /
            2,
        epsilon: 1,
      ),
    );
  });

  testWidgets('the overview lists the others of the name, told apart by what '
      'they are, each opening its own page', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 851, sendRequest: requests.add)),
    );
    _deliverEntity(
      requests.single,
      _summary(851, 'Enoch', description: 'Son of Jared, who walked with God'),
      namesakes: [
        _summary(850, 'Enoch', description: 'Son of Cain'),
        for (var i = 0; i < 6; i++)
          _summary(900 + i, 'Enoch', description: 'Another Enoch $i'),
        _summary(990, 'Enoch', kind: 'place'),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('Others named Enoch'), findsOneWidget);
    expect(find.text('Son of Cain'), findsOneWidget);
    // The first few, and the rest on asking: a place of the name among them.
    expect(find.text('Another Enoch 5'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('name-namesakes-all')));
    await tester.pumpAndSettle();
    expect(find.text('Another Enoch 5'), findsOneWidget);
    expect(find.text('A place'), findsOneWidget);
    expect(find.byKey(const ValueKey('name-namesakes-all')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('name-namesake-850')));
    // Its page opens, still waiting on its record.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(requests.last.id, 850);
  });

  test('a name is counted in each Testament that has it', () {
    expect(namedLabel(3, 0), 'Named 3 times in the Hebrew Bible');
    expect(namedLabel(0, 182), 'Named in 182 New Testament verses');
    expect(
      namedLabel(1, 2),
      'Named 1 time in the Hebrew Bible · in 2 New Testament verses',
    );
  });

  testWidgets('others of the name in the New Testament alone are counted '
      'there', (tester) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 1, sendRequest: requests.add)),
    );
    _deliverEntity(
      requests.single,
      _summary(1, 'Joseph'),
      namesakes: [
        _summary(2, 'Joseph', occurrences: 0, newTestamentVerses: 14),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('Named in 14 New Testament verses'), findsOneWidget);
    expect(find.textContaining('Named 0 times'), findsNothing);
  });

  testWidgets('the overview gives the other names one goes by, and finds '
      'under them those who bear them', (tester) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 1306, sendRequest: requests.add)),
    );
    _deliverEntity(
      requests.single,
      _summary(1306, 'Israel', description: 'Jacob, son of Isaac'),
      otherNames: [
        NameOtherEntry(
          name: 'Jacob',
          kind: 'earlier',
          note: 'his name from birth (Genesis 25:26)',
        ),
        NameOtherEntry(name: 'Jeshurun', kind: 'also', note: ''),
        NameOtherEntry(name: 'Yisrael', kind: 'spelling', note: ''),
        NameOtherEntry(
          name: 'Jeiel',
          kind: 'perhaps',
          note: 'the text does not say',
        ),
      ],
      namesakes: [_summary(1350, 'Jacob', description: 'Father of Joseph')],
    );
    await tester.pumpAndSettle();
    String line(int i) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(ValueKey('name-other-$i')),
            matching: find.byType(Text),
          ),
        )
        .textSpan!
        .toPlainText();
    expect(
      line(0),
      'Earlier named  Jacob: his name from birth (Genesis 25:26)',
    );
    expect(line(1), 'Also called  Jeshurun');
    expect(line(2), 'Also spelled  Yisrael');
    expect(line(3), 'Perhaps the same as  Jeiel: the text does not say');
    // The other Jacob, named as such since his name is not the page's.
    expect(find.text('Others of the same name'), findsOneWidget);
    expect(find.text('Jacob: Father of Joseph'), findsOneWidget);
  });

  testWidgets('one with no namesake has no list of them', (tester) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 77, sendRequest: requests.add)),
    );
    _deliverEntity(requests.single, _summary(77, 'Methuselah'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Others named'), findsNothing);
  });

  testWidgets('one recorded twice over is drawn once in the family tree', (
    tester,
  ) async {
    final requests = <GetNameEntity>[];
    await tester.pumpWidget(
      MaterialApp(home: NameDetailsPage(id: 77, sendRequest: requests.add)),
    );
    NameLinkEntry link(String relation, int id, String name) =>
        NameLinkEntry(relation: relation, flag: '', other: _summary(id, name));
    // As TIPNR had it, before Haqor amended it: Eve both Adam's sister and
    // his wife.
    _deliverEntity(
      requests.single,
      _summary(77, 'Adam'),
      links: [
        link('sibling', 889, 'Eve'),
        link('partner', 889, 'Eve'),
        link('child', 583, 'Cain'),
        link('child', 12, 'Abel'),
        link('child', 2499, 'Seth'),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Family'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('family-open-889')), findsOneWidget);
    // Beside him as his wife, to his right.
    final adam = tester.getRect(find.byKey(const ValueKey('family-person')));
    final eve = tester.getRect(find.byKey(const ValueKey('family-open-889')));
    expect(eve.left, greaterThan(adam.right));
    // The children in the order recorded.
    final xs = [
      for (final id in [583, 12, 2499])
        tester.getRect(find.byKey(ValueKey('family-open-$id'))).center.dx,
    ];
    expect(xs, orderedEquals([...xs]..sort()));
    // The children's links, fetched to know: none has children recorded,
    // so none has an arrow.
    for (final r in requests.skip(1).toList()) {
      _deliverEntity(r, _summary(r.id, 'Child'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('family-expand-583')), findsNothing);
  });
}
