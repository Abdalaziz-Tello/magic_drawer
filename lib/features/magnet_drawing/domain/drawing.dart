import 'tracking_pipeline.dart';
import 'vec3.dart';

/// Accumulates tracked positions into strokes. Any non-tracking frame ends
/// the current stroke, so a gap never draws a jump line.
final class Drawing {
  final List<List<Vec3>> _strokes = [];
  bool _open = false;

  List<List<Vec3>> get strokes => _strokes;

  void add(TrackFrame f) {
    final p = f.position;
    if (f.status != TrackStatus.tracking || p == null) {
      _open = false;
      return;
    }
    if (!_open) {
      _strokes.add([]);
      _open = true;
    }
    _strokes.last.add(p);
  }

  void clear() {
    _strokes.clear();
    _open = false;
  }
}
