import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/tabernacle_model.dart';
import 'package:haqor/src/verse_counts.dart';

void main() {
  group('the measures of the text', () {
    test('sixty court pillars, five cubits apart: 20, 20, 10 and 3+4+3', () {
      final at = courtPillarPositions();
      expect(at, hasLength(60));
      expect(at.where((p) => p.z == 25 && p.x > -50), hasLength(20));
      expect(at.where((p) => p.z == -25 && p.x > -50), hasLength(20));
      expect(at.where((p) => p.x == -50 && p.z > -25), hasLength(10));
      final east = at.where((p) => p.x == 50 && p.z < 25).toList();
      expect(east, hasLength(10));
      // The gate's twenty cubits, between the two fifteens (27:14-16).
      expect(east.where((p) => p.z >= -10 && p.z < 10), hasLength(4));
      for (var i = 0; i < at.length; i++) {
        expect((at[(i + 1) % at.length] - at[i]).length, closeTo(5, 1e-9));
      }
    });

    test('twenty, twenty and six-plus-two frames of a cubit and a half', () {
      final spans = frameSpans();
      expect(spans.where((s) => s.$3 == 'south'), hasLength(20));
      expect(spans.where((s) => s.$3 == 'north'), hasLength(20));
      expect(spans.where((s) => s.$3 == 'west'), hasLength(8));
      final south = spans.where((s) => s.$3 == 'south');
      expect(south.fold<double>(0, (t, s) => t + s.$2 - s.$1), 30);
      final west = spans.where((s) => s.$3 == 'west').toList();
      expect(west.sublist(1, 7).fold<double>(0, (t, s) => t + s.$2 - s.$1), 9);
    });

    test('a hundred silver sockets: two to a frame and the veil’s four', () {
      expect(frameSpans().length * 2 + veilPillarZ.length, 100);
      expect(doorPillarZ, hasLength(5));
    });
  });

  group('parts and stations', () {
    test('every passage is a real verse range', () {
      for (final part in tabernacleParts) {
        for (final p in [...part.passages, ...part.seeAlso]) {
          final count = verseCount(p.book, p.chapter);
          expect(count, isNotNull, reason: '${part.id} ${p.chapter}');
          expect(p.verse, inInclusiveRange(1, count!), reason: part.id);
          expect(
            p.lastVerse,
            inInclusiveRange(p.verse, count),
            reason: part.id,
          );
        }
        expect(part.passages, isNotEmpty, reason: part.id);
      }
    });

    test('ids are unique and every station names known parts', () {
      final ids = tabernacleParts.map((p) => p.id).toSet();
      expect(ids, hasLength(tabernacleParts.length));
      for (final s in tabernacleStations) {
        for (final id in s.parts) {
          expect(ids, contains(id), reason: s.title);
        }
      }
    });

    test('every part is drawn and every part is shown at some station', () {
      final mesh = buildTabernacleMesh();
      final drawn = mesh.parts.toSet();
      final shown = {for (final s in tabernacleStations) ...s.parts};
      for (var i = 0; i < tabernacleParts.length; i++) {
        expect(drawn, contains(i), reason: tabernacleParts[i].id);
        expect(shown, contains(tabernacleParts[i].id));
      }
    });
  });

  group('what is drawn from where', () {
    test('the cloud by day, fire in a thin cloud by night', () {
      const eye = V3(120, 26, 95);
      final day = tabernacleView(eye, 0);
      expect(day.hiddenLayers & TabernacleLayer.cloud.bit, isZero);
      expect(day.hiddenLayers & TabernacleLayer.fire.bit, isNonZero);
      expect(day.dark, isFalse);
      expect(day.glow, isNull);
      final night = tabernacleView(eye, 0, night: true);
      expect(night.hiddenLayers & TabernacleLayer.cloud.bit, isNonZero);
      expect(night.hiddenLayers & TabernacleLayer.fire.bit, isZero);
      expect(night.dark, isTrue);
      expect(night.glow, fireLight);
      final lifted = tabernacleView(
        eye,
        TabernacleLayer.presence.bit,
        night: true,
      );
      expect(lifted.hiddenLayers & TabernacleLayer.fire.bit, isNonZero);
      expect(lifted.hiddenLayers & TabernacleLayer.cloud.bit, isNonZero);
    });

    test('only the cloud and fire stations show them', () {
      for (final s in tabernacleStations) {
        final shows =
            tabernacleModel.hiddenMask(s) & TabernacleLayer.presence.bit == 0;
        expect(
          shows,
          s.parts.contains('cloud') || s.parts.contains('fire'),
          reason: s.title,
        );
      }
    });

    test('inside the linen, the outer coverings are left out', () {
      final o = tabernacleView(const V3(-10, eyeHeight, 0), 0);
      expect(o.lamp, isNotNull);
      expect(o.hiddenLayers & TabernacleLayer.goatHair.bit, isNonZero);
      expect(o.hiddenLayers & TabernacleLayer.tachash.bit, isNonZero);
      expect(o.backdropLayers, TabernacleLayer.linen.bit);
      expect(o.hideIndoor, isFalse);
    });

    test('outside a covered tent, its inside is left out', () {
      final o = tabernacleView(const V3(40, eyeHeight, 0), 0);
      expect(o.lamp, isNull);
      expect(o.hideIndoor, isTrue);
      expect(o.hiddenLayers & TabernacleLayer.ramSkins.bit, isNonZero);
      expect(o.hiddenLayers & TabernacleLayer.goatHairTop.bit, isNonZero);
      expect(o.hiddenLayers & TabernacleLayer.goatHair.bit, isZero);
    });

    test('with the goats’ hair lifted, the frames show from outside', () {
      final hidden =
          TabernacleLayer.goatHair.bit |
          TabernacleLayer.ramSkins.bit |
          TabernacleLayer.tachash.bit;
      final o = tabernacleView(const V3(40, 20, 30), hidden);
      expect(o.hideIndoor, isFalse);
      expect(o.hiddenLayers & TabernacleLayer.goatHairTop.bit, isNonZero);
    });
  });

  group('the raising (Exodus 40:17–33)', () {
    final raising = [
      for (final s in tabernacleStations)
        if (s.title.startsWith('Raising: ')) s,
    ];

    test('each step shows its own parts and hides only later ones', () {
      expect(raising, hasLength(9));
      final seen = <String>{};
      for (final s in raising) {
        for (final id in s.parts) {
          expect(s.hiddenParts, isNot(contains(id)), reason: s.title);
        }
        // Nothing set up at an earlier step is taken down again.
        expect(s.hiddenParts.toSet().intersection(seen), isEmpty);
        seen.addAll(s.parts);
        expect(tabernacleModel.hiddenPartsMask(s) == null, s == raising.last);
      }
    });

    test('the testimony shows only while the ark is open', () {
      for (final s in tabernacleStations) {
        final shows =
            tabernacleModel.hiddenMask(s) & TabernacleLayer.testimony.bit == 0;
        expect(shows, s.parts.contains('testimony'), reason: s.title);
        if (shows) expect(s.hiddenParts, contains('kapporet'));
      }
    });

    test('a step leaves out what is not yet set up', () {
      final mesh = buildTabernacleMesh();
      final s = raising.first;
      final options = tabernacleView(
        s.eye,
        tabernacleModel.hiddenMask(s),
      ).withHiddenParts(tabernacleModel.hiddenPartsMask(s));
      final court = tabernacleModel.partIndex('court');
      final frames = tabernacleModel.partIndex('frames');
      expect(mesh.parts, contains(court));
      expect(options.hidesPart(court), isTrue);
      expect(options.hidesPart(frames), isFalse);
    });
  });

  test('within the most holy place, the veil’s pillars are left out', () {
    final pillars = tabernacleModel.partIndex('veilPillars');
    expect(
      tabernacleView(const V3(-25, eyeHeight, 2), 0).hidesPart(pillars),
      isTrue,
    );
    expect(
      tabernacleView(const V3(-12, eyeHeight, 2), 0).hidesPart(pillars),
      isFalse,
    );
  });

  test('a frame of the most holy place draws, and picks the ark', () {
    final renderer = SceneRenderer(buildTabernacleMesh());
    final station = tabernacleStations.firstWhere(
      (s) => s.title == 'The most holy place',
    );
    final camera = Camera.looking(const V3(-21.5, 2.4, 0), const V3(-25, 1, 0));
    final recorder = ui.PictureRecorder();
    renderer.paint(
      ui.Canvas(recorder),
      const ui.Size(400, 300),
      camera,
      options: tabernacleView(camera.position, 0),
    );
    recorder.endRecording().dispose();
    expect(renderer.drawn, greaterThan(500));
    final picked = renderer.pick(const ui.Offset(200, 150));
    expect(picked, isNotNull);
    expect(station.parts, contains(tabernacleParts[picked!].id));
  });
}
