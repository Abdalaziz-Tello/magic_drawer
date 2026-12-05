import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/baseline_estimator.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/field_sample.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

import '../support/synthetic.dart';

FieldSample at(int ms, Vec3 f) => FieldSample(
  field: f,
  timestamp: Duration(milliseconds: ms),
);

void main() {
  test('baseline averages steady field', () {
    final b = BaselineEstimator();
    final rng = math.Random(42);
    var doneAt = -1;
    for (var i = 0; i <= 250 && doneAt < 0; i++) {
      final noise = Vec3(gaussian(rng), gaussian(rng), gaussian(rng)) * 0.3;
      if (b.add(at(10 * i, const Vec3(20, -5, 40) + noise))) doneAt = 10 * i;
    }
    expect(doneAt, greaterThanOrEqualTo(2000));
    expect(b.progress, 1);
    expect(b.baseline, vecCloseTo(const Vec3(20, -5, 40), 0.1));
  });

  test('baseline restarts when magnet moves nearby', () {
    final b = BaselineEstimator();
    var done = false;
    for (var i = 0; i <= 200; i++) {
      done = b.add(at(10 * i, Vec3(20, -5, 40.0 + i))) || done;
    }
    expect(done, isFalse);
    expect(b.progress, lessThan(0.1));
  });
}
