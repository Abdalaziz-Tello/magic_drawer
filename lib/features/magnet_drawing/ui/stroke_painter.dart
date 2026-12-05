import 'package:material_ui/material_ui.dart';

import '../domain/vec3.dart';

/// Draws strokes (cm, table frame) with [layoutCentre] at the canvas centre,
/// +x right and +y up.
class StrokePainter extends CustomPainter {
  StrokePainter({
    required this.strokes,
    required this.cursor,
    required this.scalePxPerCm,
    required this.layoutCentre,
    required this.revision,
    this.guide = const [],
  });

  final List<List<Vec3>> strokes;
  final Vec3? cursor;
  final double scalePxPerCm;
  final Vec3 layoutCentre;

  /// Bumped whenever strokes change, since the list is mutated in place.
  final int revision;

  /// Target shape drawn faintly under the ink during a guided trial.
  final List<List<Vec3>> guide;

  Offset _toPx(Vec3 p, Size size) => Offset(
    size.width / 2 + (p.x - layoutCentre.x) * scalePxPerCm,
    size.height / 2 - (p.y - layoutCentre.y) * scalePxPerCm,
  );

  @override
  void paint(Canvas canvas, Size size) {
    _drawPolylines(
      canvas,
      size,
      guide,
      Paint()
        ..color = Colors.grey.shade400
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    final ink = Paint()
      ..color = Colors.indigo
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    _drawPolylines(canvas, size, strokes, ink);
    final c = cursor;
    if (c != null) {
      final o = _toPx(c, size);
      canvas.drawCircle(
        o,
        8,
        Paint()..color = Colors.red.withValues(alpha: 0.4),
      );
      canvas.drawCircle(o, 3, Paint()..color = Colors.red);
    }
  }

  void _drawPolylines(
    Canvas canvas,
    Size size,
    List<List<Vec3>> lines,
    Paint paint,
  ) {
    for (final s in lines) {
      if (s.isEmpty) continue;
      final start = _toPx(s.first, size);
      final path = Path()..moveTo(start.dx, start.dy);
      for (final p in s.skip(1)) {
        final o = _toPx(p, size);
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(StrokePainter old) =>
      old.revision != revision ||
      old.cursor != cursor ||
      old.guide != guide ||
      old.scalePxPerCm != scalePxPerCm;
}
