import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/app_settings.dart'
    show ReaderText, adminModeChanges, setAdminModeEnabled;
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/commentary.dart';
import 'package:haqor/src/gospel_parallels.dart';
import 'package:haqor/src/passage_selection.dart';
import 'package:haqor/src/reader_page.dart';
import 'package:haqor/src/study_workspace.dart' as study;
import 'package:haqor/src/widgets/chapter_context_sheet.dart';
import 'package:haqor/src/widgets/paged_columns.dart';
import 'package:haqor/src/widgets/commentary_view.dart';
import 'package:haqor/src/widgets/cross_references_sheet.dart';
import 'package:haqor/src/widgets/event_parallels_page.dart';
import 'package:haqor/src/widgets/gospel_parallels_sheet.dart';
import 'package:haqor/src/widgets/greek_word_sheet.dart';
import 'package:haqor/src/widgets/lexicon_source.dart';
import 'package:haqor/src/widgets/syntax_sheet.dart';
import 'package:haqor/src/widgets/verse_row.dart';
import 'package:haqor/src/widgets/study_workspace_panel.dart';
import 'package:haqor/src/widgets/timeline_chart.dart' show TimelinePage;
import 'package:haqor/src/walkthrough/tabernacle_model.dart';
import 'package:haqor/src/walkthrough/walk_refs.dart';
import 'package:haqor/src/widgets/walkthrough_page.dart';
import 'package:haqor/src/widgets/word_info_sheet.dart';
import 'package:haqor/src/word_proximity.dart';

import '../syntax_tree_test.dart' show node;

/// Answers [GetChapter] requests the way the Rust side would, but only when
/// the test asks for it, so tests can observe the exact frame where a chapter
/// lands in the sliver tree.
class _FakeRust {
  /// How many verses each chapter delivered has.
  int verses = 20;

  final List<GetChapter> pending = [];
  final List<GetStudyState> studyRequests = [];
  final List<SaveStudyState> studySaves = [];
  final List<GetWordInfo> wordRequests = [];
  final List<GetWordOccurrences> occurrenceRequests = [];
  final List<GetVerseTexts> verseTextRequests = [];
  final List<GetCrossReferences> crossReferenceRequests = [];
  final List<GetQuotations> quotationRequests = [];
  final List<GetThematicReferences> thematicRequests = [];
  final List<GetVerseProphecies> prophecyRequests = [];
  final List<GetSyntaxTrees> syntaxRequests = [];
  final List<GetChapterTranslation> translationRequests = [];
  final List<GetGreekWord> greekWordRequests = [];

  /// Every chapter asked for, delivered or not.
  final List<GetChapter> chapterRequests = [];

  void onWordInfo(GetWordInfo request) => wordRequests.add(request);
  void onOccurrences(GetWordOccurrences request) =>
      occurrenceRequests.add(request);
  void onVerseTexts(GetVerseTexts request) => verseTextRequests.add(request);

  void onStudyRequest(GetStudyState request) => studyRequests.add(request);
  void onStudySave(SaveStudyState request) => studySaves.add(request);

  void onRequest(GetChapter request) {
    pending.add(request);
    chapterRequests.add(request);
  }

  /// Serialize-and-deliver every pending chapter through the same
  /// [assignRustSignal] entry point rinf uses for real signals.
  void deliverAll() {
    final requests = List<GetChapter>.of(pending);
    pending.clear();
    for (final request in requests) {
      final response = ChapterText(
        book: request.book,
        chapter: request.chapter,
        syriac: request.syriac,
        greek: request.greek,
        includeGlosses: request.includeGlosses,
        includeMorphology: request.includeMorphology,
        includeNames: request.includeNames,
        includeRoots: request.includeRoots,
        verses: [
          for (var v = 1; v <= verses; v++)
            VerseEntry(
              verse: v,
              text:
                  'ספר${request.book} פרק${request.chapter} פסוק$v '
                  'מלה מלה מלה מלה מלה מלה מלה מלה',
              glosses: const [],
              morphologies: const [],
              names: const [],
              roots: const [],
              ketivs: const [],
              crossReferenceScores: const [],
              idioms: const [],
            ),
        ],
      );
      assignRustSignal['ChapterText']!(
        response.bincodeSerialize(),
        Uint8List(0),
      );
    }
  }
}

/// The row of a verse; not a paged copy showing the part of it run on into
/// another column, which has no key.
Finder _verse(int book, int chapter, int verse) => find.byWidgetPredicate(
  (w) =>
      w is VerseRow &&
      w.key != null &&
      w.entry.text.startsWith('ספר$book פרק$chapter פסוק$verse '),
);

Finder _anyVisibleVerse(WidgetTester tester) => find.byType(VerseRow).first;

RenderPagedColumns _paged(WidgetTester tester) =>
    tester.renderObject<RenderPagedColumns>(find.byType(PagedColumns));

/// The verse the first paged column opens with, where the text runs right to
/// left: the highest in the rightmost column, or the one running on into it.
VerseEntry? _leadingVerse(WidgetTester tester) {
  final area = tester.getRect(find.byType(PagedColumns));
  final width = _paged(tester).columnWidth;
  (VerseEntry, double)? best;
  for (final element in find.byType(VerseRow).evaluate()) {
    final box = element.renderObject! as RenderBox;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (rect.center.dx < area.right - width || rect.center.dx > area.right) {
      continue;
    }
    if (best == null || rect.top < best.$2) {
      best = ((element.widget as VerseRow).entry, rect.top);
    }
  }
  return best?.$1;
}

Future<_FakeRust> _pumpReader(
  WidgetTester tester, {
  int book = 0,
  required int chapter,
  bool englishBookNames = false,
  Map<String, Object> prefs = const {},
  void Function(GetBibleEvents)? sendBibleEventsRequest,
  int verses = 20,
}) async {
  SharedPreferences.setMockInitialValues({
    'book': book,
    'chapter': chapter,
    'english_book_names': englishBookNames,
    ...prefs,
  });
  final rust = _FakeRust()..verses = verses;
  await tester.pumpWidget(
    MaterialApp(
      home: BibleReaderPage(
        sendChapterRequest: rust.onRequest,
        sendStudyStateRequest: rust.onStudyRequest,
        sendCommentaryRequest: (_) {},
        sendReadingPlanSignal: (_) {},
        sendApologeticsRequest: (_) {},
        sendOutlinesRequest: (_) {},
        saveCommentaryNote: (_) {},
        deleteCommentaryNote: (_) {},
        saveStudyState: rust.onStudySave,
        sendWordInfoRequest: rust.onWordInfo,
        sendWordOccurrencesRequest: rust.onOccurrences,
        sendVerseTextsRequest: rust.onVerseTexts,
        sendBibleEventsRequest: sendBibleEventsRequest,
        sendTranslationRequest: rust.translationRequests.add,
      ),
    ),
  );
  await tester.pump();
  rust.deliverAll();
  await tester.pump();
  return rust;
}

/// Delivers all pending chapters and asserts that the first visible verse did
/// not move on screen — the core no-jump guarantee of the reader.
Future<void> _deliverExpectingNoShift(
  WidgetTester tester,
  _FakeRust rust,
) async {
  final anchor = _anyVisibleVerse(tester);
  final entryBefore = tester.widget<VerseRow>(anchor).entry;
  final topBefore = tester.getTopLeft(anchor);
  rust.deliverAll();
  await tester.pump();
  final after = find.byWidgetPredicate(
    (w) => w is VerseRow && identical(w.entry, entryBefore),
  );
  expect(after, findsOneWidget);
  expect(tester.getTopLeft(after), topBefore);
}

