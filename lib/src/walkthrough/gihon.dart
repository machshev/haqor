import 'jerusalem.dart';
import 'scene.dart';
import 'temple_common.dart';
import 'walk_model.dart';

// All three early city models share Solomon's origin and cubit.
const gihonSpring = (25.0, 545.0);
const _x = 25 / cubitMetres - solomonDx, _z = 545 / cubitMetres - solomonDz;
const gihonBed = Flat(_x - 5, _z - 6, _x + 5, _z + 6, margin: 34, blend: 75);

const earlyGihonNote =
    'The tower around the spring may date to the Middle Bronze Age or to '
    'the Iron Age. This view assumes the earlier date. Its height and the '
    'opening over the water are illustrative.';
const earlyGihonSources = [
  'Reich and Shukron, the spring tower',
  'Regev et al., Absolute Dating of the Gihon Spring Fortifications, Jerusalem (2017)',
];

void buildGihon(
  MeshBuilder b,
  JerusalemSite site, {
  required bool passageRuined,
}) {
  final (x, z) = site.model(gihonSpring.$1, gihonSpring.$2);
  final y = site.surface(x, z);
  final f = gihonBed;
  b
    ..tex = Tex.rock
    ..color = 0xFFBAA888;
  // A small opening into the spring, distinct from the filled rock-cut pool.
  JerusalemSite.steppedPool(
    b,
    f.x0,
    f.z0,
    f.x1,
    f.z1,
    y,
    steps: 1,
    run: .45,
    rise: 2,
    water: TempleColor.water,
    cut: true,
  );

  // Roughly 16 m across. Leave the west side open to the older passage.
  b
    ..tex = Tex.houseStone
    ..color = 0xFFC5B494;
  void masonry(double dx, double dz, double hx, double hz, double height) {
    final p = V3(x + dx, 0, z + dz);
    site.groundedBox(
      b,
      p,
      V3(hx, 0, 0),
      V3(0, 0, hz),
      site.surface(p.x, p.z) + height,
    );
  }

  masonry(11, 0, 4, 8, 22);
  for (final side in [-1.0, 1.0]) {
    masonry(0, side * 11.5, 15, 3.5, 22);
    masonry(-11, side * 6, 4, 2, 22);
    if (!passageRuined) {
      masonry(-24, side * 6, 9, 2, 9);
      continue;
    }
    // The western end of the southern wall was largely missing.
    for (var i = 0; i < (side < 0 ? 4 : 2); i++) {
      masonry(-20 - i * 10.0, side * 6, 5, 2, 2.5 - i * .5);
    }
  }
}
