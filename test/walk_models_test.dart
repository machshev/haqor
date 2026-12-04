import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/verse_counts.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/solomon_temple.dart';

void main() {
  for (final m in walkModels) {
    group(m.indexTitle, () {
      test('every passage is a real verse range', () {
        for (final part in m.parts) {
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
          expect(
            [...part.passages, ...part.sources],
            isNotEmpty,
            reason: part.id,
          );
        }
      });

      test('ids are unique and every station names known parts', () {
        final ids = m.parts.map((p) => p.id).toSet();
        expect(ids, hasLength(m.parts.length));
        for (final s in m.stations) {
          expect(s.parts, isNotEmpty, reason: s.title);
          for (final id in s.parts) {
            expect(ids, contains(id), reason: s.title);
          }
        }
      });

      test('every part is drawn and shown at some station', () {
        final drawn = m.mesh.parts.toSet();
        final shown = {for (final s in m.stations) ...s.parts};
        for (var i = 0; i < m.parts.length; i++) {
          expect(drawn, contains(i), reason: m.parts[i].id);
          expect(shown, contains(m.parts[i].id));
        }
      });

      test('the first station draws', () {
        final s = m.stations.first;
        final renderer = SceneRenderer(m.mesh);
        final recorder = ui.PictureRecorder();
        renderer.paint(
          ui.Canvas(recorder),
          const ui.Size(400, 300),
          s.camera,
          options: m.view(s.eye, m.hiddenMask(s)),
        );
        recorder.endRecording().dispose();
        expect(renderer.drawn, greaterThan(500));
      });
    });
  }

  group('the temple of Solomon, by the text', () {
    test('four hundred pomegranates, two rows of a hundred on each', () {
      expect(pomegranates(1), hasLength(200));
      expect(pomegranates(-1), hasLength(200));
      // Jachin on the right (south), Boaz on the left.
      expect(pillarAt(1).z, greaterThan(0));
    });

    test('twelve oxen, three looking each way, hinder parts inward', () {
      final oxen = seaOxen();
      expect(oxen, hasLength(12));
      for (final d in const [
        V3(0, 0, -1),
        V3(-1, 0, 0),
        V3(0, 0, 1),
        V3(1, 0, 0),
      ]) {
        final facing = oxen.where((o) => (o.$2 - d).length < 1e-9).toList();
        expect(facing, hasLength(3));
        for (final (at, f) in facing) {
          expect((at - seaAt).dot(f), greaterThan(0), reason: 'faces out');
        }
      }
    });

    test('ten stands, ten lampstands, ten tables: five each side', () {
      for (final list in [
        standPositions(),
        lampstandPositions(),
        tablePositions(),
      ]) {
        expect(list, hasLength(10));
        expect(list.where((p) => p.z > 0), hasLength(5));
      }
      // The lampstands stand within the holy place, before the oracle.
      for (final p in lampstandPositions()) {
        expect(insideHekhal(p + const V3(0, 1, 0)), isTrue);
      }
    });

    test('the holy place is 40 long and the oracle a cube of 20', () {
      expect(insideHekhal(const V3(-1, floor + 1, 0)), isTrue);
      expect(insideHekhal(const V3(-41, floor + 1, 0)), isFalse);
      expect(insideOracle(const V3(-59, floor + 19, 9)), isTrue);
      expect(insideOracle(const V3(-50, floor + 21, 0)), isFalse);
    });
  });
}
