import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/rate_meter.dart';

void main() {
  test('rate meter reports ~100 Hz for 10 ms spacing', () {
    final m = RateMeter();
    late double hz;
    for (var i = 0; i <= 200; i++) {
      hz = m.add(Duration(milliseconds: 10 * i));
    }
    expect(hz, closeTo(100, 2));
  });
}
