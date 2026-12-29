import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haqor/src/app_settings.dart';
import 'package:haqor/src/reading_presets.dart';

void main() {
  Future<void> pumpGate(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: WelcomeGate(child: Text('reader'))),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh install is asked about its Hebrew', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpGate(tester);
    expect(
      find.text('How familiar are you with Hebrew and Greek?'),
      findsOneWidget,
    );
    expect(find.text('reader'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('welcome-newcomer')));
    await tester.pumpAndSettle();
    expect(find.text('reader'), findsOneWidget);

    // The preset's settings are saved as ordinary settings; which preset it
    // was is not, so nothing later overrides them.
    final prefs = await SharedPreferences.getInstance();
    final settings = readReadingSettings(prefs);
    expect(settings.readerText, ReaderText.english);
    expect(settings.englishBookNames, isTrue);
    expect(settings.hebrewNumerals, isFalse);
    expect(settings.glossInterlinear, isTrue);
    expect(await occurrenceVerseEnglishOnlyEnabled(), isTrue);
    expect(prefs.getKeys().where((key) => key.contains('preset')), isEmpty);
  });

  testWidgets('an existing install goes straight to the reader', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'book': 3});
    await pumpGate(tester);
    expect(find.text('reader'), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
  });

  test('settings with nothing saved are the Reading Hebrew preset', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = readReadingSettings(await SharedPreferences.getInstance());
    expect(settings.readerText, ReaderText.source);
    expect(settings.showCantillation, isTrue);
    expect(settings.glossInterlinear, isFalse);
  });

  test('a preset keeps the display settings', () {
    final large = kDefaultReadingSettings.copyWith(
      fontSize: 28,
      fontFamily: 'David Libre',
      readerLayoutMode: ReaderLayoutMode.focus,
    );
    final applied = ReadingPreset.learner.applyTo(large);
    expect(applied.fontSize, 28);
    expect(applied.fontFamily, 'David Libre');
    expect(applied.readerLayoutMode, ReaderLayoutMode.focus);
    expect(applied.glossInterlinear, isTrue);
    expect(applied.showCantillation, isFalse);
  });

  test('each preset says which New Testament text to read', () {
    final greek = kDefaultReadingSettings.copyWith(ntGreek: true);
    final peshitta = kDefaultReadingSettings.copyWith(ntGreek: false);
    expect(ReadingPreset.greek.applyTo(peshitta).ntGreek, isTrue);
    expect(ReadingPreset.newcomer.applyTo(peshitta).ntGreek, isTrue);
    expect(ReadingPreset.learner.applyTo(greek).ntGreek, isFalse);
    expect(ReadingPreset.reader.applyTo(greek).ntGreek, isFalse);
  });

  testWidgets('settings apply a preset once, on confirmation', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final applied = <AppReadingSettings>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSettings(
              context,
              readingSettings: kDefaultReadingSettings.copyWith(fontSize: 24),
              onReadingSettingsChanged: applied.add,
              sendRequest: (_) {},
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('reader-text-setting')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings-tab-presets')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-preset-newcomer')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(applied, isEmpty);

    await tester.tap(find.byKey(const ValueKey('settings-preset-newcomer')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(applied.single.readerText, ReaderText.english);
    expect(applied.single.fontSize, 24);

    // The settings stay free to refine afterwards.
    await tester.tap(find.byKey(const ValueKey('settings-tab-text')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Original').first);
    await tester.pumpAndSettle();
    expect(applied.last.readerText, ReaderText.source);
    expect(applied.last.englishBookNames, isTrue);
  });

  testWidgets('the side-by-side column direction is set and saved', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final applied = <AppReadingSettings>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSettings(
              context,
              readingSettings: kDefaultReadingSettings,
              onReadingSettingsChanged: applied.add,
              sendRequest: (_) {},
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-tab-app')));
    // Not settled: a spinner here waits on Rust, which never answers.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final rightwards = find.text('Rightwards');
    await tester.ensureVisible(rightwards);
    await tester.pump();
    await tester.tap(rightwards);
    await tester.pump();
    expect(applied.single.sideBySideColumns, SideBySideColumns.right);

    final prefs = await SharedPreferences.getInstance();
    expect(
      readReadingSettings(prefs).sideBySideColumns,
      SideBySideColumns.left,
    );
    await writeReadingSettings(prefs, applied.single);
    expect(
      readReadingSettings(prefs).sideBySideColumns,
      SideBySideColumns.right,
    );
  });

  testWidgets('settings fill the screen; the font size slides, shown in a '
      'sample', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final applied = <AppReadingSettings>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSettings(
              context,
              readingSettings: kDefaultReadingSettings,
              onReadingSettingsChanged: applied.add,
              sendRequest: (_) {},
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(Scaffold).last), const Size(1000, 1400));

    Text hebrew() => tester.widget<Text>(
      find
          .descendant(
            of: find.byKey(const ValueKey('font-sample')),
            matching: find.byType(Text),
          )
          .first,
    );
    expect(hebrew().style!.fontSize, 20);
    final slider = find.byKey(const ValueKey('font-size'));
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    // The far right of the slider is the largest size.
    await tester.tapAt(
      tester
          .getCenter(slider)
          .translate(tester.getSize(slider).width / 2 - 2, 0),
    );
    await tester.pumpAndSettle();
    expect(applied.last.fontSize, kMaxFontSize);
    expect(hebrew().style!.fontSize, kMaxFontSize);

    await tester.tap(find.byTooltip('Close settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('font-sample')), findsNothing);
  });
}
