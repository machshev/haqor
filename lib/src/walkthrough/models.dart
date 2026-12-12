// The index of 3D models to walk through, in the order they are listed.

import 'daniel.dart';
import 'daniel_siege.dart';
import 'david_city.dart';
import 'eden.dart';
import 'ezekiel_temple.dart';
import 'ezekiel_vision.dart';
import 'herod_temple.dart';
import 'herod_today.dart';
import 'hezekiah_city.dart';
import 'jerusalem.dart';
import 'nehemiah_city.dart';
import 'noah_ark.dart';
import 'scene.dart';
import 'solomon_temple.dart';
import 'tabernacle_model.dart';
import 'today_city.dart';

export 'walk_model.dart';

final walkModels = <WalkModel>[
  edenModel,
  arkModel,
  tabernacleModel,
  davidModel,
  solomonModel,
  hezekiahModel,
  nehemiahModel,
  herodModel,
  ezekielModel,
  ezekielVisionModel,
  danielModel,
];

/// Every model, with the other sites of each ([WalkModel.sites]), including
/// the alternate settings listed separately in the explorer.
final allWalkModels = <WalkModel>[for (final m in walkModels) ...m.sites];

/// The sites menu can compare different works on the same ground without
/// combining their tours, layer masks or entries in the explorer.
final jerusalemPeriods = <WalkModel, JerusalemSite>{
  davidModel: davidSite,
  solomonModel: solomonSite,
  hezekiahModel: hezekiahSite,
  nehemiahModel: nehemiahSite,
  herodModel: herodSite,
  danielSiegeModel: herodSite,
  herodTodayModel: todaySite,
};

List<WalkModel> siteChoices(WalkModel model) {
  if (!jerusalemPeriods.containsKey(model)) return model.sites;
  return {...jerusalemPeriods.keys, ...model.sites}.toList();
}

/// Keep the same map position and elevation across the two mount origins.
/// Raise the eye if the destination ground would bury it.
Camera? periodCamera(WalkModel from, WalkModel to, Camera camera) {
  if (from.frame != null && from.frame == to.frame) return camera;
  final a = jerusalemPeriods[from], b = jerusalemPeriods[to];
  if (a == null || b == null) return null;
  final p = camera.position;
  final x = p.x + (a.dx - b.dx), z = p.z + (a.dz - b.dz);
  final y = p.y + (a.level - b.level) / cubitMetres;
  final floor = to.floorAt(x, z);
  return camera.copy()..position = V3(x, y < floor ? floor + eyeHeight : y, z);
}
