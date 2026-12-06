import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/sinai.dart';
import 'package:haqor/src/walkthrough/tabernacle_model.dart';
import 'package:haqor/src/widgets/walkthrough_page.dart';

void main() {
  testWidgets('the index lists every model and opens one', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: WalkthroughIndexPage(textured: false)),
    );
    await tester.pump();
    for (final m in walkModels) {
      expect(find.text(m.indexTitle), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('walk-model-tabernacle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('The mishkan'), findsOneWidget);
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    void Function(int, int, int)? navigate,
    Size size = const Size(1200, 800),
    int? station,
    List<WalkModel>? models,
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
                onPressed: () => WalkthroughPage.open(
                  context,
                  tabernacleModel,
                  useEnglishBookNames: true,
                  onNavigateToPassage: navigate,
                  initialStation: station,
                  models: models,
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

  testWidgets('moving to Sinai opens on Sinai’s own way, and the ways menu '
      'walks another', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key('walk-next')));
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.tap(find.byKey(const Key('walk-sites')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<WalkModel>, sinaiModel.siteName),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('The mishkan at Sinai'), findsOneWidget);
    final own = sinaiModel.tours.first;
    expect(
      find.text('1/${own.stations.length} ${own.stations.first}'),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('walk-way-title'))).data,
      own.title,
    );
    await tester.tap(find.byKey(const Key('walk-ways')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.widgetWithText(
        CheckedPopupMenuItem<(WalkModel, int)>,
        'The raising',
      ),
    );
    await tester.pump(const Duration(milliseconds: 1600));
    expect(
      tester.widget<Text>(find.byKey(const Key('walk-way-title'))).data,
      'The raising',
    );
    expect(find.textContaining('1/9 Raising:'), findsOneWidget);
  });

  testWidgets('the ways menu lists every site’s ways, and one elsewhere '
      'moves the tabernacle there', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key('walk-ways')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    // Each way once: the shared ones under this ground only.
    expect(find.text('The raising'), findsOneWidget);
    expect(find.text(sinaiModel.siteName), findsOneWidget);
    final item = find.widgetWithText(
      CheckedPopupMenuItem<(WalkModel, int)>,
      'Taking down and journeying',
    );
    await tester.ensureVisible(item);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(item);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('The mishkan at Sinai'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('walk-way-title'))).data,
      'Taking down and journeying',
    );
    expect(find.text('1/8 The cloud taken up'), findsOneWidget);
  });

  testWidgets('opens on the court with its parts and verses', (tester) async {
    await pumpPage(tester);
    expect(find.text('The mishkan'), findsOneWidget);
    expect(
      find.text('1/${tabernacleTours.first.stations.length} The court'),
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
    await tester.tap(find.byKey(const Key('walk-next')));
    await tester.pump(const Duration(milliseconds: 1600));
    expect(
      find.text('2/${tabernacleTours.first.stations.length} The gate'),
      findsOneWidget,
    );
    await tester.tap(find.text('Exodus 27:13–16'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opened, [(1, 27, 13)]);
    expect(find.byType(WalkthroughPage), findsNothing);
  });

  testWidgets('the arrows go on into the next way and back into the last', (
    tester,
  ) async {
    final ways = walkWays(walkModels);
    final here = ways.indexWhere((w) => w.$1 == tabernacleModel);
    final (prevSite, prevTour) = ways[here - 1];
    final first = tabernacleModel.tourStations(tabernacleModel.tours.first);
    await pumpPage(tester, station: first.first);
    final prev = find.byKey(const Key('walk-previous'));
    final icon = find.descendant(of: prev, matching: find.byType(Icon));
    expect(
      tester.widget<Icon>(icon).color,
      Theme.of(tester.element(prev)).colorScheme.tertiary,
    );
    await tester.tap(prev);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    final back = prevSite.tourStations(prevSite.tours[prevTour]);
    expect(
      find.text(
        '${back.length}/${back.length} '
        '${prevSite.stations[back.last].title}',
      ),
      findsOneWidget,
    );
    // And on again from that last station, to where it began.
    await tester.tap(find.byKey(const Key('walk-next')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    expect(
      find.text(
        '1/${first.length} '
        '${tabernacleModel.stations[first.first].title}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the station arrows stay put as the title changes', (
    tester,
  ) async {
    await pumpPage(tester, models: const []);
    final prev = find.byKey(const Key('walk-previous'));
    final next = find.byKey(const Key('walk-next'));
    final before = (tester.getCenter(prev), tester.getCenter(next));
    for (var i = 1; i < tabernacleModel.stations.length; i++) {
      await tester.tap(next);
      await tester.pump(const Duration(milliseconds: 1600));
      expect((tester.getCenter(prev), tester.getCenter(next)), before);
    }
  });

  testWidgets('the layers menu hides and shows a covering', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key('walk-layers')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Goats’ hair roof'), findsNothing);
    final item = find.widgetWithText(
      CheckedPopupMenuItem<Object>,
      'Tachash skins',
    );
    expect(tester.widget<CheckedPopupMenuItem<Object>>(item).checked, isTrue);
    await tester.tap(item);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('walk-layers')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester
          .widget<CheckedPopupMenuItem<Object>>(
            find.widgetWithText(CheckedPopupMenuItem<Object>, 'Tachash skins'),
          )
          .checked,
      isFalse,
    );
  });

  testWidgets('a narrow screen puts the reading under the view', (
    tester,
  ) async {
    await pumpPage(tester, size: const Size(400, 800));
    final view = tester.getRect(find.byKey(const Key('walk-view')));
    final panel = tester.getRect(find.byKey(const Key('walk-panel')));
    expect(panel.top, greaterThanOrEqualTo(view.bottom));
  });

  testWidgets('arrow keys turn the view without moving focus away', (
    tester,
  ) async {
    await pumpPage(tester);
    final focus = FocusManager.instance.primaryFocus;
    expect(focus?.debugLabel, 'walkthrough');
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
    await tester.tap(find.byKey(const Key('walk-night')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byTooltip('Day'), findsOneWidget);
  });

  testWidgets('night holds from station to station, but for the cloud', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key('walk-night')));
    await tester.pump(const Duration(milliseconds: 100));
    Future<void> goTo(String title) async {
      await tester.tap(find.byKey(const Key('walk-stations')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));
      final item = find.textContaining(RegExp('^\\d+\\. $title\$'));
      await tester.ensureVisible(item);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(item);
      await tester.pump(const Duration(milliseconds: 1600));
    }

    await goTo('The altar');
    expect(find.byTooltip('Day'), findsOneWidget, reason: 'still night');
    await goTo('The cloud by day');
    expect(find.byTooltip('Night'), findsOneWidget, reason: 'the cloud');
    await goTo('The camp of Israel');
    expect(find.byTooltip('Day'), findsOneWidget, reason: 'night again');
  });

  testWidgets('a raising step can show the finished work', (tester) async {
    final step = tabernacleStations.indexWhere(
      (s) => s.title == 'Raising: the frames',
    );
    await pumpPage(tester, station: step);
    await tester.tap(find.byKey(const Key('walk-layers')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('walk-show-all')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('walk-layers')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('walk-show-all')), findsNothing);
  });
}
