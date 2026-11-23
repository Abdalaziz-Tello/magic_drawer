import 'package:material_ui/material_ui.dart';

import '../domain/tuning_settings.dart';

/// The four sensitivity sliders plus Reset.
class TunePanel extends StatelessWidget {
  const TunePanel({super.key, required this.value, required this.onChanged});

  final TuningSettings value;
  final ValueChanged<TuningSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget row(
      String key,
      String label,
      String shown,
      double v,
      (double, double) range,
      ValueChanged<double> set,
    ) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label: $shown'),
            Slider(
              key: Key('slider-$key'),
              value: v.clamp(range.$1, range.$2),
              min: range.$1,
              max: range.$2,
              onChanged: set,
            ),
          ],
        );

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row(
            'noise',
            'Noise floor',
            '${value.noiseFloorUt.toStringAsFixed(1)} µT',
            value.noiseFloorUt,
            TuningSettings.noiseFloorRange,
            (v) => onChanged(value.copyWith(noiseFloorUt: v)),
          ),
          row(
            'smoothing',
            'Smoothing',
            value.smoothing.toStringAsFixed(2),
            value.smoothing,
            TuningSettings.smoothingRange,
            (v) => onChanged(value.copyWith(smoothing: v)),
          ),
          row(
            'scale',
            'Scale',
            '${value.scalePxPerCm.toStringAsFixed(0)} px/cm',
            value.scalePxPerCm,
            TuningSettings.scaleRange,
            (v) => onChanged(value.copyWith(scalePxPerCm: v)),
          ),
          row(
            'fit',
            'Max fit error',
            '${value.maxFitErrorUt.toStringAsFixed(1)} µT',
            value.maxFitErrorUt,
            TuningSettings.maxFitErrorRange,
            (v) => onChanged(value.copyWith(maxFitErrorUt: v)),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => onChanged(const TuningSettings()),
              child: const Text('Reset'),
            ),
          ),
        ],
      ),
    );
  }
}
