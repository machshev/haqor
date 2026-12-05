// The index of 3D models to walk through, in the order they are listed.

import 'david_city.dart';
import 'herod_temple.dart';
import 'hezekiah_city.dart';
import 'nehemiah_city.dart';
import 'sinai.dart';
import 'solomon_temple.dart';
import 'tabernacle_model.dart';

export 'walk_model.dart';

final walkModels = <WalkModel>[
  tabernacleModel,
  sinaiModel,
  davidModel,
  solomonModel,
  hezekiahModel,
  nehemiahModel,
  herodModel,
];
