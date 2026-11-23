import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/stability_detector.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

import '../support/synthetic.dart';

Duration ms(int v) => Duration(milliseconds: v);

void main() {
  test('steady field captures after 1 s', () {
    final d = StabilityDetector(minMagnitudeUt: 5);
    final rng = math.Random(42);
    Vec3? captured;
    var capturedAt = -1;
    for (var i = 0; i <= 150 && captured == null; i++) {
      captured = d.add(
        Vec3(0, 0, 40) +
            Vec3(gaussian(rng), gaussian(rng), gaussian(rng)) * 0.5,
        ms(10 * i),
      );
      if (captured != null) capturedAt = 10 * i;
    }
    expect(captured, isNotNull);
    expect(capturedAt, greaterThanOrEqualTo(1000));
    expect(captured!.z, closeTo(40, 0.3));
  });

  test('moving field never captures', () {
    final d = StabilityDetector(minMagnitudeUt: 5);
    for (var i = 0; i <= 300; i++) {
      expect(d.add(Vec3(0, 0, 40 + 0.2 * i), ms(10 * i)), isNull);
    }
  });

  test('weak field never captures', () {
    final d = StabilityDetector(minMagnitudeUt: 5);
    for (var i = 0; i <= 300; i++) {
      expect(d.add(const Vec3(0, 0, 2), ms(10 * i)), isNull);
    }
  });

  test('reset starts the window over', () {
    final d = StabilityDetector(minMagnitudeUt: 5);
    for (var i = 0; i < 90; i++) {
      d.add(const Vec3(0, 0, 40), ms(10 * i));
    }
    d.reset();
    expect(d.add(const Vec3(0, 0, 40), ms(1000)), isNull);
  });
}
