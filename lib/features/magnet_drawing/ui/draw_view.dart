import 'package:material_ui/material_ui.dart';

import '../domain/calibration_layout.dart';
import '../domain/tracking_pipeline.dart';
import '../domain/vec3.dart';
import 'magnet_session_controller.dart';
import 'stroke_painter.dart';
import 'tune_panel.dart';

/// Canvas, diagnostics strip and controls while drawing.
class DrawView extends StatelessWidget {
  const DrawView({super.key, required this.controller, required this.revision});

  final MagnetSessionController controller;
  final int revision;

  static Vec3 get _layoutCentre {
    var sum = Vec3.zero;
    for (final d in calibrationDots) {
      sum += d;
    }
    return sum * (1 / calibrationDots.length);
  }

  void _openTune(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => ListenableBuilder(
        listenable: controller,
        builder: (_, _) => TunePanel(
          value: controller.settings,
          onChanged: controller.updateSettings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = controller.lastFrame;
    final status = f?.status;
    final saturated = status == TrackStatus.saturated;
    return Column(
      children: [
        Expanded(
          child: ClipRect(
            child: CustomPaint(
              size: Size.infinite,
              painter: StrokePainter(
                strokes: controller.drawing.strokes,
                cursor: status == TrackStatus.tracking ? f?.position : null,
                scalePxPerCm: controller.settings.scalePxPerCm,
                layoutCentre: _layoutCentre,
                revision: revision,
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          color: saturated ? Colors.red : Colors.grey.shade200,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontSize: 12,
              color: saturated ? Colors.white : Colors.black87,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'src: ${controller.sourceInfo?.label ?? '…'}  '
                  '${controller.sampleRateHz.toStringAsFixed(0)} Hz  '
                  'cal rms ${controller.calibration?.rmsUt.toStringAsFixed(1) ?? '-'} µT',
                ),
                Text(
                  '|B| ${f?.magnetField.length.toStringAsFixed(1) ?? '-'} µT  '
                  'z ${f?.position?.z.toStringAsFixed(1) ?? '-'} cm  '
                  'fit ${f?.residualUt?.toStringAsFixed(1) ?? '-'} µT  '
                  '${saturated ? 'SATURATED — magnet too close' : status?.name ?? ''}',
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              OutlinedButton(
                onPressed: controller.clearDrawing,
                child: const Text('Clear'),
              ),
              OutlinedButton(
                onPressed: controller.recalibrate,
                child: const Text('Recalibrate'),
              ),
              FilledButton(
                onPressed: () => _openTune(context),
                child: const Text('Tune'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
