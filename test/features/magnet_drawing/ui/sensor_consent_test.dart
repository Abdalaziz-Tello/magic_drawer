import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/ui/sensor_consent.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pumps a button that calls [ensureSensorConsent] and records the result.
Future<List<bool>> _pumpAsker(WidgetTester t) async {
  final results = <bool>[];
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              results.add(await ensureSensorConsent(context)),
          child: const Text('ask'),
        ),
      ),
    ),
  );
  return results;
}

void main() {
  testWidgets('allow is remembered; no second prompt', (t) async {
    SharedPreferences.setMockInitialValues({});
    final results = await _pumpAsker(t);

    await t.tap(find.text('ask'));
    await t.pumpAndSettle();
    expect(find.text('Allow sensor access?'), findsOneWidget);
    await t.tap(find.text('Allow'));
    await t.pumpAndSettle();

    await t.tap(find.text('ask'));
    await t.pumpAndSettle();
    expect(find.text('Allow sensor access?'), findsNothing);
    expect(results, [true, true]);
  });

  testWidgets("don't allow returns false and asks again next time", (t) async {
    SharedPreferences.setMockInitialValues({});
    final results = await _pumpAsker(t);

    await t.tap(find.text('ask'));
    await t.pumpAndSettle();
    await t.tap(find.text("Don't allow"));
    await t.pumpAndSettle();

    await t.tap(find.text('ask'));
    await t.pumpAndSettle();
    expect(find.text('Allow sensor access?'), findsOneWidget);
    expect(results, [false]);
  });
}
