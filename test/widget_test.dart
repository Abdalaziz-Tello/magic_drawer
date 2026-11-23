import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/main.dart';

void main() {
  testWidgets('app starts on home with drawer entries', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Sensor Visualizer'), findsOneWidget);
  });

  testWidgets('drawer lists the four tools', (t) async {
    await t.pumpWidget(const MyApp());
    await t.tap(find.byTooltip('Open navigation menu'));
    await t.pumpAndSettle();
    for (final s in [
      'Magnet Draw',
      'Raw Magnetometer',
      'Accelerometer',
      'Gyroscope',
    ]) {
      expect(find.text(s), findsOneWidget);
    }
    expect(find.text('Magnetometer'), findsNothing);
  });
}
