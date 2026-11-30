import 'package:material_ui/material_ui.dart';

import '../domain/calibration_layout.dart';
import '../domain/guide_targets.dart';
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

  void _pickTarget(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('Trace a shape'),
              subtitle: Text(
                'Trace it on the printed guide sheet, then tap Done.',
              ),
            ),
            for (final t in guideTargets)
              ListTile(
                title: Text(t.label),
                onTap: () {
                  Navigator.pop(sheet);
                  controller.startTrial(t);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _finishTrial(BuildContext context) {
    final error = controller.finishTrial();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? 'Nothing was drawn — trial saved as empty.'
              : 'Saved. Mean error ${error.toStringAsFixed(2)} cm',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = controller.activeTarget;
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
                guide: target?.polylines ?? const [],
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
        if (target != null)
          Container(
            width: double.infinity,
            color: Colors.amber.shade100,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(child: Text('Trace: ${target.label}')),
                TextButton(
                  onPressed: controller.cancelTrial,
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => _finishTrial(context),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: controller.clearDrawing,
                child: const Text('Clear'),
              ),
              OutlinedButton(
                onPressed: controller.recalibrate,
                child: const Text('Recalibrate'),
              ),
              OutlinedButton(
                onPressed: () => _pickTarget(context),
                child: const Text('Trace'),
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
