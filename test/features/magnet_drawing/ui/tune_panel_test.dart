import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/tuning_settings.dart';
import 'package:magic_sketch/features/magnet_drawing/ui/tune_panel.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('tune panel shows four sliders and reports changes', (t) async {
    TuningSettings? captured;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TunePanel(
            value: const TuningSettings(),
            onChanged: (s) => captured = s,
          ),
        ),
      ),
    );
    expect(find.byType(Slider), findsNWidgets(4));
    for (final l in ['Noise floor', 'Smoothing', 'Scale', 'Max fit error']) {
      expect(find.textContaining(l), findsOneWidget);
    }

    await t.drag(find.byKey(const Key('slider-scale')), const Offset(200, 0));
    expect(captured, isNotNull);
    expect(captured!.scalePxPerCm, isNot(40));

    await t.tap(find.text('Reset'));
    expect(captured, const TuningSettings());
  });
}
