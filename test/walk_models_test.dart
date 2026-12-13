import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/verse_counts.dart';
import 'package:haqor/src/walkthrough/collision.dart';
import 'package:haqor/src/walkthrough/jerusalem.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/daniel.dart';
import 'package:haqor/src/walkthrough/daniel_sea.dart';
import 'package:haqor/src/walkthrough/daniel_shapes.dart';
import 'package:haqor/src/walkthrough/daniel_siege.dart';
import 'package:haqor/src/walkthrough/david_city.dart';
import 'package:haqor/src/walkthrough/aragats.dart';
import 'package:haqor/src/walkthrough/eden.dart';
import 'package:haqor/src/walkthrough/textures.dart';
import 'package:haqor/src/walkthrough/ezekiel_land.dart';
import 'package:haqor/src/walkthrough/ezekiel_land_data.dart';
import 'package:haqor/src/walkthrough/ezekiel_temple.dart';
import 'package:haqor/src/walkthrough/herod_temple.dart';
import 'package:haqor/src/walkthrough/herod_today.dart' show rockAt;
import 'package:haqor/src/walkthrough/hezekiah_city.dart';
import 'package:haqor/src/walkthrough/nehemiah_city.dart';
import 'package:haqor/src/walkthrough/noah_ark.dart';
import 'package:haqor/src/walkthrough/scene.dart';
import 'package:haqor/src/walkthrough/sinai.dart';
import 'package:haqor/src/walkthrough/solomon_temple.dart';
import 'package:haqor/src/walkthrough/today_city.dart';
import 'package:haqor/src/walkthrough/today_gates.dart';

