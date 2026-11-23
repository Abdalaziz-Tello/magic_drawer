import 'package:material_ui/material_ui.dart';

import '../domain/vec3.dart';

/// Scrolling line chart of bx, by, bz and |B| over the samples given.
class FieldChartPainter extends CustomPainter {
  FieldChartPainter(this.samples, {required this.revision});

  final List<Vec3> samples;

  /// Bumped on every new sample so the painter repaints.
  final int revision;

  static const colors = [Colors.red, Colors.green, Colors.blue, Colors.black];

  @override
  void paint(Canvas canvas, Size size) {
    final axis = Paint()
      ..color = Colors.grey.shade400
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      axis,
    );
    if (samples.length < 2) return;

    var maxAbs = 10.0;
    for (final v in samples) {
      for (final c in [v.x.abs(), v.y.abs(), v.z.abs(), v.length]) {
        if (c > maxAbs) maxAbs = c;
      }
    }
    double yOf(double v) => size.height / 2 - v / maxAbs * (size.height / 2);
    final dx = size.width / (samples.length - 1);

    final series = <double Function(Vec3)>[
      (v) => v.x,
      (v) => v.y,
      (v) => v.z,
      (v) => v.length,
    ];
    for (var s = 0; s < series.length; s++) {
      final path = Path()..moveTo(0, yOf(series[s](samples.first)));
      for (var i = 1; i < samples.length; i++) {
        path.lineTo(i * dx, yOf(series[s](samples[i])));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = colors[s]
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
    }
    final label = TextPainter(
      text: TextSpan(
        text: '±${maxAbs.toStringAsFixed(0)} µT',
        style: const TextStyle(fontSize: 11, color: Colors.black54),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, const Offset(4, 4));
  }

  @override
  bool shouldRepaint(FieldChartPainter old) => old.revision != revision;
}
