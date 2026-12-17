import 'dart:math' as math;

/// Coastline checks shared by the asset builder and maritime routing.
class SeaGeometry {
  SeaGeometry(List<List<double>> land) {
    for (final ring in land) {
      // A ray cast only needs edges crossing the query latitude. Group
      // edges by tenth of a degree, keeping each island's parity separate.
      final bands = <int, List<double>>{};
      for (var i = 0, j = ring.length - 2; i < ring.length; j = i, i += 2) {
        final ax = ring[i], ay = ring[i + 1], bx = ring[j], by = ring[j + 1];
        if (ay == by) continue;
        final first = (math.min(ay, by) * 10).floor();
        final last = (math.max(ay, by) * 10).floor();
        for (var band = first; band <= last; band++) {
          (bands[band] ??= []).addAll([ax, ay, bx, by]);
        }
      }
      for (final entry in bands.entries) {
        (_bands[entry.key] ??= []).add(entry.value);
      }
    }
  }
  final _bands = <int, List<List<double>>>{};
  bool onLand(double x, double y) {
    for (final edges in _bands[(y * 10).floor()] ?? const <List<double>>[]) {
      var inside = false;
      for (var i = 0; i < edges.length; i += 4) {
        final ax = edges[i],
            ay = edges[i + 1],
            bx = edges[i + 2],
            by = edges[i + 3];
        if ((ay > y) != (by > y) && x < (bx - ax) * (y - ay) / (by - ay) + ax) {
          inside = !inside;
        }
      }
      if (inside) return true;
    }
    return false;
  }

  /// Sample every 500 m, tolerating only the immediate approach to a port.
  /// This checks the map's coastline resolution, not navigational clearance.
  bool clear(double x1, double y1, double x2, double y2, {double portKm = 0}) {
    final distance = km(x1, y1, x2, y2);
    final steps = math.max(1, (distance / .5).ceil());
    var leftPort = !onLand(x1, y1);
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      if (onLand(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t)) {
        if (leftPort || distance * t >= portKm) return false;
      } else {
        leftPort = true;
      }
    }
    return true;
  }

  static double km(double x1, double y1, double x2, double y2) {
    final dx = (x2 - x1) * math.cos((y1 + y2) / 2 * math.pi / 180),
        dy = y2 - y1;
    return math.sqrt(dx * dx + dy * dy) * 111.2;
  }
}
