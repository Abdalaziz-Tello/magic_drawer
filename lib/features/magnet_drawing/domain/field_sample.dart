import 'vec3.dart';

/// One raw magnetometer reading in µT, in phone axes (x right, y top,
/// z out of the screen), with a monotonic timestamp.
final class FieldSample {
  const FieldSample({required this.field, required this.timestamp});

  final Vec3 field;
  final Duration timestamp;
}
