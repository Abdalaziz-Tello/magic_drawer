import 'vec3.dart';

/// Per-session unknowns fitted during calibration.
final class CalibrationParams {
  const CalibrationParams({required this.k, required this.sensor});

  /// Dipole strength in µT·cm³; the sign encodes magnet polarity.
  final double k;

  /// Sensor position in the table frame (cm).
  final Vec3 sensor;

  @override
  String toString() =>
      'CalibrationParams(k: ${k.toStringAsFixed(0)}, '
      'sensor: $sensor)';
}
