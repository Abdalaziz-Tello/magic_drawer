import 'dart:convert';
import 'dart:math' as math;

import 'calibration.dart';
import 'field_sample.dart';
import 'tracking_pipeline.dart';
import 'tuning_settings.dart';
import 'vec3.dart';

/// Line-oriented output for a session log (one JSON object per line).
abstract interface class LineSink {
  void writeLine(String line);

  /// Flushes pending lines; later writes are ignored.
  Future<void> close();
}

/// Builds a sortable, unique session id such as `20261130T101530Z-3fa2`.
String newSessionId(DateTime now, math.Random rng) {
  final u = now.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  final stamp =
      '${u.year}${two(u.month)}${two(u.day)}T'
      '${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
  final suffix = rng.nextInt(1 << 16).toRadixString(16).padLeft(4, '0');
  return '$stamp-$suffix';
}

/// Writes a magnet-drawing session as JSON Lines for offline analysis and
/// model training. See `docs/session_log_format.md` for the schema.
///
/// Every event carries `t`: the sensor timestamp in µs, on the same clock as
/// the samples. Events before [header] are dropped so the header is always
/// the first line.
final class SessionRecorder {
  SessionRecorder(this._sink);

  static const schemaVersion = 1;

  final LineSink _sink;
  bool _started = false;
  bool _closed = false;

  bool get isStarted => _started;

  void header({
    required String sessionId,
    required DateTime startedAt,
    required String sourceLabel,
    required double? maxRangeUt,
    required double saturationUt,
    required List<Vec3> calibrationDots,
    required TuningSettings settings,
  }) {
    if (_started || _closed) return;
    _started = true;
    _write({
      'type': 'header',
      'schema': schemaVersion,
      'sessionId': sessionId,
      'startedAt': startedAt.toUtc().toIso8601String(),
      'units': {'field': 'uT', 'position': 'cm', 't': 'us'},
      'source': {
        'label': sourceLabel,
        'maxRangeUt': _num(maxRangeUt),
        'saturationUt': _num(saturationUt),
      },
      'calibrationDots': [for (final d in calibrationDots) _vec(d)],
      'settings': _settings(settings),
    });
  }

  /// Device description (model, OS); arrives asynchronously after [header].
  void device(Map<String, Object?> info) =>
      _event('device', null, {'info': info});

  void phase(Duration t, String name) => _event('phase', t, {'phase': name});

  /// One raw reading; [frame] is the pipeline output while drawing.
  void sample(FieldSample s, {TrackFrame? frame}) {
    _event('s', s.timestamp, {
      'b': _vec(s.field),
      if (frame != null) ...{
        'st': frame.status.name,
        if (frame.position case final p?) 'p': _vec(p),
        if (frame.residualUt case final r?) 'r': _num(r),
      },
    });
  }

  void baseline(Duration t, Vec3 field) =>
      _event('baseline', t, {'field': _vec(field)});

  void dotCaptured(Duration t, int index, Vec3 field) =>
      _event('dot', t, {'index': index, 'field': _vec(field)});

  void calibration(Duration t, List<Vec3> fields, CalibrationOutcome outcome) {
    _event('calibration', t, {
      'fields': [for (final f in fields) _vec(f)],
      'k': _num(outcome.params.k),
      'sensor': _vec(outcome.params.sensor),
      'rmsUt': _num(outcome.rmsUt),
      'accepted': outcome.isAcceptable,
    });
  }

  void settings(Duration t, TuningSettings s) =>
      _event('settings', t, _settings(s));

  void clear(Duration t) => _event('clear', t, const {});

  void trialStart(Duration t, String targetId) =>
      _event('trialStart', t, {'target': targetId});

  /// [completed] is false when the user cancelled the trial.
  void trialEnd(
    Duration t,
    String targetId, {
    required bool completed,
    double? errorCm,
  }) {
    _event('trialEnd', t, {
      'target': targetId,
      'completed': completed,
      'errorCm': _num(errorCm),
    });
  }

  Future<void> close() {
    if (_closed) return Future.value();
    _closed = true;
    return _sink.close();
  }

  void _event(String type, Duration? t, Map<String, Object?> body) {
    if (!_started || _closed) return;
    _write({'type': type, 't': ?t?.inMicroseconds, ...body});
  }

  void _write(Map<String, Object?> json) => _sink.writeLine(jsonEncode(json));

  static Map<String, Object?> _settings(TuningSettings s) => {
    'noiseFloorUt': s.noiseFloorUt,
    'smoothing': s.smoothing,
    'scalePxPerCm': s.scalePxPerCm,
    'maxFitErrorUt': s.maxFitErrorUt,
  };

  static List<double?> _vec(Vec3 v) => [_num(v.x), _num(v.y), _num(v.z)];

  /// Three decimals is well under sensor noise; non-finite → null (JSON).
  static double? _num(double? v) =>
      v == null || !v.isFinite ? null : (v * 1000).roundToDouble() / 1000;
}
