import 'dart:math' as math;

import 'vec3.dart';

/// Minimum separation used by the model, so the field stays finite.
const double _minDistanceCm = 0.05;

/// Point-dipole field (µT) at [sensor] for a magnet at [magnet] with unit
/// moment direction [moment] and strength [k] (µT·cm³):
/// `B = k·(3(m̂·r̂)r̂ − m̂)/|r|³`, `r = sensor − magnet`.
Vec3 dipoleField({
  required Vec3 sensor,
  required Vec3 magnet,
  required double k,
  Vec3 moment = const Vec3(0, 0, 1),
}) {
  var r = sensor - magnet;
  var d = r.length;
  if (d < _minDistanceCm) {
    r = d == 0 ? const Vec3(0, 0, _minDistanceCm) : r * (_minDistanceCm / d);
    d = _minDistanceCm;
  }
  final rHat = r * (1 / d);
  final d3 = math.pow(d, 3).toDouble();
  return (rHat * (3 * moment.dot(rHat)) - moment) * (k / d3);
}
