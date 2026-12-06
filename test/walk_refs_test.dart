import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/element_link.dart';
import 'package:haqor/src/element_ref.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/tabernacle_model.dart';
import 'package:haqor/src/walkthrough/walk_refs.dart';
import 'package:haqor/src/widgets/walk_item_page.dart';
import 'package:haqor/src/widgets/walkthrough_page.dart';

/// The element a link to [e] opens on another device.
ElementRef? viaLink(ElementRef e) => elementFromLink(elementLink(e));

void main() {
  for (final m in allWalkModels) {
    group(m.indexTitle, () {
      test('the walkthrough and every station open from a link', () {
        expect(walkViewOf(viaLink(walkthroughElement(m))!)!.model, m);
        final slugs = m.stations.map(walkStationSlug).toList();
        expect(slugs.toSet(), hasLength(slugs.length), reason: 'slugs');
        for (var i = 0; i < m.stations.length; i++) {
          final e = viaLink(walkStationElement(m, i))!;
          expect(e.label, m.stations[i].title);
          final view = walkViewOf(e)!;
          expect(view.model, m);
          expect(view.station, i, reason: m.stations[i].title);
        }
      });

      test('every part is an item with something to see', () {
        for (final part in m.parts) {
          if (m.absentParts.contains(part.id)) continue;
          for (final id in m.itemParts(part.id)) {
            expect(m.parts.map((p) => p.id), contains(id), reason: part.id);
          }
          final e = viaLink(walkItemElement(m, part.id))!;
          final item = walkItemOf(e)!;
          expect((item.model, item.part, item.orbit), (m, part.id, null));
          final scene = WalkItemScene.of(m, part.id);
          expect(scene.mesh.length, greaterThan(0), reason: part.id);
          expect(scene.radius.isFinite, isTrue, reason: part.id);
        }
      });
    });
  }

  test('a view of the reader\'s own keeps the eye, layers and night', () {
    final m = tabernacleModel;
    final camera = Camera(
      position: const V3(12.34, 3.3, -40.06),
      yaw: math.pi / 2,
      pitch: -.2,
    );
    final e = walkViewElement(m, camera, hidden: 5, night: true);
    expect(e.id, 'tabernacle@12.3,3.3,-40.1,90,-11.5,5,n');
    final view = walkViewOf(viaLink(e)!)!;
    expect(view.station, isNull);
    expect(view.hidden, 5);
    expect(view.night, isTrue);
    expect(view.camera!.position.x, closeTo(12.3, 1e-9));
    expect(view.camera!.yaw, closeTo(math.pi / 2, 1e-9));
    expect(view.camera!.pitch, closeTo(-.2, .001));

    expect(
      walkViewOf(ElementRef.fromKey('walkthrough', 'tabernacle@1,2')!),
      isNull,
    );
    expect(walkViewOf(ElementRef.fromKey('walkthrough', 'nowhere')!), isNull);
    expect(
      walkViewOf(ElementRef.fromKey('walkthrough', 'tabernacle@no-such')!),
      isNull,
    );
  });

  test('an item seen from a side keeps the side', () {
    final m = tabernacleModel;
    final e = walkItemElement(
      m,
      'ark',
      orbit: const WalkOrbit(-math.pi / 4, .5, 7.25),
    );
    expect(e.id, 'tabernacle:ark@-45,28.6,7.3');
    final item = walkItemOf(viaLink(e)!)!;
    expect(item.part, 'ark');
    expect(item.orbit!.yaw, closeTo(-math.pi / 4, 1e-9));
    expect(item.orbit!.distance, 7.3);
    expect(
      walkItemOf(ElementRef.fromKey('walkItem', 'tabernacle:nil')!),
      isNull,
    );
    expect(
      walkItemOf(ElementRef.fromKey('walkItem', 'tabernacle:ark@1,2,0')!),
      isNull,
    );
  });

  test('the ark is seen with its kapporet and cherubim', () {
    final scene = WalkItemScene.of(tabernacleModel, 'ark');
    expect(scene.walkParts.map((p) => p.id), ['ark', 'kapporet', 'cherubim']);
    // About two and a half cubits long, with the poles longer still.
    expect(scene.radius, inInclusiveRange(1.5, 8));
    expect(scene.station, isNotNull);
  });

  test('items are marked where scripture tells of them', () {
    const exodus = 1, numbers = 3;
    String at(int b, int c, int v) =>
        walkItemsAt(b, c, v).map((i) => '${i.model.id}:${i.part.id}').join(' ');
    // Solomon's house drew the same ark into its oracle.
    expect(at(exodus, 25, 10), 'tabernacle:ark solomon:ark');
    expect(at(exodus, 37, 1), startsWith('tabernacle:ark'));
    // Covered for the march.
    expect(at(numbers, 4, 5), startsWith('tabernacle:ark'));
    expect(at(numbers, 4, 7), startsWith('tabernacle:table'));
    // Only where a passage starts.
    expect(at(exodus, 25, 11), isEmpty);
    // The tabernacle at Sinai draws the same parts: listed once.
    expect(
      walkItemsAt(exodus, 25, 31).where((i) => i.part.id == 'lampstand'),
      hasLength(1),
    );
  });

  testWidgets('the item viewer turns, comes near and offers references', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: WalkItemPage(
          model: tabernacleModel,
          part: 'ark',
          textured: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('The ark of the testimony'), findsWidgets);
    expect(find.text('The kapporet (covering)'), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('walk-item-view')),
      const Offset(80, 30),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('walk-item-reference')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('walk-reference-sheet')), findsOneWidget);
    final name = tester.widget<TextField>(
      find.byKey(const Key('walk-view-name')),
    );
    expect(name.controller!.text, 'The ark of the testimony, as seen here');
    expect(
      find.byKey(const ValueKey('walk-copy-link-walkItem:tabernacle:ark')),
      findsOneWidget,
    );
  });

  testWidgets('a walkthrough opens at a station and references it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final m = tabernacleModel;
    await tester.pumpWidget(
      MaterialApp(
        home: WalkthroughPage(model: m, initialStation: 3, textured: false),
      ),
    );
    await tester.pump();
    expect(find.text(m.stations[3].title), findsWidgets);
    await tester.tap(find.byKey(const Key('walk-reference')));
    await tester.pump(const Duration(seconds: 1));
    final name = tester.widget<TextField>(
      find.byKey(const Key('walk-view-name')),
    );
    expect(name.controller!.text, m.stations[3].title);
    Navigator.of(
      tester.element(find.byKey(const Key('walk-reference-sheet'))),
    ).pop();
    await tester.pump(const Duration(seconds: 1));

    // Looking about leaves the station: the view is the eye's own.
    await tester.drag(find.byKey(const Key('walk-view')), const Offset(60, 0));
    await tester.pump();
    await tester.tap(find.byKey(const Key('walk-reference')));
    await tester.pump(const Duration(seconds: 1));
    final own = tester.widget<TextField>(
      find.byKey(const Key('walk-view-name')),
    );
    expect(own.controller!.text, startsWith('Near '));
    await tester.pumpWidget(const SizedBox());
  });
}
