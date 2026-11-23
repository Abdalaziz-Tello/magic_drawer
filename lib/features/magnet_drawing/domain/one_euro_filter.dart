import 'dart:math' as math;

/// Maps the Smoothing slider (0..1) to the One-Euro minimum cutoff:
/// 0 → 5 Hz (responsive), 1 → 0.3 Hz (very smooth).
double smoothingToMinCutoffHz(double smoothing) =>
    5.0 * math.pow(0.06, smoothing).toDouble();

/// One-Euro filter (Casiez et al. 2012): low lag when moving fast, strong
/// smoothing when slow.
final class OneEuroFilter {
  OneEuroFilter({
    required this.minCutoffHz,
    this.beta = 0.05,
    this.dCutoffHz = 1.0,
  });

  double minCutoffHz;
  final double beta;
  final double dCutoffHz;

  double? _x;
  double _dx = 0;
  Duration? _t;

  static double _alpha(double cutoffHz, double dtS) {
    final tau = 1 / (2 * math.pi * cutoffHz);
    return 1 / (1 + tau / dtS);
  }

  double filter(double v, Duration t) {
    final prevX = _x, prevT = _t;
    _t = t;
    if (prevX == null || prevT == null) {
      _x = v;
      return v;
    }
    final dt = math.max((t - prevT).inMicroseconds / 1e6, 1e-4);
    final rawDx = (v - prevX) / dt;
    _dx += _alpha(dCutoffHz, dt) * (rawDx - _dx);
    final cutoff = minCutoffHz + beta * _dx.abs();
    final x = prevX + _alpha(cutoff, dt) * (v - prevX);
    _x = x;
    return x;
  }

  void reset() {
    _x = null;
    _dx = 0;
    _t = null;
  }
}