void main() {
  crossReferenceDockTests();
  syntaxTests();
  translationTests();
  greekTests();
  greekToggleTests();
  compactViewMenuTests();
  readerViewTests();

  for (final enabled in [true, false]) {
    testWidgets(
      'chapter headings and phrase endpoints highlight independently ($enabled)',
      (tester) async {
        final workspace = study.StudyWorkspace(
          id: 'study',
          name: 'Study',
          highlightsEnabled: enabled,
          passages: const [
            study.StudyPassage(
              bookIndex: 0,
              chapter: 1,
              verse: 1,
              wholeChapter: true,
              colorValue: 0xff112233,
              note: 'Chapter note',
            ),
            study.StudyPassage(
              bookIndex: 0,
              chapter: 1,
              verse: 1,
              endVerse: 3,
              startWord: 2,
              endWord: 1,
              colorValue: 0xff445566,
            ),
            study.StudyPassage(
              bookIndex: 0,
              chapter: 1,
              verse: 4,
              endVerse: 5,
              colorValue: 0xff778899,
            ),
          ],
        );
        SharedPreferences.setMockInitialValues({
          'book': 0,
          'chapter': 1,
          study.studyWorkspacesKey: study.encodeStudyWorkspaces([workspace]),
          study.activeStudyWorkspaceKey: 'study',
        });
        final rust = _FakeRust();
        await tester.pumpWidget(
          MaterialApp(
            home: BibleReaderPage(
              sendChapterRequest: rust.onRequest,
              sendStudyStateRequest: rust.onStudyRequest,
              sendCommentaryRequest: (_) {},
              sendReadingPlanSignal: (_) {},
              sendApologeticsRequest: (_) {},
              sendOutlinesRequest: (_) {},
              saveCommentaryNote: (_) {},
              deleteCommentaryNote: (_) {},
              saveStudyState: rust.onStudySave,
              sendWordInfoRequest: rust.onWordInfo,
              sendWordOccurrencesRequest: rust.onOccurrences,
              sendVerseTextsRequest: rust.onVerseTexts,
            ),
          ),
        );
        await tester.pump();
        rust.deliverAll();
        await tester.pumpAndSettle();
        final heading = tester.widget<Container>(
          find.byKey(const ValueKey('chapter-heading-0-1')),
        );
        expect(
          (heading.decoration as BoxDecoration).color,
          enabled ? const Color(0xff112233).withValues(alpha: 0.55) : null,
        );
        final first = tester.widget<VerseRow>(_verse(1, 1, 1));
        final middle = tester.widget<VerseRow>(_verse(1, 1, 2));
        final last = tester.widget<VerseRow>(_verse(1, 1, 3));
        final whole = tester.widget<VerseRow>(_verse(1, 1, 4));
        expect(first.studyHighlighted, false);
        expect(middle.studyHighlighted, false);
        expect(last.studyHighlighted, false);
        expect(first.studyNote, false); // Chapter notes belong on the heading.
        expect(
          first.studyPhraseHighlightColors.keys,
          enabled ? List.generate(9, (i) => i + 2) : isEmpty,
        );
        expect(
          middle.studyPhraseHighlightColors.keys,
          enabled ? List.generate(11, (i) => i) : isEmpty,
        );
        expect(
          last.studyPhraseHighlightColors.keys,
          enabled ? [0, 1] : isEmpty,
        );
        expect(whole.studyHighlighted, enabled);
        expect(whole.studyPhraseHighlightColors, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final shown in [true, false]) {
    testWidgets('study headings stand before their verses ($shown)', (
      tester,
    ) async {
      final workspace = study.StudyWorkspace(
        id: 'study',
        name: 'Study',
        headingsEnabled: shown,
        sections: const [
          study.StudySection(
            id: 'sum',
            title: 'Creation',
            chapter: 1,
            verse: 1,
            bookIndex: 0,
            wholeChapter: true,
            note: 'Six days',
          ),
          study.StudySection(
            id: 'light',
            title: 'Light',
            chapter: 1,
            verse: 3,
            parentId: 'sum',
            note: 'Day one',
          ),
        ],
      );
      SharedPreferences.setMockInitialValues({
        'book': 0,
        'chapter': 1,
        study.studyWorkspacesKey: study.encodeStudyWorkspaces([workspace]),
        study.activeStudyWorkspaceKey: 'study',
      });
      final rust = _FakeRust();
      await tester.pumpWidget(
        MaterialApp(
          home: BibleReaderPage(
            sendChapterRequest: rust.onRequest,
            sendStudyStateRequest: rust.onStudyRequest,
            sendCommentaryRequest: (_) {},
            sendReadingPlanSignal: (_) {},
            sendApologeticsRequest: (_) {},
            sendOutlinesRequest: (_) {},
            saveCommentaryNote: (_) {},
            deleteCommentaryNote: (_) {},
            saveStudyState: rust.onStudySave,
            sendWordInfoRequest: rust.onWordInfo,
            sendWordOccurrencesRequest: rust.onOccurrences,
            sendVerseTextsRequest: rust.onVerseTexts,
          ),
        ),
      );
      await tester.pump();
      rust.deliverAll();
      await tester.pumpAndSettle();
      final summary = find.byKey(const ValueKey('study-heading-sum'));
      final light = find.byKey(const ValueKey('study-heading-light'));
      if (!shown) {
        expect(summary, findsNothing);
        expect(light, findsNothing);
        return;
      }
      expect(find.text('Six days'), findsOneWidget);
      expect(find.text('Day one'), findsOneWidget);
      final y = tester.getTopLeft;
      expect(y(summary).dy, lessThan(y(_verse(1, 1, 1)).dy));
      expect(y(light).dy, greaterThan(y(_verse(1, 1, 2)).dy));
      expect(y(light).dy, lessThan(y(_verse(1, 1, 3)).dy));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('headings are added and edited from the reader', (tester) async {
    const workspace = study.StudyWorkspace(
      id: 'study',
      name: 'Study',
      // Hidden, and shown once a heading is added from the reader.
      headingsEnabled: false,
      sections: [
        study.StudySection(
          id: 'sum',
          title: 'Creation',
          chapter: 1,
          verse: 1,
          bookIndex: 0,
          wholeChapter: true,
        ),
        study.StudySection(
          id: 'light',
          title: 'Light',
          chapter: 1,
          verse: 3,
          parentId: 'sum',
        ),
      ],
    );
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      study.studyWorkspacesKey: study.encodeStudyWorkspaces([workspace]),
      study.activeStudyWorkspaceKey: 'study',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('study-heading-light')), findsNothing);

    tester.widget<VerseRow>(_verse(1, 1, 5)).onWordMenu!(
      'מלה',
      null,
      3,
      '',
      const Offset(300, 200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add heading at 1:5'));
    await tester.pumpAndSettle();
    expect(find.text('New section heading'), findsOneWidget);
    // Beside Light by default, dividing it at verse 5.
    expect(find.byKey(const ValueKey('section-parent')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('section-title')),
      'Firmament',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    final saved = study
        .decodeStudyWorkspaces(
          (await SharedPreferences.getInstance()).getString(
            study.studyWorkspacesKey,
          ),
        )
        .single;
    expect(saved.headingsEnabled, isTrue);
    final added = saved.sections.firstWhere((s) => s.title == 'Firmament');
    expect(added.parentId, 'sum');
    expect(added.start, (chapter: 1, verse: 5));
    final heading = find.byKey(ValueKey('study-heading-${added.id}'));
    expect(
      tester.getTopLeft(heading).dy,
      lessThan(tester.getTopLeft(_verse(1, 1, 5)).dy),
    );
    expect(
      tester.getTopLeft(heading).dy,
      greaterThan(tester.getTopLeft(_verse(1, 1, 4)).dy),
    );

    // Clear any chapter-load notice lying over the heading.
    ScaffoldMessenger.of(tester.element(heading)).removeCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Firmament'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Firmament'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit heading'));
    await tester.pumpAndSettle();
    expect(find.text('Edit section heading'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('timeline events are added from a verse and marked there', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      study.studyWorkspacesKey: study.encodeStudyWorkspaces([
        const study.StudyWorkspace(id: 'study', name: 'Study'),
      ]),
      study.activeStudyWorkspaceKey: 'study',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('verse-timeline-3')), findsNothing);

    await tester.longPress(find.byKey(const ValueKey('verse-number-3')).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add timeline event here'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add timeline event here'));
    await tester.pumpAndSettle();
    // Without a timeline, one is made first.
    expect(find.text('New timeline'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('timeline-title')),
      'Creation',
    );
    await tester.tap(find.byKey(const ValueKey('timeline-scale')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Another unit, such as days').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('timeline-unit')), 'Day');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('New timeline event'), findsOneWidget);
    expect(find.text('Bereshit 1:3'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('timeline-entry-title')),
      'Light',
    );
    await tester.enterText(
      find.byKey(const ValueKey('timeline-entry-start')),
      '1',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    final saved = study
        .decodeStudyWorkspaces(
          (await SharedPreferences.getInstance()).getString(
            study.studyWorkspacesKey,
          ),
        )
        .single;
    final timeline = saved.timelines.single;
    expect(timeline.formatTime(const study.TimelineTime(1)), 'Day 1');
    final entry = saved.timelineEntries.single;
    expect(
      (entry.title, entry.start, entry.timelineId),
      ('Light', const study.TimelineTime(1), timeline.id),
    );
    expect(entry.verses.single.locationKey, '0:1:3');

    final marker = find.byKey(const ValueKey('verse-timeline-3'));
    expect(marker, findsOneWidget);
    await tester.tap(marker);
    await tester.pumpAndSettle();
    expect(find.text('Creation · Day 1'), findsOneWidget);
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    // Its timeline opens, drawn with the event picked out.
    expect(find.byType(TimelinePage), findsOneWidget);
    expect(find.byKey(ValueKey('timeline-mark-${entry.id}')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('initial load shows the requested chapter with its divider', (
    tester,
  ) async {
    final rust = await _pumpReader(tester, chapter: 5);
    expect(rust.studyRequests, hasLength(1));
    expect(_verse(1, 5, 1), findsOneWidget);
    expect(find.text('Bereshit 5'), findsNWidgets(2)); // header and tab chip
    rust.deliverAll(); // prefetched neighbours
    await tester.pump();
  });

  testWidgets('the admin tools leave the menu when admin mode is turned off', (
    tester,
  ) async {
    addTearDown(() => adminModeChanges.value = false);
    final rust = await _pumpReader(tester, chapter: 5);
    rust.deliverAll();
    await tester.pump();
    Future<bool> listed() async {
      await tester.tap(find.byTooltip('Reader options'));
      await tester.pumpAndSettle();
      final shown = find.text('Lexicon review').evaluate().isNotEmpty;
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      return shown;
    }

    expect(await listed(), isFalse);
    await setAdminModeEnabled(true);
    await tester.pump();
    expect(await listed(), isTrue);
    // Turned off again (as the settings sheet does), gone at once.
    await setAdminModeEnabled(false);
    await tester.pump();
    expect(await listed(), isFalse);
  });

  testWidgets('uses saved English book names in reader labels', (tester) async {
    final rust = await _pumpReader(tester, chapter: 5, englishBookNames: true);
    expect(find.text('Genesis'), findsOneWidget);
    expect(find.text('Genesis 5'), findsNWidgets(2)); // header and tab chip
    expect(find.text('Bereshit 5'), findsNothing);
    rust.deliverAll(); // prefetched neighbours
    await tester.pump();
  });

  testWidgets('a walk left for a verse waits on the tab bar to go back to', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => leftWalk.value = null);
    final rust = await _pumpReader(tester, chapter: 5);
    expect(find.byKey(const ValueKey('reader-walk-tab')), findsNothing);

    leftWalk.value = walkStationElement(tabernacleModel, 1);
    await tester.pump();
    final tab = find.byKey(const ValueKey('reader-walk-tab'));
    expect(tab, findsOneWidget);
    expect(
      find.descendant(of: tab, matching: find.text('The gate')),
      findsOneWidget,
    );

    await tester.tap(tab);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(WalkthroughPage), findsOneWidget);
    expect(
      tester
          .widget<WalkthroughPage>(find.byType(WalkthroughPage))
          .initialStation,
      1,
    );
    Navigator.of(tester.element(find.byType(WalkthroughPage))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byTooltip('Close walkthrough tab'));
    await tester.pump();
    expect(find.byKey(const ValueKey('reader-walk-tab')), findsNothing);
    rust.deliverAll();
    await tester.pump();
  });

  testWidgets('opens independent reader tabs and tiles them into columns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(tester, chapter: 5);

    expect(find.byTooltip('New reader tab'), findsOneWidget);
    expect(find.byType(CustomScrollView), findsOneWidget);

    await tester.tap(find.byTooltip('New reader tab'));
    await tester.pump();
    await tester.pump();
    rust.deliverAll();
    await tester.pump();

    expect(find.byType(PageView), findsOneWidget);
    expect(find.byTooltip('Tile reader tabs'), findsOneWidget);

    await tester.tap(find.byTooltip('Tile reader tabs'));
    await tester.pump();
    rust.deliverAll();
    await tester.pump();

    expect(find.byTooltip('Show reader tabs'), findsOneWidget);
    expect(find.byTooltip('Study workspace'), findsOneWidget);
    final readers = find.byType(CustomScrollView);
    expect(tester.getTopLeft(readers.at(0)).dx, 0);
    expect(tester.getTopLeft(readers.at(1)).dx, greaterThan(500));

    await tester.tap(find.byTooltip('Study workspace'));
    await tester.pump();

    final readerTile = find.byKey(const ValueKey('reader:primary'));
    final secondReaderTile = find
        .byWidgetPredicate(
          (widget) =>
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith('reader:') &&
              (widget.key! as ValueKey<String>).value != 'reader:primary',
        )
        .first;
    final studyTile = find.byKey(const ValueKey('study-word-panel'));
    expect(readerTile, findsOneWidget);
    expect(studyTile, findsOneWidget);
    expect(
      tester.getTopLeft(studyTile).dx,
      greaterThan(tester.getTopLeft(readerTile).dx),
    );

    final widthBefore = tester.getSize(readerTile).width;
    final panelWidthBefore = tester.getSize(studyTile).width;
    await tester.drag(
      find.byTooltip('Drag to resize study and word panel'),
      const Offset(60, 0),
    );
    await tester.pump();
    expect(tester.getSize(readerTile).width, greaterThan(widthBefore));
    expect(tester.getSize(studyTile).width, lessThan(panelWidthBefore));
    expect(
      tester.getSize(readerTile).width,
      tester.getSize(secondReaderTile).width,
    );
  });

  testWidgets('paged columns are offered as soon as two columns fit', (
    tester,
  ) async {
    // The default columns are about 288px: two fit 700px, though three do
    // not.
    tester.view.physicalSize = const Size(700, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(
      tester,
      chapter: 5,
      prefs: {'reader_layout_mode': 'focus', 'reader_paged_columns': true},
    );
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(700 / _paged(tester).columnWidth, 2);

    // Wider columns once the window widens, the verse being read still the
    // first in them.
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    final reading = _leadingVerse(tester);
    expect(reading, isNotNull);
    tester.view.physicalSize = const Size(760, 700);
    await tester.pumpAndSettle();
    expect(_paged(tester).columnWidth, 380);
    expect(_leadingVerse(tester), reading);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a fast fling over paged columns turns them, not the panels', (
    tester,
  ) async {
    // Narrow enough for the phone layout, where the reader is one of the
    // panels a sideways swipe otherwise moves between.
    tester.view.physicalSize = const Size(700, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(
      tester,
      chapter: 5,
      prefs: {'reader_layout_mode': 'focus', 'reader_paged_columns': true},
      verses: 6,
    );
    // Short chapters: several load before the columns are full.
    for (var k = 0; k < 10; k++) {
      rust.deliverAll();
      await tester.pump();
    }
    await tester.pumpAndSettle();
    // Read on a way first, where the flings land on gaps and headings as
    // well as text.
    for (var i = 0; i < 30; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      for (var k = 0; k < 5; k++) {
        rust.deliverAll();
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }
    final panels = tester.widget<PageView>(find.byType(PageView)).controller!;
    final panel = panels.page;

    Future<VerseEntry?> fling(double dx) async {
      await tester.flingFrom(const Offset(400, 300), Offset(dx, 0), 1500);
      await tester.pump();
      for (var k = 0; k < 5; k++) {
        rust.deliverAll();
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(panels.page, panel);
      return _leadingVerse(tester);
    }

    for (var i = 0; i < 4; i++) {
      final before = _leadingVerse(tester);
      final on = await fling(200);
      expect(on, isNot(before));
      expect(await fling(200), isNot(on));
      expect(await fling(-200), on);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('paged columns turn a column at a time and keep the verse', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(
      tester,
      chapter: 5,
      prefs: {'reader_layout_mode': 'focus'},
    );
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(find.byType(PagedColumns), findsNothing);

    await tester.tap(find.byKey(const ValueKey('reader-columns-toggle')));
    await tester.pump();
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(find.byType(PagedColumns), findsOneWidget);
    // Hebrew runs right to left: the chapter's first verse is in the
    // rightmost column, and the text fills the columns to their foot.
    final first = tester.getRect(_verse(1, 5, 1));
    expect(first.right, greaterThan(500));
    expect(1000 / _paged(tester).columnWidth, 3);
    final area = tester.getRect(find.byType(PagedColumns));
    final lowest = find
        .byType(VerseRow)
        .evaluate()
        .map((e) => tester.getRect(find.byWidget(e.widget)).bottom)
        .reduce(math.max);
    expect(lowest, greaterThan(area.bottom - 40));
    final v0 = _leadingVerse(tester);
    expect(v0!.verse, 1);

    // A flick to the right (on, for Hebrew) moves one column.
    await tester.flingFrom(const Offset(400, 300), const Offset(300, 0), 2000);
    await tester.pumpAndSettle();
    final v1 = _leadingVerse(tester);
    expect(v1!.verse, greaterThan(1));

    // The wheel turns one column a notch; so do the arrows and buttons.
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(const Offset(500, 350)));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
    await tester.pumpAndSettle();
    final v2 = _leadingVerse(tester);
    expect(v2!.verse, greaterThan(v1.verse));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(_leadingVerse(tester), v1);
    // The buttons show while the mouse is over their edge.
    Future<void> press(String key) async {
      final button = find.byKey(ValueKey(key));
      await tester.sendEventToBinding(mouse.hover(tester.getCenter(button)));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.sendEventToBinding(mouse.hover(const Offset(500, 350)));
      await tester.pumpAndSettle();
    }

    await press('reader-page-right');
    expect(_leadingVerse(tester), v0);

    // A sideways wheel or touchpad push turns a column; a touchpad's small
    // steps turn one column a swipe.
    await tester.sendEventToBinding(mouse.scroll(const Offset(-60, 0)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(_leadingVerse(tester), v1);
    await tester.sendEventToBinding(mouse.scroll(const Offset(40, 0)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(_leadingVerse(tester), v0);
    for (var i = 0; i < 30; i++) {
      await tester.sendEventToBinding(
        mouse.scroll(
          const Offset(0, 6),
          timeStamp: Duration(milliseconds: 1000 + 16 * i),
        ),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(_leadingVerse(tester), v1);
    // A touchpad's two-finger pan up reads on, one column a swipe.
    final pad = TestPointer(2, PointerDeviceKind.trackpad);
    await tester.sendEventToBinding(pad.panZoomStart(const Offset(500, 350)));
    for (var i = 1; i <= 10; i++) {
      await tester.sendEventToBinding(
        pad.panZoomUpdate(
          const Offset(500, 350),
          pan: Offset(0, -20.0 * i),
          timeStamp: Duration(milliseconds: 16 * i),
        ),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.sendEventToBinding(
      pad.panZoomEnd(timeStamp: const Duration(milliseconds: 400)),
    );
    await tester.pumpAndSettle();
    expect(_leadingVerse(tester), v2);
    await press('reader-page-right');
    await press('reader-page-right');
    expect(_leadingVerse(tester), v0);

    // Back to scrolling, at the verse the first column on screen opens with.
    await press('reader-page-left');
    expect(_leadingVerse(tester), v1);
    await tester.tap(find.byKey(const ValueKey('reader-columns-toggle')));
    await tester.pump();
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(find.byType(PagedColumns), findsNothing);
    final kept = find.byWidgetPredicate(
      (w) => w is VerseRow && w.key != null && w.entry.text == v1.text,
    );
    expect(kept, findsOneWidget);
    expect(tester.getTopLeft(kept).dy, lessThan(200));
    expect(
      tester.widget<VerseRow>(kept).isSelected,
      isFalse,
      reason: 'going back to where it was reading selects nothing',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('paged columns holding many chapters settle without reloading', (
    tester,
  ) async {
    // Short chapters on a wide screen: many fit in the columns at once, more
    // than the chapters the reader keeps, which once trimmed and reloaded
    // the ends of the window for ever.
    tester.view.physicalSize = const Size(2400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(
      tester,
      chapter: 5,
      prefs: {
        'reader_layout_mode': 'focus',
        'reader_paged_columns': true,
        'font_size': 14.0,
        'column_width': 16.0,
      },
      verses: 3,
    );
    for (var i = 0; i < 200; i++) {
      rust.deliverAll();
      await tester.pump();
    }
    final settled = rust.chapterRequests.length;
    for (var i = 0; i < 20; i++) {
      rust.deliverAll();
      await tester.pump();
    }
    expect(rust.chapterRequests.length, settled);
    // Settled: nothing left asking for another frame.
    expect(tester.binding.hasScheduledFrame, isFalse);
    // The columns are full, to the last of them.
    expect(
      find
          .byType(VerseRow)
          .evaluate()
          .map((e) => tester.getRect(find.byWidget(e.widget)).left)
          .reduce(math.min),
      lessThan(_paged(tester).columnWidth),
    );

    // Reading on through many chapters loads and drops them as it goes,
    // without moving what is on screen. On, then back again.
    for (var i = 0; i < 100; i++) {
      await tester.sendKeyEvent(
        i < 60 ? LogicalKeyboardKey.pageDown : LogicalKeyboardKey.pageUp,
      );
      await tester.pump();
      for (var j = 0; j < 4; j++) {
        final shown = _leadingVerse(tester);
        final rect = shown == null
            ? null
            : tester.getRect(
                find.byWidgetPredicate(
                  (w) =>
                      w is VerseRow &&
                      w.key != null &&
                      identical(w.entry, shown),
                ),
              );
        rust.deliverAll();
        await tester.pump();
        if (shown == null) continue;
        final kept = find.byWidgetPredicate(
          (w) => w is VerseRow && w.key != null && identical(w.entry, shown),
        );
        expect(kept, findsOneWidget, reason: 'turn $i');
        expect(tester.getRect(kept), rect, reason: 'turn $i');
      }
    }
    for (var i = 0; i < 80; i++) {
      rust.deliverAll();
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final later = rust.chapterRequests.length;
    for (var i = 0; i < 20; i++) {
      rust.deliverAll();
      await tester.pump();
    }
    expect(rust.chapterRequests.length, later);
    // Only what the columns show is built, not all that was read.
    expect(find.byType(VerseRow).evaluate().length, lessThan(400));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.text('Bereshit 5'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('paged chapters run on in the column the last one ended in', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(
      tester,
      chapter: 5,
      prefs: {'reader_layout_mode': 'focus', 'reader_paged_columns': true},
      verses: 3,
    );
    for (var i = 0; i < 60; i++) {
      rust.deliverAll();
      await tester.pump();
    }
    // Chapter 6 starts below the end of chapter 5, in the same column.
    expect(
      tester.getRect(_verse(1, 6, 1)).center.dx,
      tester.getRect(_verse(1, 5, 3)).center.dx,
    );
    expect(
      tester.getRect(_verse(1, 6, 1)).top,
      greaterThan(tester.getRect(_verse(1, 5, 3)).bottom),
    );
    // The chapter being read opens the first column, hard against its top.
    final area = tester.getRect(find.byType(PagedColumns));
    final heading = tester.getRect(
      find.byKey(const ValueKey('chapter-heading-0-5')),
    );
    expect(heading.top - area.top, lessThan(8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a paged verse runs on over the column break, as on a page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(
      tester,
      chapter: 5,
      // Narrow columns: each verse wraps over several lines.
      prefs: {
        'reader_layout_mode': 'focus',
        'reader_paged_columns': true,
        'column_width': 8.0,
      },
    );
    for (var i = 0; i < 20; i++) {
      rust.deliverAll();
      await tester.pump();
    }
    // A verse cut at a column's foot: its rest is a copy of the row at the
    // top of the next column, the two showing different lines.
    final copies = find.byWidgetPredicate(
      (w) => w is VerseRow && w.key == null,
    );
    expect(copies, findsWidgets);
    final copy = tester.widget<VerseRow>(copies.first);
    final whole = find.byWidgetPredicate(
      (w) => w is VerseRow && w.key != null && identical(w.entry, copy.entry),
    );
    expect(whole, findsOneWidget);
    final copyRect = tester.getRect(copies.first);
    final wholeRect = tester.getRect(whole);
    // Laid out the same, in the next column on (to the left, for Hebrew),
    // moved up by the lines shown before the break.
    expect(copyRect.size, wholeRect.size);
    expect(copyRect.left, lessThan(wholeRect.left));
    expect(copyRect.top, lessThan(wholeRect.top));
    // Every column but the last is full to within a line of its foot.
    final area = tester.getRect(find.byType(PagedColumns));
    final width = _paged(tester).columnWidth;
    final feet = <int, double>{};
    for (final element in find.byType(VerseRow).evaluate()) {
      final rect = tester.getRect(find.byWidget(element.widget));
      final column = ((area.right - rect.center.dx) / width).floor();
      feet[column] = math.max(feet[column] ?? 0, rect.bottom);
    }
    for (var column = 0; column < feet.length - 1; column++) {
      expect(feet[column], greaterThan(area.bottom - 40), reason: '$column');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('paged columns run the way the text shown is read', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const rtl = TextDirection.rtl;
    const ltr = TextDirection.ltr;
    for (final (book, greek, text, sideBySide, direction) in [
      (1, false, 'source', 'right', rtl),
      (1, false, 'english', 'left', ltr),
      (1, false, 'parallel', null, rtl),
      (1, false, 'parallel', 'right', ltr),
      (40, false, 'source', 'right', rtl),
      (40, false, 'parallel', 'right', ltr),
      (40, true, 'source', 'left', ltr),
      (40, true, 'parallel', 'left', ltr),
    ]) {
      final reason = '$book greek:$greek $text $sideBySide';
      final rust = await _pumpReader(
        tester,
        book: book,
        chapter: 5,
        prefs: {
          'reader_layout_mode': 'focus',
          'reader_paged_columns': true,
          'nt_greek': greek,
          'reader_text': text,
          'side_by_side_columns': ?sideBySide,
        },
      );
      rust.deliverAll();
      await tester.pumpAndSettle();
      final columns = tester.widget<PagedColumns>(find.byType(PagedColumns));
      expect(columns.textDirection, direction, reason: reason);

      // The arrow towards where the columns run on turns on.
      final next = columns.controller.starts[1];
      await tester.sendKeyEvent(
        direction == rtl
            ? LogicalKeyboardKey.arrowLeft
            : LogicalKeyboardKey.arrowRight,
      );
      await tester.pump();
      expect(columns.controller.place, next, reason: reason);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the paged column width setting sets how many columns fit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // The narrowest, 4, would be 80px at size 20: columns keep to 120px.
    // The original and the English side by side share a column as wide as
    // either alone has.
    for (final (width, columns, text) in [
      (24.0, 2, 'source'),
      (12.0, 4, 'source'),
      (4.0, 8, 'source'),
      (12.0, 4, 'parallel'),
    ]) {
      final rust = await _pumpReader(
        tester,
        chapter: 5,
        prefs: {
          'reader_layout_mode': 'focus',
          'reader_paged_columns': true,
          'column_width': width,
          'reader_text': text,
        },
      );
      rust.deliverAll();
      await tester.pumpAndSettle();
      expect(
        1000 / _paged(tester).columnWidth,
        columns,
        reason: '$text $width',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('shift mouse wheel switches a reader panel one page at a time', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(tester, chapter: 5);
    await tester.tap(find.byTooltip('New reader tab'));
    await tester.pump();
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();

    final page = tester.widget<PageView>(find.byType(PageView));
    expect(page.controller!.page, 1);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    final wheelAt = tester.getCenter(find.byType(PageView));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    expect(HardwareKeyboard.instance.isShiftPressed, isTrue);
    await tester.sendEventToBinding(mouse.hover(wheelAt));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -120)));
    await tester.pumpAndSettle();
    expect(page.controller!.page, 0);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
    await tester.pumpAndSettle();
    expect(page.controller!.page, 1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile shows a lone tab without close and swipes between tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(tester, chapter: 5);

    expect(find.byType(InputChip), findsOneWidget);
    expect(find.byTooltip('Close reader tab'), findsNothing);
    expect(find.byTooltip('Reader options'), findsOneWidget);
    expect(find.byIcon(Icons.view_column_outlined), findsNothing);
    // The library stays on the bar even on a phone; the rest is in the menu.
    expect(find.byTooltip('Library'), findsOneWidget);
    expect(find.byTooltip('Learn'), findsNothing);

    final readerPosition = tester
        .widget<CustomScrollView>(find.byType(CustomScrollView))
        .controller!
        .position;
    expect(readerPosition.axis, Axis.vertical);
    expect(
      readerPosition.maxScrollExtent - readerPosition.pixels,
      greaterThan(31),
    );
    readerPosition.jumpTo(
      (readerPosition.pixels + 1).clamp(
        readerPosition.minScrollExtent,
        readerPosition.maxScrollExtent,
      ),
    );
    readerPosition.jumpTo(
      (readerPosition.pixels + 30).clamp(
        readerPosition.minScrollExtent,
        readerPosition.maxScrollExtent,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(
      tester.getSize(find.byKey(const ValueKey('reader-workspace-bar'))).height,
      0,
    );

    readerPosition.jumpTo(
      (readerPosition.pixels - 30).clamp(
        readerPosition.minScrollExtent,
        readerPosition.maxScrollExtent,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(
      tester.getSize(find.byKey(const ValueKey('reader-workspace-bar'))).height,
      48,
    );

    await tester.tap(find.byTooltip('Reader options'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tapAt(const Offset(10, 200));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('New reader tab'));
    await tester.pump();
    await tester.pump();
    rust.deliverAll();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(InputChip), findsNWidgets(2));
    var chips = tester.widgetList<InputChip>(find.byType(InputChip)).toList();
    expect(chips[1].selected, isTrue);

    await tester.drag(find.byType(PageView), const Offset(400, 0));
    await tester.pumpAndSettle();

    chips = tester.widgetList<InputChip>(find.byType(InputChip)).toList();
    expect(chips[0].selected, isTrue);

    await tester.ensureVisible(find.byTooltip('Close reader tab').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close reader tab').last);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(InputChip), findsOneWidget);
    expect(tester.widget<InputChip>(find.byType(InputChip)).onDeleted, isNull);
  });

  testWidgets('mobile study is a swipeable page with a pinned toolbar action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(tester, chapter: 5);
    await tester.pumpAndSettle();
    // Rust's answer to the startup request, so that what follows is a later
    // update and not that answer.
    assignRustSignal['StudyState']!(
      StudyState(
        found: false,
        workspacesJson: '[]',
        activeWorkspaceId: '',
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pumpAndSettle();

    final studyButton = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Study workspace',
    );
    expect(studyButton.hitTestable(), findsOneWidget);
    expect(find.byType(StudyWorkspacePanel).hitTestable(), findsNothing);
    await tester.tap(find.byTooltip('Reader options'));
    await tester.pumpAndSettle();
    expect(find.text('Study workspace'), findsNothing);
    await tester.tapAt(const Offset(10, 400));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsNothing);
    expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, 1);
    // Start in the reader margin, outside selectable verse text.
    await tester.dragFrom(const Offset(5, 400), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, 0);
    await tester.pumpAndSettle();
    expect(find.byType(StudyWorkspacePanel), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.getSize(find.byType(StudyWorkspacePanel)).width, 360);
    expect(tester.getTopLeft(find.byType(StudyWorkspacePanel)).dy, 48);
    expect(tester.widget<IconButton>(studyButton).isSelected, isTrue);

    await tester.tap(find.text('Create workspace'));
    await tester.pumpAndSettle();
    // A study of the reader's own, or one that comes with the app.
    expect(
      find.byKey(const ValueKey('study-kind-eden-and-the-heavens')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('study-kind-new')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Mobile study');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Mobile study'), findsOneWidget);
    expect(rust.studySaves, isNotEmpty);

    // Incoming core updates must also refresh the study page while it is open.
    const passage = study.StudyPassage(bookIndex: 0, chapter: 7, verse: 1);
    const workspace = study.StudyWorkspace(
      id: 'synced',
      name: 'Synced study',
      passages: [passage],
    );
    final response = StudyState(
      found: true,
      workspacesJson: study.encodeStudyWorkspaces([workspace]),
      activeWorkspaceId: workspace.id,
    );
    assignRustSignal['StudyState']!(response.bincodeSerialize(), Uint8List(0));
    await tester.pumpAndSettle();
    expect(find.text('Synced study'), findsOneWidget);
    await tester.tap(
      find.byKey(ValueKey('passage-${passage.locationKey}')).last,
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(studyButton).isSelected, isFalse);
    expect(find.byType(StudyWorkspacePanel).hitTestable(), findsNothing);
    expect(_verse(1, 7, 1), findsOneWidget);

    await tester.tap(studyButton);
    await tester.pumpAndSettle();
    expect(find.byType(StudyWorkspacePanel), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(_verse(1, 7, 1), findsOneWidget);
    expect(tester.widget<IconButton>(studyButton).isSelected, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('study paging preserves the active reader across window sizes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_tabs': ['primary', 'two'],
      'reader_active_tab': 'two',
      'reader_session_two_book': 0,
      'reader_session_two_chapter': 7,
      'study_workspace_visible': true,
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(
      tester.widgetList<InputChip>(find.byType(InputChip)).last.selected,
      isTrue,
    );

    await tester.tap(find.byTooltip('Study workspace'));
    // Exercise the intermediate animation frames between the second reader
    // and study, so they cannot silently change the study's source reader.
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(
      tester
          .widget<StudyWorkspacePanel>(find.byType(StudyWorkspacePanel))
          .currentPassage
          .chapter,
      7,
    );
    await tester.tap(find.byTooltip('Study workspace'));
    await tester.pumpAndSettle();
    expect(
      tester.widgetList<InputChip>(find.byType(InputChip)).last.selected,
      isTrue,
    );

    for (final width in [1200.0, 500.0, 1400.0, 500.0]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpAndSettle();
      rust.deliverAll();
      await tester.pumpAndSettle();
      expect(
        tester.widgetList<InputChip>(find.byType(InputChip)).last.selected,
        isTrue,
      );
      expect(_verse(1, 7, 1).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.byTooltip('Study workspace'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    expect(find.byType(StudyWorkspacePanel), findsOneWidget);
    expect(
      tester.widgetList<InputChip>(find.byType(InputChip)).last.selected,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('active mobile word info is a swipeable page with history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(tester, chapter: 5);
    await tester.pumpAndSettle();

    // Word requests deliberately remain pending; advance page animations
    // without waiting for the inspector's loading indicator to settle.
    Future<void> finishNavigation() async {
      await tester.pump();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    double page() =>
        tester.widget<PageView>(find.byType(PageView).first).controller!.page!;
    WordInfoSheet current() =>
        tester.widget<WordInfoSheet>(find.byType(WordInfoSheet));
    expect(find.byTooltip('Word info'), findsNothing);
    tester
        .widget<VerseRow>(find.byType(VerseRow).first)
        .onWordTap('מלה', 'original gloss', 3, 'מלל');
    await finishNavigation();
    expect(page(), 2);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byTooltip('Word info').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Study workspace').hitTestable(), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('word-info-page'))).width,
      360,
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('word-info-page'))).dy,
      48,
    );
    expect(current().docked, isTrue);
    expect(current().chapter, 5);
    expect(current().position, 3);
    expect(current().readerGloss, 'original gloss');
    expect(current().initialRoot, 'מלל');

    current().onOpenWord!('יָעַד', null);
    await tester.pump();
    expect(current().word, 'יָעַד');
    expect(rust.wordRequests.last.word, 'יָעַד');
    await tester.tap(find.byTooltip('Back to previous word'));
    await tester.pump();
    expect(current().word, 'מלה');
    expect(current().position, 3);
    await tester.tap(find.byTooltip('Forward to next word'));
    await tester.pump();
    expect(current().word, 'יָעַד');

    final info = WordInfo(
      requestId: rust.wordRequests.last.requestId,
      found: true,
      word: current().word,
      root: '',
      gloss: 'appoint',
      vavCon: false,
      lexemes: const [],
      roots: const [],
      greekEquivalents: const [],
    );
    assignRustSignal['WordInfo']!(info.bincodeSerialize(), Uint8List(0));
    await tester.pump();
    await tester.pump();
    final sheet = tester.getRect(find.byType(WordInfoSheet));
    expect(
      tester.getRect(find.byTooltip('Forward to next word')).right,
      closeTo(sheet.right - 8, 1),
    );
    expect(
      tester
          .getRect(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Hide word info',
            ),
          )
          .left,
      closeTo(sheet.left + 8, 1),
    );
    expect(find.text('Lexicon'), findsOneWidget);
    // Swipe outside text selection and the inspector's own tab gestures.
    await tester.dragFrom(const Offset(5, 400), const Offset(300, 0));
    await finishNavigation();
    expect(page(), 1);
    await tester.dragFrom(const Offset(355, 400), const Offset(-300, 0));
    await finishNavigation();
    expect(page(), 2);
    expect(current().word, 'יָעַד');

    await tester.tap(find.byTooltip('Word info'));
    await finishNavigation();
    expect(page(), 1);
    await tester.tap(find.byTooltip('Word info'));
    await finishNavigation();
    expect(page(), 2);
    current().onNavigateToPassage!(0, 7, 1);
    await finishNavigation();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(page(), 1);
    expect(find.byTooltip('Word info'), findsOneWidget);
    await tester.tap(find.byTooltip('Word info'));
    await finishNavigation();
    expect(current().word, 'יָעַד');
    await tester.tap(find.byTooltip('Back to previous word'));
    await tester.pump();
    expect(current().chapter, 5);
    await tester.tap(find.byTooltip('Word info'));
    await finishNavigation();
    expect(_verse(1, 7, 1), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the system back button steps back before leaving the app', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final platformCalls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('org.haqor/app'),
      (call) async {
        platformCalls.add(call.method);
        return true;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('org.haqor/app'),
        null,
      ),
    );
    final rust = await _pumpReader(tester, chapter: 5);
    await tester.pumpAndSettle();

    Future<void> finishNavigation() async {
      await tester.pump();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await finishNavigation();
    }

    double page() =>
        tester.widget<PageView>(find.byType(PageView).first).controller!.page!;
    WordInfoSheet current() =>
        tester.widget<WordInfoSheet>(find.byType(WordInfoSheet));

    tester
        .widget<VerseRow>(find.byType(VerseRow).first)
        .onWordTap('מלה', 'original gloss', 3, 'מלל');
    await finishNavigation();
    expect(page(), 2);
    current().onOpenWord!('יָעַד', null);
    await tester.pump();

    // The word page first retraces its word history, then returns to the
    // reader.
    await back();
    expect(page(), 2);
    expect(current().word, 'מלה');
    await back();
    expect(page(), 1);

    // Another word tapped in the text is a fresh visit: back returns straight
    // to the reader without stepping through the earlier words.
    tester
        .widget<VerseRow>(find.byType(VerseRow).first)
        .onWordTap('דבר', 'word', 4, 'דבר');
    await finishNavigation();
    expect(page(), 2);
    expect(current().word, 'דבר');
    await back();
    expect(page(), 1);

    // The study page returns to the reader too.
    await tester.tap(find.byTooltip('Study workspace'));
    await finishNavigation();
    expect(page(), 0);
    await back();
    expect(page(), 1);

    // The reader retraces the passages opened since the app started.
    await tester.tap(find.byTooltip('Word info'));
    await finishNavigation();
    current().onNavigateToPassage!(0, 7, 1);
    await finishNavigation();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(page(), 1);
    expect(_verse(1, 7, 1), findsOneWidget);
    await back();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(_verse(1, 5, 1), findsOneWidget);
    expect(platformCalls, isEmpty);

    // With nowhere left to go back to, the app goes to the background,
    // still running, rather than closing.
    await back();
    expect(platformCalls, ['moveToBack']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'global mobile word page survives resizing and passage navigation',
    (tester) async {
      tester.view.physicalSize = const Size(500, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rust = await _pumpReader(tester, chapter: 5);
      await tester.tap(find.byTooltip('New reader tab'));
      await tester.pump();
      await tester.pump();
      rust.deliverAll();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(InputChip).first);
      await tester.pumpAndSettle();

      Future<void> finishNavigation() async {
        await tester.pump();
        for (var i = 0; i < 15; i++) {
          await tester.pump(const Duration(milliseconds: 20));
        }
      }

      tester
          .widget<VerseRow>(find.byType(VerseRow).first)
          .onWordTap('מלה', null, 0, '');
      await finishNavigation();
      WordInfoSheet current() =>
          tester.widget<WordInfoSheet>(find.byType(WordInfoSheet));
      expect(current().word, 'מלה');
      expect(
        tester
            .widgetList<InputChip>(find.byType(InputChip))
            .every((chip) => !chip.selected),
        isTrue,
      );

      await tester.tap(find.byTooltip('Study workspace'));
      await finishNavigation();
      await tester.tap(find.byTooltip('Word info'));
      await finishNavigation();
      expect(current().word, 'מלה');

      for (final width in [1200.0, 500.0]) {
        tester.view.physicalSize = Size(width, 800);
        await finishNavigation();
        rust.deliverAll();
        await tester.pump();
        expect(
          tester.widgetList<InputChip>(find.byType(InputChip)).first.selected,
          isTrue,
        );
        if (width < 900) {
          await tester.tap(find.byTooltip('Word info'));
          await finishNavigation();
        }
        expect(current().word, 'מלה');
        expect(tester.takeException(), isNull);
      }

      // Passage links return to the active reader while keeping word info.
      current().onNavigateToPassage!(0, 7, 1);
      await finishNavigation();
      rust.deliverAll();
      await tester.pumpAndSettle();
      expect(
        tester.widgetList<InputChip>(find.byType(InputChip)).first.selected,
        isTrue,
      );
      expect(_verse(1, 7, 1), findsOneWidget);
      expect(find.byTooltip('Word info'), findsOneWidget);
      await tester.tap(find.byTooltip('Word info'));
      await finishNavigation();
      expect(current().word, 'מלה');
      expect(current().chapter, 5);
      expect(tester.takeException(), isNull);
    },
  );

  for (final (width, tiled, layout) in [
    (500.0, false, 'automatic'),
    (1100.0, false, 'automatic'),
    (1500.0, false, 'automatic'),
    (1366.0, true, 'automatic'),
    (1100.0, false, 'focus'),
  ]) {
    testWidgets(
      'word panel is global across reader tabs ($width, $tiled, $layout)',
      (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({
          'book': 0,
          'chapter': 5,
          'reader_tabs': ['primary', 'two'],
          'reader_active_tab': 'primary',
          'reader_session_two_book': 1,
          'reader_session_two_chapter': 7,
          'reader_tabs_tiled': tiled,
          'reader_layout_mode': layout,
        });
        final rust = _FakeRust();
        await tester.pumpWidget(
          MaterialApp(
            home: BibleReaderPage(
              sendChapterRequest: rust.onRequest,
              sendStudyStateRequest: rust.onStudyRequest,
              sendCommentaryRequest: (_) {},
              sendReadingPlanSignal: (_) {},
              sendApologeticsRequest: (_) {},
              sendOutlinesRequest: (_) {},
              saveCommentaryNote: (_) {},
              deleteCommentaryNote: (_) {},
              saveStudyState: rust.onStudySave,
              sendWordInfoRequest: rust.onWordInfo,
              sendWordOccurrencesRequest: rust.onOccurrences,
              sendVerseTextsRequest: rust.onVerseTexts,
            ),
          ),
        );
        Future<void> finishNavigation() async {
          await tester.pump();
          for (var i = 0; i < 40; i++) {
            rust.deliverAll();
            await tester.pump(const Duration(milliseconds: 20));
          }
        }

        Future<void> showWordPage() async {
          if (width < 900) {
            await tester.dragFrom(
              Offset(width - 5, 400),
              Offset(-width * 0.8, 0),
            );
            await finishNavigation();
          }
        }

        WordInfoSheet current() =>
            tester.widget<WordInfoSheet>(find.byType(WordInfoSheet));
        await finishNavigation();
        tester
            .widget<VerseRow>(_verse(1, 5, 1))
            .onWordTap('מלה', 'original gloss', 3, 'מלל');
        await finishNavigation();
        final originalState = tester.state(find.byType(WordInfoSheet));

        if (width >= 900) {
          final toggle = find.byTooltip('Word info');
          for (final hide in [find.byTooltip('Hide word info'), toggle]) {
            await tester.tap(hide);
            await finishNavigation();
            expect(find.byType(WordInfoSheet), findsNothing);
            await tester.tap(toggle);
            await finishNavigation();
            expect(
              tester.state(find.byType(WordInfoSheet)),
              same(originalState),
            );
          }
        }

        // A different passage/tab must neither replace nor refetch the lookup.
        // On a phone the tab strip is narrow; drag the tab into view.
        await tester.drag(find.byType(InputChip).first, const Offset(-300, 0));
        await tester.pump();
        await tester.tap(find.byType(InputChip).last);
        await finishNavigation();
        await showWordPage();
        expect(current().word, 'מלה');
        expect(current().book, 1);
        expect(current().chapter, 5);
        expect(current().position, 3);
        expect(current().readerGloss, 'original gloss');
        expect(tester.state(find.byType(WordInfoSheet)), same(originalState));
        expect(rust.wordRequests, hasLength(1));

        // A word from another reader joins the same back/forward history.
        if (width < 900) {
          await tester.tap(find.byType(InputChip).last);
          await finishNavigation();
        }
        tester
            .widget<VerseRow>(_verse(2, 7, 1))
            .onWordTap('בָּרָא', 'second gloss', 1, 'ברא');
        await finishNavigation();
        expect(current().word, 'בָּרָא');
        expect(current().book, 2);
        await tester.tap(find.byTooltip('Back to previous word'));
        await tester.pump();
        expect(current().word, 'מלה');
        expect(current().initialRoot, 'מלל');

        // Closing the source reader leaves the global panel open, with its
        // loaded results and history intact (including after untile).
        final stateBeforeClose = tester.state(find.byType(WordInfoSheet));
        tester.widgetList<InputChip>(find.byType(InputChip)).first.onDeleted!();
        await finishNavigation();
        expect(
          tester.state(find.byType(WordInfoSheet)),
          same(stateBeforeClose),
        );
        expect(
          find.byTooltip('Forward to next word').hitTestable(),
          findsOneWidget,
        );
        expect(current().word, 'מלה');
        expect(current().chapter, 5);
        await tester.tap(find.byTooltip('Forward to next word'));
        await tester.pump();
        expect(current().word, 'בָּרָא');

        // A passage link targets the remaining active reader, without clearing
        // the word or replacing its original passage metadata.
        current().onNavigateToPassage!(2, 9, 1);
        await finishNavigation();
        expect(_verse(3, 9, 1), findsOneWidget);
        await showWordPage();
        expect(current().word, 'בָּרָא');
        expect(current().book, 2);
        expect(current().chapter, 7);
        await tester.tap(find.byTooltip('Back to previous word'));
        await tester.pump();
        expect(current().word, 'מלה');

        await tester.tap(find.byTooltip('New reader tab'));
        await finishNavigation();
        await showWordPage();
        expect(current().word, 'מלה');
        expect(current().chapter, 5);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('shows only the reader tiles that fit their minimum width', (
    tester,
  ) async {
    // Wide enough for four tiles and every workspace action beside the tabs.
    tester.view.physicalSize = const Size(1700, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_tabs': ['primary', 'two', 'three', 'four'],
      'reader_active_tab': 'primary',
      'reader_tabs_tiled': true,
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pump();

    Finder readerTiles() => find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('reader:'),
    );

    expect(readerTiles(), findsNWidgets(4));
    expect(find.byTooltip('Settings'), findsOneWidget);
    // The lookup pages are gathered in the library, each with its own icon.
    await tester.tap(find.byTooltip('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Bible people'), findsOneWidget);
    expect(find.text('Bible encyclopedia'), findsOneWidget);
    expect(find.text('Reference articles'), findsOneWidget);
    final icons = [
      for (final tile in tester.widgetList<ListTile>(
        find.descendant(
          of: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
          matching: find.byType(ListTile),
        ),
      ))
        (tile.leading! as Icon).icon,
    ];
    expect(icons, hasLength(11));
    expect(icons.toSet(), hasLength(icons.length));
    await tester.tapAt(const Offset(5, 795));
    await tester.pumpAndSettle();
    // Finding a word belongs to the workspace, not to any one reader.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('reader-workspace-bar')),
        matching: find.byKey(const ValueKey('reader-word-search')),
      ),
      findsOneWidget,
    );

    tester.view.physicalSize = const Size(900, 800);
    await tester.pump();
    expect(readerTiles(), findsNWidgets(3));
    expect(find.byKey(const ValueKey('reader:primary')), findsOneWidget);
    expect(find.byTooltip('Reader options'), findsOneWidget);
    // New tab follows the tabs, and the overflow menu stays at the far
    // right beyond the settings.
    final bar = find.byKey(const ValueKey('reader-workspace-bar'));
    double x(String tooltip) => tester
        .getCenter(find.descendant(of: bar, matching: find.byTooltip(tooltip)))
        .dx;
    expect(x('New reader tab'), lessThan(x('Find a word or verse')));
    expect(x('Settings'), lessThan(x('Reader options')));
    expect(
      tester.getTopRight(bar).dx - x('Reader options'),
      lessThanOrEqualTo(kMinInteractiveDimension),
    );
  });

  testWidgets(
    'adds overflow readers as tabs and arrows between tiled readers',
    (tester) async {
      tester.view.physicalSize = const Size(900, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'book': 0,
        'chapter': 1,
        'reader_tabs': ['primary', 'two', 'three'],
        'reader_active_tab': 'three',
        'reader_tabs_tiled': true,
      });
      final rust = _FakeRust();
      await tester.pumpWidget(
        MaterialApp(
          home: BibleReaderPage(
            sendChapterRequest: rust.onRequest,
            sendStudyStateRequest: rust.onStudyRequest,
            sendCommentaryRequest: (_) {},
            sendReadingPlanSignal: (_) {},
            sendApologeticsRequest: (_) {},
            sendOutlinesRequest: (_) {},
            saveCommentaryNote: (_) {},
            deleteCommentaryNote: (_) {},
            saveStudyState: rust.onStudySave,
            sendWordInfoRequest: rust.onWordInfo,
            sendWordOccurrencesRequest: rust.onOccurrences,
            sendVerseTextsRequest: rust.onVerseTexts,
          ),
        ),
      );
      await tester.pump();
      rust.deliverAll();
      await tester.pump();

      await tester.tap(find.byTooltip('New reader tab'));
      await tester.pump();
      rust.deliverAll();
      await tester.pump();

      expect(find.byType(InputChip), findsNWidgets(4));
      expect(find.byKey(const ValueKey('reader:primary')), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();

      final chips = tester
          .widgetList<InputChip>(find.byType(InputChip))
          .toList();
      expect(chips[2].selected, isTrue);
      // A reader already in view becomes active where it is.
      expect(find.byKey(const ValueKey('reader:primary')), findsNothing);

      // Stepping past the first tile in view brings the next one in.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(
        tester.widgetList<InputChip>(find.byType(InputChip)).first.selected,
        isTrue,
      );
      expect(find.byKey(const ValueKey('reader:primary')), findsOneWidget);
    },
  );

  testWidgets('touching a tiled reader makes the panels follow it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_session_two_book': 0,
      'reader_session_two_chapter': 5,
      'reader_tabs': ['primary', 'two'],
      'reader_active_tab': 'primary',
      'reader_tabs_tiled': true,
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
          sendQuotationsRequest: rust.quotationRequests.add,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pump();

    await tester.tap(
      find
          .descendant(
            of: find.byKey(const ValueKey('reader:primary')),
            matching: find.byKey(const ValueKey('reader-chapter-context')),
          )
          .first,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    ChapterContextSheet sheet() =>
        tester.widget<ChapterContextSheet>(find.byType(ChapterContextSheet));
    expect(sheet().chapter, 1);

    // A press in the other reader, not a tap on anything in it, is enough.
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('reader:two'))),
    );
    await gesture.cancel();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet().chapter, 5);
    expect(rust.quotationRequests.last.firstChapter, 5);
    final chips = tester.widgetList<InputChip>(find.byType(InputChip)).toList();
    expect(chips[1].selected, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('touching a tiled reader in view keeps the tiles still', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_tabs': ['primary', 'two', 'three', 'four'],
      'reader_active_tab': 'four',
      'reader_tabs_tiled': true,
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pump();
    expect(find.byKey(const ValueKey('reader:primary')), findsNothing);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('reader:two'))),
    );
    await gesture.cancel();
    await tester.pump();
    final chips = tester.widgetList<InputChip>(find.byType(InputChip)).toList();
    expect(chips[1].selected, isTrue);
    expect(find.byKey(const ValueKey('reader:primary')), findsNothing);
    expect(find.byKey(const ValueKey('reader:four')), findsOneWidget);

    // A reader out of view still brings itself in when chosen.
    await tester.tap(find.byType(InputChip).first);
    await tester.pump();
    expect(find.byKey(const ValueKey('reader:primary')), findsOneWidget);
    expect(find.byKey(const ValueKey('reader:four')), findsNothing);
  });

  for (final tiled in [false, true]) {
    testWidgets('sidebar word history shares the toolbar (tiled: $tiled)', (
      tester,
    ) async {
      tester.view.physicalSize = Size(tiled ? 1366 : 1000, 744);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'book': 0,
        'chapter': 1,
        'reader_tabs': ['primary', 'two'],
        'reader_active_tab': 'primary',
        'reader_tabs_tiled': tiled,
        'study_workspace_visible': true,
        'reader_side_panel_width': 280.0,
      });
      final rust = _FakeRust();
      await tester.pumpWidget(
        MaterialApp(
          home: BibleReaderPage(
            sendChapterRequest: rust.onRequest,
            sendStudyStateRequest: rust.onStudyRequest,
            sendCommentaryRequest: (_) {},
            sendReadingPlanSignal: (_) {},
            sendApologeticsRequest: (_) {},
            sendOutlinesRequest: (_) {},
            saveCommentaryNote: (_) {},
            deleteCommentaryNote: (_) {},
            saveStudyState: rust.onStudySave,
            sendWordInfoRequest: rust.onWordInfo,
            sendWordOccurrencesRequest: rust.onOccurrences,
            sendVerseTextsRequest: rust.onVerseTexts,
          ),
        ),
      );
      await tester.pump();
      rust.deliverAll();
      await tester.pumpAndSettle();
      tester
          .widget<VerseRow>(find.byType(VerseRow).first)
          .onWordTap('מלה', 'original gloss', 3, 'מלל');
      await tester.pump();

      WordInfoSheet current() =>
          tester.widget<WordInfoSheet>(find.byType(WordInfoSheet));
      final original = current();
      final back = find.byWidgetPredicate(
        (w) => w is IconButton && w.tooltip == 'Back to previous word',
      );
      final forward = find.byWidgetPredicate(
        (w) => w is IconButton && w.tooltip == 'Forward to next word',
      );
      final switcher = find.byKey(const ValueKey('side-panel-switcher'));
      expect(tester.widget<IconButton>(back).onPressed, isNull);
      expect(tester.widget<IconButton>(forward).onPressed, isNull);
      // Squeezed beside the word actions, the switcher keeps to one row.
      expect(tester.getSize(switcher).height, lessThan(48));
      expect(
        tester.getCenter(back).dy,
        closeTo(tester.getCenter(switcher).dy, 1),
      );
      expect(
        tester.getCenter(forward).dy,
        closeTo(tester.getCenter(switcher).dy, 1),
      );

      expect(
        tester.getCenter(back).dx,
        greaterThan(tester.getCenter(switcher).dx),
      );
      expect(
        tester.getCenter(forward).dx,
        greaterThan(tester.getCenter(back).dx),
      );

      original.onOpenWord!('יָעַד', null);
      await tester.pump();
      expect(current().word, 'יָעַד');
      expect(rust.wordRequests.last.word, 'יָעַד');
      expect(current().docked, isTrue);
      expect(current().book, isNull);
      expect(current().chapter, isNull);
      expect(current().verse, isNull);
      expect(current().position, isNull);
      expect(current().readerGloss, isNull);
      expect(current().initialRoot, isNull);
      expect(find.byType(BottomSheet), findsNothing);

      current().onOpenWord!('מוֹעֵד', null);
      await tester.pump();
      await tester.tap(back);
      await tester.pump();
      expect(current().word, 'יָעַד');
      await tester.tap(back);
      await tester.pump();
      expect(current().word, original.word);
      expect(current().book, original.book);
      expect(current().chapter, original.chapter);
      expect(current().verse, original.verse);
      expect(current().position, 3);
      expect(current().readerGloss, 'original gloss');
      expect(current().initialRoot, 'מלל');
      expect(tester.widget<IconButton>(back).onPressed, isNull);

      await tester.tap(forward);
      await tester.pump();
      expect(current().word, 'יָעַד');
      await tester.tap(forward);
      await tester.pump();
      expect(current().word, 'מוֹעֵד');
      expect(tester.widget<IconButton>(forward).onPressed, isNull);

      await tester.tap(back);
      await tester.pump();
      current().onOpenWord!('בָּרָא', null);
      await tester.pump();
      expect(current().word, 'בָּרָא');
      expect(tester.widget<IconButton>(forward).onPressed, isNull);
      await tester.tap(
        find.descendant(
          of: switcher,
          matching: find.byIcon(Icons.account_tree_outlined),
        ),
      );
      await tester.pump();
      expect(find.byType(StudyWorkspacePanel), findsOneWidget);
      expect(back, findsNothing);
      expect(forward, findsNothing);
      await tester.tap(
        find.descendant(
          of: switcher,
          matching: find.byIcon(Icons.menu_book_outlined),
        ),
      );
      await tester.pump();
      await tester.tap(back);
      await tester.pump();
      expect(current().word, 'יָעַד');
      expect(_sidePanelShown(tester, switcher), 'word');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tiled panel switches between Study and Word immediately', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 744);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_tabs': ['primary', 'two'],
      'reader_active_tab': 'primary',
      'reader_tabs_tiled': true,
      'study_workspace_visible': true,
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(find.byType(StudyWorkspacePanel), findsOneWidget);

    tester
        .widget<VerseRow>(find.byType(VerseRow).first)
        .onWordTap('מלה', null, 0, '');
    await tester.pump();
    expect(find.byType(WordInfoSheet), findsOneWidget);
    expect(find.byType(StudyWorkspacePanel), findsNothing);

    final switcher = find.byKey(const ValueKey('side-panel-switcher'));
    await tester.tap(
      find.descendant(of: switcher, matching: find.text('Study')),
    );
    await tester.pump();
    expect(find.byType(StudyWorkspacePanel), findsOneWidget);
    expect(find.byType(WordInfoSheet), findsNothing);
    expect(_sidePanelShown(tester, switcher), 'study');

    await tester.tap(
      find.descendant(of: switcher, matching: find.text('Word')),
    );
    await tester.pump();
    expect(find.byType(WordInfoSheet), findsOneWidget);
    expect(find.byType(StudyWorkspacePanel), findsNothing);
    expect(
      tester.widget<WordInfoSheet>(find.byType(WordInfoSheet)).word,
      'מלה',
    );
    expect(_sidePanelShown(tester, switcher), 'word');
    expect(tester.takeException(), isNull);
  });

  testWidgets('study edits in one reader tab are kept by the others', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const workspace = study.StudyWorkspace(id: 'study', name: 'Study');
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_tabs': ['primary', 'two'],
      'reader_active_tab': 'primary',
      'study_workspace_visible': true,
      study.studyWorkspacesKey: study.encodeStudyWorkspaces([workspace]),
      study.activeStudyWorkspaceKey: 'study',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    // One request for the workspaces, however many tabs are open.
    expect(rust.studyRequests, hasLength(1));

    Future<void> toggleHighlights() async {
      await tester.tap(find.byTooltip('Workspace options'));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .byWidgetPredicate((widget) => widget is CheckedPopupMenuItem)
            .first,
      );
      await tester.pumpAndSettle();
    }

    bool? savedHighlights() => study
        .decodeStudyWorkspaces(rust.studySaves.last.workspacesJson)
        .single
        .highlightsEnabled;

    await toggleHighlights();
    expect(savedHighlights(), isFalse);

    // The second tab starts from what the first saved, not from its own older
    // copy, so this turns them back on instead of repeating the first edit.
    await tester.tap(find.byType(InputChip).last);
    await tester.pumpAndSettle();
    await toggleHighlights();
    expect(rust.studySaves, hasLength(2));
    expect(savedHighlights(), isTrue);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the startup answer does not discard an edit made before it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const workspace = study.StudyWorkspace(id: 'study', name: 'Study');
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'study_workspace_visible': true,
      study.studyWorkspacesKey: study.encodeStudyWorkspaces([workspace]),
      study.activeStudyWorkspaceKey: 'study',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Workspace options'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate((widget) => widget is CheckedPopupMenuItem).first,
    );
    await tester.pumpAndSettle();
    expect(rust.studySaves, hasLength(1));

    // Rust answers the startup request only now, with what it held before.
    assignRustSignal['StudyState']!(
      StudyState(
        found: true,
        workspacesJson: study.encodeStudyWorkspaces([
          const study.StudyWorkspace(id: 'study', name: 'Older'),
        ]),
        activeWorkspaceId: 'study',
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Study'), findsWidgets);
    expect(find.text('Older'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    final kept = study
        .decodeStudyWorkspaces(prefs.getString(study.studyWorkspacesKey))
        .single;
    expect(kept.name, 'Study');
    expect(kept.highlightsEnabled, isFalse);

    // Later answers are applied.
    assignRustSignal['StudyState']!(
      StudyState(
        found: true,
        workspacesJson: study.encodeStudyWorkspaces([
          const study.StudyWorkspace(id: 'study', name: 'Synced'),
        ]),
        activeWorkspaceId: 'study',
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Synced'), findsWidgets);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('an unreadable answer leaves the workspaces and their backup', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const workspace = study.StudyWorkspace(id: 'study', name: 'Study');
    final saved = study.encodeStudyWorkspaces([workspace]);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'study_workspace_visible': true,
      study.studyWorkspacesKey: saved,
      study.activeStudyWorkspaceKey: 'study',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(find.text('Study'), findsWidgets);

    for (final payload in ['{not json', '', '{"id": "study"}']) {
      assignRustSignal['StudyState']!(
        StudyState(
          found: true,
          workspacesJson: payload,
          activeWorkspaceId: '',
        ).bincodeSerialize(),
        Uint8List(0),
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('Study'), findsWidgets);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(study.studyWorkspacesKey), saved);
    expect(rust.studySaves, isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the local copy moves to Rust once, however many tabs are open', (
    tester,
  ) async {
    const workspace = study.StudyWorkspace(id: 'study', name: 'Study');
    final saved = study.encodeStudyWorkspaces([workspace]);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_tabs': ['primary', 'two', 'three'],
      study.studyWorkspacesKey: saved,
      study.activeStudyWorkspaceKey: 'study',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();

    final notFound = StudyState(
      found: false,
      workspacesJson: '[]',
      activeWorkspaceId: '',
    ).bincodeSerialize();
    assignRustSignal['StudyState']!(notFound, Uint8List(0));
    await tester.pumpAndSettle();
    expect(rust.studySaves, hasLength(1));
    expect(rust.studySaves.single.workspacesJson, saved);
    assignRustSignal['StudyState']!(notFound, Uint8List(0));
    await tester.pumpAndSettle();
    expect(rust.studySaves, hasLength(1));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('tiled study reordering updates visible rows immediately', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 744);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const workspace = study.StudyWorkspace(
      id: 'study',
      name: 'Study',
      groups: [
        study.StudyGroup(id: 'first', name: 'First group', order: 0),
        study.StudyGroup(id: 'second', name: 'Second group', order: 1),
      ],
    );
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_tabs': ['primary', 'two'],
      'reader_active_tab': 'primary',
      'reader_tabs_tiled': true,
      'study_workspace_visible': true,
      study.studyWorkspacesKey: study.encodeStudyWorkspaces([workspace]),
      study.activeStudyWorkspaceKey: 'study',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('study-word-panel')), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('First group')).dy,
      lessThan(tester.getTopLeft(find.text('Second group')).dy),
    );

    Future<void> dragSecondOntoFirst() async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('drag-group-second'))),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump();
      await gesture.moveTo(
        tester.getCenter(find.byKey(const ValueKey('drag-group-first'))),
      );
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await dragSecondOntoFirst();
    final prefs = await SharedPreferences.getInstance();
    expect(rust.studySaves, hasLength(1));
    expect(rust.studySaves.single.activeWorkspaceId, 'study');
    expect(
      rust.studySaves.single.workspacesJson,
      prefs.getString(study.studyWorkspacesKey),
    );
    expect(
      study
          .decodeStudyWorkspaces(prefs.getString(study.studyWorkspacesKey))
          .single
          .childGroups(null)
          .map((group) => group.id),
      ['second', 'first'],
    );
    expect(
      tester.getTopLeft(find.text('Second group')).dy,
      lessThan(tester.getTopLeft(find.text('First group')).dy),
    );

    // A second drag uses the refreshed outline, without reopening the panel.
    await dragSecondOntoFirst();
    expect(
      tester.getTopLeft(find.text('First group')).dy,
      lessThan(tester.getTopLeft(find.text('Second group')).dy),
    );
    expect(
      study
          .decodeStudyWorkspaces(prefs.getString(study.studyWorkspacesKey))
          .single
          .childGroups(null)
          .map((group) => group.id),
      ['first', 'second'],
    );
    // Drain the sync debounce only after verifying the immediate visual updates.
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('resizes and persists the reader side panel', (tester) async {
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_layout_mode': 'split',
      'study_workspace_visible': true,
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pump();

    final handle = find.byTooltip('Drag to resize side panel');
    expect(handle, findsOneWidget);
    await tester.drag(handle, const Offset(-80, 0));
    await tester.pump();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('reader_side_panel_width'), greaterThan(400));
  });

  testWidgets('prepending the previous chapter does not shift content', (
    tester,
  ) async {
    final rust = await _pumpReader(tester, chapter: 5);
    // Neighbour prefetches (4 and 6) are pending. A first scroll tick asks
    // for the previous chapter; hold the response, then deliver it and
    // require the visible verse to stay exactly where it was.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -40));
    await tester.pump();
    await _deliverExpectingNoShift(tester, rust);

    // The prepended chapter is really there: scrolling up reveals chapter 4.
    for (var i = 0; i < 30 && _verse(1, 4, 20).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pump();
      rust.deliverAll();
      await tester.pump();
    }
    expect(_verse(1, 4, 20), findsOneWidget);
    expect(
      tester.getTopLeft(_verse(1, 4, 19)).dy,
      lessThan(tester.getTopLeft(_verse(1, 4, 20)).dy),
      reason: 'the previous chapter should still read from verse 1 onward',
    );
  });

  testWidgets('a lexicon correction drops the cached chapters too', (
    tester,
  ) async {
    final rust = await _pumpReader(tester, chapter: 5);
    final before = <int>{};
    for (var i = 0; i < 5 && rust.pending.isNotEmpty; i++) {
      before.addAll(rust.pending.map((r) => r.chapter));
      rust.deliverAll();
      await tester.pump();
    }
    // The furthest chapter was only prefetched, so it is cached, not shown.
    final furthest = before.reduce(math.max);

    assignRustSignal['LexiconEntryOverrideStatus']!(
      LexiconEntryOverrideStatus(
        surface: 'מלה',
        success: true,
        message: '',
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pump();
    final after = <int>{};
    for (var i = 0; i < 40 && !after.contains(furthest); i++) {
      after.addAll(rust.pending.map((r) => r.chapter));
      rust.deliverAll();
      await tester.pump();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pump();
    }
    expect(after, contains(furthest), reason: 'asked for again, not cached');
  });

  testWidgets('a chapter in flight during a lexicon correction is not cached', (
    tester,
  ) async {
    final rust = await _pumpReader(tester, chapter: 5);
    // The neighbours' requests are still out when the correction lands.
    final inFlight = rust.pending.map((r) => r.chapter).toSet();
    expect(inFlight, isNotEmpty);

    assignRustSignal['LexiconEntryOverrideStatus']!(
      LexiconEntryOverrideStatus(
        surface: 'מלה',
        success: true,
        message: '',
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pump();
    // Their replies may hold the old gloss. Reading on must ask again for
    // each of them rather than find it in the cache.
    final after = <int>{};
    for (var i = 0; i < 40 && !after.containsAll(inFlight); i++) {
      rust.deliverAll();
      await tester.pump();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pump();
      after.addAll(rust.pending.map((r) => r.chapter));
    }
    expect(after, containsAll(inFlight));
  });

  testWidgets('workspaces from Rust with a highlighted root ask for roots', (
    tester,
  ) async {
    final rust = await _pumpReader(tester, chapter: 1);
    for (var i = 0; i < 5 && rust.pending.isNotEmpty; i++) {
      rust.deliverAll();
      await tester.pump();
    }
    expect(rust.pending, isEmpty);

    assignRustSignal['StudyState']!(
      StudyState(
        found: true,
        workspacesJson: study.encodeStudyWorkspaces([
          const study.StudyWorkspace(
            id: 'study',
            name: 'Synced',
            words: [study.StudyWord(root: 'אמר', surface: 'אמר')],
          ),
        ]),
        activeWorkspaceId: 'study',
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pumpAndSettle();
    expect(
      rust.pending.where((r) => r.chapter == 1 && r.includeRoots),
      isNotEmpty,
    );

    // The chapter's verses now come with roots, so a further answer that
    // changes nothing about the request does not ask again.
    for (var i = 0; i < 5 && rust.pending.isNotEmpty; i++) {
      rust.deliverAll();
      await tester.pump();
    }
    assignRustSignal['StudyState']!(
      StudyState(
        found: true,
        workspacesJson: study.encodeStudyWorkspaces([
          const study.StudyWorkspace(
            id: 'study',
            name: 'Synced again',
            words: [study.StudyWord(root: 'אמר', surface: 'אמר')],
          ),
        ]),
        activeWorkspaceId: 'study',
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pumpAndSettle();
    expect(rust.pending, isEmpty);
  });

  testWidgets(
    'a chapter reply after the timeout is shown in place of the error',
    (tester) async {
      SharedPreferences.setMockInitialValues({'book': 0, 'chapter': 1});
      final rust = _FakeRust();
      await tester.pumpWidget(
        MaterialApp(
          home: BibleReaderPage(
            sendChapterRequest: rust.onRequest,
            sendStudyStateRequest: rust.onStudyRequest,
            sendCommentaryRequest: (_) {},
            sendReadingPlanSignal: (_) {},
            sendApologeticsRequest: (_) {},
            sendOutlinesRequest: (_) {},
            saveCommentaryNote: (_) {},
            deleteCommentaryNote: (_) {},
            saveStudyState: rust.onStudySave,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 11));
      expect(find.text('Could not load this chapter.'), findsOneWidget);
      expect(_verse(1, 1, 1), findsNothing);

      rust.deliverAll();
      await tester.pump();
      await tester.pump();
      expect(_verse(1, 1, 1), findsOneWidget);
      expect(find.text('Could not load this chapter.'), findsNothing);
    },
  );

  testWidgets(
    'opening at a late verse scrolls to it with a next chapter loaded',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'book': 0,
        'chapter': 5,
        'verse': 18,
      });
      final rust = _FakeRust();
      await tester.pumpWidget(
        MaterialApp(
          home: BibleReaderPage(
            sendChapterRequest: rust.onRequest,
            sendStudyStateRequest: rust.onStudyRequest,
            sendCommentaryRequest: (_) {},
            sendReadingPlanSignal: (_) {},
            sendApologeticsRequest: (_) {},
            sendOutlinesRequest: (_) {},
            saveCommentaryNote: (_) {},
            deleteCommentaryNote: (_) {},
            saveStudyState: rust.onStudySave,
          ),
        ),
      );
      await tester.pump();
      // The neighbours arrive along with, and lengthen the scroll view beyond,
      // the chapter the verse is in.
      for (var i = 0; i < 6; i++) {
        rust.deliverAll();
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.pumpAndSettle();
      final viewport = tester.getRect(find.byType(CustomScrollView));
      expect(_verse(1, 5, 18), findsOneWidget);
      expect(_verse(1, 5, 1), findsNothing, reason: 'scrolled past the start');
      final top = tester.getTopLeft(_verse(1, 5, 18)).dy;
      expect(top, inInclusiveRange(viewport.top, viewport.bottom));
    },
  );

  testWidgets('scrolling forward across many chapters never shifts content', (
    tester,
  ) async {
    final rust = await _pumpReader(tester, chapter: 1);
    // Read forward through enough chapters to exceed the retained window.
    for (var i = 0; i < 120 && _verse(1, 10, 1).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pump();
      await _deliverExpectingNoShift(tester, rust);
    }
    expect(_verse(1, 10, 1), findsOneWidget);
  });

  testWidgets('scrolling backward across many chapters never shifts content', (
    tester,
  ) async {
    final rust = await _pumpReader(tester, chapter: 15);
    for (var i = 0; i < 120 && _verse(1, 8, 1).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
      await tester.pump();
      await _deliverExpectingNoShift(tester, rust);
    }
    expect(_verse(1, 8, 1), findsOneWidget);
  });

  testWidgets(
    'a study that comes with the app is read as it is, then copied to change',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rust = await _pumpReader(tester, chapter: 1);
      await tester.tap(find.byTooltip('Study workspace'));
      await tester.pump();
      rust.deliverAll();
      await tester.pump();

      await tester.tap(find.text('Create workspace'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('study-kind-eden-and-the-heavens')),
      );
      await tester.pumpAndSettle();

      // Its outline to read: nothing saved, and nothing to change it with.
      expect(find.text('Eden: one river in, four out'), findsOneWidget);
      expect(rust.studySaves, isEmpty);
      expect(find.byTooltip('Add study item'), findsNothing);
      expect(find.byTooltip('Group options'), findsNothing);
      expect(find.byIcon(Icons.drag_handle), findsNothing);

      await tester.tap(find.byKey(const ValueKey('study-copy-standard')));
      await tester.pumpAndSettle();

      // The reader's own now, changed as any other.
      expect(find.byKey(const ValueKey('study-copy-standard')), findsNothing);
      expect(find.text('Eden: one river in, four out'), findsOneWidget);
      expect(find.byTooltip('Add study item'), findsOneWidget);
      expect(find.byTooltip('Group options'), findsWidgets);
      expect(
        rust.studySaves.last.workspacesJson,
        contains('Three heavens and earths'),
      );
      expect(rust.studySaves.last.workspacesJson, isNot(contains('standard:')));
    },
  );

  testWidgets('three-panel study notes toggle and store a grouped passage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'reader_layout_mode': 'threePanel',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pump();

    expect(find.text('Study notes'), findsNothing);
    expect(find.text('Word study'), findsNothing);
    expect(
      find.textContaining('Select a Hebrew, Aramaic or Greek word'),
      findsOneWidget,
    );
    final handle = find.byTooltip('Drag to resize side panel');
    expect(handle, findsOneWidget);
    await tester.tap(find.byTooltip('Hide word info'));
    await tester.pump();
    expect(handle, findsNothing);
    await tester.tap(find.byTooltip('Word info'));
    await tester.pump();
    expect(handle, findsOneWidget);
    await tester.tap(find.byTooltip('Study workspace'));
    await tester.pump();
    rust.deliverAll();
    await tester.pump();

    expect(find.text('Study notes'), findsNothing);
    expect(find.text('Create workspace'), findsOneWidget);

    await tester.tap(find.text('Create workspace'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('study-kind-new')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Outline'), findsOneWidget);

    await tester.tap(find.byTooltip('Add study item'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Creation');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Creation'), findsOneWidget);

    await tester.tap(find.byTooltip('Group options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add current passage'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Passage note'),
      'Opening passage',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Bookmark'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    final stored =
        jsonDecode(prefs.getString('study_workspaces_v1')!) as List<dynamic>;
    final savedWorkspace = stored.single as Map<String, dynamic>;
    final savedGroup =
        (savedWorkspace['groups'] as List<dynamic>).single
            as Map<String, dynamic>;
    final savedPassage =
        (savedWorkspace['passages'] as List<dynamic>).single
            as Map<String, dynamic>;
    expect(savedPassage['note'], 'Opening passage');
    expect(savedPassage['verse'], 1);
    expect(savedPassage['group'], savedGroup['id']);

    await tester.tap(find.byTooltip('Passage options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit reference and note'));
    await tester.pumpAndSettle();
    // The passage is chosen in the reader: verse 1, widened to verse 2.
    await tester.tap(find.byKey(const ValueKey('passage-chip-0')));
    await tester.pumpAndSettle();
    expect(find.text('Edit passage: choose the passage'), findsOneWidget);
    tester.widget<VerseRow>(_verse(1, 1, 2)).onTap();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('passage-pick-done')));
    await tester.pumpAndSettle();
    expect(find.text('Bereshit 1:1–2'), findsWidgets);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final edited = study
        .decodeStudyWorkspaces(prefs.getString(study.studyWorkspacesKey))
        .single
        .passages
        .single;
    expect(edited.reference, '1:1–2');
    expect(edited.groupId, savedGroup['id']);
    expect(edited.note, 'Opening passage');
    expect(find.text('Bereshit 1:1–2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('scrolling persists the first visible verse', (tester) async {
    tester.view.physicalSize = const Size(700, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(tester, chapter: 5);
    rust.deliverAll();
    await tester.pump();

    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('book'), 0);
    expect(prefs.getInt('chapter'), 5);
    expect(prefs.getInt('verse'), greaterThan(1));
    final history = prefs.getStringList('nav_history');
    expect(history?.last, '0,5,${prefs.getInt('verse')}');
  });

  for (final width in [500.0, 1200.0]) {
    testWidgets('chapter header updates the title at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rust = await _pumpReader(tester, chapter: 5);
      rust.deliverAll();
      await tester.pump();
      final scroll = find.byType(CustomScrollView);
      final controller = tester.widget<CustomScrollView>(scroll).controller!;
      final heading = find.byKey(const ValueKey('chapter-heading-0-6'));
      final indicator = find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(Chip),
      );

      // Approach the boundary while the last verse of chapter 5 is visible.
      for (var i = 0; i < 40; i++) {
        final viewportTop = tester.getTopLeft(scroll).dy;
        if (heading.evaluate().isNotEmpty &&
            tester.getTopLeft(heading).dy < viewportTop + 200) {
          break;
        }
        controller.jumpTo(controller.offset + 100);
        await tester.pump();
        rust.deliverAll();
        await tester.pump();
      }
      expect(
        find.descendant(of: indicator, matching: find.text('5')),
        findsOneWidget,
      );

      // Put the chapter divider at the top, before verse 1 reaches it.
      // The heading has 24 pixels of padding above it.
      controller.jumpTo(
        controller.offset +
            tester.getTopLeft(heading).dy -
            tester.getTopLeft(scroll).dy -
            24,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.getTopLeft(heading).dy,
        closeTo(tester.getTopLeft(scroll).dy + 24, 0.01),
      );
      if (_verse(1, 5, 20).evaluate().isNotEmpty) {
        expect(
          tester.getBottomLeft(_verse(1, 5, 20)).dy,
          lessThanOrEqualTo(tester.getTopLeft(scroll).dy),
        );
      }
      expect(
        tester.getTopLeft(_verse(1, 6, 1)).dy,
        greaterThan(tester.getTopLeft(heading).dy),
      );
      expect(
        find.descendant(of: indicator, matching: find.text('6')),
        findsOneWidget,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('chapter'), 6);
      expect(prefs.getInt('verse'), 1);

      // Scrolling back to the preceding verse restores the previous chapter.
      controller.jumpTo(controller.offset - 100);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.descendant(of: indicator, matching: find.text('5')),
        findsOneWidget,
      );
    });
  }

  testWidgets('chapter indicator stays on 1 Samuel after crossing books', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(700, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rust = await _pumpReader(
      tester,
      book: 6,
      chapter: 21,
      englishBookNames: true,
    );
    rust.deliverAll();
    await tester.pump();

    for (var i = 0; i < 40 && find.text('1 Samuel').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pump();
      rust.deliverAll();
      await tester.pump();
    }
    expect(find.text('1 Samuel'), findsOneWidget);

    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -100));
      await tester.pump();
      expect(find.text('1 Samuel'), findsOneWidget);
      expect(find.text('Judges'), findsNothing);
    }
  });

  testWidgets('word menu opens, switches, and closes word panes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 744);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      study.studyWorkspacesKey: study.encodeStudyWorkspaces([
        const study.StudyWorkspace(id: 'study', name: 'Study'),
      ]),
      study.activeStudyWorkspaceKey: 'study',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();

    // Word requests stay pending, so the inspector's spinner never settles.
    // Chapters are answered as the reader prefetches them.
    Future<void> settle() async {
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        rust.deliverAll();
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    VerseRow row() => tester.widget<VerseRow>(find.byType(VerseRow).first);
    WordInfoSheet current() =>
        tester.widget<WordInfoSheet>(find.byType(WordInfoSheet));
    final close = find.byTooltip('Close word pane');

    row().onWordTap('מלה', null, 3, 'מלל');
    await settle();
    expect(current().word, 'מלה');
    expect(close, findsNothing);

    row().onWordMenu!('דבר', null, 4, 'דבר', const Offset(300, 200));
    await settle();
    await tester.tap(find.text('Open in new word pane'));
    await settle();
    expect(current().word, 'דבר');
    expect(current().chapter, 1);
    expect(current().position, 4);
    expect(current().proximity, isNotNull);
    expect(close, findsOneWidget);
    // The first pane stays built behind the new one, keeping its state.
    expect(find.byType(WordInfoSheet, skipOffstage: false), findsNWidgets(2));
    // History belongs to a pane: the new one has nothing to go back to.
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Back to previous word',
            ),
          )
          .onPressed,
      isNull,
    );

    // A plain tap replaces the active pane's word, not the other pane's.
    row().onWordTap('יָעַד', null, 5, 'יעד');
    await settle();
    expect(current().word, 'יָעַד');
    expect(find.byType(WordInfoSheet, skipOffstage: false), findsNWidgets(2));

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await settle();
    await tester.tap(find.text('מלה').last);
    await settle();
    expect(current().word, 'מלה');

    await tester.tap(close);
    await settle();
    expect(current().word, 'יָעַד');
    expect(close, findsNothing);
    expect(find.byType(WordInfoSheet, skipOffstage: false), findsOneWidget);

    // Clear any chapter-load notice queued ahead of the bookmark's.
    ScaffoldMessenger.of(
      tester.element(find.byType(VerseRow).first),
    ).clearSnackBars();
    row().onWordMenu!('מלה', null, 3, 'מלל', const Offset(300, 200));
    await settle();
    await tester.tap(find.text('Bookmark this root'));
    await settle();
    expect(find.text('Bookmarked root'), findsOneWidget);
    final saved = study.decodeStudyWorkspaces(
      (await SharedPreferences.getInstance()).getString(
        study.studyWorkspacesKey,
      ),
    );
    expect(saved.single.words.single.root, 'מלל');
    expect(saved.single.words.single.kind, study.StudyWordKind.root);

    row().onWordMenu!('מלה', null, 3, 'מלל', const Offset(300, 200));
    await settle();
    expect(find.text('Remove root bookmark'), findsOneWidget);
    expect(find.text('Bookmark this form'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('word menu opens a word into a proximity search', (tester) async {
    tester.view.physicalSize = const Size(1000, 744);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'book': 0, 'chapter': 1});
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();

    Future<void> settle() async {
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        rust.deliverAll();
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    VerseRow row() => tester.widget<VerseRow>(find.byType(VerseRow).first);
    WordInfoSheet current() =>
        tester.widget<WordInfoSheet>(find.byType(WordInfoSheet));

    // With no word open there is nothing to search near.
    row().onWordMenu!('דבר', null, 4, 'דבר', const Offset(300, 200));
    await settle();
    expect(find.text(kProximityMenuLabel), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await settle();

    row().onWordTap('מלה', null, 3, 'מלל');
    await settle();
    row().onWordMenu!('דבר', null, 4, 'דבר', const Offset(300, 200));
    await settle();
    await tester.tap(find.text(kProximityMenuLabel));
    await settle();
    expect(current().word, 'דבר');
    expect(find.byType(WordInfoSheet, skipOffstage: false), findsNWidgets(2));
    expect(current().proximity!.enabled, isTrue);
  });
}

/// Which view the side panel's switcher has selected, by name.
String _sidePanelShown(WidgetTester tester, Finder switcher) => tester
    .widget<SegmentedButton<Object?>>(switcher)
    .selected
    .single
    .toString()
    .split('.')
    .last;

Future<_FakeRust> _pumpWorkspace(
  WidgetTester tester,
  Size size, {
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({'book': 0, 'chapter': 1, ...prefs});
  final rust = _FakeRust();
  await tester.pumpWidget(
    MaterialApp(
      home: BibleReaderPage(
        sendChapterRequest: rust.onRequest,
        sendStudyStateRequest: rust.onStudyRequest,
        sendCommentaryRequest: (_) {},
        sendReadingPlanSignal: (_) {},
        sendApologeticsRequest: (_) {},
        sendOutlinesRequest: (_) {},
        saveCommentaryNote: (_) {},
        deleteCommentaryNote: (_) {},
        saveStudyState: rust.onStudySave,
        sendWordInfoRequest: rust.onWordInfo,
        sendWordOccurrencesRequest: rust.onOccurrences,
        sendVerseTextsRequest: rust.onVerseTexts,
        sendCrossReferencesRequest: rust.crossReferenceRequests.add,
        sendQuotationsRequest: rust.quotationRequests.add,
        sendThematicReferencesRequest: rust.thematicRequests.add,
        sendVerseProphecyRequest: rust.prophecyRequests.add,
        sendSyntaxTreesRequest: rust.syntaxRequests.add,
        sendTranslationRequest: rust.translationRequests.add,
        sendGreekWordRequest: rust.greekWordRequests.add,
      ),
    ),
  );
  await tester.pump();
  rust.deliverAll();
  await tester.pumpAndSettle();
  return rust;
}

void crossReferenceDockTests() {
  testWidgets('the chapter sheet lists the chapter'
      's cross references', (tester) async {
    final rust = await _pumpWorkspace(tester, const Size(1366, 744));
    await tester.tap(find.byKey(const ValueKey('reader-chapter-context')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(
      find.byKey(const ValueKey('chapter-context-crossReferences')),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CrossReferencesPanel), findsOneWidget);
    // Where there is room it docks beside the reader.
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(ChapterContextSheet), findsOneWidget);
    final request = rust.quotationRequests.single;
    expect(
      (request.book, request.firstChapter, request.lastChapter),
      (1, 1, 1),
    );

    // Widened to the book, it lists the book.
    await tester.tap(find.text('Book'));
    await tester.pump();
    expect(
      (
        rust.quotationRequests.last.firstChapter,
        rust.quotationRequests.last.lastChapter,
      ),
      (1, 50),
    );

    // The reader's button hides it again.
    await tester.tap(find.byKey(const ValueKey('reader-chapter-context')));
    await tester.pump();
    expect(find.byType(ChapterContextSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the docked chapter context closes from its own header', (
    tester,
  ) async {
    await _pumpWorkspace(tester, const Size(1366, 744));
    await tester.tap(find.byKey(const ValueKey('reader-chapter-context')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ChapterContextSheet), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(ChapterContextSheet),
        matching: find.byTooltip('Close'),
      ),
    );
    await tester.pump();
    expect(find.byType(ChapterContextSheet), findsNothing);
    // The workspace route is still there.
    expect(find.byKey(const ValueKey('reader-chapter-context')), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  group('Gospel parallels', () {
    ThematicTarget span(int book, int c, int v, int lc, int lv) =>
        ThematicTarget(
          book: book,
          chapter: c,
          verse: v,
          lastChapter: lc,
          lastVerse: lv,
        );
    BibleEventEntry event(int id, String title, List<ThematicTarget> p) =>
        BibleEventEntry(
          id: id,
          title: title,
          year: 27,
          duration: 1,
          unit: 'D',
          passages: p,
          people: const [],
          places: const [],
          note: '',
          estimated: false,
        );
    final events = [
      // Told by Mark and Luke: offered in Mark 1.
      event(283, 'The Demoniac', [
        span(41, 1, 2, 1, 3),
        span(42, 4, 32, 4, 37),
      ]),
      // Told by Mark alone, twice over: no parallel.
      event(9, 'Mark alone', [span(41, 1, 5, 1, 6), span(41, 1, 8, 1, 9)]),
      // In Genesis: no Gospel's.
      event(1, 'Creation', [span(1, 1, 1, 2, 3), span(43, 1, 1, 1, 3)]),
    ];

    setUp(resetGospelParallelsForTest);

    Future<_FakeRust> pump(WidgetTester tester, {int book = 40}) async {
      final requests = <GetBibleEvents>[];
      final rust = await _pumpReader(
        tester,
        book: book,
        chapter: 1,
        sendBibleEventsRequest: requests.add,
      );
      for (final r in requests) {
        assignRustSignal['BibleEvents']!(
          BibleEvents(
            requestId: r.requestId,
            events: events,
            sequences: const [],
          ).bincodeSerialize(),
          Uint8List(0),
        );
      }
      await tester.pumpAndSettle();
      return rust;
    }

    test('only events two Gospels tell are parallels', () {
      final parallels = GospelParallels(events);
      expect(parallels.events.map((e) => e.id), [283]);
      expect(parallels.inChapter(41, 1).single.id, 283);
      expect(parallels.inChapter(42, 4).single.id, 283);
      expect(parallels.inChapter(41, 2), isEmpty);
      expect(parallels.atVerse(41, 1, 2).single.id, 283);
      expect(parallels.atVerse(41, 1, 3).single.id, 283);
      expect(parallels.atVerse(41, 1, 4), isEmpty);
      expect(parallels.atVerse(41, 1, 1), isEmpty);
    });

    testWidgets('a Gospel chapter opens its parallels and reads another', (
      tester,
    ) async {
      final rust = await pump(tester);
      await tester.tap(find.byKey(const ValueKey('reader-gospel-parallels')));
      await tester.pumpAndSettle();
      expect(find.byType(GospelParallelsSheet), findsOneWidget);
      expect(find.text('The Demoniac'), findsOneWidget);
      expect(find.text('Mark alone'), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('gospel-parallels-account-283-42-4:32')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GospelParallelsSheet), findsNothing);
      expect(
        rust.chapterRequests.any((r) => r.book == 42 && r.chapter == 4),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a paralleled verse\'s menu sets the accounts side by side', (
      tester,
    ) async {
      await pump(tester);
      await tester.longPress(
        find.byKey(const ValueKey('verse-number-2')).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Parallel accounts'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('gospel-parallels-side-by-side-283')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EventParallelsPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a paralleled passage is marked where it opens', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(const ValueKey('verse-parallels-2')), findsOneWidget);
      // Within the passage, and Mark's own twice-told event, unmarked.
      expect(find.byKey(const ValueKey('verse-parallels-3')), findsNothing);
      expect(find.byKey(const ValueKey('verse-parallels-5')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('verse-parallels-2')));
      await tester.pumpAndSettle();
      expect(find.byType(GospelParallelsSheet), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'^Parallel accounts · .* 1:2$')),
        findsOneWidget,
      );
    });

    testWidgets('an unparalleled verse offers none', (tester) async {
      await pump(tester);
      await tester.longPress(
        find.byKey(const ValueKey('verse-number-5')).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Chapter cross references'), findsOneWidget);
      expect(find.text('Parallel accounts'), findsNothing);
    });

    testWidgets('a chapter of the Law shows no parallels button', (
      tester,
    ) async {
      final requests = <GetBibleEvents>[];
      await _pumpReader(
        tester,
        chapter: 1,
        sendBibleEventsRequest: requests.add,
      );
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      expect(
        find.byKey(const ValueKey('reader-gospel-parallels')),
        findsNothing,
      );
    });
  });

  testWidgets('a phone shows the chapter context in a sheet', (tester) async {
    await _pumpWorkspace(tester, const Size(420, 800));
    // Pinned, it stays on the bar however narrow.
    await tester.tap(find.byKey(const ValueKey('reader-chapter-context')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(ChapterContextSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a verse number'
      's menu docks the chapter'
      's cross references', (tester) async {
    final rust = await _pumpWorkspace(tester, const Size(1366, 744));
    expect(find.byType(CrossReferencesPanel), findsNothing);
    // The workspace bar does not carry them.
    expect(find.byTooltip('Cross references'), findsNothing);

    await tester.longPress(find.byKey(const ValueKey('verse-number-2')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chapter cross references'));
    await tester.pump();
    expect(find.byType(CrossReferencesPanel), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing, reason: 'docked');
    final request = rust.quotationRequests.single;
    expect((request.book, request.firstChapter), (1, 1));

    await tester.tap(find.byTooltip('Close cross references'));
    await tester.pump();
    expect(find.byType(CrossReferencesPanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a verse number\'s menu opens its cross references', (
    tester,
  ) async {
    final rust = await _pumpWorkspace(tester, const Size(1366, 744));
    await tester.longPress(find.byKey(const ValueKey('verse-number-2')).first);
    await tester.pumpAndSettle();
    expect(find.text('Chapter cross references'), findsOneWidget);
    await tester.tap(find.text('Cross references'));
    // The panel opens on its loading spinner, which never settles.
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CrossReferencesPanel), findsOneWidget);
    final request = rust.crossReferenceRequests.single;
    expect((request.book, request.chapter, request.verse), (1, 1, 2));
    expect(rust.thematicRequests.single.verse, 2);
    expect(rust.prophecyRequests.single.verse, 2);

    // The verse number's chapter entry brings the docked panel back to the
    // chapter's overview.
    await tester.longPress(find.byKey(const ValueKey('verse-number-2')).first);
    // The open panel's spinner never settles.
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Chapter cross references'));
    await tester.pump();
    expect(find.byTooltip('All cross references'), findsNothing);
    expect(find.text('Quotations'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a verse marker opens its links beside an open word', (
    tester,
  ) async {
    final rust = await _pumpWorkspace(tester, const Size(1366, 744));
    final row = tester.widget<VerseRow>(find.byType(VerseRow).first);
    row.onWordTap('מלה', null, 0, '');
    await tester.pump();
    expect(find.byType(WordInfoSheet), findsOneWidget);

    row.onCrossReferences!();
    await tester.pump();
    final switcher = find.byKey(const ValueKey('side-panel-switcher'));
    expect(_sidePanelShown(tester, switcher), 'crossReferences');
    expect(find.byType(CrossReferencesPanel), findsOneWidget);
    final request = rust.crossReferenceRequests.single;
    expect((request.book, request.chapter, request.verse), (1, 1, 1));

    await tester.tap(
      find.descendant(of: switcher, matching: find.text('Word')),
    );
    await tester.pump();
    expect(find.byType(WordInfoSheet), findsOneWidget);
    expect(find.byType(CrossReferencesPanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a phone cross references are a page beside the reader', (
    tester,
  ) async {
    final rust = await _pumpWorkspace(tester, const Size(420, 800));
    expect(find.byKey(const ValueKey('cross-references-page')), findsNothing);
    tester.widget<VerseRow>(find.byType(VerseRow).first).onCrossReferences!();
    // The panel opens on its loading spinner, which never settles.
    await _turnPage(tester);
    expect(find.byType(BottomSheet), findsNothing);
    final page = find.byKey(const ValueKey('cross-references-page'));
    expect(page.hitTestable(), findsOneWidget);
    expect(
      find.descendant(of: page, matching: find.byType(CrossReferencesPanel)),
      findsOneWidget,
    );
    expect(rust.crossReferenceRequests.last.verse, 1);

    // Its bar button goes back to the reader and returns to the page.
    final button = find.byTooltip('Cross references');
    await tester.tap(button);
    await _turnPage(tester);
    expect(page.hitTestable(), findsNothing);
    expect(find.byType(VerseRow).hitTestable(), findsWidgets);
    await tester.tap(button);
    await _turnPage(tester);
    expect(page.hitTestable(), findsOneWidget);

    // Closing it returns to the reader and removes the page.
    await tester.tap(find.byTooltip('Close cross references'));
    await _turnPage(tester);
    expect(page, findsNothing);
    expect(find.byTooltip('Cross references'), findsNothing);
    expect(find.byType(VerseRow).hitTestable(), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  // A page view, or the tiled workspace's layout builder, adopts a reader
  // (and the word and cross reference panels) during layout when the window
  // crosses between phone and desktop widths. A tooltip open inside it must
  // not re-attach to the app's overlay then.
  for (final tiled in [false, true]) {
    testWidgets('an open tooltip survives resizing (tiled: $tiled)', (
      tester,
    ) async {
      final rust = await _pumpWorkspace(
        tester,
        const Size(420, 800),
        prefs: {
          'reader_tabs': ['primary', 'two'],
          'reader_tabs_tiled': tiled,
          'study_workspace_visible': true,
        },
      );
      final row = tester.widget<VerseRow>(find.byType(VerseRow).first);
      row.onWordTap('מלה', null, 0, '');
      row.onCrossReferences!();
      await _turnPage(tester);
      // The phone bar's tab strip is narrow beside its buttons; the chip
      // may sit partly scrolled out of it.
      tester.widget<InputChip>(find.byType(InputChip).first).onPressed!();
      rust.deliverAll();
      await _turnPage(tester);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      for (final width in [1400.0, 420.0, 1400.0]) {
        await mouse.moveTo(
          tester.getCenter(find.byTooltip('Rapid reading').hitTestable().first),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Rapid reading'), findsOneWidget);
        tester.view.physicalSize = Size(width, 800);
        await _turnPage(tester);
        expect(tester.takeException(), isNull, reason: 'at $width');
      }
    });
  }
}

void readerViewTests() {
  VerseRow verseRow(WidgetTester tester) =>
      tester.widget<VerseRow>(_verse(1, 1, 1));

  Future<void> tapToggle(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pump();
  }

  testWidgets('the top bar toggles the interlinear and rapid reading apart', (
    tester,
  ) async {
    final rust = await _pumpReader(tester, chapter: 1);
    expect(verseRow(tester).interlinearPositions, isNull);

    await tapToggle(tester, 'reader-interlinear-toggle');
    expect(verseRow(tester).interlinearPositions, isEmpty);

    // No layers were enabled, so rapid reading turned the glosses on.
    await tapToggle(tester, 'reader-rapid-toggle');
    expect(rust.pending.any((r) => r.chapter == 1 && r.includeGlosses), isTrue);
    rust.deliverAll();
    await tester.pump();
    expect(verseRow(tester).glossInterlinear, isTrue);
    expect(verseRow(tester).interlinearPositions, isEmpty);

    // By default a tap reveals its whole verse rather than opening the word's
    // details, and a tap on any of its words hides it again.
    verseRow(tester).onWordTap('מלה', null, 3, '');
    await tester.pump();
    expect(verseRow(tester).interlinearPositions, isNull);
    expect(rust.wordRequests, isEmpty);
    expect(
      tester.widget<VerseRow>(_verse(1, 1, 2)).interlinearPositions,
      isEmpty,
    );
    verseRow(tester).onWordTap('מלה', null, 5, '');
    await tester.pump();
    expect(verseRow(tester).interlinearPositions, isEmpty);
    verseRow(tester).onWordTap('מלה', null, 3, '');
    await tester.pump();

    // Leaving rapid reading forgets what it revealed and returns to the
    // interlinear as it was: hidden.
    await tapToggle(tester, 'reader-rapid-toggle');
    expect(verseRow(tester).interlinearPositions, isEmpty);

    // Showing the interlinear from rapid reading leaves it.
    await tapToggle(tester, 'reader-rapid-toggle');
    await tapToggle(tester, 'reader-interlinear-toggle');
    expect(verseRow(tester).interlinearPositions, isNull);
    verseRow(tester).onWordTap('מלה', null, 3, '');
    await tester.pump();
    expect(rust.wordRequests, hasLength(1));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('rapid_reading'), isFalse);
    expect(prefs.getBool('show_interlinear'), isTrue);
  });

  testWidgets('an old three-way view choice is carried over', (tester) async {
    final rust = await _pumpReader(
      tester,
      chapter: 1,
      prefs: {'reader_view': 'plain', 'gloss_interlinear': true},
    );
    rust.deliverAll();
    await tester.pump();
    expect(verseRow(tester).interlinearPositions, isEmpty);
    await tapToggle(tester, 'reader-rapid-toggle');
    await tapToggle(tester, 'reader-rapid-toggle');
    expect(verseRow(tester).interlinearPositions, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('show_interlinear'), isFalse);
    expect(prefs.containsKey('reader_view'), isFalse);
  });

  testWidgets('rapid reading can reveal single words', (tester) async {
    SharedPreferences.setMockInitialValues({
      'book': 0,
      'chapter': 1,
      'gloss_interlinear': true,
      'reader_view': 'rapid',
      'rapid_reveal': 'word',
    });
    final rust = _FakeRust();
    await tester.pumpWidget(
      MaterialApp(
        home: BibleReaderPage(
          sendChapterRequest: rust.onRequest,
          sendStudyStateRequest: rust.onStudyRequest,
          sendCommentaryRequest: (_) {},
          sendReadingPlanSignal: (_) {},
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendWordInfoRequest: rust.onWordInfo,
          sendWordOccurrencesRequest: rust.onOccurrences,
          sendVerseTextsRequest: rust.onVerseTexts,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pump();

    // Each tap shows or hides its own word's interlinear.
    expect(verseRow(tester).interlinearPositions, isEmpty);
    verseRow(tester).onWordTap('מלה', null, 3, '');
    await tester.pump();
    expect(verseRow(tester).interlinearPositions, {3});
    verseRow(tester).onWordTap('מלה', null, 4, '');
    await tester.pump();
    expect(verseRow(tester).interlinearPositions, {3, 4});
    verseRow(tester).onWordTap('מלה', null, 3, '');
    await tester.pump();
    expect(verseRow(tester).interlinearPositions, {4});
    verseRow(tester).onWordTap('מלה', null, 4, '');
    await tester.pump();
    expect(verseRow(tester).interlinearPositions, isEmpty);
    expect(rust.wordRequests, isEmpty);
  });
}

/// Frames enough for a page turn, which takes several: a pump that settles
/// never ends while a panel shows its loading spinner.
Future<void> _turnPage(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void syntaxTests() {
  testWidgets('colouring syntax roles asks for the chapter\'s trees', (
    tester,
  ) async {
    final rust = await _pumpWorkspace(
      tester,
      const Size(1366, 744),
      prefs: {'syntax_roles': true},
    );
    final request = rust.syntaxRequests.single;
    expect((request.book, request.chapter), (1, 1));
    expect((request.firstVerse, request.lastVerse), (0, 0));

    // Verse 1's second word is the subject, and a clause starts at its
    // fourth.
    assignRustSignal['SyntaxTrees']!(
      SyntaxTrees(
        requestId: request.requestId,
        book: 1,
        chapter: 1,
        verses: [
          VerseSyntaxEntry(
            verse: 1,
            nodes: [
              node(-1),
              node(0, kind: 'cl'),
              node(1, role: 'v', position: 0),
              node(1, role: 's', position: 1),
              node(0, kind: 'cl'),
              node(4, role: 'v', position: 3),
            ],
          ),
        ],
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pump();
    // The reply reaches the stream a microtask later.
    await tester.pump();
    final row = tester.widget<VerseRow>(_verse(1, 1, 1));
    expect(row.syntaxMarks!.roles, {0: 'v', 1: 's', 3: 'v'});
    expect(row.syntaxMarks!.clauseStarts, {3});
    expect(tester.widget<VerseRow>(_verse(1, 1, 2)).syntaxMarks!.roles, {});
    // The chapter is asked for once, not once per row.
    expect(rust.syntaxRequests, hasLength(1));
  });

  testWidgets('without the setting the reader asks for no trees', (
    tester,
  ) async {
    final rust = await _pumpWorkspace(tester, const Size(1366, 744));
    expect(rust.syntaxRequests, isEmpty);
    expect(tester.widget<VerseRow>(_verse(1, 1, 1)).syntaxMarks, isNull);
  });

  testWidgets('a verse number\'s menu opens its syntax', (tester) async {
    final rust = await _pumpWorkspace(tester, const Size(1366, 744));
    await tester.longPress(find.byKey(const ValueKey('verse-number-2')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Syntax'));
    // The sheet opens on its loading spinner, which never settles.
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SyntaxPanel), findsOneWidget);
    final request = rust.syntaxRequests.single;
    expect(
      (request.book, request.chapter, request.firstVerse, request.lastVerse),
      (1, 1, 2, 2),
    );
    expect(tester.takeException(), isNull);
  });
}

void translationTests() {
  testWidgets('the text toggle cycles Hebrew, English and side by side', (
    tester,
  ) async {
    final rust = await _pumpWorkspace(tester, const Size(1366, 744));
    expect(rust.translationRequests, isEmpty);
    expect(
      tester.widget<VerseRow>(_verse(1, 1, 1)).readerText,
      ReaderText.source,
    );

    await tester.tap(find.byKey(const ValueKey('reader-text-toggle')));
    await tester.pump();
    final row = tester.widget<VerseRow>(_verse(1, 1, 1));
    expect(row.readerText, ReaderText.english);
    expect(row.translationPending, isTrue);
    final request = rust.translationRequests.single;
    expect((request.book, request.chapter), (1, 1));

    TranslationWordEntry at(int verse, int position) =>
        TranslationWordEntry(chapter: 1, verse: verse, position: position);
    assignRustSignal['ChapterTranslation']!(
      ChapterTranslation(
        requestId: request.requestId,
        book: 1,
        chapter: 1,
        verses: [
          VerseTranslationEntry(
            verse: 1,
            spans: [
              TranslationSpanEntry(
                text: 'Book',
                supplied: false,
                words: [at(1, 0)],
              ),
              const TranslationSpanEntry(text: ' ', supplied: false, words: []),
              // Renders a word of the next verse.
              TranslationSpanEntry(
                text: 'chapter',
                supplied: false,
                words: [at(2, 1)],
              ),
            ],
          ),
        ],
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pump();
    final english = tester.widget<VerseRow>(_verse(1, 1, 1));
    expect(english.translationPending, isFalse);
    expect(english.translation!.map((s) => s.text).join(), 'Book chapter');
    // A verse the translation lacks keeps its source text.
    expect(tester.widget<VerseRow>(_verse(1, 1, 2)).translation, isNull);
    // The chapter is asked for once, not once per row.
    expect(rust.translationRequests, hasLength(1));

    // An English word opens the Hebrew word it renders, in its own verse.
    english.onTranslationWordTap!(at(2, 1));
    await tester.pump();
    final word = rust.wordRequests.last;
    expect(word.word, 'פרק1');
    expect((word.chapter, word.verse, word.position), (1, 2, 1));

    await tester.tap(find.byKey(const ValueKey('reader-text-toggle')));
    await tester.pump();
    expect(
      tester.widget<VerseRow>(_verse(1, 1, 1)).readerText,
      ReaderText.parallel,
    );
    await tester.tap(find.byKey(const ValueKey('reader-text-toggle')));
    await tester.pump();
    expect(
      tester.widget<VerseRow>(_verse(1, 1, 1)).readerText,
      ReaderText.source,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the text mode is remembered', (tester) async {
    final rust = await _pumpWorkspace(
      tester,
      const Size(1366, 744),
      prefs: {'reader_text': 'parallel'},
    );
    expect(
      tester.widget<VerseRow>(_verse(1, 1, 1)).readerText,
      ReaderText.parallel,
    );
    expect(rust.translationRequests.single.chapter, 1);
  });
}

void compactViewMenuTests() {
  testWidgets('a narrow reader keeps its pinned actions and gathers the rest', (
    tester,
  ) async {
    await _pumpWorkspace(tester, const Size(320, 800));
    expect(find.byKey(const ValueKey('reader-rapid-toggle')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('reader-chapter-context')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('reader-text-toggle')), findsNothing);
    expect(
      find.byKey(const ValueKey('reader-interlinear-toggle')),
      findsNothing,
    );
    expect(find.byTooltip('Back'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('reader-view-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Chapter context'), findsNothing);
    expect(find.text('Forward'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<Object>, 'Side by side'),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<VerseRow>(_verse(1, 1, 1)).readerText,
      ReaderText.parallel,
    );

    await tester.tap(find.byKey(const ValueKey('reader-view-menu')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<Object>, 'Interlinear'),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<VerseRow>(_verse(1, 1, 1)).interlinearPositions,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide reader shows every action in its bar', (tester) async {
    await _pumpWorkspace(tester, const Size(1366, 744));
    for (final key in [
      'reader-rapid-toggle',
      'reader-interlinear-toggle',
      'reader-text-toggle',
      'reader-chapter-context',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    expect(find.byKey(const ValueKey('reader-view-menu')), findsNothing);
  });
}

void greekTests() {
  testWidgets('the New Testament reads in Greek, its words in their own pane', (
    tester,
  ) async {
    final rust = await _pumpWorkspace(
      tester,
      const Size(1366, 744),
      prefs: {'book': 39, 'chapter': 1, 'nt_greek': true},
    );
    final request = rust.chapterRequests.firstWhere((r) => r.book == 40);
    expect((request.greek, request.syriac), (true, false));
    final row = tester.widget<VerseRow>(_verse(40, 1, 1));
    expect(row.sourceDirection, TextDirection.ltr);

    row.onWordTap('Βίβλος', null, 0, 'βίβλος');
    await tester.pump();
    expect(find.byType(GreekWordSheet), findsOneWidget);
    // Not the Hebrew and Syriac word sheet.
    expect(rust.wordRequests, isEmpty);
    final word = rust.greekWordRequests.single;
    expect((word.book, word.chapter, word.verse, word.position), (40, 1, 1, 0));

    const abbottSmith = BdbSummary(
      headword: 'βίβλος',
      gloss: 'a book, a roll',
      contentJson:
          '{"forms":[{"t":"-ου, ἡ","g":true}],'
          '"senses":[{"definition":[{"t":"a book","b":true},{"t":", "},'
          '{"t":"Mt 1:1","href":"Matthew 1:1"}]}]}',
      posCategory: '',
      source: 'abbott-smith',
    );
    const thayer = BdbSummary(
      headword: 'βίβλος',
      gloss: '',
      contentJson: '{"senses":[{"definition":[{"t":"a written book"}]}]}',
      posCategory: '',
      source: 'thayer',
    );
    assignRustSignal['GreekWordInfo']!(
      GreekWordInfo(
        requestId: word.requestId,
        found: true,
        word: 'Βίβλος',
        lemma: 'βίβλος',
        gloss: 'book',
        english: '[The] book',
        grammar: 'N-NSF',
        grammarDescription: 'noun, nominative singular feminine',
        name: null,
        root: 'βίβλος',
        roots: const ['βίβλος'],
        lexemes: const [
          GreekLexemeEntry(
            lemma: 'βιβλίον',
            gloss: 'book',
            occurrences: 1,
            isCurrent: false,
            entries: [],
          ),
          GreekLexemeEntry(
            lemma: 'βίβλος',
            gloss: 'book',
            occurrences: 2,
            isCurrent: true,
            entries: [abbottSmith, thayer],
          ),
        ],
        occurrences: const [
          GreekOccurrenceEntry(
            book: 40,
            chapter: 1,
            verse: 1,
            position: 0,
            lemma: 'βίβλος',
            grammar: 'N-NSF',
          ),
          GreekOccurrenceEntry(
            book: 41,
            chapter: 12,
            verse: 26,
            position: 18,
            lemma: 'βίβλος',
            grammar: 'N-DSF',
          ),
          GreekOccurrenceEntry(
            book: 42,
            chapter: 4,
            verse: 17,
            position: 3,
            lemma: 'βιβλίον',
            grammar: 'N-ASN',
          ),
        ],
        parses: [
          for (final (code, grammaticalCase, gender) in const [
            ('N-NSF', 'nominative', 'feminine'),
            ('N-DSF', 'dative', 'feminine'),
            ('N-ASN', 'accusative', 'neuter'),
          ])
            GreekParseEntry(
              code: code,
              partOfSpeech: 'noun',
              tense: '',
              voice: '',
              mood: '',
              grammaticalCase: grammaticalCase,
              person: '',
              number: 'singular',
              gender: gender,
            ),
        ],
        syriacEquivalents: const [
          SyriacEquivalentEntry(
            lexeme: 'כתבא',
            lexemeSyriac: 'ܟܬܒܐ',
            meaning: 'book',
            word: 'כּתָֿבָֿא',
            links: 9,
          ),
        ],
      ).bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pump();
    expect(
      find.textContaining('nominative singular feminine', findRichText: true),
      findsWidgets,
    );
    // Laid out as the Hebrew pane is: the Lexicon tab holds the words built
    // on its root, its own opened on Abbott-Smith's and Thayer's entries.
    expect(find.text('Lexicon'), findsOneWidget);
    expect(find.byTooltip(LexiconSource.abbottSmith.title), findsOneWidget);
    expect(find.byTooltip(LexiconSource.thayer.title), findsOneWidget);
    expect(
      find.textContaining('a written book', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('βιβλίον'), findsOneWidget);
    // And the Peshitta words its dictionary form is rendered by.
    expect(find.text('Peshitta equivalents'), findsOneWidget);
    expect(find.textContaining('כתבא', findRichText: true), findsOneWidget);
    // The Occurrences tab lists the word's own, or every word of its root.
    await tester.tap(find.text('Occurrences'));
    await tester.pumpAndSettle();
    expect(find.text('2 verses'), findsOneWidget);
    await tester.tap(find.text('This parse'));
    await tester.pumpAndSettle();
    expect(find.text('1 verse'), findsOneWidget);
    await tester.tap(find.text('All of βίβλος'));
    await tester.pumpAndSettle();
    expect(find.text('3 verses'), findsOneWidget);
    // The filter narrows by grammar, each value counted, and by word in the
    // whole root.
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Case'), findsOneWidget);
    expect(find.text('Word'), findsOneWidget);
    expect(find.text('feminine · 2'), findsOneWidget);
    await tester.tap(find.text('dative · 1'));
    await tester.pumpAndSettle();
    // A dimension's counts follow the other dimensions' selections, not its
    // own; one left with a single value is not offered.
    expect(find.text('accusative · 1'), findsOneWidget);
    expect(find.text('Gender'), findsNothing);
    Navigator.of(tester.element(find.text('Filter occurrences'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('1 verse'), findsOneWidget);
    expect(find.text('dative'), findsOneWidget);
    // Their verses are asked for in Greek.
    await tester.pump(const Duration(milliseconds: 50));
    expect(rust.verseTextRequests.any((r) => r.greek), isTrue);
  });

  testWidgets(
    'a bookmarked word opens in its own text, the NT switched to it',
    (tester) async {
      final rust = await _pumpWorkspace(
        tester,
        const Size(1400, 900),
        prefs: {
          'book': 0,
          'chapter': 1,
          'reader_layout_mode': 'threePanel',
          'study_workspace_visible': true,
        },
      );
      assignRustSignal['StudyState']!(
        StudyState(
          found: true,
          workspacesJson: study.encodeStudyWorkspaces([
            const study.StudyWorkspace(
              id: 'study',
              name: 'Words',
              words: [
                study.StudyWord(
                  root: 'βίβλος',
                  surface: 'Βίβλος',
                  kind: study.StudyWordKind.form,
                  language: study.StudyWordLanguage.greek,
                ),
                study.StudyWord(
                  root: 'כתב',
                  surface: 'כּתָבָא',
                  language: study.StudyWordLanguage.aramaic,
                  order: 1,
                ),
              ],
            ),
          ]),
          activeWorkspaceId: 'study',
        ).bincodeSerialize(),
        Uint8List(0),
      );
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();

      // A Greek form, read in the Old Testament: the New Testament turns to
      // the Greek, and the pane finds the word by its dictionary form.
      await tester.tap(find.text('Βίβλος'));
      await tester.pump();
      expect(prefs.getBool('nt_greek'), isTrue);
      expect(find.byType(GreekWordSheet), findsOneWidget);
      final greek = rust.greekWordRequests.last;
      expect((greek.book, greek.lemma, greek.word), (0, 'βίβλος', 'Βίβλος'));

      // An Aramaic root turns it back to the Peshitta, and is read as Aramaic.
      await tester.tap(find.text('כתב · כּתָבָא'));
      await tester.pump();
      expect(prefs.getBool('nt_greek'), isFalse);
      final aramaic = rust.wordRequests.last;
      expect(
        (aramaic.word, aramaic.syriac, aramaic.book),
        ('כּתָבָא', true, null),
      );
    },
  );

  testWidgets('a compound Greek word is read under either of its roots', (
    tester,
  ) async {
    final rust = await _pumpWorkspace(
      tester,
      const Size(1366, 744),
      prefs: {'book': 39, 'chapter': 1, 'nt_greek': true},
    );
    tester
        .widget<VerseRow>(_verse(40, 1, 1))
        .onWordTap('Βίβλος', null, 0, 'βίβλος');
    await tester.pump();
    final word = rust.greekWordRequests.single;
    expect(word.root, '');
    GreekWordInfo reply(String root) => GreekWordInfo(
      requestId: word.requestId,
      found: true,
      word: 'ἀγαθοποιός',
      lemma: 'ἀγαθοποιός',
      gloss: 'doing good',
      english: 'doers of good',
      grammar: 'A-GPM',
      grammarDescription: 'adjective, genitive plural masculine',
      name: null,
      root: root,
      roots: const ['ποιέω', 'ἀγαθός'],
      lexemes: [
        GreekLexemeEntry(
          lemma: root,
          gloss: root == 'ποιέω' ? 'to do' : 'good',
          occurrences: 500,
          isCurrent: false,
          entries: const [],
        ),
        const GreekLexemeEntry(
          lemma: 'ἀγαθοποιός',
          gloss: 'doing good',
          occurrences: 1,
          isCurrent: true,
          entries: [],
        ),
      ],
      occurrences: const [],
      parses: const [],
      syriacEquivalents: const [],
    );
    assignRustSignal['GreekWordInfo']!(
      reply('ποιέω').bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pump();
    expect(find.text('to do'), findsOneWidget);
    await tester.tap(find.byTooltip('Read this word under ἀγαθός'));
    await tester.pump();
    expect(rust.greekWordRequests.last.root, 'ἀγαθός');
    assignRustSignal['GreekWordInfo']!(
      reply('ἀγαθός').bincodeSerialize(),
      Uint8List(0),
    );
    await tester.pump();
    expect(find.text('good'), findsOneWidget);
  });

  testWidgets('the Old Testament stays Hebrew, right to left', (tester) async {
    final rust = await _pumpWorkspace(
      tester,
      const Size(1366, 744),
      prefs: {'nt_greek': true},
    );
    expect(rust.chapterRequests.every((r) => !r.greek), isTrue);
    expect(
      tester.widget<VerseRow>(_verse(1, 1, 1)).sourceDirection,
      TextDirection.rtl,
    );
  });
}

void greekToggleTests() {
  testWidgets('the bar names the source text and switches Aramaic and Greek', (
    tester,
  ) async {
    final rust = await _pumpWorkspace(
      tester,
      const Size(1366, 744),
      prefs: {'book': 39, 'chapter': 1, 'nt_greek': true},
    );
    expect(find.byTooltip('Greek · switch to English'), findsOneWidget);
    expect(find.byTooltip('Greek · switch to Aramaic'), findsOneWidget);
    // The books are named from the Greek, and from the Peshitta after.
    expect(find.textContaining('Matthaios'), findsWidgets);
    expect(find.text('Ματθαῖος'), findsWidgets);

    rust.chapterRequests.clear();
    await tester.tap(find.byKey(const ValueKey('reader-nt-text-toggle')));
    await tester.pump();
    rust.deliverAll();
    await tester.pumpAndSettle();
    expect(
      rust.chapterRequests.where((r) => r.book == 40).every((r) => !r.greek),
      isTrue,
    );
    expect(find.byTooltip('Aramaic · switch to English'), findsOneWidget);
    expect(find.byTooltip('Aramaic · switch to Greek'), findsOneWidget);
    expect(find.textContaining('Matthaios'), findsNothing);
    expect(find.textContaining('Mattai'), findsWidgets);
    expect(find.text('Ματθαῖος'), findsNothing);
    expect(find.text('מַתַּי'), findsWidgets);
    expect(
      tester.widget<VerseRow>(_verse(40, 1, 1)).sourceDirection,
      TextDirection.rtl,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('nt_greek'), isFalse);
  });

  testWidgets('in the Old Testament the toggle says Hebrew and Greek is gone', (
    tester,
  ) async {
    await _pumpWorkspace(tester, const Size(1366, 744));
    expect(find.byTooltip('Hebrew · switch to English'), findsOneWidget);
    expect(find.byKey(const ValueKey('reader-nt-text-toggle')), findsNothing);
  });

  testWidgets('the English alone has no interlinear or rapid reading', (
    tester,
  ) async {
    await _pumpWorkspace(
      tester,
      const Size(1366, 744),
      prefs: {'reader_text': 'english'},
    );
    expect(find.byTooltip('English · switch to Side by side'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('reader-interlinear-toggle')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('reader-rapid-toggle')), findsNothing);
  });

  commentaryTests();
}

Future<_FakeRust> _pumpCommentaryReader(
  WidgetTester tester, {
  List<SaveCommentaryNote>? saved,
  List<DeleteCommentaryNote>? deleted,
  int book = 0,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    ...prefs,
    'book': book,
    'chapter': 1,
    study.studyWorkspacesKey: study.encodeStudyWorkspaces([
      const study.StudyWorkspace(id: 'study', name: 'Study'),
    ]),
    study.activeStudyWorkspaceKey: 'study',
  });
  final rust = _FakeRust();
  await tester.pumpWidget(
    MaterialApp(
      home: BibleReaderPage(
        sendChapterRequest: rust.onRequest,
        sendStudyStateRequest: rust.onStudyRequest,
        sendCommentaryRequest: (_) {},
        sendReadingPlanSignal: (_) {},
        sendApologeticsRequest: (_) {},
        sendOutlinesRequest: (_) {},
        saveCommentaryNote: saved?.add ?? (_) {},
        deleteCommentaryNote: deleted?.add ?? (_) {},
        saveStudyState: rust.onStudySave,
        sendWordInfoRequest: rust.onWordInfo,
        sendWordOccurrencesRequest: rust.onOccurrences,
        sendVerseTextsRequest: rust.onVerseTexts,
      ),
    ),
  );
  await tester.pump();
  rust.deliverAll();
  await tester.pumpAndSettle();
  return rust;
}

/// Rust's answer with [notes], through the entry point real signals use.
void _deliverCommentary(List<CommentaryNote> notes) {
  assignRustSignal['CommentaryNotes']!(
    CommentaryNotes(
      notes: [
        for (final note in notes)
          CommentaryNoteEntry(id: note.id, noteJson: jsonEncode(note.toJson())),
      ],
      builtin: const [],
    ).bincodeSerialize(),
    Uint8List(0),
  );
}

void commentaryTests() {
  testWidgets('commentary is written from a verse menu, marked, linked into a '
      'study and hidden from the text', (tester) async {
    final saved = <SaveCommentaryNote>[];
    final deleted = <DeleteCommentaryNote>[];
    await _pumpCommentaryReader(tester, saved: saved, deleted: deleted);
    expect(find.byKey(const ValueKey('verse-commentary-3')), findsNothing);
    // With no commentary there is nothing to show or hide.
    expect(
      find.byKey(const ValueKey('reader-commentary-toggle')),
      findsNothing,
    );

    await tester.longPress(find.byKey(const ValueKey('verse-number-3')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add commentary'));
    await tester.pumpAndSettle();
    expect(find.text('Add commentary'), findsOneWidget);
    // An empty note is refused.
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(find.text('Write the note.'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('passage-note-text')),
        matching: find.byType(TextField),
      ),
      'Light *before* the sun',
    );
    await tester.enterText(
      find.byKey(const ValueKey('passage-note-title')),
      '  The first day  ',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    final json = jsonDecode(saved.single.noteJson) as Map<String, dynamic>;
    expect(json['text'], 'Light *before* the sun');
    expect(json['title'], 'The first day');
    expect(json['anchors'], [
      {'book': 0, 'chapter': 1, 'verse': 3},
    ]);
    final marker = find.byKey(const ValueKey('verse-commentary-3'));
    expect(marker, findsOneWidget);

    // On a narrow screen the marker opens the chapter's commentary in a
    // sheet, from which the note links into the study.
    await tester.tap(marker);
    await tester.pumpAndSettle();
    expect(find.byType(CommentaryPanel), findsOneWidget);
    expect(find.text('Light before the sun'), findsOneWidget);
    expect(find.text('The first day'), findsOneWidget);
    await tester.tap(find.byTooltip('Commentary options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to study'));
    await tester.pumpAndSettle();
    final workspace = study
        .decodeStudyWorkspaces(
          (await SharedPreferences.getInstance()).getString(
            study.studyWorkspacesKey,
          ),
        )
        .single;
    expect(workspace.notes.single.commentaryId, saved.single.id);
    expect(workspace.notes.single.text, 'Light *before* the sun');

    // Deleting it leaves the study its copy.
    await tester.tap(find.byTooltip('Commentary options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('The study linking to it keeps a copy'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(deleted.single.id, saved.single.id);
    expect(find.byKey(const ValueKey('verse-commentary-3')), findsNothing);
  });

  testWidgets('words chosen in either text, across verses, anchor a note', (
    tester,
  ) async {
    final saved = <SaveCommentaryNote>[];
    await _pumpCommentaryReader(tester, saved: saved);
    VerseRow row(int verse) => tester.widget<VerseRow>(_verse(1, 1, verse));
    row(3).onWordMenu!('מלה', null, 6, 'מלל', const Offset(300, 200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select words for commentary'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('word-selection-bar')), findsOneWidget);
    expect(find.text('Bereshit 1:3 · words 7–7'), findsOneWidget);
    expect(row(3).selectedPositions, {6});

    // A tap on an English word ends the span at the word it renders, here
    // before the first.
    row(3).onTranslationWordTap!(
      const TranslationWordEntry(chapter: 1, verse: 3, position: 4),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bereshit 1:3 · words 5–7'), findsOneWidget);
    final english = row(3).translationWordSelected!;
    expect(
      english(const TranslationWordEntry(chapter: 1, verse: 3, position: 4)),
      isTrue,
    );
    expect(
      english(const TranslationWordEntry(chapter: 1, verse: 3, position: 3)),
      isFalse,
    );

    // A tap on a Hebrew word moves that end there, a verse back, rather than
    // opening the word.
    row(2).onWordTap('מלה', null, 2, 'מלל');
    await tester.pumpAndSettle();
    expect(find.byType(WordInfoSheet), findsNothing);
    expect(row(2).selectedPositions, {for (var p = 2; p < 11; p++) p});
    expect(row(3).selectedPositions, {0, 1, 2, 3, 4, 5, 6});
    expect(find.text('Bereshit 1:2 word 3–3 word 7'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('word-selection-comment')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('passage-note-text')),
        matching: find.byType(TextField),
      ),
      'On these words',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    final anchor =
        ((jsonDecode(saved.single.noteJson) as Map<String, dynamic>)['anchors']
                    as List)
                .single
            as Map<String, dynamic>;
    expect(anchor, {
      'book': 0,
      'chapter': 1,
      'verse': 2,
      'endVerse': 3,
      'startWord': 2,
      'endWord': 6,
    });
    expect(find.byKey(const ValueKey('word-selection-bar')), findsNothing);
    expect(row(3).selectedPositions, isEmpty);
    // Its words are underlined in both texts.
    expect(row(3).commentaryPositions, {0, 1, 2, 3, 4, 5, 6});
    expect(
      row(3).translationCommentary!(
        const TranslationWordEntry(chapter: 1, verse: 2, position: 1),
      ),
      isFalse,
    );
    expect(
      row(3).translationCommentary!(
        const TranslationWordEntry(chapter: 1, verse: 2, position: 2),
      ),
      isTrue,
    );
  });

  testWidgets('a highlight in either text becomes the selection', (
    tester,
  ) async {
    await _pumpCommentaryReader(tester);
    VerseRow row(int verse) => tester.widget<VerseRow>(_verse(1, 1, verse));
    row(2).onSourceWordsSelected!(3, 5);
    await tester.pumpAndSettle();
    expect(find.text('Bereshit 1:2 · words 4–6'), findsOneWidget);
    expect(row(2).selectedPositions, {3, 4, 5});

    // A new highlight replaces it, whatever order its words come in.
    row(4).onTranslationWordsSelected!(const [
      TranslationWordEntry(chapter: 1, verse: 4, position: 2),
      TranslationWordEntry(chapter: 1, verse: 3, position: 9),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Bereshit 1:3 word 10–4 word 3'), findsOneWidget);
    expect(row(2).selectedPositions, isEmpty);
    expect(row(3).selectedPositions, {9, 10});
    expect(row(4).selectedPositions, {0, 1, 2});
  });

  testWidgets('a verse links to a note already written, and unlinks from it', (
    tester,
  ) async {
    final saved = <SaveCommentaryNote>[];
    await _pumpCommentaryReader(tester, saved: saved);
    final time = DateTime.fromMillisecondsSinceEpoch(1);
    _deliverCommentary([
      CommentaryNote(
        id: 'light',
        anchors: const [study.StudyPassage(bookIndex: 0, chapter: 1, verse: 3)],
        text: 'Light',
        created: time,
        updated: time,
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('verse-commentary-5')), findsNothing);

    await tester.longPress(find.byKey(const ValueKey('verse-number-5')).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Link to a note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Link to a note'));
    await tester.pumpAndSettle();
    expect(find.text('Link Bereshit 1:5 to a note'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pick-commentary-light')));
    await tester.pumpAndSettle();
    List<Object?> anchors() =>
        (jsonDecode(saved.last.noteJson) as Map<String, dynamic>)['anchors']
            as List;
    expect(anchors(), [
      {'book': 0, 'chapter': 1, 'verse': 3},
      {'book': 0, 'chapter': 1, 'verse': 5},
    ]);
    expect(find.byKey(const ValueKey('verse-commentary-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('verse-commentary-5')), findsOneWidget);

    // Editing shows the passages as chips over the note, which has the focus.
    await tester.tap(find.byKey(const ValueKey('verse-commentary-5')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Commentary options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit commentary'));
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const ValueKey('passage-note-text')),
              matching: find.byType(TextField),
            ),
          )
          .focusNode
          ?.hasFocus,
      isTrue,
    );
    await tester.tap(find.byTooltip('Unlink this passage').first);
    await tester.pumpAndSettle();
    // The last passage stays.
    expect(find.byTooltip('Unlink this passage'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(anchors(), [
      {'book': 0, 'chapter': 1, 'verse': 5},
    ]);
    expect(find.byKey(const ValueKey('verse-commentary-3')), findsNothing);
  });

  testWidgets('a passage is added to a note by choosing it in the reader', (
    tester,
  ) async {
    final saved = <SaveCommentaryNote>[];
    await _pumpCommentaryReader(tester, saved: saved);
    final time = DateTime.fromMillisecondsSinceEpoch(1);
    _deliverCommentary([
      CommentaryNote(
        id: 'light',
        anchors: const [study.StudyPassage(bookIndex: 0, chapter: 1, verse: 3)],
        text: 'Light',
        created: time,
        updated: time,
      ),
    ]);
    await tester.pumpAndSettle();
    VerseRow row(int verse) => tester.widget<VerseRow>(_verse(1, 1, verse));
    Finder segment(String label) => find.descendant(
      of: find.byKey(const ValueKey('passage-scope')),
      matching: find.text(label),
    );
    final bar = find.byKey(const ValueKey('word-selection-bar'));

    await tester.tap(find.byKey(const ValueKey('verse-commentary-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Commentary options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit commentary'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('passage-note-text')),
        matching: find.byType(TextField),
      ),
      'Light, rewritten',
    );
    await tester.tap(find.byKey(const ValueKey('passage-add')));
    await tester.pumpAndSettle();
    // The dialog and the sheet give way to the reader, which asks for a
    // word or a verse.
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CommentaryPanel), findsNothing);
    expect(find.byKey(const ValueKey('passage-pick-prompt')), findsOneWidget);

    // A word starts a span of words, and another ends it.
    row(4).onWordTap('מלה', null, 1, 'מלל');
    await tester.pumpAndSettle();
    row(4).onWordTap('מלה', null, 3, 'מלל');
    await tester.pumpAndSettle();
    expect(find.text('Bereshit 1:4 · words 2–4'), findsOneWidget);
    expect(row(4).selectedPositions, {1, 2, 3});

    // It widens to its verse and its chapter, and narrows back.
    await tester.tap(segment('Verse'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: bar, matching: find.text('Bereshit 1:4')),
      findsOneWidget,
    );
    expect(row(4).selectedPositions, hasLength(11));
    await tester.tap(segment('Chapter'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: bar, matching: find.text('Bereshit 1')),
      findsOneWidget,
    );
    expect(row(2).selectedPositions, hasLength(11));
    await tester.tap(segment('Words'));
    await tester.pumpAndSettle();
    expect(find.text('Bereshit 1:4 · words 2–4'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('passage-pick-done')));
    await tester.pumpAndSettle();
    // Back in the dialog, the note as it was left.
    expect(find.text('Bereshit 1:4 · words 2–4'), findsOneWidget);
    expect(find.text('Light, rewritten'), findsOneWidget);
    expect(find.byKey(const ValueKey('word-selection-bar')), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    final json = jsonDecode(saved.last.noteJson) as Map<String, dynamic>;
    expect(json['text'], 'Light, rewritten');
    expect(json['anchors'], [
      {'book': 0, 'chapter': 1, 'verse': 3},
      {'book': 0, 'chapter': 1, 'verse': 4, 'startWord': 1, 'endWord': 3},
    ]);
  });

  testWidgets('choosing a passage starts from it, takes verses, and can be '
      'cancelled', (tester) async {
    await _pumpCommentaryReader(tester);
    final time = DateTime.fromMillisecondsSinceEpoch(1);
    _deliverCommentary([
      CommentaryNote(
        id: 'light',
        anchors: const [
          study.StudyPassage(
            bookIndex: 0,
            chapter: 1,
            verse: 3,
            startWord: 2,
            endWord: 4,
          ),
        ],
        text: 'Light',
        created: time,
        updated: time,
      ),
    ]);
    await tester.pumpAndSettle();
    VerseRow row(int verse) => tester.widget<VerseRow>(_verse(1, 1, verse));

    await tester.tap(find.byKey(const ValueKey('verse-commentary-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Commentary options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit commentary'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('passage-chip-0')));
    await tester.pumpAndSettle();
    expect(row(3).selectedPositions, {2, 3, 4});
    // Verses tapped choose a range of verses.
    row(5).onTap();
    await tester.pumpAndSettle();
    row(6).onTap();
    await tester.pumpAndSettle();
    expect(find.text('Bereshit 1:5–6'), findsOneWidget);
    // Words can't be had back from verses alone.
    final words = tester.widget<SegmentedButton<PassageScope>>(
      find.byKey(const ValueKey('passage-scope')),
    );
    expect(words.segments.first.enabled, isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    // The dialog is back, its passage unchanged.
    expect(find.text('Bereshit 1:3 · words 3–5'), findsOneWidget);
    expect(find.byKey(const ValueKey('word-selection-bar')), findsNothing);
  });

  testWidgets('Peshitta English, naming no words, chooses whole verses', (
    tester,
  ) async {
    await _pumpCommentaryReader(tester, book: 39);
    VerseRow row(int verse) => tester.widget<VerseRow>(_verse(40, 1, verse));
    row(3).onTranslationVerseSelected!();
    await tester.pumpAndSettle();
    final bar = find.byKey(const ValueKey('word-selection-bar'));
    expect(bar, findsOneWidget);
    expect(row(3).selectedPositions, hasLength(11));
    expect(row(3).translationVerseSelected, isTrue);
    expect(row(4).translationVerseSelected, isFalse);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('passage-scope')),
        matching: find.text('Chapter'),
      ),
    );
    await tester.pumpAndSettle();
    expect(row(4).translationVerseSelected, isTrue);
  });

  testWidgets('a passage begun in one reader tab is chosen in another', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final saved = <SaveCommentaryNote>[];
    final rust = await _pumpCommentaryReader(
      tester,
      saved: saved,
      prefs: {
        'reader_tabs': ['primary', 'two'],
        'reader_active_tab': 'primary',
        'reader_tabs_tiled': true,
        'reader_session_two_book': 39,
        'reader_session_two_chapter': 1,
      },
    );
    for (var i = 0; i < 3; i++) {
      rust.deliverAll();
      await tester.pumpAndSettle();
    }
    final bar = find.byKey(const ValueKey('word-selection-bar'));

    // Begun on Genesis 1:3 in the first tab's menu...
    await tester.longPress(
      find.descendant(
        of: _verse(1, 1, 3),
        matching: find.byKey(const ValueKey('verse-number-3')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add commentary'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('passage-note-text')),
        matching: find.byType(TextField),
      ),
      'Fulfilled',
    );
    await tester.tap(find.byKey(const ValueKey('passage-add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('passage-pick-prompt')), findsOneWidget);

    // ...the passage is chosen in the second, which then shows the bar.
    VerseRow nt(int verse) => tester.widget<VerseRow>(_verse(40, 1, verse));
    nt(5).onWordTap('מלה', null, 1, 'מלל');
    await tester.pumpAndSettle();
    nt(5).onWordTap('מלה', null, 2, 'מלל');
    await tester.pumpAndSettle();
    expect(nt(5).selectedPositions, {1, 2});
    expect(bar, findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('reader:two')),
        matching: bar,
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('passage-pick-prompt')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('passage-pick-done')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(
      (jsonDecode(saved.single.noteJson) as Map<String, dynamic>)['anchors'],
      [
        {'book': 0, 'chapter': 1, 'verse': 3},
        {'book': 39, 'chapter': 1, 'verse': 5, 'startWord': 1, 'endWord': 2},
      ],
    );
    expect(bar, findsNothing);
  });

  testWidgets('escape or cancel drops a word selection', (tester) async {
    await _pumpCommentaryReader(tester);
    VerseRow row() => tester.widget<VerseRow>(_verse(1, 1, 2));
    for (final cancel in [true, false]) {
      row().onWordMenu!('מלה', null, 3, 'מלל', const Offset(300, 200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select words for commentary'));
      await tester.pumpAndSettle();
      expect(row().selectedPositions, {3});
      if (cancel) {
        await tester.tap(find.text('Cancel'));
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      }
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('word-selection-bar')), findsNothing);
      expect(row().selectedPositions, isEmpty);
    }
  });

  testWidgets('opening and closing a side panel keeps the reader and its '
      'verses built', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpCommentaryReader(tester);
    final time = DateTime.fromMillisecondsSinceEpoch(1);
    _deliverCommentary([
      CommentaryNote(
        id: 'note',
        anchors: [const study.StudyPassage(bookIndex: 0, chapter: 1, verse: 2)],
        text: 'Margin note',
        created: time,
        updated: time,
      ),
    ]);
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('commentary-note'));
    expect(card, findsOneWidget);
    final pages = tester.state(find.byType(PageView));
    final verse = tester.state(_verse(1, 1, 2));
    final width = tester.getSize(_verse(1, 1, 2)).width;

    // The panel narrows the reader past where the margin fits.
    final studyButton = find.byWidgetPredicate(
      (w) => w is IconButton && w.tooltip == 'Study workspace',
    );
    await tester.tap(studyButton.first);
    await tester.pump();
    expect(find.byType(StudyWorkspacePanel), findsOneWidget);
    expect(card, findsNothing);
    expect(tester.getSize(_verse(1, 1, 2)).width, isNot(width));
    expect(tester.state(find.byType(PageView)), same(pages));
    expect(tester.state(_verse(1, 1, 2)), same(verse));

    await tester.tap(studyButton.first);
    await tester.pump();
    expect(find.byType(StudyWorkspacePanel), findsNothing);
    expect(card, findsOneWidget);
    expect(tester.getSize(_verse(1, 1, 2)).width, width);
    expect(tester.state(find.byType(PageView)), same(pages));
    expect(tester.state(_verse(1, 1, 2)), same(verse));
  });

  testWidgets('a wide reader shows commentary in its margin, which the bar '
      'toggles off', (tester) async {
    tester.view.physicalSize = const Size(1800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpCommentaryReader(tester);
    final time = DateTime.fromMillisecondsSinceEpoch(1);
    _deliverCommentary([
      CommentaryNote(
        id: 'range',
        anchors: [
          const study.StudyPassage(
            bookIndex: 0,
            chapter: 1,
            verse: 2,
            endVerse: 4,
          ),
        ],
        text: 'Margin note',
        created: time,
        updated: time,
      ),
    ]);
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('commentary-range'));
    expect(card, findsOneWidget);
    // Level with the verse it starts at, beside the text.
    final verse = tester.getRect(_verse(1, 1, 2));
    final note = tester.getRect(card);
    expect(note.left, greaterThan(verse.right));
    expect((note.top - verse.top).abs(), lessThan(8));
    expect(find.byKey(const ValueKey('verse-commentary-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('verse-commentary-3')), findsNothing);
    // No taller than its verse, and only its text: what it is on waits
    // for the whole note, which a tap opens.
    expect(note.bottom, lessThanOrEqualTo(verse.bottom + 1));
    expect(
      find.descendant(of: card, matching: find.byType(CommentaryReferences)),
      findsNothing,
    );
    await tester.tap(card);
    await tester.pumpAndSettle();
    final whole = find.byKey(const ValueKey('commentary-popout-range'));
    expect(whole, findsOneWidget);
    expect(
      find.descendant(of: whole, matching: find.byType(CommentaryReferences)),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('commentary-popout-close')));
    await tester.pumpAndSettle();
    expect(whole, findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('reader-commentary-toggle')).first,
    );
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(find.byKey(const ValueKey('verse-commentary-2')), findsNothing);
    expect(
      (await SharedPreferences.getInstance()).getBool(
        'reader_commentary_in_text',
      ),
      isFalse,
    );
  });

  testWidgets('several notes on one verse are shown one at a time, stepped '
      'through with arrows, in the verse\'s height', (tester) async {
    tester.view.physicalSize = const Size(1800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpCommentaryReader(tester);
    final time = DateTime.fromMillisecondsSinceEpoch(1);
    _deliverCommentary([
      for (var i = 0; i < 4; i++)
        CommentaryNote(
          id: 'n$i',
          anchors: [
            const study.StudyPassage(bookIndex: 0, chapter: 1, verse: 2),
          ],
          text: 'Note $i',
          created: time,
          updated: time,
        ),
    ]);
    await tester.pumpAndSettle();
    Finder note(int i) => find.byKey(ValueKey('commentary-n$i'));
    String count() => tester
        .widget<Text>(find.byKey(const ValueKey('commentary-group-count')))
        .data!;
    expect(note(0), findsOneWidget);
    expect(note(1), findsNothing);
    expect(count(), '1/4');
    // The note has the verse's height to itself, and no more.
    final verse = tester.getRect(_verse(1, 1, 2));
    final shown = tester.getRect(note(0));
    expect(shown.bottom, lessThanOrEqualTo(verse.bottom + 1));
    expect(shown.height, greaterThan(verse.height / 2));

    await tester.tap(find.byKey(const ValueKey('commentary-group-next')));
    await tester.pump();
    expect(note(0), findsNothing);
    expect(note(1), findsOneWidget);
    expect(count(), '2/4');
    // Back from the first goes round to the last.
    await tester.tap(find.byKey(const ValueKey('commentary-group-previous')));
    await tester.tap(find.byKey(const ValueKey('commentary-group-previous')));
    await tester.pump();
    expect(note(3), findsOneWidget);
    expect(count(), '4/4');

    await tester.tap(note(3));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('commentary-popout-n3')), findsOneWidget);
    // The whole notes are stepped through in the popout too.
    String popoutCount() => tester
        .widget<Text>(find.byKey(const ValueKey('commentary-popout-count')))
        .data!;
    expect(popoutCount(), '4/4');
    await tester.tap(find.byKey(const ValueKey('commentary-popout-next')));
    await tester.pump();
    expect(find.byKey(const ValueKey('commentary-popout-n0')), findsOneWidget);
    expect(find.byKey(const ValueKey('commentary-popout-n3')), findsNothing);
    expect(popoutCount(), '1/4');
    await tester.tap(find.byKey(const ValueKey('commentary-popout-next')));
    await tester.pump();
    expect(find.byKey(const ValueKey('commentary-popout-n1')), findsOneWidget);
    // Closed, the margin shows the note last read.
    await tester.tap(find.byKey(const ValueKey('commentary-popout-close')));
    await tester.pumpAndSettle();
    expect(note(1), findsOneWidget);
    expect(count(), '2/4');
  });
}
