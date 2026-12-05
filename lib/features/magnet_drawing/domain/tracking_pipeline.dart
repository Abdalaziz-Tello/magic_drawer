import 'calibration_params.dart';
import 'field_sample.dart';
import 'one_euro_filter.dart';
import 'position_solver.dart';
import 'tuning_settings.dart';
import 'vec3.dart';

enum TrackStatus { tracking, outOfRange, saturated, poorFit }

/// Result of processing one sample.
final class TrackFrame {
  const TrackFrame({
    required this.rawField,
    required this.magnetField,
    required this.status,
    this.position,
    this.residualUt,
  });

  final Vec3 rawField;

  /// Raw field minus baseline, µT.
  final Vec3 magnetField;

  /// Filtered magnet position (cm); null unless [status] is tracking.
  final Vec3? position;

  /// Solver residual, µT; null when no solve happened.
  final double? residualUt;
  final TrackStatus status;
}

/// Raw sample → baseline subtraction → gates → solve → smoothing.
final class TrackingPipeline {
  TrackingPipeline({
    required this.baseline,
    required CalibrationParams params,
    required this.saturationUt,
  }) : _solver = PositionSolver(params);

  final Vec3 baseline;
  final double saturationUt;
  final PositionSolver _solver;
  final OneEuroFilter _fx = OneEuroFilter(minCutoffHz: 1);
  final OneEuroFilter _fy = OneEuroFilter(minCutoffHz: 1);
  Vec3? _warm;

  TrackFrame process(FieldSample s, TuningSettings settings) {
    final raw = s.field;
    final magnet = raw - baseline;

    TrackFrame stop(TrackStatus status, {double? residual}) {
      reset();
      return TrackFrame(
        rawField: raw,
        magnetField: magnet,
        status: status,
        residualUt: residual,
      );
    }

    if (raw.x.abs() >= saturationUt ||
        raw.y.abs() >= saturationUt ||
        raw.z.abs() >= saturationUt) {
      return stop(TrackStatus.saturated);
    }
    if (magnet.length < settings.noiseFloorUt) {
      return stop(TrackStatus.outOfRange);
    }

    final solved = _solver.solve(magnet, warmStart: _warm);
    if (solved.residualUt > settings.maxFitErrorUt) {
      return stop(TrackStatus.poorFit, residual: solved.residualUt);
    }
    _warm = solved.position;

    final cutoff = smoothingToMinCutoffHz(settings.smoothing);
    _fx.minCutoffHz = cutoff;
    _fy.minCutoffHz = cutoff;
    final p = solved.position;
    return TrackFrame(
      rawField: raw,
      magnetField: magnet,
      status: TrackStatus.tracking,
      residualUt: solved.residualUt,
      position: Vec3(
        _fx.filter(p.x, s.timestamp),
        _fy.filter(p.y, s.timestamp),
        p.z,
      ),
    );
  }

  /// Clears filters and warm start (e.g. after the magnet left range).
  void reset() {
    _fx.reset();
    _fy.reset();
    _warm = null;
  }
}
