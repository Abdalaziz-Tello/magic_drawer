import 'dart:collection';
import 'dart:math' as math;

import 'vec3.dart';

/// Reports the mean field once it has been steady for [window], used to
/// capture a calibration dot while the user holds the pen still.
final class StabilityDetector {
  StabilityDetector({
    this.window = const Duration(seconds: 1),
    this.maxStdUt = 2.0,
    required this.minMagnitudeUt,
  });

  final Duration window;
  final double maxStdUt;
  final double minMagnitudeUt;

  final Queue<(Duration, Vec3)> _samples = Queue();

  /// Adds a baseline-subtracted sample; returns the mean when stable.
  Vec3? add(Vec3 magnetField, Duration t) {
    _samples.addLast((t, magnetField));
    while (_samples.length > 1 && t - _samples.first.$1 > window) {
      _samples.removeFirst();
    }
    if (t - _samples.first.$1 < window || _samples.length < 5) {
      return null;
    }
    final n = _samples.length;
    var mean = Vec3.zero;
    for (final (_, v) in _samples) {
      mean += v;
    }
    mean = mean * (1 / n);
    var sx = 0.0, sy = 0.0, sz = 0.0;
    for (final (_, v) in _samples) {
      final d = v - mean;
      sx += d.x * d.x;
      sy += d.y * d.y;
      sz += d.z * d.z;
    }
    final std = math.sqrt([sx, sy, sz].reduce(math.max) / n);
    if (std > maxStdUt || mean.length < minMagnitudeUt) return null;
    return mean;
  }

  void reset() => _samples.clear();
}