void main() {
  test('picking respects depth, equal-depth order and ground passes', () {
    final b = MeshBuilder()..doubleSided = true;
    void face(int part, double x) {
      b.part = part;
      b.tri(V3(x, -1, -1), V3(x, 1, 0), V3(x, -1, 1));
    }

    face(0, 5);
    face(1, 5);
    face(2, 5.5);
    face(3, 120);
    b.ground = true;
    face(4, 3);
    b.ground = false;
    b.terrain = true;
    face(5, 2);
    final renderer = SceneRenderer(b.build());
    for (final x in [0.0, 5.1, 6.0, 0.0]) {
      final recorder = ui.PictureRecorder();
      renderer.paint(
        ui.Canvas(recorder),
        const ui.Size(200, 200),
        Camera(position: V3(x, 0, 0), yaw: 0),
      );
      recorder.endRecording().dispose();
      expect(
        renderer.pick(const ui.Offset(100, 100)),
        x == 0
            ? 1
            : x < 6
            ? 2
            : 3,
      );
    }
  });

  test(
    'every model in the index has its thumbnail (tool/build-walk-thumbnails.sh)',
    () {
      for (final m in walkModels) {
        expect(
          File('assets/walkthroughs/${m.id}.png').existsSync(),
          isTrue,
          reason: m.id,
        );
      }
    },
  );

  for (final m in allWalkModels) {
    group(m.indexTitle, () {
      test('every station is on a way, and the sites share the layers', () {
        final onWay = <int>{};
        for (final t in m.tours) {
          expect(t.stations, isNotEmpty, reason: t.title);
          onWay.addAll(m.tourStations(t));
        }
        expect(onWay, hasLength(m.stations.length));
        expect(m.tours.map((t) => t.title).toSet(), hasLength(m.tours.length));
        expect(m.sites, contains(m));
        for (final s in m.sites) {
          expect(s.sites, m.sites, reason: s.id);
          expect(s.layers, m.layers, reason: s.id);
        }
      });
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
          if (m.absentParts.contains(m.parts[i].id)) {
            expect(drawn, isNot(contains(i)), reason: m.parts[i].id);
            expect(shown, isNot(contains(m.parts[i].id)));
            continue;
          }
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

    test('side chambers five, six and seven broad, five high', () {
      expect([for (var k = 0; k < 3; k++) chamberBreadth(k)], [5, 6, 7]);
      for (var k = 0; k < 2; k++) {
        // Five cubits of room under each floor's half cubit of beams.
        expect(chamberFloor(k + 1) - .5 - chamberFloor(k), 5);
      }
    });

    test('the winding stair goes up from the lowest into the third', () {
      expect(stairAt.y, chamberFloor(0));
      expect(stairAt.y + windingSteps * .5, chamberFloor(2));
      // In a chamber on the right (south) side, by the door.
      expect(stairAt.z, greaterThan(chamberWallFace(0)));
      expect(stairAt.z, lessThan(chamberOut));
    });

    test('the causeway goes up to the gate, on or above the ground', () {
      expect(causewayDeck(-150), 0);
      expect(causewayDeck(-430), lessThan(-30));
      for (var x = -150.0; x >= -430; x -= 5) {
        for (final z in [-6.0, 6.0]) {
          expect(
            causewayDeck(x),
            greaterThanOrEqualTo(solomonSite.surface(x, z)),
          );
        }
      }
    });

    test('the cloud and the fire are shown only when asked for', () {
      final m = solomonModel;
      final within = m.stations.firstWhere(
        (s) => s.title == 'Within the cloud',
      );
      final hidden = m.view(within.eye, m.defaultHidden).hiddenLayers;
      expect(hidden & SolomonLayer.gloryWithin.bit, isNot(0));
      final shown = m.view(within.eye, m.hiddenMask(within)).hiddenLayers;
      expect(shown & SolomonLayer.gloryWithin.bit, 0);
      // From the holy place, neither the oracle's cloud nor the cloud
      // outside shows through the walls.
      expect(shown & SolomonLayer.gloryOracle.bit, isNot(0));
      expect(shown & SolomonLayer.glory.bit, isNot(0));
    });
  });

  group('the temple of Herod, by Josephus', () {
    test('162 pillars in the royal cloister, in four rows', () {
      final columns = royalStoaColumns();
      expect(columns, hasLength(162));
      expect(columns.map((c) => c.z).toSet(), hasLength(4));
    });

    test('each cloister has its own floor; with the court, the mount once', () {
      final m = herodModel.mesh;
      // The area of the floor at the court's level, facing up, per part.
      double floor(String part) {
        final p = herodModel.partIndex(part);
        var area = 0.0;
        for (var t = 0; t < m.length; t++) {
          if (m.parts[t] != p || m.flags[t] & TriFlag.ground == 0) continue;
          final o = t * 9, pos = m.positions;
          if ([1, 4, 7].any((k) => pos[o + k].abs() > 1e-3)) continue;
          final ax = pos[o + 3] - pos[o], az = pos[o + 5] - pos[o + 2];
          final bx = pos[o + 6] - pos[o], bz = pos[o + 8] - pos[o + 2];
          area += (ax * bz - az * bx).abs() / 2;
        }
        return area;
      }

      for (final part in ['cloisters', 'solomonsPorch', 'royalStoa']) {
        expect(floor(part), greaterThan(0), reason: part);
      }
      // The women's court on the mount's level paves its own part.
      final total = [
        'courtGentiles',
        'courtWomen',
        'cloisters',
        'solomonsPorch',
        'royalStoa',
      ].map(floor).reduce((a, b) => a + b);
      // Less the stairwells where the passages come up.
      final open = passageExits
          .map((e) => (e.$2.x - e.$1.x) * (e.$2.z - e.$1.z))
          .reduce((a, b) => a + b);
      expect(total, closeTo(560 * 900 - open, 1));
    });

    test('the south gates station sees both gate landings', () {
      final s = herodModel.stations[herodModel.stationIndex('The south gates')];
      final camera = s.camera;
      final renderer = SceneRenderer(herodModel.mesh);
      final recorder = ui.PictureRecorder();
      renderer.paint(
        ui.Canvas(recorder),
        const ui.Size(400, 300),
        camera,
        options: herodModel.view(s.eye, herodModel.hiddenMask(s)),
      );
      recorder.endRecording().dispose();
      final up = camera.right.cross(camera.forward);
      for (final x in [-41.0, 96.0]) {
        final d = V3(x, -34, 472) - s.eye;
        final scale = 150 / math.tan(camera.fovY / 2) / d.dot(camera.forward);
        final pixel = ui.Offset(
          200 + d.dot(camera.right) * scale,
          150 - d.dot(up) * scale,
        );
        expect(renderer.pick(pixel), herodModel.partIndex('southGates'));
      }
    });

    test('the south gates seventy metres apart, six over the street', () {
      // The double gate's middle to the triple gate's, in metres.
      expect((96 - -41) * cubitMetres, closeTo(70, 3));
      final steps = passageFloor(-41, 455)!;
      expect((steps - -45) * cubitMetres, closeTo(6, .5));
    });

    test('the passages rise to the court, open where they come up', () {
      for (final (lo, hi) in passageExits) {
        // Within the court, north of the royal cloister.
        expect(lo.x, greaterThan(-250));
        expect(hi.x, lessThan(250));
        expect(hi.z, lessThan(399));
      }
      // The double gate's passage: about eighty metres long, its last step
      // at the court.
      expect(passageFloor(-41, 465 - 5 - 155.5), 0);
      expect(passageFloor(-41, 465 - 5 - 160), isNull);
      expect(herodModel.floorAt(-41, 455), lessThan(-30));
    });

    test('the terrace twelve steps up, level with the court of Israel', () {
      // Ritmeyer, after Middot 2:3: the women's court at the mount's level,
      // the court of Israel six cubits up, the house six more.
      expect(terrace, 12 * .5);
      expect(womenCourt, 0);
      expect(innerCourt, terrace);
      expect(houseFloor - innerCourt, 12 * .5);
    });

    test('within the house, sixty long and twenty broad', () {
      const front = sanctuaryAt;
      expect(insideHouse(front + const V3(-32, houseFloor + 2, 0)), isTrue);
      expect(insideHouse(front + const V3(-90, houseFloor + 59, 9)), isTrue);
      expect(insideHouse(front + const V3(-20, houseFloor + 2, 0)), isFalse);
      // In the doorway, past the curtain.
      expect(insideHouse(front + const V3(-28, houseFloor + 2, 0)), isTrue);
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

    test('the land is cut away for the pools, and level at their rims', () {
      // Within the great pool and the tunnel pool no land is drawn.
      final m = herodModel.mesh;
      var land = 0;
      for (var t = 0; t < m.length; t++) {
        if (m.flags[t] & TriFlag.terrain == 0) continue;
        if (m.flags[t] & TriFlag.overlay != 0) continue;
        land++;
        final p = m.positions;
        final x = (p[t * 9] + p[t * 9 + 3] + p[t * 9 + 6]) / 3;
        final z = (p[t * 9 + 2] + p[t * 9 + 5] + p[t * 9 + 8]) / 3;
        expect(x > -373 && x < -247 && z > 1592 && z < 1693, isFalse);
        expect(x > -425 && x < -387 && z > 1486 && z < 1522, isFalse);
      }
      expect(land, greaterThan(10000));
      // The ground at the great pool's rim is its plaza's, all round.
      final rim = herodSite.flats.first.y!;
      for (final (x, z) in [
        (-310.0, 1568.0),
        (-395.0, 1638.0),
        (-225.0, 1638.0),
      ]) {
        expect(herodSite.surface(x, z), closeTo(rim, 1e-6));
      }
    });

    test('the city\'s houses keep off the bridge, the streets and pools', () {
      // The bridge as first built, seven and a half metres broad.
      expect(bridgeHalf * 2 * cubitMetres, closeTo(7.5, .1));
      expect(herodCityHouses.length, greaterThan(1500));
      for (final h in herodCityHouses) {
        final x = h.foot.x, z = h.foot.z;
        final underBridge =
            (z - bridgeZ).abs() < bridgeHalf + h.halfZ &&
            x < -285 &&
            x > -1100 &&
            herodSite.height(x, bridgeZ) < 0;
        expect(underBridge, isFalse, reason: 'a house at $x, $z');
        for (final f in herodSite.flats.take(4)) {
          expect(f.distance(x, z), greaterThan(0));
        }
      }
      // Great houses about a court on the western hill; lamps in some.
      final courts = herodCityHouses.where((h) => h.court > 0);
      expect(courts.length, greaterThan(100));
      for (final h in courts) {
        expect(herodSite.landOf(h.foot.x, h.foot.z), Land.westernHill);
      }
      expect(herodCityHouses.where((h) => h.lit), isNotEmpty);
    });

    test('the streets\' paving nowhere lies under the ground', () {
      for (final (line, width) in herodStreetLines) {
        final run = herodSite.road(MeshBuilder(), line, width: width);
        for (var s = 0.0; s < run.length; s += .5) {
          final p = run.at(s), across = run.dir(s).cross(V3.up).unit;
          for (final o in [-.5, -.25, 0.0, .25, .5]) {
            final q = p + across * (o * width);
            expect(
              p.y - herodSite.surface(q.x, q.z),
              greaterThan(-.1),
              reason: 'at $s along, $o across',
            );
          }
        }
      }
    });

    test('the way up from Siloam meets the paving at both its ends', () {
      final (line, width) = herodStreetLines.first;
      final plaza = herodSite.flats.first.y!;
      final run = herodSite.road(
        MeshBuilder(),
        line,
        width: width,
        from: plaza,
        to: -44.95,
      );
      // It leaves the plaza at the plaza's level, square to its north
      // edge, and comes square onto the street under the west wall.
      expect(run.at(0).y, plaza);
      expect(run.dir(0).x.abs(), lessThan(1e-9));
      expect(run.at(0).z, closeTo(1551.8, .1));
      final end = run.at(run.length);
      expect(end.y, closeTo(-44.95, 1e-9));
      expect(run.dir(run.length).x.abs(), lessThan(1e-9));
      expect(end.x, inInclusiveRange(-297.5, -292.5));
      expect(end.z, inInclusiveRange(512, 525.4));
      // The narrower street ends on the great street, at its level.
      final (west, _) = herodStreetLines[1];
      final (wx, wz) = herodSite.model(west.last.$1, west.last.$2);
      expect(herodSite.near(wx, wz, line, 1), isTrue);
    });

    test(
      'reconstructed pools carry water while excavated Siloam stays dry',
      () {
        final today = allWalkModels.firstWhere((m) => m.id == 'herodToday');
        for (final (model, id) in [
          (herodModel, 'bethesda'),
          (herodModel, 'siloam'),
          (herodModel, 'poolIsrael'),
          (today, 'siloamToday'),
        ]) {
          final mesh = model.mesh;
          final part = model.partIndex(id);
          final levels = <double>{};
          for (var t = 0; t < mesh.parts.length; t++) {
            if (mesh.parts[t] != part) continue;
            final u = mesh.uvs[t * 6], v = mesh.uvs[t * 6 + 1];
            if (u ~/ atlasCell + atlasColumns * (v ~/ atlasCell) !=
                Tex.water.index) {
              continue;
            }
            levels.add(mesh.positions[t * 9 + 1]);
            expect(u % atlasCell, greaterThan(3));
          }
          expect(
            levels.length,
            id == 'bethesda'
                ? 2
                : id == 'siloamToday'
                ? 0
                : 1,
            reason: id,
          );
        }
      },
    );

    test('the pools of Bethesda are as dug, and the land cut for them', () {
      final beth = herodSite.flats[3];
      expect(herodSite.holes, containsAll([bethesdaNorth, bethesdaSouth]));
      for (final outline in [bethesdaNorth, bethesdaSouth]) {
        expect(outline.first.$1, greaterThan(outline.last.$1));
      }
      expect((bethesdaDamN - beth.z0) * cubitMetres, closeTo(40, .01));
      expect((bethesdaDamS - bethesdaDamN) * cubitMetres, closeTo(6.5, .01));
      expect((beth.z1 - bethesdaDamS) * cubitMetres, closeTo(52, .01));
      // North of the mount's wall, west of its east wall's line; the dam
      // where the map has the middle of the dig, within fifteen metres.
      expect((-445 - beth.z1) * cubitMetres, inInclusiveRange(80, 95));
      expect((285 - beth.x1) * cubitMetres, inInclusiveRange(65, 85));
      final (dx, dz) = mountMetres(31.78147, 35.23599);
      expect(bethesdaX1 * cubitMetres - dx, inInclusiveRange(-15, 15));
      expect((bethesdaDamN + bethesdaDamS) / 2 * cubitMetres, closeTo(dz, 15));
    });

    test('Bethesda descends east in flights of four, three and two', () {
      final w = Walker(herodModel);
      final station = herodStations.firstWhere(
        (s) => s.title == 'On the steps of Bethesda',
      );
      expect(w.stand(station.eye).y, closeTo(station.eye.y, .01));
      // Walk two cross sections from the western rim to the water.
      for (final t in [.15, .85]) {
        final (x0, z0) = bethesdaSouth.first;
        final (x1, z1) = bethesdaSouth.last;
        final west = x0 + t * (x1 - x0), z = z0 + t * (z1 - z0);
        for (final (drop, distance) in [
          0.5,
          1.6,
          2.7,
          3.8,
          6.5,
          10.0,
          11.0,
          14.0,
          17.1,
          19.0,
        ].indexed) {
          expect(
            w.groundAt(west + distance, z, bethesdaRim + 1),
            closeTo(bethesdaRim - drop * .55, .01),
            reason: 'step $drop at $z',
          );
        }
      }
      expect(
        herodFloorAt(120, bethesdaDamS + 1),
        closeTo(bethesdaRim - 4.95, .01),
      );
      expect(herodFloorAt(120, bethesdaDamS - 1), bethesdaRim);
    });

    test('the lights by night stand on a floor, and are out by day', () {
      final c = WalkCollider.of(herodModel);
      for (final MapEntry(key: by, value: lights) in herodLights.entries) {
        for (final l in lights) {
          final at = l.at, where = '${by.name} ${l.kind.name} $at';
          if (l.kind == HerodFire.torch) {
            // On a wall: its face is just behind the bracket.
            expect(
              c.blocked(at.x, at.z, at.y - .2, at.y + .2, r: .2),
              isTrue,
              reason: where,
            );
            continue;
          }
          final built = c.floorBelow(at.x, at.z, at.y + 1.2);
          final land = herodModel.floorAt(at.x, at.z);
          expect(
            math.max(built ?? land, land),
            closeTo(at.y, .35),
            reason: where,
          );
          expect(
            c.blocked(at.x, at.z, at.y + .4, at.y + 6, r: .35),
            isFalse,
            reason: where,
          );
        }
      }
      // Each has its layer, drawn, and within the thirty-two the web's
      // bit masks keep.
      const eye = V3(0, 50, 300);
      final day = herodModel.view(eye, 0);
      final night = herodModel.view(eye, 0, night: true);
      for (final layer in herodFireLayers.values) {
        expect(layer, lessThan(32));
        expect(herodModel.mesh.layers.contains(layer), isTrue);
        expect(day.hiddenLayers & 1 << layer, isNonZero);
        expect(night.hiddenLayers & 1 << layer, isZero);
      }
      // They go out with what they stand by.
      final noCity = herodModel.view(eye, HerodLayer.city.bit, night: true);
      final cityFires = 1 << herodFireLayers[HerodLayer.city]!;
      final courtFires = 1 << herodFireLayers[HerodLayer.courts]!;
      expect(noCity.hiddenLayers & cityFires, isNonZero);
      expect(noCity.hiddenLayers & courtFires, isZero);
      // And are walked through, being there by night only.
      expect(herodModel.passableParts, contains('torches'));
    });

    test('the pinnacle, the baths and the sepulchres have their stations', () {
      for (final id in const [
        'trumpetingStone',
        'trumpetStair',

        'mikvaot',
        'davidTombs',
        'kidronTombs',
      ]) {
        final i = herodModel.partIndex(id);
        expect(herodModel.mesh.parts.contains(i), isTrue, reason: id);
        expect(
          herodModel.stations.any((s) => s.parts.first == id),
          isTrue,
          reason: id,
        );
      }
      // The sepulchres are up the ridge from the pool at the tunnel's
      // outlet, some 125 metres.
      final tombs = herodModel.stations.firstWhere(
        (s) => s.parts.first == 'davidTombs',
      );
      final (mx, mz) = herodSite.metres(tombs.target.x, tombs.target.z);
      final (px, pz) = herodSite.metres(-406, 1504);
      final away = math.sqrt((mx - px) * (mx - px) + (mz - pz) * (mz - pz));
      expect(away, inInclusiveRange(100, 150));
      expect(mz, lessThan(pz));
    });

    test('a house\'s walls stand on its terrace, whole', () {
      for (final h in herodCityHouses) {
        // From the terrace, level with the higher ground, to the top:
        // high enough for the window, which is 5.4 cubits below it.
        final walls = h.height - 1 - h.rise;
        expect(walls, inInclusiveRange(7.5, 15));
      }
    });

    test('the houses dug in the upper city stand where they were found', () {
      // West of the mount's south-west corner, where the map has their
      // museums, the burnt house north-east of the great house.
      final (mx, mz) = herodSite.metres(
        herodMansion.foot.x,
        herodMansion.foot.z,
      );
      final (bx, bz) = herodSite.metres(
        herodBurntHouse.foot.x,
        herodBurntHouse.foot.z,
      );
      final (qx, qz) = mountMetres(31.77520, 35.23214);
      final (hx, hz) = mountMetres(31.77559, 35.23270);
      expect(mx, closeTo(qx, 10));
      expect(mz, closeTo(qz, 10));
      expect(bx, closeTo(hx, 2));
      expect(bz, closeTo(hz, 2));
      expect(bx, greaterThan(mx));
      expect(bz, lessThan(mz));
      // The great house about 600 square metres, its court about eight.
      final area =
          herodMansion.halfX *
          2 *
          herodMansion.halfZ *
          2 *
          cubitMetres *
          cubitMetres;
      expect(area, closeTo(600, 20));
      expect(
        herodMansion.halfX * 2 * herodMansion.court * cubitMetres,
        closeTo(8, .5),
      );
      // No other house stands in either.
      for (final h in herodCityHouses) {
        for (final d in [herodMansion, herodBurntHouse]) {
          expect(
            (h.foot.x - d.foot.x).abs() < h.halfX + d.halfX &&
                (h.foot.z - d.foot.z).abs() < h.halfZ + d.halfZ,
            isFalse,
          );
        }
      }
    });

    test('the eye walks over the ground', () {
      expect(herodModel.floorAt(0, 0), 0);
      expect(herodModel.floorAt(1238, -343), greaterThan(30));
      expect(solomonModel.floorAt(1266, -341), greaterThan(25));
    });
  });

  group('Jerusalem as it is today', () {
    final today = allWalkModels.firstWhere((m) => m.id == 'herodToday');
    test('Dome centre agrees with the modern map within three metres', () {
      final (x, z) = mountMetres(31.77802, 35.23530);
      final (mx, mz) = herodSite.metres(rockAt.x, rockAt.z);
      expect(math.sqrt(math.pow(x - mx, 2) + math.pow(z - mz, 2)), lessThan(3));
    });

    test('five screens and two blind bays per face, sixteen drum screens', () {
      final mesh = today.mesh;
      final part = today.partIndex('domeOfTheRock');
      var screened = 0, blind = 0;
      for (var i = 0; i < mesh.length; i++) {
        if (mesh.parts[i] != part) continue;
        final cell =
            mesh.uvs[i * 6] ~/ atlasCell +
            atlasColumns * (mesh.uvs[i * 6 + 1] ~/ atlasCell);
        if (cell == Tex.tiledBay.index) screened++;
        if (cell == Tex.blindBay.index) blind++;
      }
      expect(screened, 8 * 5 * 2 + 16 * 4);
      expect(blind, 8 * 2 * 2);
    });

    test('the ground lies against the mount on the north and west', () {
      // As high as the court on the north; the street some eleven metres
      // below it on the west above the plaza; Herod's walls clear to
      // their foot on the south and east.
      expect(todaySite.surface(0, -470), closeTo(-1.5, 1e-6));
      expect(todaySite.surface(-300, -100) * cubitMetres, closeTo(-11.5, .5));
      expect(todaySite.surface(0, 500), -45);
      expect(todaySite.surface(300, 0), -45);
      expect(herodSite.surface(0, -470), -45);
    });

    test('the old city is built up, clear of what is drawn in it', () {
      expect(todayCityHouses.length, greaterThan(1200));
      expect(todaySilwanHouses.length, greaterThan(200));
      expect(todayCityHouses.where((h) => h.court > 0), isNotEmpty);
      for (final h in todayCityHouses) {
        final x = h.foot.x, z = h.foot.z;
        // Not on the mount, the plaza or the dug ground south of it.
        expect(x.abs() < 285 && z > -445 && z < 465, isFalse);
        expect(x > -451 && z > 196, isFalse, reason: 'a house at $x, $z');
        // Nor in what is dug, nor on a great street.
        expect(today.floorAt(x, z), todaySite.surface(x, z));
        for (final s in todayStreets) {
          expect(todaySite.near(x, z, s, 4), isFalse);
        }
        // Its walls stand whole on its terrace.
        expect(h.height - 1 - h.rise, inInclusiveRange(7.5, 15));
      }
    });

    test('Bethesda compares the same dam, camera and pool outlines', () {
      final ancient =
          herodStations[herodModel.stationIndex('The pool of Bethesda')];
      final modern =
          today.stations[today.stationIndex('Bethesda and St Anne’s')];
      expect(ancient.eye, same(modern.eye));
      expect(ancient.target, same(modern.target));
      expect(ancient.camera.fovY, modern.camera.fovY);
      expect(ancient.outline, same(modern.outline));
      expect(modern.outline!.rings, [bethesdaNorth, bethesdaSouth]);
      expect(modern.outline!.height, bethesdaRim);
      // The surviving east end of both dam faces must meet the actual
      // vertices of the ancient pool lining, even if the dig is smaller.
      for (final model in [herodModel, today]) {
        final mesh = model.mesh;
        final part = model.partIndex(
          model == today ? 'bethesdaToday' : 'bethesda',
        );
        final p = mesh.positions;
        for (final z in [bethesdaDamN, bethesdaDamS]) {
          var found = false;
          for (var i = 0; i < mesh.length && !found; i++) {
            if (mesh.parts[i] != part) continue;
            for (var k = i * 9; k < i * 9 + 9; k += 3) {
              if ((p[k] - bethesdaX1).abs() < .001 &&
                  (p[k + 1] - bethesdaRim).abs() < .001 &&
                  (p[k + 2] - z).abs() < .001) {
                found = true;
              }
            }
          }
          expect(found, isTrue, reason: '${model.id} dam at $z');
        }
      }
    });

    test('what is dug lies where Herod\'s model has it', () {
      // The great pool: the land cut away for it, level at its rim.
      final m = today.mesh;
      for (var t = 0; t < m.length; t++) {
        if (m.flags[t] & TriFlag.terrain == 0) continue;
        final p = m.positions;
        final x = (p[t * 9] + p[t * 9 + 3] + p[t * 9 + 6]) / 3;
        final z = (p[t * 9 + 2] + p[t * 9 + 5] + p[t * 9 + 8]) / 3;
        expect(x > -373 && x < -247 && z > 1592 && z < 1693, isFalse);
        expect(x > 102 && x < 170 && z > -768 && z < -648, isFalse);
      }
      expect(todaySite.surface(-310, 1568), closeTo(siloamY, 1e-6));
      expect(today.floorAt(-310, 1638), closeTo(siloamY - 7.5, 1e-6));
      // The pit at Bethesda: over the east of both pools and the dam,
      // deeper in the pools than east of them.
      expect(today.floorAt(120, bethesdaDamN - 10), bethesdaRim - 15);
      expect(today.floorAt(120, bethesdaDamS + 30), bethesdaRim - 15);
      expect(today.floorAt(160, -700), bethesdaRim + 3);
      expect(todaySite.surface(120, -700), greaterThan(bethesdaRim + 30));
      // The houses of the upper city, some metres under the quarter.
      for (final h in [herodBurntHouse, herodMansion]) {
        final floor = today.floorAt(h.foot.x, h.foot.z);
        final street = todaySite.surface(h.foot.x, h.foot.z);
        expect((street - floor) * cubitMetres, inInclusiveRange(3, 6));
      }
    });

    test('Herod\'s tower stands in the citadel, by the Jaffa gate', () {
      final station = today.stations.firstWhere(
        (s) => s.title == 'The tower of David',
      );
      expect(station.parts, ['towerOfDavid']);
      // South of the breach in the wall by the gate, within the walls.
      final (mx, mz) = todaySite.metres(towerOfDavidAt.x, towerOfDavidAt.z);
      final (gx, gz) = todayCityWalls[1].first;
      expect(mz - gz, inInclusiveRange(10, 40));
      expect(mx - gx, inInclusiveRange(0, 80));
      // Within the citadel as the map bounds it, where Herod's model
      // draws Phasael.
      final (wx, sz) = mountMetres(31.77554, 35.22762);
      final (ex, nz) = mountMetres(31.77660, 35.22854);
      expect(mx, inInclusiveRange(wx, ex));
      expect(mz, inInclusiveRange(nz, sz));
      // Its stones stand some twenty metres over the court.
      final c = WalkCollider.of(today);
      final top = c.floorBelow(towerOfDavidAt.x, towerOfDavidAt.z, 200)!;
      expect((top - towerOfDavidAt.y) * cubitMetres, inInclusiveRange(20, 30));
    });

    test('the seven gates stand on the walls, where the map has them', () {
      expect(todayGates.map((g) => g.id), [
        'jaffaGate',
        'newGate',
        'damascusGate',
        'herodsGate',
        'lionsGate',
        'dungGate',
        'zionGate',
      ]);
      for (final g in todayGates) {
        // Within fifteen metres of its place on the map, on the wall.
        final (x, z) = todaySite.at(g.lat, g.lon);
        final away = math.sqrt(
          (g.at.x - x) * (g.at.x - x) + (g.at.z - z) * (g.at.z - z),
        );
        expect(away * cubitMetres, lessThan(15), reason: g.id);
        expect(
          todayCityWalls.any((w) => todaySite.near(g.at.x, g.at.z, w, 5)),
          isTrue,
          reason: g.id,
        );
        // No house stands in it, and it has its station.
        for (final h in todayCityHouses) {
          expect(
            (h.foot.x - g.at.x).abs() < g.half &&
                (h.foot.z - g.at.z).abs() < g.half,
            isFalse,
          );
        }
        expect(today.stations.any((s) => s.parts.first == g.id), isTrue);
      }
      // The Jaffa gate is by the breach, north of the citadel's tower.
      final jaffa = todayGates.first.at;
      expect(jaffa.z, lessThan(towerOfDavidAt.z));
    });

    test('the lamps in the windows are lit by night only', () {
      const eye = V3(0, 50, 300);
      final lamps = 1 << herodLampLayer;
      expect(today.mesh.layers.contains(herodLampLayer), isTrue);
      expect(today.view(eye, 0).hiddenLayers & lamps, isNonZero);
      expect(today.view(eye, 0, night: true).hiddenLayers & lamps, isZero);
      expect(
        today.view(eye, HerodLayer.oldCity.bit, night: true).hiddenLayers &
            lamps,
        isNonZero,
      );
    });

    test('the stations in what is dug stand on its floors', () {
      final w = Walker(today);
      final down = today.stations.firstWhere(
        (s) => s.title == 'Down in the pools of Bethesda',
      );
      expect(w.stand(down.eye).y - eyeHeight, closeTo(bethesdaRim + 3, .05));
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

    test('the oracle and the floor are over the rock where it is', () {
      // The rock under the Dome of the Rock, mapped from the Haram's
      // outline onto Herod's mount: about 41 m west of its middle.
      for (final site in [solomonSite, davidSite, hezekiahSite, nehemiahSite]) {
        final (mx, mz) = site.metres(-50, 0);
        expect(mx, closeTo(-41, 1));
        expect(mz, closeTo(-1, 1));
      }
      final (fx, fz) = davidSite.metres(threshingFloorAt.x, threshingFloorAt.z);
      expect(fx, closeTo(-41, 1));
      expect(fz, closeTo(-1, 1));
    });
  });

  group('Jerusalem across the seven periods', () {
    test('each station is above terrain or inside an excavation', () {
      for (final entry in jerusalemPeriods.entries) {
        final site = entry.value;
        for (final station in entry.key.stations) {
          final p = station.eye;
          if (p.y > site.surface(p.x, p.z)) continue;
          expect(
            site.holes.any(
              (hole) => site.inside(p.x, p.z, [
                for (final (x, z) in hole) site.metres(x, z),
              ]),
            ),
            isTrue,
            reason: '${entry.key.id} ${station.title}',
          );
        }
      }
    });
    for (final model in [
      davidModel,
      solomonModel,
      hezekiahModel,
      nehemiahModel,
    ]) {
      test('${model.id} water rims meet level ground with floors below', () {
        final site = jerusalemPeriods[model]!;
        expect(site.holes, hasLength(model == hezekiahModel ? 4 : 1));
        for (final hole in site.holes) {
          final (x0, z0) = hole.first;
          final (x1, z1) = hole[2];
          final y = site.surface((x0 + x1) / 2, (z0 + z1) / 2);
          expect(model.floorAt((x0 + x1) / 2, (z0 + z1) / 2), lessThan(y));
          for (var i = 0; i < hole.length; i++) {
            final (x, z) = hole[i];
            final (endX, endZ) = hole[(i + 1) % hole.length];
            for (var k = 0; k <= 20; k++) {
              expect(
                site.surface(x + (endX - x) * k / 20, z + (endZ - z) * k / 20),
                closeTo(y, .001),
              );
            }
          }
        }
      });
    }

    test('AD 70 paving reaches every wall and leaves the stairwells open', () {
      final m = danielSiegeModel;
      final mesh = m.mesh;
      final mount = m.partIndex('mount');
      final hidden = m.view(const V3(0, 4, 0), m.defaultHidden).hiddenLayers;
      final collider = WalkCollider(mesh);
      for (final (x, z) in [
        (-270.0, 30.0),
        (270.0, 30.0),
        (0.0, -430.0),
        (2.0, 447.0),
        (145.0, 0.0),
        (-170.0, -460.0),
      ]) {
        expect(
          collider.floorBelow(x, z, .01, hiddenLayers: hidden),
          closeTo(0, .001),
          reason: '$x, $z',
        );
      }
      var area = 0.0;
      final p = mesh.positions;
      for (var t = 0; t < mesh.length; t++) {
        if (mesh.parts[t] != mount ||
            mesh.flags[t] & TriFlag.ground == 0 ||
            hidden & (1 << mesh.layers[t]) != 0) {
          continue;
        }
        final i = t * 9;
        if (p[i + 1] != 0 ||
            p[i + 4] != 0 ||
            p[i + 7] != 0 ||
            p[i + 2] <= mountNorth) {
          continue;
        }
        area +=
            ((p[i + 3] - p[i]) * (p[i + 8] - p[i + 2]) -
                    (p[i + 6] - p[i]) * (p[i + 5] - p[i + 2]))
                .abs() /
            2;
      }
      var expected =
          2 * (mountX - mountWall) * (mountSouth - mountNorth - 2 * mountWall);
      for (final (lo, hi) in passageExits) {
        expected -= (hi.x - lo.x) * (hi.z - lo.z);
        final floor = collider.floorBelow(
          (lo.x + hi.x) / 2,
          (lo.z + hi.z) / 2,
          .01,
        );
        expect(floor == null || floor < 0, isTrue);
      }
      expect(area, closeTo(expected, 1));
    });

    test('AD 70 keeps terrain under the removed Herodian pools', () {
      final mesh = danielSiegeModel.mesh;
      bool covered(double x, double z) {
        final p = mesh.positions;
        for (var t = 0; t < mesh.length; t++) {
          if (mesh.flags[t] & TriFlag.terrain == 0) continue;
          final i = t * 9;
          double edge(int a, int b) =>
              (p[i + b] - p[i + a]) * (z - p[i + a + 2]) -
              (p[i + b + 2] - p[i + a + 2]) * (x - p[i + a]);
          final a = edge(0, 3), b = edge(3, 6), c = edge(6, 0);
          if ((a <= 0 && b <= 0 && c <= 0) || (a >= 0 && b >= 0 && c >= 0)) {
            return true;
          }
        }
        return false;
      }

      for (final hole in herodSite.holes) {
        final x = hole.map((p) => p.$1).reduce((a, b) => a + b) / hole.length;
        final z = hole.map((p) => p.$2).reduce((a, b) => a + b) / hole.length;
        // The pool of Israel remains against the north wall.
        expect(covered(x, z), hole != herodSite.holes.last, reason: '$x, $z');
      }
    });

    test('the wall, gates, stairs and houses clear the pool of Siloah', () {
      final hole = nehemiahSite.holes.single;
      final (x0, z0) = hole.first;
      final (x1, z1) = hole[2];
      final mesh = nehemiahModel.mesh;
      final stairs = nehemiahModel.partIndex('stairs');
      final ruins = nehemiahModel.partIndex('ruins');
      var south = double.negativeInfinity, north = double.infinity;
      final pos = mesh.positions;
      for (var t = 0; t < mesh.length; t++) {
        if (mesh.layers[t] != NehemiahLayer.wall.index &&
            mesh.parts[t] != stairs &&
            mesh.parts[t] != ruins) {
          continue;
        }
        final i = t * 9;
        final xs = [pos[i], pos[i + 3], pos[i + 6]],
            zs = [pos[i + 2], pos[i + 5], pos[i + 8]];
        if (mesh.parts[t] == stairs) {
          for (var j = 0; j < 3; j++) {
            final (mx, mz) = nehemiahSite.metres(xs[j], zs[j]);
            expect(mx, inInclusiveRange(-126, -100));
            south = math.max(south, mz);
            north = math.min(north, mz);
          }
        }
        if (xs.reduce(math.max) < x0 ||
            xs.reduce(math.min) > x1 ||
            zs.reduce(math.max) < z0 ||
            zs.reduce(math.min) > z1) {
          continue;
        }
        fail(
          'Triangle $t of ${nehemiahModel.parts[mesh.parts[t]].id} crosses the pool',
        );
      }
      expect(south, closeTo(870, 2));
      expect(north, lessThan(750));
    });
  });

  group('Jerusalem in Hezekiah\'s day', () {
    test('the Broad Wall view centres on the Jewish Quarter remains', () {
      final (x, z) = hezekiahSite.at(31.776083, 35.231889);
      final target = hezekiahStations
          .singleWhere((s) => s.parts.first == 'broadWall')
          .target;
      expect(target.x, closeTo(x, 1));
      expect(target.z, closeTo(z, 1));
    });

    test(
      'both quarters have window lamps visible only with the city at night',
      () {
        final m = hezekiahModel;
        final mesh = m.mesh;
        final lamps = SolomonLayer.cityLamps;
        expect(
          {
            for (var i = 0; i < mesh.layers.length; i++)
              if (mesh.layers[i] == lamps.index) mesh.parts[i],
          },
          {m.partIndex('mishneh'), m.partIndex('cityOfDavid')},
        );
        final eye = m.stations.first.eye;
        expect(m.view(eye, 0).hiddenLayers & lamps.bit, isNonZero);
        expect(m.view(eye, 0, night: true).hiddenLayers & lamps.bit, isZero);
        expect(
          m.view(eye, SolomonLayer.city.bit, night: true).hiddenLayers &
              lamps.bit,
          isNonZero,
        );
      },
    );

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

  group('the land of Aragats', () {
    void walksOnLand(WalkModel model, {bool Function(double, double)? skip}) {
      final m = model.mesh;
      var checked = 0;
      for (var t = 0; t < m.length; t++) {
        final f = m.flags[t];
        if (f & TriFlag.terrain == 0 || f & TriFlag.overlay != 0) continue;
        // Not the walls that join the far land to the fine.
        if (f & TriFlag.doubleSided != 0) continue;
        final p = m.positions;
        final x = (p[t * 9] + p[t * 9 + 3] + p[t * 9 + 6]) / 3;
        final y = (p[t * 9 + 1] + p[t * 9 + 4] + p[t * 9 + 7]) / 3;
        final z = (p[t * 9 + 2] + p[t * 9 + 5] + p[t * 9 + 8]) / 3;
        if (skip?.call(x, z) ?? false) continue;
        expect(model.floorAt(x, z), closeTo(y, .05), reason: '$x $z');
        checked++;
      }
      expect(checked, greaterThan(20000));
    }

    test('the eye walks on the land as it is drawn', () {
      walksOnLand(edenModel);
      walksOnLand(
        arkModel,
        skip: (x, z) {
          final l = arkLocal(V3(x, 0, z));
          return l.x.abs() < arkLength / 2 && l.z.abs() < arkBreadth / 2;
        },
      );
    });

    test('the summit stands over the garden, Masis over the plain', () {
      final land = edenModel.land;
      // Some 2,000 m above the garden, smoothed.
      expect(land.metres(land.place('summit').y), inInclusiveRange(3850, 4100));
      expect(land.metres(0), closeTo(1919, 1));
      // Lowered some 450 m for the curve of the earth at 80 km.
      expect(land.metres(land.place('masis').y), inInclusiveRange(4450, 4800));
    });
  });

  group('the garden of Eden', () {
    test('the cherubim draw with the atlas by day and by night', () {
      final renderer = SceneRenderer(edenModel.mesh);
      final views = edenModel.stations.where(
        (s) => s.parts.contains('cherubim'),
      );
      expect(views.map((s) => s.night), [false, true]);
      for (final s in views) {
        final recorder = ui.PictureRecorder();
        renderer.paint(
          ui.Canvas(recorder),
          const ui.Size(720, 480),
          s.camera,
          atlas: walkAtlas(),
          options: edenModel.view(
            s.eye,
            edenModel.hiddenMask(s),
            night: s.night!,
          ),
        );
        recorder.endRecording().dispose();
        expect(renderer.drawn, greaterThan(500));
      }
    });

    test('one river into the garden, four heads out of it', () {
      final r = edenModel.land.rivers;
      const heads = ['pishon', 'gihon', 'hiddekel', 'euphrates'];
      expect(r.keys, ['river', ...heads]);
      final parting = r['river']!.last;
      for (final head in heads) {
        final first = r[head]!.first;
        expect(
          (first.$1 - parting.$1).abs() + (first.$2 - parting.$2).abs(),
          lessThan(1),
          reason: head,
        );
      }
      final land = edenModel.land;
      final caldera = land.place("caldera");
      final source = edenModel.riverAt(0).$1;
      expect(
        (source.x - caldera.x).abs() + (source.z - caldera.z).abs(),
        lessThan(250),
      );
      expect(
        land.metres(land.place("summit").y) - land.metres(source.y),
        greaterThan(500),
      );
    });

    test('no river crosses another', () {
      double side((double, double) a, (double, double) b, (double, double) c) =>
          (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);
      final r = edenModel.land.rivers;
      final names = r.keys.toList();
      for (var a = 0; a < names.length; a++) {
        for (var b = a + 1; b < names.length; b++) {
          final p = r[names[a]]!, q = r[names[b]]!;
          for (var i = 0; i + 1 < p.length; i++) {
            for (var j = 0; j + 1 < q.length; j++) {
              // Where they meet at the parting.
              if (i < 2 && j < 2) continue;
              final crossing =
                  side(p[i], p[i + 1], q[j]) * side(p[i], p[i + 1], q[j + 1]) <
                      0 &&
                  side(q[j], q[j + 1], p[i]) * side(q[j], q[j + 1], p[i + 1]) <
                      0;
              expect(
                crossing,
                isFalse,
                reason: '${names[a]} ${names[b]} $i $j',
              );
            }
          }
        }
      }
    });

    test('the garden runs 8.8 km down the river to the parting', () {
      final r = edenModel.land.rivers['river']!;
      final total = AragatsLand.along(r, r.length - 1);
      final garden = total - AragatsLand.along(r, edenModel.gardenStart);
      expect(garden * cubitMetres, closeTo(8800, 100));
      // Both trees in the midst, by the river.
      for (final t in [edenModel.treeOfLife, edenModel.treeOfKnowledge]) {
        expect(edenModel.fromGarden(t.x, t.z), closeTo(70, 5));
      }
    });
  });

  group('the ark', () {
    test('three hundred cubits long, fifty broad and thirty high', () {
      final m = arkModel.mesh;
      final ark = arkModel.partIndex('ark');
      var lo = const V3(1e9, 1e9, 1e9), hi = const V3(-1e9, -1e9, -1e9);
      for (var t = 0; t < m.length; t++) {
        if (m.parts[t] != ark) continue;
        for (var k = 0; k < 3; k++) {
          final o = t * 9 + k * 3;
          final p = arkLocal(
            V3(m.positions[o], m.positions[o + 1], m.positions[o + 2]),
          );
          lo = V3(
            math.min(lo.x, p.x),
            math.min(lo.y, p.y),
            math.min(lo.z, p.z),
          );
          hi = V3(
            math.max(hi.x, p.x),
            math.max(hi.y, p.y),
            math.max(hi.z, p.z),
          );
        }
      }
      expect(hi.x - lo.x, closeTo(300, .01));
      expect(hi.z - lo.z, closeTo(50, .01));
      // The walls to 29, the light's posts to 30.
      expect(hi.y - lo.y, closeTo(29, .01));
    });

    test('the Naver sample is split between the two mapped cemeteries', () {
      final mesh = arkModel.mesh;
      final part = arkModel.partIndex('tomb');
      final eight = arkModel.partIndex('eightMounds');
      final steppe = ui.Color(
        arkModel.land.groundColor(1100, 0, 0),
      ).computeLuminance();
      final group = <(double, double)>{};
      final peaks = <(double, double)>{};
      for (var i = 0; i < mesh.length; i++) {
        if (mesh.parts[i] == part || mesh.parts[i] == eight) {
          final point = (mesh.positions[9 * i], mesh.positions[9 * i + 2]);
          peaks.add(point);
          if (mesh.parts[i] == eight) {
            group.add(point);
            final mound = ui.Color(mesh.colors[i]).computeLuminance();
            expect((steppe + .05) / (mound + .05), greaterThan(3));
          }
        }
      }
      expect(group, hasLength(8));
      expect(peaks, hasLength(500));
      for (final (x, z, r, n) in [
        (5388, 30926, 680, 143),
        (6650, 27464, 1075, 357),
      ]) {
        expect(
          peaks.where((p) {
            final dx = p.$1 + arkModel.land.cx - x,
                dz = p.$2 + arkModel.land.cz - z;
            return dx * dx + dz * dz < r * r;
          }),
          hasLength(n),
        );
      }
    });

    test('Agarak pressing floor drains into a deeper rock-cut basin', () {
      final at = arkModel.stations
          .firstWhere((s) => s.title.contains('winepress'))
          .target;
      final walker = Walker(arkModel);
      double floor(double x) =>
          walker.groundAt(at.x + x, at.z, at.y + 1) - at.y;
      expect(floor(-1), closeTo(-.05, .01));
      expect(floor(1), closeTo(-.15, .01));
      expect(floor(3), closeTo(-.85, .01));
    });

    test('walk both flights up and down from the lowest station', () {
      final station = arkModel.stations.firstWhere(
        (s) => s.title == 'The lowest storey',
      );
      final walker = Walker(arkModel)
        ..hiddenLayers = arkModel.hiddenMask(station);
      var eye = station.eye;
      for (final (x, deck) in [(30.0, 1), (58.0, 2), (30.0, 1), (-4.0, 0)]) {
        eye = walker.walk(eye, arkPoint(x - arkLocal(eye).x, 0, 0));
        expect(arkLocal(eye).x, closeTo(x, .01));
        expect(eye.y, closeTo(storeyFloors[deck] + eyeHeight, .01));
      }
    });

    test('three storeys, and the eye knows which it is in', () {
      expect(storeyAt(arkPoint(0, 3, 0)), 1);
      expect(storeyAt(arkPoint(100, 14, 10)), 2);
      expect(storeyAt(arkPoint(-100, 24, -10)), 3);
      expect(storeyAt(arkPoint(0, 3, 30)), 0);
      expect(storeyAt(arkPoint(0, 35, 0)), 0);
    });

    test('it rests on level ground, the altar beside it', () {
      for (final (a, c) in [(-150.0, -25.0), (150.0, 25.0), (0.0, 0.0)]) {
        final p = arkPoint(a, 0, c);
        expect(arkModel.land.surface(p.x, p.z), closeTo(0, .01));
      }
      final altar = arkModel.land.place('altar');
      final l = arkLocal(altar);
      expect(l.x.abs() > arkLength / 2 || l.z.abs() > arkBreadth / 2, isTrue);
      expect(math.sqrt(altar.x * altar.x + altar.z * altar.z), lessThan(300));
    });
  });
  group("the temple of Ezekiel's vision", () {
    test('the frame of the city lies south of the observer (40:2)', () {
      final station = ezekielModel.stations.first;
      expect(station.eye.z, lessThan(-frameHalf));
      expect(station.target.z, greaterThan(station.eye.z));
    });

    test('five hundred cubits from wall to wall, by the measures', () {
      // Gate 50, court 100, gate 50, then half the inner court (40:15,
      // 19, 23, 27, 47), each way from the altar.
      expect(Ezk.gateLength + 100 + Ezk.gateLength + 50, 250);
      // West: half the court, the house 100 and the separate place with
      // the building 100 (41:13), the Hebrew's house a cubit short.
      final house = Ezk.houseLengths.fold(0.0, (a, b) => a + b);
      expect(house, 99);
      expect(50 + house + 1 + 100, 250);
    });

    test('a gate: fifty long, twenty-five broad', () {
      // Threshold 6, three chambers of 6 with 5 between, threshold 6,
      // porch 8, posts 2 (40:6–9); 13 between chambers of 6 (40:11–13).
      expect(6 + 3 * 6 + 2 * 5 + 6 + 8 + 2, Ezk.gateLength);
      expect(13 + 2 * 6, Ezk.gateBreadth);
    });

    test('seven steps to the outer court, eight to the inner', () {
      expect(Ezk.outer, 7 * .5);
      expect(Ezk.inner - Ezk.outer, 8 * .5);
      expect(Ezk.house - Ezk.inner, 6, reason: 'a full reed, 41:8');
    });

    test('thirty chambers on the pavement', () {
      final rooms = pavementChambers();
      expect(rooms, hasLength(30));
      for (final (a, c) in rooms) {
        // On the pavement: within fifty of the wall's inside.
        final out = [a.x.abs(), a.z.abs(), c.x.abs(), c.z.abs()];
        expect(out.reduce(math.max), inInclusiveRange(194, 244));
      }
    });

    test('eight tables and four of hewn stone', () {
      final tables = offeringTables();
      expect(tables.where((t) => !t.$2), hasLength(8));
      expect(tables.where((t) => t.$2), hasLength(4));
    });

    test('the waters deepen at each thousand cubits', () {
      final widths = [
        for (var k = 1; k <= 4; k++) EzekielLand.width(1000.0 * k),
      ];
      for (var k = 0; k + 1 < widths.length; k++) {
        expect(widths[k + 1], greaterThan(widths[k]));
      }
    });

    test('half to the former sea and half to the hinder sea', () {
      final east = ezekielRivers['east']!, west = ezekielRivers['west']!;
      // Zechariah 14:8: the eastern ends in the salt sea, the western at
      // the great sea, west of the house.
      expect(east.last.$3, closeTo(ezekielSaltSea, 1));
      expect(east.last.$1, greaterThan(30000));
      expect(west.last.$3, lessThan(2));
      expect(west.last.$1, lessThan(-80000));
      // The water never rises on its way.
      for (final c in [east, west]) {
        for (var k = 1; k < c.length; k++) {
          expect(c[k].$3, lessThanOrEqualTo(c[k - 1].$3));
        }
      }
    });

    test('the mount of Olives cleft toward the east and the west', () {
      // Zechariah 14:4: on the axis the valley, either side the halves.
      final land = ezekielLand;
      for (final x in [1500.0, 2500.0]) {
        final valley = land.surface(x, 0);
        final north = land.surface(x, -ezekielCleftGap - 250);
        final south = land.surface(x, ezekielCleftGap + 250);
        expect(north - valley, greaterThan(40 / cubitMetres), reason: '$x');
        expect(south - valley, greaterThan(40 / cubitMetres), reason: '$x');
      }
    });

    test('the frame of five hundred reeds round the house', () {
      expect(frameHalf * 2, 500 * 6);
      // The house's ground is held level on the hill.
      expect(ezekielLand.surface(0, 0), closeTo(0, .01));
      expect(ezekielLand.surface(280, -280), closeTo(0, .01));
    });

    test('the eye walks the courts at their levels', () {
      expect(ezekielModel.floorAt(150, 150), Ezk.outer);
      expect(ezekielModel.floorAt(20, -20), Ezk.inner);
      expect(ezekielModel.floorAt(-100, 0), Ezk.house);
      expect(ezekielModel.floorAt(0, -75), Ezk.inner);
      expect(ezekielModel.floorAt(2000, 0), lessThan(0));
    });
  });
  test('the Jordan descends to one level Salt Sea with shallow edges', () {
    final model = allWalkModels.firstWhere((m) => m.id == 'tabernacle-moab');
    final mesh = model.mesh;
    final river = model.partIndex('jordanRiver'),
        sea = model.partIndex('saltSea');
    final levels = <double>{}, depths = <double>{};
    final profile = <double, double>{};
    for (var t = 0; t < mesh.length; t++) {
      final part = mesh.parts[t];
      if (part != river && part != sea) continue;
      final u = mesh.uvs[t * 6], v = mesh.uvs[t * 6 + 1];
      if (u ~/ atlasCell + atlasColumns * (v ~/ atlasCell) != Tex.water.index) {
        continue;
      }
      for (var k = 0; k < 3; k++) {
        final y = mesh.positions[t * 9 + 3 * k + 1];
        if (part == sea) {
          levels.add(y);
        } else {
          depths.add(mesh.uvs[t * 6 + 2 * k] % atlasCell);
          final z = mesh.positions[t * 9 + 3 * k + 2];
          expect(profile.putIfAbsent(z, () => y), y);
        }
      }
    }
    expect(depths.length, greaterThan(1));
    final rows = profile.keys.toList()..sort();
    for (var i = 1; i < rows.length; i++) {
      expect(profile[rows[i]], lessThanOrEqualTo(profile[rows[i - 1]]!));
    }
    expect(levels.single, profile[rows.last]);
  });
  test(
    'Jericho gate lies between the towers and the procession stays outside',
    () {
      final model = allWalkModels.firstWhere((m) => m.id == 'tabernacle-moab');
      final mesh = model.mesh;
      final gate = model.motions[8].pivot;
      final towers = <int, double>{};
      final wall = <(double, double)>[];
      for (var t = 0; t < mesh.length; t++) {
        final motion = mesh.motions[t];
        if (motion < 1 || motion > 8) continue;
        for (var k = 0; k < 3; k++) {
          final o = t * 9 + k * 3;
          final x = mesh.positions[o], z = mesh.positions[o + 2];
          wall.add((x, z));
          if (mesh.positions[o + 1] > gate.y + 18 &&
              (motion == 2 || motion == 8)) {
            towers[motion] = z;
          }
        }
      }
      expect(towers[2], greaterThan(gate.z + 70));
      expect(towers[8], lessThan(gate.z - 35));
      final rank = model.motions.firstWhere(
        (m) => m.plays.containsKey('Around Jericho'),
      );
      for (var i = 0; i < 120; i++) {
        final p = rank.pivot + rank.pose(2.55 * i / 120).offset;
        expect(
          wall.every(
            (v) => math.pow(v.$1 - p.x, 2) + math.pow(v.$2 - p.z, 2) > 25 * 25,
          ),
          isTrue,
        );
      }
    },
  );
  test('Jericho events reset away from their own station', () {
    final m = allWalkModels.firstWhere((m) => m.id == 'tabernacle-moab');
    final spies = m.motions
        .where((mo) => mo.plays.containsKey('The house upon the wall'))
        .toList();
    expect(spies, hasLength(2));
    expect(spies.first.pose(2).offset.y, isNegative);
    final march = m.motions.firstWhere(
      (mo) => mo.plays.containsKey('Around Jericho'),
    );
    for (var i = 0; i < 13; i++) {
      expect(march.pose(i * 3 + 1.5).offset.x, lessThan(-300));
    }
    expect(march.pose(39).isRest, isTrue);
    final fall = m.motions.where(
      (mo) => mo.plays.containsKey('The wall falls'),
    );
    expect(fall.any((mo) => mo.at('The wall falls', 3).offset.y < -10), isTrue);
    expect(
      fall.any((mo) => mo.at('The wall falls', 14).offset.x < -80),
      isTrue,
    );
    expect(fall.every((mo) => mo.at('Around Jericho', 14).isRest), isTrue);
  });
  test('what moves has triangles, plays at real stations, and comes to '
      'rest', () {
    for (final m in allWalkModels) {
      final titles = {for (final s in m.stations) s.title};
      for (final (i, mo) in m.motions.indexed) {
        final piece = MovingPiece(m.mesh, i + 1, mo.pivot);
        expect(piece.isEmpty, isFalse, reason: '${m.id} motion ${i + 1}');
        for (final title in mo.plays.keys) {
          expect(titles, contains(title), reason: '${m.id} motion ${i + 1}');
        }
        if (mo.holds) {
          // Stays where it ends, one pose, while the eye stays.
          expect(identical(mo.pose(60), mo.pose(120)), isTrue);
        } else if (mo.period == null) {
          expect(mo.pose(60).isRest, isTrue, reason: '${m.id} ${i + 1}');
        } else {
          // Rests before it begins again.
          expect(mo.pose(mo.period! - .01).isRest, isTrue);
        }
      }
      for (var t = 0; t < m.mesh.length; t++) {
        expect(m.mesh.motions[t], lessThanOrEqualTo(m.motions.length));
      }
    }
  });
  group('the visions of Daniel, by the text', () {
    test('seventy sevens: 483 years to Messiah, cut off at the end', () {
      expect(endYear, 490);
      expect(messiahYear, 483);
      // Cut off at the end of the seventy (John Thomas).
      expect(cutOffYear, endYear);
      // From 456 BC to AD 70, with no year nought.
      expect(desolationYear - decreeBC + 1, 70);
      // The road lies within the plain.
      expect(roadX(0), greaterThan(-danielModel.extent));
      expect(roadX(desolationYear) + 60, lessThan(danielModel.extent));
    });

    test('each vision is seen in its own place', () {
      expect(danielModel.sites, hasLength(6));
      expect(danielModel.sites.map((s) => s.id).toSet(), hasLength(6));
      expect(walkModels.where((m) => m.id.startsWith('daniel')), [danielModel]);
    });

    test('the beasts come up out of the sea on to the land', () {
      for (final at in [lionAt, bearAt, leopardAt, fourthAt]) {
        final shore = shoreAt(at.z);
        expect(at.x, greaterThan(shore));
        expect(at.x, lessThan(shore + 120));
        expect(carmelShore.metres(at.y), greaterThan(0));
      }
      // The sea lies west of the shore, its face below the beach.
      expect(seaY, lessThan(0));
      expect(carmelShore.surface(shoreAt(0) - 200, 0), closeTo(seaY, .01));
    });

    /// The heights of [m]'s triangles that move with [motion], laid at
    /// [pose] about [pivot]: the lowest and the highest.
    (double, double) span(Mesh m, int motion, V3 pivot, Pose pose) {
      final piece = MovingPiece(m, motion, pivot)..set(pose);
      var lo = double.infinity, hi = double.negativeInfinity;
      for (var t = 0; t < m.length; t++) {
        if (m.motions[t] != motion) continue;
        for (var k = 0; k < 3; k++) {
          final y = m.positions[t * 9 + k * 3 + 1];
          lo = math.min(lo, y);
          hi = math.max(hi, y);
        }
      }
      piece.set(Pose.rest);
      return (lo, hi);
    }

    test('the lion stands as a man, its wings plucked and on the ground', () {
      final m = danielSeaModel.mesh;
      final motions = danielSeaModel.motions;
      // Laid as the vision leaves it: the lion stood up, its head high.
      final (_, top) = span(m, 3, motions[2].pivot, Pose.rest);
      expect(top - lionAt.y, greaterThan(26));
      // Its wings flat on the ground beside it.
      for (final w in [5, 6]) {
        final (lo, hi) = span(m, w, motions[w - 1].pivot, Pose.rest);
        expect(lo, greaterThan(lionAt.y - 2.5), reason: 'wing $w');
        expect(hi, lessThan(lionAt.y + 8), reason: 'wing $w');
      }
      // As it came up on four feet, its head is low, its wings raised.
      final up = motions[2].pose(_justUp);
      final (_, low) = span(m, 3, motions[2].pivot, up);
      expect(low - lionAt.y, lessThan(20));
      final wing = motions[4].pose(_justUp);
      final (_, raised) = span(m, 5, motions[4].pivot, wing);
      expect(raised - lionAt.y, greaterThan(20));
    });

    test('ten horns, then three plucked up before the little horn', () {
      final m = danielSeaModel.mesh;
      final motions = danielSeaModel.motions;
      final head = fourthAt.y + FourthLaid.head.y * FourthLaid.scale;
      for (var j = 0; j < 3; j++) {
        final mo = motions[9 + j];
        // Standing on the head when the beast has come up.
        final (lo, _) = span(m, 10 + j, mo.pivot, mo.pose(_justUp));
        expect(lo, greaterThan(head), reason: 'horn $j');
        // Lying at its feet in the end.
        final (_, hi) = span(m, 10 + j, mo.pivot, Pose.rest);
        expect(hi, lessThan(fourthAt.y + 6), reason: 'horn $j');
      }
      // The little horn not yet come up.
      final little = motions[12];
      final piece = MovingPiece(m, 13, little.pivot)..set(little.pose(_justUp));
      var shown = 0;
      for (var t = 0; t < m.length; t++) {
        if (m.motions[t] != 13) continue;
        final p = m.positions;
        final a = V3(p[t * 9], p[t * 9 + 1], p[t * 9 + 2]);
        final b = V3(p[t * 9 + 3], p[t * 9 + 4], p[t * 9 + 5]);
        if ((a - b).length > 1e-6) shown++;
      }
      piece.set(Pose.rest);
      expect(shown, 0);
    });

    test('Jerusalem as Rome left it: the house gone, the towers left', () {
      final m = danielSiegeModel;
      final razed = m.partIndex('razed');
      expect(m.absentParts, contains('razed'));
      expect(m.mesh.parts, isNot(contains(razed)));
      // The house and the city's houses are among what was thrown down.
      expect(m.partIndex('house'), razed);
      expect(m.partIndex('city'), razed);
      expect(m.mesh.parts, contains(m.partIndex('towers')));
      // Every part of the temple is gathered into one of the siege's.
      expect(m.mesh.parts.where((p) => p >= m.parts.length), isEmpty);
    });

    test('the image falls and is gone; the stone grows to the mountain', () {
      final m = danielModel;
      const broken = 'The stone cut out without hands';
      for (var i = 1; i <= 6; i++) {
        final mo = m.motions[i];
        if (i < 6) {
          expect(mo.at(broken, 0).isRest, isTrue, reason: 'stands at first');
          expect(identical(mo.at(broken, 30), Pose.gone), isTrue);
        }
      }
      // The dust is not seen till the image is broken; then it is a full
      // mound before the wind takes it.
      expect(identical(m.motions[6].at(broken, 0), Pose.gone), isTrue);
      expect(m.motions[6].at(broken, 7).scale, greaterThan(100));
      expect(m.motions[6].at(broken, 7).offset, V3.zero);
      final grow = m.motions[7];
      const mountain = 'A great mountain that filled the earth';
      // Built as small as the stone, it rests so and grows at its station.
      expect(grow.at(mountain, 0).isRest, isTrue);
      // Seen growing within a second and a half.
      expect(grow.at(mountain, 1.5).scale, greaterThan(40));
      expect(grow.at(mountain, 30).scale, greaterThan(100));
      expect(grow.at('The great image', 0).isRest, isTrue);
    });

    test('the stone is not seen till it is cut out, and is cast once', () {
      final m = danielModel;
      const strikes = 'The stone cut out without hands';
      final stone = m.partIndex('stone');
      final at = m.stations.indexWhere((s) => s.title == strikes);
      for (final (i, s) in m.stations.indexed) {
        expect(m.hiddenPartsMask(s)?[stone] == 1, i < at, reason: s.title);
      }
      expect(m.restingPartsMask![stone], 1);
      final cast = m.motions[0];
      expect(cast.period, isNull);
      expect(cast.plays.keys, [strikes]);
      // The hill it was cut from stands at every station.
      expect(m.hiddenPartsMask(m.stations.first)![m.partIndex('quarry')], 0);
    });

    test('the image is sixty cubits, standing on the ground', () {
      final m = danielModel.mesh;
      var top = double.negativeInfinity, bottom = double.infinity;
      for (var t = 0; t < m.length; t++) {
        if (m.layers[t] != DanielLayer.image.index) continue;
        for (var k = 0; k < 3; k++) {
          final y = m.positions[t * 9 + k * 3 + 1];
          top = math.max(top, y);
          bottom = math.min(bottom, y);
        }
      }
      expect(top, closeTo(imageHeight, 2));
      expect(bottom, closeTo(0, .5));
    });

    test('the broken image and the mountain wait for their stations', () {
      final mask = danielModel.defaultHidden;
      expect(mask & DanielLayer.chaff.bit, isNot(0));
      expect(mask & DanielLayer.mountain.bit, isNot(0));
      final shown = danielModel.stations.where(
        (s) => danielModel.hiddenMask(s) & DanielLayer.mountain.bit == 0,
      );
      expect(shown.map((s) => s.parts), [
        ['mountain', 'stone'],
      ]);
    });
  });
}

/// Seconds after arriving when a beast has just come up on to the land.
const _justUp = 5.2;
