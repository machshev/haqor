import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/catalogue.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/widgets/walk_item_page.dart';
import 'package:haqor/src/widgets/walkthrough_page.dart';

void main() {
  testWidgets('a passage leaves both the collection and explorer', (t) async {
    (int, int, int)? opened;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => WalkthroughIndexPage.open(
                context,
                useEnglishBookNames: true,
                onNavigateToPassage: (b, c, v) => opened = (b, c, v),
              ),
              child: const Text('Reader'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Reader'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Biblical events'));
    await t.tap(find.text('Biblical events'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '1 Samuel 1:10');
    await t.pumpAndSettle();
    await t.tap(find.text('1 Samuel 1:9–10'));
    await t.pumpAndSettle();
    expect(opened, (ScripturePassage.samuel1, 1, 10));
    expect(find.text('Reader'), findsOneWidget);
  });
  test('every site, event and item has a unique thumbnail and category', () {
    final entries = walkCatalogue(allWalkModels);
    expect(entries.map((e) => e.id).toSet(), hasLength(entries.length));
    expect(
      entries
          .where((e) => e.station == null && e.part == null)
          .map((e) => e.model),
      unorderedEquals(allWalkModels),
    );
    for (final e in entries) {
      expect(File(e.asset).existsSync(), isTrue, reason: e.id);
      expect(WalkCollection.values.any(e.inCollection), isTrue, reason: e.id);
    }
    final hannah = entries.singleWhere((e) => e.title.startsWith('Hannah at'));
    expect(
      scripturePassageLabel(hannah.passages.single, useEnglish: true),
      '1 Samuel 1:9–10',
    );
  });
  Future<void> start(WidgetTester t, {WalkCollection? category}) async {
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: WalkthroughIndexPage(
          textured: false,
          useEnglishBookNames: true,
          collection: category,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('timeline opens the selected event station', (t) async {
    await start(t);
    await t.tap(find.text('Timeline'));
    await t.enterText(find.byType(TextField), 'Hannah');
    await t.pumpAndSettle();
    await t.tap(find.text('Hannah at the house of Yahweh'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    final walk = t.widget<WalkthroughPage>(find.byType(WalkthroughPage));
    expect(
      walk.model.stations[walk.initialStation!].title,
      'Hannah at the house of Yahweh',
    );
  });
  testWidgets('Scripture finds a verse inside the lampstand range', (t) async {
    await start(t);
    await t.tap(find.text('Scripture'));
    await t.enterText(find.byType(TextField), 'Exodus 25:35');
    await t.pumpAndSettle();
    expect(find.text('Exodus 25:31–40'), findsWidgets);
    await t.tap(find.byTooltip('Clear search'));
    await t.pumpAndSettle();
    expect(find.text('All books'), findsOneWidget);
    await t.tap(find.text('All books'));
    await t.pumpAndSettle();
    await t.tap(find.text('Exodus').last);
    await t.pumpAndSettle();
    expect(find.text('All chapters'), findsOneWidget);
  });
  testWidgets('unpointed Hebrew and transliteration open the standalone item', (
    t,
  ) async {
    await start(t, category: WalkCollection.objects);
    final lamp = find.byKey(const Key('walk-model-tabernacle-item-lampstand'));
    for (final query in ['מנרה', 'menorah']) {
      await t.enterText(find.byType(TextField), query);
      await t.pumpAndSettle();
      expect(lamp, findsOneWidget);
    }
    await t.ensureVisible(lamp);
    await t.tap(lamp);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(t.widget<WalkItemPage>(find.byType(WalkItemPage)).part, 'lampstand');
    expect(find.byKey(const Key('walk-item-in-place')), findsOneWidget);
  });
}
