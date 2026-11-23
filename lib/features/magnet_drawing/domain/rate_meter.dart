import 'dart:collection';

/// Measures sample rate (Hz) over a trailing one-second window.
final class RateMeter {
  static const _window = Duration(seconds: 1);
  final Queue<Duration> _times = Queue();

  /// Records a sample at [t] and returns the current rate in Hz.
  double add(Duration t) {
    _times.addLast(t);
    while (_times.length > 1 && t - _times.first > _window) {
      _times.removeFirst();
    }
    if (_times.length < 2) return 0;
    final span = (_times.last - _times.first).inMicroseconds / 1e6;
    return span <= 0 ? 0 : (_times.length - 1) / span;
  }
}
