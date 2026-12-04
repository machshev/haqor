import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/reader_page.dart';

/// Answers [GetChapter] requests the way the Rust side would, so the reader
/// finishes its initial load and the app bar (with the reader menu) appears.
class _FakeRust {
  final List<GetChapter> pending = [];
  final List<GetStudyState> studyRequests = [];
  final List<SaveStudyState> studySaves = [];
  final List<Object> planSignals = [];

  void onPlanSignal(Object signal) => planSignals.add(signal);

  /// The plan changes sent, each as its signal's type name.
  List<T> planSignalsOf<T>() => planSignals.whereType<T>().toList();

  /// Answer as Rust does after a change or a sync: with every plan.
  void deliverPlans(List<ReadingPlanEntry> plans, {bool ok = true}) {
    assignRustSignal['ReadingPlans']!(
      ReadingPlans(ok: ok, plans: plans).bincodeSerialize(),
      Uint8List(0),
    );
  }

  void onStudyRequest(GetStudyState request) => studyRequests.add(request);
  void onStudySave(SaveStudyState request) => studySaves.add(request);

  void onRequest(GetChapter request) => pending.add(request);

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
          for (var v = 1; v <= 5; v++)
            VerseEntry(
              verse: v,
              text: 'ספר${request.book} פרק${request.chapter} פסוק$v',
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

/// Pumps the reader with reading plans an older version saved in its
/// preferences and opens the plan sheet.
Future<_FakeRust> _openPlanSheet(
  WidgetTester tester, {
  required List<String>? plans,
  Map<String, Object> extra = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    'book': 0,
    'chapter': 1,
    'reading_plans': ?plans,
    ...extra,
  });
  final rust = _FakeRust();
  await tester.pumpWidget(
    MaterialApp(
      home: BibleReaderPage(
        sendChapterRequest: rust.onRequest,
        sendStudyStateRequest: rust.onStudyRequest,
        sendCommentaryRequest: (_) {},
        sendApologeticsRequest: (_) {},
        sendOutlinesRequest: (_) {},
        saveCommentaryNote: (_) {},
        deleteCommentaryNote: (_) {},
        saveStudyState: rust.onStudySave,
        sendReadingPlanSignal: rust.onPlanSignal,
      ),
    ),
  );
  await tester.pump();
  rust.deliverAll();
  await tester.pump();

  // The overflow menu exists in both layouts — it still holds settings and
  // about when the reader actions are inline — so the inline button has to be
  // looked for first. Checking the menu first sent every wide-surface test into
  // a menu that has no reading-plan item in it.
  final inline = find.byTooltip('Reading plan');
  if (inline.evaluate().isNotEmpty) {
    await tester.tap(inline);
  } else {
    await tester.tap(find.byTooltip('Reader options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reading plan'));
  }
  await tester.pumpAndSettle();
  return rust;
}

void main() {
  testWidgets('reader actions collapse into the menu on compact screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(449, 800);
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
          sendApologeticsRequest: (_) {},
          sendOutlinesRequest: (_) {},
          saveCommentaryNote: (_) {},
          deleteCommentaryNote: (_) {},
          saveStudyState: rust.onStudySave,
          sendReadingPlanSignal: rust.onPlanSignal,
        ),
      ),
    );
    await tester.pump();
    rust.deliverAll();
    await tester.pump();

    expect(find.byTooltip('Reading plan'), findsNothing);
    expect(find.byTooltip('Reader options'), findsOneWidget);
    await tester.tap(find.byTooltip('Reader options'));
    await tester.pumpAndSettle();
    expect(find.text('Reading plan'), findsOneWidget);
  });

  testWidgets('plan row shows progress stats', (tester) async {
    final yesterday = DateTime.now()
        .subtract(const Duration(days: 1))
        .millisecondsSinceEpoch;
    await _openPlanSheet(tester, plans: ['0|1,2,3@$yesterday']);
    expect(find.text('3/50 chapters'), findsOneWidget);
    expect(find.text('Next: chapter 4 · read yesterday'), findsOneWidget);
  });

  testWidgets('a plan time outside the date range is read as unknown', (
    tester,
  ) async {
    await _openPlanSheet(tester, plans: ['0|1,2@99999999999999999']);
    expect(find.text('2/50 chapters'), findsOneWidget);
  });

  testWidgets('one wrongly typed preference does not abort the load', (
    tester,
  ) async {
    await _openPlanSheet(
      tester,
      plans: ['0|1,2,3'],
      extra: {
        'cross_reference_min_score': 0,
        'font_size': 18,
        'show_cantillation': 'yes',
      },
    );
    expect(find.text('3/50 chapters'), findsOneWidget);
  });

  testWidgets('deleting a plan asks for confirmation first', (tester) async {
    final rust = await _openPlanSheet(tester, plans: ['0|1,2,3']);
    await tester.tap(find.byTooltip('Remove plan'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Bereshit?'), findsOneWidget);

    // Cancel keeps the plan, on screen and in the database.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('3/50 chapters'), findsOneWidget);
    expect(rust.planSignalsOf<RemoveReadingPlan>(), isEmpty);

    // Confirming removes it.
    await tester.tap(find.byTooltip('Remove plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('3/50 chapters'), findsNothing);
    expect(find.text('Add a book to start a reading plan.'), findsOneWidget);
    final removed = rust.planSignalsOf<RemoveReadingPlan>().single;
    expect(removed.book, 0);
  });

  testWidgets('editing the position rewrites progress', (tester) async {
    final rust = await _openPlanSheet(tester, plans: ['0|1,2,3']);
    await tester.tap(find.byTooltip('Edit position'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Tap the chapter you want to read next'),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('11')),
    );
    await tester.pumpAndSettle();
    expect(find.text('10/50 chapters'), findsOneWidget);
    expect(find.textContaining('Next: chapter 11'), findsOneWidget);
    final next = rust.planSignalsOf<SetReadingPlanNext>().single;
    expect((next.book, next.nextChapter), (0, 11));
  });

  testWidgets('mark all read completes the plan', (tester) async {
    await _openPlanSheet(tester, plans: ['0|1,2,3']);
    await tester.tap(find.byTooltip('Edit position'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.text('50/50 chapters'), findsOneWidget);
    expect(find.textContaining('Complete'), findsOneWidget);
    expect(find.byTooltip('Plan complete'), findsOneWidget);
  });

  testWidgets('older preference plans are handed to the progress database', (
    tester,
  ) async {
    final rust = await _openPlanSheet(tester, plans: ['0|1@1700000000000,2']);
    expect(find.text('2/50 chapters'), findsOneWidget);
    final import = rust.planSignalsOf<ImportReadingPlans>().single;
    expect(import.plans.single.book, 0);
    expect(
      [
        for (final c in import.plans.single.chapters)
          (c.chapter, c.completedEpoch),
      ],
      [(1, 1700000000), (2, null)],
    );
    expect(rust.planSignalsOf<GetReadingPlans>(), isEmpty);

    // Once Rust holds them the preferences are dropped.
    rust.deliverPlans(import.plans);
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('reading_plans'), isFalse);
    expect(find.text('2/50 chapters'), findsOneWidget);
  });

  testWidgets('without older plans the reader asks Rust for them', (
    tester,
  ) async {
    final rust = await _openPlanSheet(tester, plans: null);
    expect(rust.planSignalsOf<GetReadingPlans>(), hasLength(1));
    expect(rust.planSignalsOf<ImportReadingPlans>(), isEmpty);
    expect(find.text('Add a book to start a reading plan.'), findsOneWidget);

    // Plans synced from another device show in the open sheet.
    rust.deliverPlans([
      ReadingPlanEntry(
        book: 0,
        chapters: [
          for (var c = 1; c <= 4; c++)
            ReadingPlanChapter(chapter: c, completedEpoch: null),
        ],
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('4/50 chapters'), findsOneWidget);
  });

  testWidgets('a plan synced from another device can be edited', (
    tester,
  ) async {
    final rust = await _openPlanSheet(tester, plans: null);
    rust.deliverPlans([ReadingPlanEntry(book: 0, chapters: const [])]);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit position'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('2')),
    );
    await tester.pumpAndSettle();
    final next = rust.planSignalsOf<SetReadingPlanNext>().single;
    expect((next.book, next.nextChapter), (0, 2));
  });
}
