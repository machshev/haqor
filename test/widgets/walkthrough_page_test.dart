import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/herod_temple.dart';
import 'package:haqor/src/walkthrough/hezekiah_city.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/sinai.dart';
import 'package:haqor/src/walkthrough/tabernacle_model.dart';
import 'package:haqor/src/widgets/walkthrough_page.dart';

void main() {
  // A passage's preview reads no verses from the core.
  scripturePreviewVerses = (_, _) async => const [];

  testWidgets('the explorer opens the tabernacle from its collection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: WalkthroughIndexPage(textured: false)),
    );
    await tester.pump();
    await tester.tap(find.text("Tabernacle and camp"));
    await tester.pumpAndSettle();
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

  testWidgets('full screen can dock the description and exit with Escape', (
    tester,
  ) async {
    await pumpPage(tester);
    final view = find.byKey(const Key('walk-view'));
    final panel = find.byKey(const Key('walk-panel'));
    final original = tester.getSize(view);
    await tester.tap(find.byTooltip('Full screen'));
    await tester.pump();
    expect(tester.getSize(view), const Size(1200, 800));
    expect(panel, findsNothing);
    await tester.tap(find.byTooltip('Show description'));
    await tester.pump();
    expect(
      tester.getTopLeft(panel).dx,
      greaterThanOrEqualTo(tester.getTopRight(view).dx),
    );
    await tester.tap(find.byTooltip('Hide description'));
    await tester.pump();
    expect(panel, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(tester.getSize(view), original);
    expect(panel, findsOneWidget);
  });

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

  testWidgets('Jerusalem periods share the sites menu and map position', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: WalkthroughPage(model: hezekiahModel, textured: false)),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('walk-sites')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    for (final period in jerusalemPeriods.keys) {
      expect(
        find.widgetWithText(CheckedPopupMenuItem<WalkModel>, period.siteName),
        findsOneWidget,
      );
    }
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<WalkModel>, herodModel.siteName),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    final page = tester.widget<WalkthroughPage>(find.byType(WalkthroughPage));
    expect(page.model, herodModel);
    final camera = page.initialCamera!;
    final original = hezekiahModel.stations.first.camera;
    expect(camera.position.x, closeTo(original.position.x - 28, .001));
    expect(camera.position.z, closeTo(original.position.z - 2, .001));
    expect(
      camera.position.y,
      closeTo(original.position.y + 3 / cubitMetres, .001),
    );
    expect(camera.yaw, original.yaw);
    expect(camera.pitch, original.pitch);
  });

  testWidgets('moving from Herod’s temple to the mount today keeps the eye '
      'where it is', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final steps = herodModel.stationIndex('The south gates');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => WalkthroughPage.open(
                context,
                herodModel,
                initialStation: steps,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('walk-sites')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<WalkModel>, 'Today'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('The temple mount today'), findsWidgets);
    // At the station nearest the eye: the same steps, as they are now.
    expect(find.textContaining('The southern steps'), findsWidgets);
  });

  testWidgets('Bethesda keeps the view and outline setting across periods', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: WalkthroughPage(
          model: herodModel,
          initialStation: herodModel.stationIndex('The pool of Bethesda'),
          textured: false,
        ),
      ),
    );
    Future<void> finishMenu() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 400));
    }

    Finder view() => find.descendant(
      of: find.byKey(const Key('walk-view')),
      matching: find.byType(CustomPaint),
    );
    expect(tester.widget<CustomPaint>(view()).foregroundPainter, isNotNull);
    await tester.tap(find.byKey(const Key('walk-layers')));
    await finishMenu();
    await tester.tap(find.byKey(const Key('walk-outline')));
    await finishMenu();
    expect(tester.widget<CustomPaint>(view()).foregroundPainter, isNull);
    await tester.tap(find.byKey(const Key('walk-sites')));
    await finishMenu();
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<WalkModel>, 'Today'),
    );
    await finishMenu();
    final page = tester.widget<WalkthroughPage>(find.byType(WalkthroughPage));
    expect(
      page.model.stations[page.initialStation!].title,
      'Bethesda and St Anne’s',
    );
    expect(page.initialCamera!.position, same(bethesdaEye));
    expect(tester.widget<CustomPaint>(view()).foregroundPainter, isNull);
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
    leftWalk.value = null;
    await tester.tap(find.text('Exodus 27:13–16'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // A preview first, over the walk, which is still there.
    expect(find.byKey(const ValueKey('element-preview')), findsOneWidget);
    expect(opened, isEmpty);
    await tester.tap(find.byKey(const ValueKey('element-preview-open')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opened, [(1, 27, 13)]);
    expect(find.byType(WalkthroughPage), findsNothing);
    // The reader keeps the station to come back to.
    expect(leftWalk.value?.label, 'The gate');
    leftWalk.value = null;
  });

  testWidgets('nothing is before a walkthrough\'s first way', (tester) async {
    // The index's other walkthroughs are not walked into.
    final first = tabernacleModel.tourStations(tabernacleModel.tours.first);
    await pumpPage(tester, station: first.first);
    final prev = find.byKey(const Key('walk-previous'));
    expect(tester.widget<IconButton>(prev).onPressed, isNull);
  });

  testWidgets('the arrows go on into the next way and back into the last', (
    tester,
  ) async {
    final ways = walkWays(tabernacleModel);
    expect(ways.first, (tabernacleModel, 0));
    final first = tabernacleModel.tourStations(tabernacleModel.tours.first);
    // At the end of the first way, on into the second, in the arrow's own
    // colour.
    await pumpPage(tester, station: first.last);
    final next = find.byKey(const Key('walk-next'));
    expect(
      tester
          .widget<Icon>(find.descendant(of: next, matching: find.byType(Icon)))
          .color,
      Theme.of(tester.element(next)).colorScheme.tertiary,
    );
    final (site, tour) = ways[1];
    final second = site.tourStations(site.tours[tour]);
    await tester.tap(next);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    expect(
      find.text('1/${second.length} ${site.stations[second.first].title}'),
      findsOneWidget,
    );

    // And back from its first station to the end of the first way.
    await tester.tap(find.byKey(const Key('walk-previous')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    expect(
      find.text(
        '${first.length}/${first.length} '
        '${tabernacleModel.stations[first.last].title}',
      ),
      findsOneWidget,
    );
  });

  test('a walkthrough\'s ways are its own and its grounds\', no other\'s', () {
    for (final m in walkModels) {
      for (final (site, _) in walkWays(m)) {
        expect(m.sites, contains(site));
      }
    }
  });

  testWidgets('the station arrows stay put as the title changes', (
    tester,
  ) async {
    await pumpPage(tester);
    final prev = find.byKey(const Key('walk-previous'));
    final next = find.byKey(const Key('walk-next'));
    final before = (tester.getCenter(prev), tester.getCenter(next));
    // Along the first way, which the arrows end on.
    final way = tabernacleModel.tourStations(tabernacleModel.tours.first);
    for (var i = 1; i < way.length; i++) {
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
