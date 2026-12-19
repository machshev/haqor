import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/presiding/presiding_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('prepare and assign, then follow progress across restarts', (
    tester,
  ) async {
    final (open, tap) = await _startMeeting(tester);
    await tap(find.text('Prepare'));
    expect(find.text('Add item'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, '439');
    await tester.pumpAndSettle();
    expect(find.text('Enter 1–438'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '123');
    await tester.pumpAndSettle();
    await tap(find.byTooltip('Search green hymnbook').first);
    await tester.enterText(find.byType(TextField), '438');
    await tester.pumpAndSettle();
    await tap(find.text('438').last);
    expect(find.text('438'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(3), 'Hall repairs');
    await tester.pumpAndSettle();
    await tap(find.text('Roles'));
    expect(find.text('Opening hymn'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, 'Bro. John');
    await tester.pumpAndSettle();
    expect(find.text('Roles to assign · 5'), findsOneWidget);
    await tap(find.text('View'));
    expect(find.byType(TextFormField), findsNothing);
    expect(find.byIcon(Icons.drag_indicator), findsNothing);
    expect(find.text('Bro. John'), findsOneWidget);
    expect(find.text('Next · Welcome'), findsOneWidget);
    await tap(find.text('Welcome'));
    expect(find.text('Next · Opening hymn'), findsOneWidget);
    await tap(find.text('Opening hymn · 438'));
    expect(find.text('2 of 14 done'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open();
    await tap(find.text('View'));
    expect(find.text('Next · Opening prayer'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsNWidgets(2));
    await tap(find.text('Welcome'));
    expect(find.text('Next · Welcome'), findsOneWidget);
    expect(find.text('1 of 14 done'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('For Hall repairs'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('For Hall repairs'), findsOneWidget);
  });

  testWidgets(
    'choose a hymn, assign jobs, reopen and reuse an order on a phone',
    (tester) async {
      final (open, tap) = await _startMeeting(tester);
      await tester.drag(
        find.byIcon(Icons.drag_indicator).first,
        const Offset(0, 110),
      );
      await tester.pumpAndSettle();
      await tap(find.text('Opening hymn'));
      await tester.enterText(find.byType(TextField), 'ripneed fruit');
      await tester.pumpAndSettle();
      await tap(find.text('1'));
      expect(find.text('Opening hymn · 1'), findsOneWidget);
      await tap(find.text('Opening prayer'));
      await tester.enterText(find.byType(TextFormField).at(1), 'John');
      await tap(find.text('Save'));
      await tap(find.text("First reading"));
      await tap(find.text("Skip this meeting"));
      await tap(find.text("Save"));
      expect(find.text("First reading"), findsNothing);
      await tap(find.text("Skipped (1) · Restore"));
      await tap(find.text("First reading"));
      await tap(find.text('First reading'));
      await tester.enterText(find.byType(TextFormField).at(1), 'James');
      await tester.enterText(find.byType(TextFormField).at(2), 'Psalm 1');
      await tap(find.text('Save'));
      await tester.pumpWidget(const SizedBox());
      await open();
      expect(find.text('Psalm 1 · James'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text("Opening hymn · 1")).dy,
        lessThan(tester.getTopLeft(find.text("Welcome")).dy),
      );
      expect(find.text('John'), findsOneWidget);
      expect(find.text('Opening hymn · 1'), findsOneWidget);
      await tap(find.byTooltip('Manage services'));
      await tap(find.text('Reuse order'));
      expect(find.text('Already saved for this date'), findsOneWidget);
      await tap(find.byIcon(Icons.calendar_month_outlined));
      final now = DateTime.now();
      final day = now.day == 15 ? 16 : 15;
      await tap(find.text(day.toString()));
      await tap(find.text('OK'));
      expect(find.text('Already saved for this date'), findsNothing);
      await tap(find.text('Save'));
      final date = DateTime(now.year, now.month, day);
      final formatted = MaterialLocalizations.of(
        tester.element(find.byType(PresidingPage)),
      ).formatShortDate(date);
      expect(find.text('$formatted · Sunday memorial meeting'), findsOneWidget);
      expect(find.text('John'), findsNothing);
      expect(find.text('Psalm 1 · James'), findsNothing);
      expect(find.text('Opening hymn'), findsOneWidget);
      await tap(find.text('Add item'));
      await tester.enterText(find.byType(TextFormField), 'Extra hymn');
      await tap(find.text('Save'));
      await tester.scrollUntilVisible(
        find.text('Extra hymn'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Edit Extra hymn'));
      await tap(find.byTooltip('Remove item'));
      await tap(find.text('Remove'));
      expect(find.text('Extra hymn'), findsNothing);
    },
  );
}

// Decode the large asset outside the fake clock used for widget pumps.
class _Assets extends CachingAssetBundle {
  final String source;
  _Assets(this.source);
  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      key == 'assets/green_hymns.json'
      ? source
      : super.loadString(key, cache: cache);
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);
}

Future<(Future<void> Function(), Future<void> Function(Finder))> _startMeeting(
  WidgetTester tester,
) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  const asset = 'assets/green_hymns.json';
  final source = await tester.runAsync(() => rootBundle.loadString(asset));
  Future<void> tap(Finder f) async {
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> open() async {
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultAssetBundle(
          bundle: _Assets(source!),
          child: const PresidingPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  await open();
  await tap(find.text("Use template"));
  await tap(find.text("Save"));

  return (open, tap);
}
