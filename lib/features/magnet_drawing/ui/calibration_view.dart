import 'package:material_ui/material_ui.dart';

import '../domain/calibration_layout.dart';

/// Guides the user through holding the pen on each calibration dot.
class CalibrationView extends StatelessWidget {
  const CalibrationView({
    super.key,
    required this.dotIndex,
    required this.magnitudeUt,
    required this.onStartOver,
  });

  final int dotIndex;
  final double magnitudeUt;
  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context) {
    final i = dotIndex.clamp(0, calibrationDots.length - 1);
    final d = calibrationDots[i];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Hold the pen tip on dot ${i + 1}',
            style: const TextStyle(fontSize: 22),
          ),
          const SizedBox(height: 8),
          Text(
            '(x ${d.x.toStringAsFixed(0)} cm, y ${d.y.toStringAsFixed(0)} cm) '
            '— keep it still for about 1 second',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text('${i + 1} / ${calibrationDots.length}'),
          const SizedBox(height: 16),
          Text('Field: ${magnitudeUt.toStringAsFixed(1)} µT'),
          const SizedBox(height: 32),
          OutlinedButton(
            onPressed: onStartOver,
            child: const Text('Start over'),
          ),
        ],
      ),
    );
  }
}
