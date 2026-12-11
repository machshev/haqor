import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/collision.dart';
import 'package:haqor/src/walkthrough/models.dart';
import 'package:haqor/src/walkthrough/scene.dart';

WalkModel _model(String id) => walkModels.firstWhere((m) => m.id == id);

/// Walks from [from] through [waypoints] in fifth-cubit strides, settling
/// each frame as the page does; where the walker ends.
V3 _walk(Walker w, V3 from, List<V3> waypoints) {
  var p = w.stand(from);
  for (final to in waypoints) {
    for (var i = 0; i < 2000; i++) {
      final d = V3(to.x - p.x, 0, to.z - p.z);
      if (d.length < .1) break;
      final q = w.walk(p, d.unit * .2);
      p = w.settle(q, 1 / 60) ?? q;
    }
  }
  return p;
}

double _feet(V3 eye) => eye.y - eyeHeight;

void main() {
  test(
    'walk from the Western Wall plaza under Wilson’s arch to the back wall',
    () {
      final m = allWalkModels.firstWhere((m) => m.id == 'herodToday');
      V3 enter(double x) =>
          _walk(Walker(m), V3(x, -30 + 3.24, 213), [V3(x, 0, 160)]);
      for (final x in [-295.0, -306.0]) {
        final end = enter(x);
        expect(end.z, inInclusiveRange(164, 166));
        expect(_feet(end), closeTo(-30, .05));
      }
      expect(enter(-301).z, greaterThanOrEqualTo(198));
    },
  );

  test('standing in the temple stands on its floor, not the ground', () {
    final m = _model('solomon');
    final holy = m.stations[m.stationIndex('The holy place')];
    expect(m.floorAt(holy.eye.x, holy.eye.z), 0);
    expect(_feet(Walker(m).stand(holy.eye)), closeTo(3, .05));

    final h = _model('herod');
    final hh = h.stations[h.stationIndex('The holy place')];
    expect(_feet(Walker(h).stand(hh.eye)), closeTo(12, .05));
  });

  test('the walker climbs the steps of the inner court', () {
    // Herod's court of the women, west up the steps to the court of Israel.
    final h = _model('herod');
    final end = _walk(Walker(h), const V3(208, 3.24, 4), [const V3(67, 0, 4)]);
    expect(end.x, lessThan(69));
    expect(_feet(end), closeTo(6, .05));
  });

  test('the walker climbs the stair at the south-east to its doorway', () {
    // From the road south of it, north up the stair onto the arch's deck
    // and west to the double doorway.
    final h = _model('herod');
    final end = _walk(Walker(h), const V3(303, -45 + 3.24, 440), [
      const V3(303, 0, 391),
      const V3(287, 0, 391),
    ]);
    expect(end.x, lessThan(288));
    expect(_feet(end), closeTo(-12.5 / .525, .05));
  });

  test('the walker climbs the stair to the place of trumpeting', () {
    // In at its door from the royal cloister's south walk, up its five
    // flights about the spine, and out on the wall's top to the corner.
    final h = _model('herod');
    const west = -278.87, east = -276.33, north = 445.8, south = 458.7;
    final w = Walker(h);
    var end = _walk(w, const V3(-268, 3.24, 446), [
      const V3(-273.5, 0, 445.85),
      const V3(west, 0, north),
      const V3(west, 0, south),
    ]);
    expect(_feet(end), closeTo(6.4, .05), reason: 'the first landing');
    end = _walk(w, end, [
      const V3(east, 0, south),
      const V3(east, 0, north),
      const V3(west, 0, north),
      const V3(west, 0, south),
      const V3(east, 0, south),
      const V3(east, 0, north),
      const V3(west, 0, north),
      const V3(west, 0, south),
    ]);
    expect(_feet(end), closeTo(32, .05), reason: 'the head of the stair');
    // Onto the south wall's top and along it to the trumpeter.
    end = _walk(w, end, [const V3(west, 0, 462.3), const V3(-280.6, 0, 462.3)]);
    expect(end.x, lessThan(-280.4));
    expect(_feet(end), closeTo(32, .05));
  });

  test('the walker goes in at the double gate and up into the court', () {
    // From the street before the gate, north up the passage's west aisle.
    final h = _model('herod');
    final end = _walk(Walker(h), const V3(-48, -34 + 3.24, 472), [
      const V3(-48, 0, 300),
    ]);
    expect(end.z, lessThan(306));
    expect(_feet(end), closeTo(0, .05));
  });

  test(
    'the walker goes in at the Dome of the Rock’s south door to the rock',
    () {
      final m = allWalkModels.firstWhere((m) => m.id == 'herodToday');
      final end = _walk(Walker(m), const V3(-78, 7.6 + 3.24, 62), [
        const V3(-78, 0, 18),
      ]);
      expect(end.z, lessThan(20));
      expect(_feet(end), closeTo(7.6, .05));
    },
  );

  test('the walker goes down to al-Aqsa al-Qadima and on down its steps', () {
    // From the mount before al-Aqsa, south down the stair and the old
    // steps of the double gate's passage beneath the mosque.
    final m = allWalkModels.firstWhere((m) => m.id == 'herodToday');
    final end = _walk(Walker(m), const V3(-31, 3.24, 285), [
      const V3(-31, 0, 330),
    ]);
    expect(end.z, greaterThan(329));
    expect(_feet(end), lessThan(-9));
  });

  test('the walker goes down into the golden gate and along its aisle', () {
    // From the mount west of it, east down the stair, through the door of
    // the northern aisle, toward the walled-up doorway.
    final m = allWalkModels.firstWhere((m) => m.id == 'herodToday');
    final end = _walk(Walker(m), const V3(188, 3.24, -153.2), [
      const V3(270, 0, -153.2),
    ]);
    expect(end.x, greaterThan(269));
    expect(_feet(end), closeTo(-7, .05));
  });

  test('the walker goes down the great stair into Solomon’s Stables', () {
    final m = allWalkModels.firstWhere((m) => m.id == 'herodToday');
    final end = _walk(Walker(m), const V3(261, 3.24, 250), [
      const V3(261, 0, 400),
    ]);
    expect(end.z, greaterThan(399));
    expect(_feet(end), closeTo(-12.5 / .525, .05));
  });

  test('the walker goes down the stair into the dig at Bethesda', () {
    // From the rim south of it, north through the gap in its wall and
    // down against the pit's east side.
    final m = allWalkModels.firstWhere((m) => m.id == 'herodToday');
    final end = _walk(Walker(m), const V3(169, -10 + 3.24, -640), [
      const V3(169, 0, -700),
    ]);
    expect(end.z, lessThan(-699));
    expect(_feet(end), lessThan(-39));
  });

  test('the walker goes in at the door and through the veil', () {
    final m = _model('tabernacle');
    final end = _walk(Walker(m), const V3(12, 3.24, 1.25), [
      const V3(-12, 0, 1.25),
      const V3(-12, 0, 2.5),
      const V3(-20, 0, 2.5),
    ]);
    expect(end.x, closeTo(-20, .2));
  });

  test('walls and vessels stop the walker', () {
    final m = _model('tabernacle');
    final w = Walker(m);
    // South from the middle of the holy place to the frames of its side.
    var end = _walk(w, const V3(-5, 3.24, 0), [const V3(-5, 0, 8)]);
    expect(end.z, lessThan(5));
    expect(end.z, greaterThan(4));
    // West into the altar of incense.
    end = _walk(w, const V3(-11, 3.24, 0), [const V3(-20, 0, 0)]);
    expect(end.x, greaterThan(-17));
  });

  test('what the reader lifts away does not stop the walker', () {
    final m = _model('tabernacle');
    final w = Walker(m);
    final t = w.collider.blocker(-5, 4.8, stepUp, bodyHeight);
    expect(t, greaterThanOrEqualTo(0));
    w.hiddenLayers = 1 << w.collider.mesh.layers[t];
    expect(
      w.collider.blocker(
        -5,
        4.8,
        stepUp,
        bodyHeight,
        hiddenLayers: w.hiddenLayers,
      ),
      isNot(t),
    );
  });

  test('the walker falls to the floor beneath', () {
    final w = Walker(_model('solomon'));
    var p = const V3(-3, 60, 0);
    var frames = 0;
    for (V3? q = p; q != null && frames < 600; frames++) {
      p = q;
      q = w.settle(p, 1 / 60);
    }
    // The roof is the first floor beneath.
    expect(_feet(p), greaterThan(30));
    expect(frames, lessThan(120));
  });
}
