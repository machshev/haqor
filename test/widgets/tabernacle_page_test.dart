import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/tabernacle/tabernacle_model.dart';
import 'package:haqor/src/widgets/tabernacle_page.dart';

void main() {
  Future<void> pumpPage(
    WidgetTester tester, {
    void Function(int, int, int)? navigate,
    Size size = const Size(1200, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => TabernaclePage.open(
                  context,
                  useEnglishBookNames: true,
                  onNavigateToPassage: navigate,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    // The scene keeps a ticker, so pump rather than settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('opens on the court with its parts and verses', (tester) async {
    await pumpPage(tester);
    expect(find.text('The mishkan'), findsOneWidget);
    expect(
      find.text('1/${tabernacleStations.length} The court'),
      findsOneWidget,
    );
    expect(find.text('חֲצַר הַמִּשְׁכָּן'), findsOneWidget);
    expect(find.text('Exodus 27:9–19'), findsOneWidget);
  });

  testWidgets('next walks on to the gate, and a verse opens the reader', (
    tester,
  ) async {
    final opened = <(int, int, int)>[];
    await pumpPage(tester, navigate: (b, c, v) => opened.add((b, c, v)));
    await tester.tap(find.byKey(const Key('tabernacle-next')));
    await tester.pump(const Duration(milliseconds: 1600));
    expect(
      find.text('2/${tabernacleStations.length} The gate'),
      findsOneWidget,
    );
    await tester.tap(find.text('Exodus 27:13–16'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opened, [(1, 27, 13)]);
    expect(find.byType(TabernaclePage), findsNothing);
  });

  testWidgets('the station arrows stay put as the title changes', (
    tester,
  ) async {
    await pumpPage(tester);
    final prev = find.byKey(const Key('tabernacle-previous'));
    final next = find.byKey(const Key('tabernacle-next'));
    final before = (tester.getCenter(prev), tester.getCenter(next));
    for (var i = 1; i < tabernacleStations.length; i++) {
      await tester.tap(next);
      await tester.pump(const Duration(milliseconds: 1600));
      expect((tester.getCenter(prev), tester.getCenter(next)), before);
    }
  });

  testWidgets('the layers menu hides and shows a covering', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key('tabernacle-layers')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Goats’ hair roof'), findsNothing);
    final item = find.widgetWithText(
      CheckedPopupMenuItem<TabernacleLayer>,
      'Tachash skins',
    );
    expect(
      tester.widget<CheckedPopupMenuItem<TabernacleLayer>>(item).checked,
      isTrue,
    );
    await tester.tap(item);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('tabernacle-layers')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester
          .widget<CheckedPopupMenuItem<TabernacleLayer>>(
            find.widgetWithText(
              CheckedPopupMenuItem<TabernacleLayer>,
              'Tachash skins',
            ),
          )
          .checked,
      isFalse,
    );
  });

  testWidgets('a narrow screen puts the reading under the view', (
    tester,
  ) async {
    await pumpPage(tester, size: const Size(400, 800));
    final view = tester.getRect(find.byKey(const Key('tabernacle-view')));
    final panel = tester.getRect(find.byKey(const Key('tabernacle-panel')));
    expect(panel.top, greaterThanOrEqualTo(view.bottom));
  });

  testWidgets('arrow keys turn the view without moving focus away', (
    tester,
  ) async {
    await pumpPage(tester);
    final focus = FocusManager.instance.primaryFocus;
    expect(focus?.debugLabel, 'tabernacle');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 200));
    expect(FocusManager.instance.primaryFocus, same(focus));
    expect(HardwareKeyboard.instance.logicalKeysPressed, isEmpty);
  });

  testWidgets('the night button turns day to night and back', (tester) async {
    await pumpPage(tester);
    expect(find.byTooltip('Night'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tabernacle-night')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byTooltip('Day'), findsOneWidget);
  });

  testWidgets('night holds from station to station, but for the cloud', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key('tabernacle-night')));
    await tester.pump(const Duration(milliseconds: 100));
    var at = 0;
    Future<void> goTo(String title) async {
      final i = tabernacleStations.indexWhere((s) => s.title == title);
      for (; at < i; at++) {
        await tester.tap(find.byKey(const Key('tabernacle-next')));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 1600));
    }

    await goTo('The altar');
    expect(find.byTooltip('Day'), findsOneWidget, reason: 'still night');
    await goTo('The cloud by day');
    expect(find.byTooltip('Night'), findsOneWidget, reason: 'the cloud');
    await goTo('The camp of Israel');
    expect(find.byTooltip('Day'), findsOneWidget, reason: 'night again');
  });
}
