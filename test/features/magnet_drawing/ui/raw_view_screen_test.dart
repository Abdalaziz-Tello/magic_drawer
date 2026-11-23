import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/data/magnetometer_source.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';
import 'package:magic_sketch/features/magnet_drawing/ui/raw_view_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/synthetic.dart';

void main() {
  testWidgets('shows live readings and saturation banner', (t) async {
    final src = FakeMagnetometerSource(
      sourceInfo: const SourceInfo(label: 'fake', maxRangeUt: 1000),
    );
    await t.pumpWidget(MaterialApp(home: RawViewScreen(source: src)));
    await t.pump();
    expect(find.textContaining('Source: fake'), findsOneWidget);

    src.add(const Vec3(1, 2, 40), Duration.zero);
    await t.pump(const Duration(milliseconds: 20));
    expect(find.text('bz 40.0 µT'), findsOneWidget);
    expect(find.textContaining('SATURATED'), findsNothing);

    src.add(const Vec3(0, 0, 990), const Duration(milliseconds: 10));
    await t.pump(const Duration(milliseconds: 20));
    expect(find.textContaining('SATURATED'), findsOneWidget);
  });
}
