import 'calibration_params.dart';
import 'dipole_model.dart';
import 'levenberg_marquardt.dart';
import 'vec3.dart';

/// Solved magnet position and how well the model explains the field.
final class SolveResult {
  const SolveResult({required this.position, required this.residualUt});

  final Vec3 position;

  /// RMS of the three field residuals, µT.
  final double residualUt;
}

/// Finds the magnet position that best explains a baseline-subtracted field.
final class PositionSolver {
  PositionSolver(this.params)
    : _lower = const [-20, -20, -2],
      _upper = [30, 40, params.sensor.z - 0.5];

  final CalibrationParams params;
  final List<double> _lower;
  final List<double> _upper;

  /// Residual above which a warm start is double-checked from a cold grid.
  static const double _coldRetryUt = 5;

  SolveResult solve(Vec3 magnetField, {Vec3? warmStart}) {
    SolveResult? best;
    if (warmStart != null) {
      best = _refine(magnetField, warmStart);
      if (best.residualUt <= _coldRetryUt) return best;
    }
    final cold = _refine(magnetField, _gridSeed(magnetField));
    if (best == null || cold.residualUt < best.residualUt) best = cold;
    return best;
  }

  SolveResult _refine(Vec3 field, Vec3 start) {
    final r = levenbergMarquardt(
      residuals: (p) => _residual(field, Vec3(p[0], p[1], p[2])),
      initial: [start.x, start.y, start.z],
      lower: _lower,
      upper: _upper,
    );
    final pos = Vec3(r.params[0], r.params[1], r.params[2]);
    if (!pos.isFinite || !r.rms.isFinite) {
      return SolveResult(position: start, residualUt: double.maxFinite);
    }
    return SolveResult(position: pos, residualUt: r.rms);
  }

  List<double> _residual(Vec3 field, Vec3 magnet) {
    final m = dipoleField(sensor: params.sensor, magnet: magnet, k: params.k);
    return [m.x - field.x, m.y - field.y, m.z - field.z];
  }

  Vec3 _gridSeed(Vec3 field) {
    var best = Vec3.zero;
    var bestCost = double.infinity;
    for (var x = 0.0; x <= 14; x += 2) {
      for (var y = -4.0; y <= 20; y += 2) {
        final p = Vec3(x, y, 0);
        final c = _residual(field, p).fold(0.0, (s, v) => s + v * v);
        if (c < bestCost) {
          bestCost = c;
          best = p;
        }
      }
    }
    return best;
  }
}
