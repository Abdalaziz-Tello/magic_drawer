import 'calibration_params.dart';
import 'dipole_model.dart';
import 'levenberg_marquardt.dart';
import 'vec3.dart';

/// Calibrations with a higher RMS residual than this are rejected.
const double maxCalibrationRmsUt = 5.0;

/// Fitted parameters plus fit quality.
final class CalibrationOutcome {
  const CalibrationOutcome({required this.params, required this.rmsUt});

  final CalibrationParams params;
  final double rmsUt;

  /// Whether the fit is good enough to draw with.
  bool get isAcceptable => rmsUt <= maxCalibrationRmsUt;
}

/// Fits `(k, sx, sy, sz)` so the dipole model reproduces [fields]
/// (baseline-subtracted, µT) measured with the magnet on [dots] (cm, z = 0).
CalibrationOutcome fitCalibration({
  required List<Vec3> dots,
  required List<Vec3> fields,
}) {
  if (dots.length != fields.length || dots.length < 4) {
    throw ArgumentError(
      'Need ≥ 4 dots with one field each; got '
      '${dots.length} dots, ${fields.length} fields',
    );
  }

  List<double> residuals(List<double> p) {
    final sensor = Vec3(p[1], p[2], p[3]);
    return [
      for (var i = 0; i < dots.length; i++)
        ...() {
          final m = dipoleField(sensor: sensor, magnet: dots[i], k: p[0]);
          final f = fields[i];
          return [m.x - f.x, m.y - f.y, m.z - f.z];
        }(),
    ];
  }

  // k is linear given the sensor position: k = Σ g·B / Σ g·g.
  double bestK(Vec3 sensor) {
    var num = 0.0;
    var den = 0.0;
    for (var i = 0; i < dots.length; i++) {
      final g = dipoleField(sensor: sensor, magnet: dots[i], k: 1);
      num += g.dot(fields[i]);
      den += g.dot(g);
    }
    return den == 0 ? 0 : num / den;
  }

  LmResult? best;
  for (final sy in const [3.0, 8.0, 13.0]) {
    const sx = -3.5;
    const sz = 4.0;
    final k0 = bestK(Vec3(sx, sy, sz));
    final r = levenbergMarquardt(
      residuals: residuals,
      initial: [k0, sx, sy, sz],
      lower: const [double.negativeInfinity, -8, -1, 0.5],
      upper: const [double.infinity, 0, 17, 15],
      maxIterations: 100,
    );
    if (best == null || r.rms < best.rms) best = r;
  }

  final p = best!.params;
  return CalibrationOutcome(
    params: CalibrationParams(k: p[0], sensor: Vec3(p[1], p[2], p[3])),
    rmsUt: best.rms,
  );
}
