import 'package:material_ui/material_ui.dart';

import '../domain/calibration_layout.dart';
import '../domain/vec3.dart';

/// Explains the physical setup and shows where to mark the dots.
class SetupView extends StatelessWidget {
  const SetupView({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Raise the phone 3–5 cm (e.g. on a book), paper on its right, '
          'magnet just above the pen tip.',
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 8),
        const Text(
          "Line the phone's right edge up with the book's edge. With a ruler, "
          "mark these dots on the paper, measured from the phone's "
          'bottom-right corner (x = to the right, y = up along the phone):',
        ),
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 1.2,
          child: CustomPaint(painter: _SetupPainter()),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < calibrationDots.length; i++)
          Text(
            'Dot ${i + 1}: x ${calibrationDots[i].x.toStringAsFixed(0)} cm, '
            'y ${calibrationDots[i].y.toStringAsFixed(0)} cm',
          ),
        const SizedBox(height: 16),
        FilledButton(onPressed: onContinue, child: const Text('Ready')),
      ],
    );
  }
}

class _SetupPainter extends CustomPainter {
  static const _phoneW = 7.5;
  static const _phoneH = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    var maxX = 0.0, maxY = _phoneH;
    for (final d in calibrationDots) {
      if (d.x > maxX) maxX = d.x;
      if (d.y > maxY) maxY = d.y;
    }
    maxX += 2;
    final sx = size.width / (_phoneW + maxX + 1);
    final sy = size.height / (maxY + 1);
    final s = sx < sy ? sx : sy;
    final origin = Offset((_phoneW + 0.5) * s, size.height - 0.5 * s);
    Offset px(Vec3 p) => origin + Offset(p.x * s, -p.y * s);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromPoints(
          px(const Vec3(-_phoneW, 0, 0)),
          px(const Vec3(0, _phoneH, 0)),
        ),
        const Radius.circular(8),
      ),
      Paint()..color = Colors.grey.shade300,
    );
    canvas.drawRect(
      Rect.fromPoints(px(Vec3.zero), px(Vec3(maxX, maxY, 0))),
      Paint()
        ..color = Colors.black26
        ..style = PaintingStyle.stroke,
    );
    for (var i = 0; i < calibrationDots.length; i++) {
      final o = px(calibrationDots[i]);
      canvas.drawCircle(o, 6, Paint()..color = Colors.indigo);
      TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: const TextStyle(color: Colors.indigo, fontSize: 12),
          ),
          textDirection: TextDirection.ltr,
        )
        ..layout()
        ..paint(canvas, o + const Offset(8, -16));
    }
  }

  @override
  bool shouldRepaint(_SetupPainter oldDelegate) => false;
}
