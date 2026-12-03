import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/tutor/alphabet_data.dart';
import 'package:haqor/src/tutor/mouth_diagram.dart';
import 'package:haqor/src/tutor/pronunciation_data.dart';
import 'package:haqor/src/tutor/pronunciation_page.dart';

void main() {
  final signs = [...kConsonantSounds, ...kVowelSounds];

  test('every recording the page names is bundled, and none is unused', () {
    final named = {
      for (final s in signs)
        for (final r in s.readings)
          if (r.sound.audio != null) 'assets/${r.sound.assetPath}',
    };
    for (final path in named) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    final bundled = Directory('assets/audio/ipa')
        .listSync()
        .whereType<File>()
        .map((f) => f.path)
        .where((p) => p.endsWith('.mp3'))
        .toSet();
    expect(bundled.difference(named), isEmpty);
  });

  test('every alphabet letter, final form and vowel finds its sounds', () {
    for (final l in kAlphabet) {
      expect(soundSignFor(l.letter), isNotNull, reason: l.name);
      if (l.finalForm != null) {
        expect(soundSignFor(l.finalForm!), isNotNull, reason: l.name);
      }
    }
    for (final v in kNiqqud) {
      if (v.name.startsWith('Hataf')) continue;
      expect(soundSignFor(v.letter), isNotNull, reason: v.name);
    }
    expect(soundSignFor('ך')!.name, 'Khaf');
    expect(soundSignFor('תּ')!.name, 'Tav');
    expect(soundSignFor('ַ')!.name, 'Patah');
  });

  test('every sound has a mouth position', () {
    for (final s in signs) {
      for (final r in s.readings) {
        final pose = MouthPose.of(r.sound);
        expect(pose.tongue, hasLength(6), reason: s.name);
        expect(
          r.sound.place == Place.vowel ||
              MouthPainter.placePoint.containsKey(r.sound.place),
          isTrue,
        );
      }
    }
    final lamed = signs.firstWhere((s) => s.name == 'Lamed');
    expect(MouthPose.of(lamed.readings.first.sound).velumDown, 0);
    final mem = signs.firstWhere((s) => s.name == 'Mem');
    expect(MouthPose.of(mem.readings.first.sound).velumDown, 1);
  });

  testWidgets('opens on a letter and switches to its classical sound', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: PronunciationPage(initialGlyph: 'ח'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Het'), findsWidgets);
    expect(find.textContaining('Voiceless uvular fricative'), findsOneWidget);
    expect(find.byType(MouthDiagram), findsOneWidget);

    await tester.tap(find.text('Classical'));
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.textContaining('Voiceless pharyngeal fricative'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a phone, choosing a letter brings the diagram back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true, size: Size(400, 800)),
          child: PronunciationPage(),
        ),
      ),
    );
    final tav = find.text('Tav');
    await tester.scrollUntilVisible(
      tav,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    final diagramTop = tester.getTopLeft(find.byType(MouthDiagram)).dy;
    expect(diagramTop, lessThan(0), reason: 'scrolled past the diagram');

    await tester.tap(tav);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(MouthDiagram)).dy, greaterThan(-1));
    expect(find.textContaining('Voiceless alveolar stop'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
