// The index of 3D models to walk through, in the order they are listed.

import 'herod_temple.dart';
import 'sinai.dart';
import 'solomon_temple.dart';
import 'tabernacle_model.dart';

export 'walk_model.dart';

final walkModels = <WalkModel>[
  tabernacleModel,
  sinaiModel,
  solomonModel,
  herodModel,
];
