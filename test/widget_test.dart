import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/main.dart';

void main() {
  testWidgets('app starts on home with drawer entries', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Sensor Visualizer'), findsOneWidget);
  });
}
