import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/verse_counts.dart';
import 'package:haqor/src/walkthrough/jerusalem.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/david_city.dart';
import 'package:haqor/src/walkthrough/herod_temple.dart';
import 'package:haqor/src/walkthrough/hezekiah_city.dart';
import 'package:haqor/src/walkthrough/nehemiah_city.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/sinai.dart';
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

  group('the temple of Herod, by Josephus', () {
    test('162 pillars in the royal cloister, in four rows', () {
      final columns = royalStoaColumns();
      expect(columns, hasLength(162));
      expect(columns.map((c) => c.z).toSet(), hasLength(4));
    });

    test('fourteen steps, five more, then fifteen to the Corinthian gate', () {
      expect(terrace, 14 * .5);
      expect(womenCourt - terrace, 5 * .5);
      expect(innerCourt - womenCourt, 15 * .5);
      expect(houseFloor - innerCourt, 12 * .5);
    });

    test('within the house, sixty long and twenty broad', () {
      const front = sanctuaryAt;
      expect(insideHouse(front + const V3(-32, houseFloor + 2, 0)), isTrue);
      expect(insideHouse(front + const V3(-90, houseFloor + 59, 9)), isTrue);
      expect(insideHouse(front + const V3(-20, houseFloor + 2, 0)), isFalse);
      expect(onMount(front + const V3(0, 1, 0)), isTrue);
    });
  });

  group('the land about the temples', () {
    double rise(JerusalemSite site, (double, double) metres) {
      final (x, z) = site.model(metres.$1, metres.$2);
      return site.height(x, z) * cubitMetres;
    }

    test('Olives stands over the court, the Kidron below it', () {
      for (final site in [solomonSite, herodSite]) {
        // The ridge, a kilometre east, and the valley's bed between.
        expect(rise(site, (1050, -500)), inInclusiveRange(60, 100));
        expect(rise(site, (255, -350)), lessThan(-25));
        // The western hill higher than the mount; Siloam far below.
        expect(rise(site, (-700, 0)), greaterThan(25));
        expect(rise(site, (-60, 950)), lessThan(-80));
      }
    });

    test('the courts and the mount\'s foot stay level', () {
      expect(solomonSite.height(0, 0), 0);
      expect(solomonSite.height(215, -105), 0);
      expect(herodSite.height(280, 460), -45);
      expect(herodSite.height(-280, -540), -45);
    });

    test('the eye walks over the ground', () {
      expect(herodModel.floorAt(0, 0), 0);
      expect(herodModel.floorAt(1238, -343), greaterThan(30));
      expect(solomonModel.floorAt(1313, -243), greaterThan(25));
    });
  });

  group('the tabernacle at Sinai', () {
    test('the eye walks on the land as it is drawn', () {
      final m = sinaiModel.mesh;
      var checked = 0;
      for (var t = 0; t < m.length; t++) {
        if (m.flags[t] & TriFlag.terrain == 0) continue;
        final p = m.positions;
        final x = (p[t * 9] + p[t * 9 + 3] + p[t * 9 + 6]) / 3;
        final y = (p[t * 9 + 1] + p[t * 9 + 4] + p[t * 9 + 7]) / 3;
        final z = (p[t * 9 + 2] + p[t * 9 + 5] + p[t * 9 + 8]) / 3;
        expect(sinaiModel.floorAt(x, z), closeTo(y, .05), reason: '$x $z');
        checked++;
      }
      expect(checked, greaterThan(20000));
    });

    test('the camp is level and the mount rises over it', () {
      for (final (x, z) in [(0.0, 0.0), (300.0, -350.0), (-399.0, 399.0)]) {
        expect(sinaiModel.floorAt(x, z), 0);
      }
      final (mx, mz, metres) = SinaiLand.maqla;
      final top = (metres - SinaiLand.metres(0)) / cubitMetres;
      // Maqla's summit some 890 m above the camp, smoothed a little.
      expect(sinaiModel.floorAt(mx, mz), closeTo(top, 120));
      expect(top, greaterThan(1600));
    });
  });

  group('Jerusalem in David\'s day', () {
    test('the threshing floor is where the oracle would stand', () {
      // "In mount Moriah... in the threshingfloor of Ornan" (2 Chronicles
      // 3:1): the two models are placed alike, so the floor's middle falls
      // within Solomon's oracle, x −60…−40.
      expect(threshingFloorAt.x, inInclusiveRange(-60, -40));
      expect(threshingFloorAt.z.abs(), lessThan(10));
      expect(
        insideOracle(V3(threshingFloorAt.x, floor + 1, threshingFloorAt.z)),
        isTrue,
      );
    });
  });

  group('Jerusalem in Hezekiah\'s day', () {
    test(
      'the tunnel runs about 533 metres, the inscription\'s 1,200 cubits',
      () {
        expect(tunnelMetres(), inInclusiveRange(510, 560));
      },
    );
  });

  group('Jerusalem in Nehemiah\'s day', () {
    test('the gates go round in the order Nehemiah 3 names them', () {
      expect(wallParts(), [
        'sheepGate',
        'meah',
        'hananeel',
        'fishGate',
        'oldGate',
        'furnaces',
        'valleyGate',
        'dungGate',
        'fountainGate',
        'waterGate',
        'horseGate',
        'eastGate',
        'miphkadGate',
      ]);
    });

    test(
      'a thousand cubits on the wall from the valley gate to the dung gate',
      () {
        // Nehemiah 3:13.
        expect(
          wallCubits('valleyGate', 'dungGate'),
          inInclusiveRange(950, 1050),
        );
      },
    );

    test('the house sixty broad and sixty high', () {
      expect(houseBreadth, 60);
      expect(houseHeight, 60);
    });
  });
}
