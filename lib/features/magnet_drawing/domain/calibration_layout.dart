import 'vec3.dart';

/// Calibration dots (cm, table frame, z = 0) the user marks on the paper.
/// Initial values from the spec; revisit after the on-device checkpoint.
const List<Vec3> calibrationDots = [
  Vec3(3, 2, 0),
  Vec3(9, 2, 0),
  Vec3(3, 10, 0),
  Vec3(9, 10, 0),
  Vec3(6, 6, 0),
];
