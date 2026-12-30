import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/lexicon/early_alphabet_page.dart';
import 'package:haqor/src/lexicon/semitic_sounds_page.dart';
import 'package:haqor/src/commentary_links.dart';
import 'package:haqor/src/element_link.dart';
import 'package:haqor/src/element_ref.dart';
import 'package:haqor/src/reference_page.dart';
import 'package:haqor/src/symbol_histories.dart';
import 'package:haqor/src/symbol_history_page.dart';
import 'package:haqor/src/verse_counts.dart';
import 'package:haqor/src/winter_feasts_page.dart';
import 'package:haqor/src/winter_feasts_table.dart';
import 'package:haqor/src/winter_feasts_traditions.dart';

void main() {
  testWidgets('lists the reference pages and opens them', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReferencePage()));
    expect(find.text('Tutor reference'), findsOneWidget);
    expect(find.text('Semitic sounds'), findsOneWidget);
    expect(find.text('The earliest alphabet'), findsOneWidget);

    await tester.tap(find.text('Semitic sounds'));
    await tester.pumpAndSettle();
    expect(find.byType(SemiticSoundsPage), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('𐎀 𐎛 𐎜'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('𐎀 𐎛 𐎜'), findsOneWidget);
    expect(find.text('PHOENICIAN'), findsOneWidget);
    expect(find.text('𐤀'), findsOneWidget);
    expect(find.text('ܐ'), findsOneWidget);
    expect(find.text('𐡀'), findsOneWidget);
    expect(find.text('𐩱'), findsOneWidget);
    expect(find.text('𐪑'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('The earliest alphabet'));
    await tester.pumpAndSettle();
    expect(find.byType(EarlyAlphabetPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a verse link closes the shelf and goes to the passage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    (int, int, int)? went;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => ReferencePage.open(
              context,
              onNavigateToPassage: (b, c, v) => went = (b, c, v),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semitic sounds'));
    await tester.pumpAndSettle();
    final link = find.text('Dan 2:32');
    await tester.scrollUntilVisible(
      link,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(went, isNotNull);
    expect(find.byType(ReferencePage), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('the winter feasts page opens and reads to its end on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ReferencePage()));
    final entry = find.text('Christmas and Chanukkah');
    await tester.scrollUntilVisible(
      entry,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(WinterFeastsPage), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sources'),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 100,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the traditions show by feast and by origin', (tester) async {
    tester.view.physicalSize = const Size(400, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: WinterFeastsPage()));
    expect(find.text('Mistletoe'), findsOneWidget);
    expect(find.text('The dreidel'), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<WinterFeast>),
        matching: find.text('Chanukkah'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mistletoe'), findsNothing);
    expect(find.text('The dreidel'), findsOneWidget);
    await tester.tap(find.textContaining('Its own '));
    await tester.pumpAndSettle();
    expect(find.text('The dreidel'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the table of feasts opens an element and a feast', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: WinterFeastsPage()));
    final element = find.text('Lights outside or at the door');
    await tester.scrollUntilVisible(
      element,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(element);
    await tester.pumpAndSettle();
    await tester.tap(element);
    await tester.pumpAndSettle();
    expect(find.textContaining('round about the houses'), findsOneWidget);
    final feast = find.text(TableFeast.yule.label);
    await tester.ensureVisible(feast);
    await tester.pumpAndSettle();
    await tester.tap(feast);
    await tester.pumpAndSettle();
    expect(find.text('Yule: The north, at midwinter.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    for (final e in feastElements) {
      expect(e.clear.intersection(e.partly), isEmpty, reason: e.name);
    }
  });

  test('every passage the winter feasts page links exists', () {
    final all = [
      winterFeastsIntro,
      for (final r in winterFeastsCompared) ...[r.christmas, r.chanukkah],
      for (final s in winterFeastsSections) s.text,
      for (final t in winterTraditions) t.text,
    ].join('\n');
    final hrefs = [
      for (final m in RegExp(r'\]\((haqor:[^)]*)\)').allMatches(all)) m[1]!,
    ];
    expect(hrefs, isNotEmpty);
    for (final href in hrefs) {
      final passage = elementFromHref(href)?.passage;
      expect(passage, isNotNull, reason: href);
      final verses = verseCount(passage!.bookIndex, passage.chapter);
      expect(verses, isNotNull, reason: href);
      expect(
        passage.endVerse ?? passage.verse,
        lessThanOrEqualTo(verses!),
        reason: href,
      );
    }
  });

  test('a shared link to the winter feasts page names the page', () {
    final element = ElementRef.reference(
      page: WinterFeastsPage.page,
      label: 'Christmas and Chanukkah',
    );
    expect(
      elementFromLink(elementLink(element))?.data['page'],
      WinterFeastsPage.page,
    );
  });

  for (final history in symbolHistories) {
    testWidgets('${history.page} opens and reads to its end on a phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: ReferencePage()));
      final entry = find.text(history.label);
      await tester.scrollUntilVisible(
        entry,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(SymbolHistoryPage), findsOneWidget);
      final claim = history.claims.first;
      await tester.scrollUntilVisible(
        find.text(claim.claim),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text(claim.claim));
      await tester.pumpAndSettle();
      await tester.tap(find.text(claim.claim));
      await tester.pumpAndSettle();
      expect(find.text(claim.grade.meaning), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sources'),
        400,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 100,
      );
      expect(tester.takeException(), isNull);
    });

    test('every passage ${history.page} links exists', () {
      final all = [
        history.intro,
        for (final c in history.claims) c.text,
        for (final s in history.sections) s.text,
      ].join('\n');
      final links = RegExp(r'\]\((haqor:[^)]*)\)').allMatches(all);
      expect(links, isNotEmpty);
      for (final link in links) {
        final href = link[1]!;
        final passage = elementFromHref(href)?.passage;
        expect(passage, isNotNull, reason: href);
        final verses = verseCount(passage!.bookIndex, passage.chapter);
        expect(verses, isNotNull, reason: href);
        expect(
          passage.endVerse ?? passage.verse,
          lessThanOrEqualTo(verses!),
          reason: href,
        );
      }
    });

    test('a shared link to ${history.page} names the page', () {
      final element = ElementRef.reference(
        page: history.page,
        label: history.label,
      );
      expect(elementFromLink(elementLink(element))?.data['page'], history.page);
    });
  }
}
