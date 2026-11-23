import 'dart:math' as math;

import 'field_sample.dart';
import 'vec3.dart';

/// Averages the background field (Earth + phone offset) with the magnet away.
/// Restarts if the field moved during collection (magnet still nearby).
final class BaselineEstimator {
  BaselineEstimator({
    this.duration = const Duration(seconds: 2),
    this.maxStdUt = 3.0,
  });

  final Duration duration;
  final double maxStdUt;

  final List<Vec3> _samples = [];
  Duration? _start;
  Duration? _last;
  Vec3 _baseline = Vec3.zero;
  bool _done = false;

  /// 0..1 progress of the current collection window.
  double get progress {
    if (_done) return 1;
    final s = _start, l = _last;
    if (s == null || l == null) return 0;
    return ((l - s).inMicroseconds / duration.inMicroseconds).clamp(0.0, 1.0);
  }

  Vec3 get baseline => _baseline;

  /// Adds a sample; returns true once a steady baseline is available.
  bool add(FieldSample s) {
    if (_done) return true;
    _start ??= s.timestamp;
    _last = s.timestamp;
    _samples.add(s.field);
    if (s.timestamp - _start! < duration) return false;

    final n = _samples.length;
    var mean = Vec3.zero;
    for (final v in _samples) {
      mean += v;
    }
    mean = mean * (1 / n);
    var sx = 0.0, sy = 0.0, sz = 0.0;
    for (final v in _samples) {
      final d = v - mean;
      sx += d.x * d.x;
      sy += d.y * d.y;
      sz += d.z * d.z;
    }
    final std = math.sqrt([sx, sy, sz].reduce(math.max) / n);
    if (std > maxStdUt) {
      _samples.clear();
      _start = s.timestamp;
      return false;
    }
    _baseline = mean;
    _done = true;
    return true;
  }
}
