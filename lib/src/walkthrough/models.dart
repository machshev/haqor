// The index of 3D models to walk through, in the order they are listed.

import 'daniel.dart';
import 'david_city.dart';
import 'eden.dart';
import 'ezekiel_temple.dart';
import 'ezekiel_vision.dart';
import 'herod_temple.dart';
import 'hezekiah_city.dart';
import 'nehemiah_city.dart';
import 'noah_ark.dart';
import 'solomon_temple.dart';
import 'tabernacle_model.dart';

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
