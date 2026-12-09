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
  test('standing in the temple stands on its floor, not the ground', () {
    final m = _model('solomon');
    final holy = m.stations[m.stationIndex('The holy place')];
    expect(m.floorAt(holy.eye.x, holy.eye.z), 0);
    expect(_feet(Walker(m).stand(holy.eye)), closeTo(3, .05));

    final h = _model('herod');
    final hh = h.stations[h.stationIndex('The holy place')];
    expect(_feet(Walker(h).stand(hh.eye)), closeTo(23, .05));
  });

  test('the walker climbs the steps of the inner court', () {
    // Herod's court of the women, west up the steps to the court of Israel.
    final h = _model('herod');
    final end = _walk(Walker(h), const V3(151, 12.74, -94), [
      const V3(10, 0, -94),
    ]);
    expect(end.x, lessThan(12));
    expect(_feet(end), closeTo(17, .05));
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
