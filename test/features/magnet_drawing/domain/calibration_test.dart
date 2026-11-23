import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/calibration.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/calibration_params.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

import '../support/synthetic.dart';

const dots = [
  Vec3(1, 9, 0),
  Vec3(6, 9, 0),
  Vec3(1, 15, 0),
  Vec3(6, 15, 0),
  Vec3(3.5, 12, 0),
];

void main() {
  test('recovers params from 5 noisy dots', () {
    final rng = math.Random(42);
    final out = fitCalibration(
      dots: dots,
      fields: [for (final d in dots) synthField(d, noiseUt: 0.5, rng: rng)],
    );
    expect(out.params.k, closeTo(15000, 750));
    expect(out.params.sensor.x, closeTo(-3.5, 0.5));
    expect(out.params.sensor.y, closeTo(13, 0.5));
    expect(out.params.sensor.z, closeTo(4.5, 0.5));
    expect(out.isAcceptable, isTrue);
  });

  test('handles negative polarity', () {
    const flipped = CalibrationParams(k: -15000, sensor: Vec3(-3.5, 13, 4.5));
    final out = fitCalibration(
      dots: dots,
      fields: [for (final d in dots) synthField(d, params: flipped)],
    );
    expect(out.params.k, closeTo(-15000, 750));
    expect(out.isAcceptable, isTrue);
  });

  test('garbage fields are rejected', () {
    final rng = math.Random(42);
    double r() => (rng.nextDouble() * 2 - 1) * 50;
    final out = fitCalibration(
      dots: dots,
      fields: [for (final _ in dots) Vec3(r(), r(), r())],
    );
    expect(out.isAcceptable, isFalse);
  });

  test('mismatched lengths throw', () {
    expect(
      () => fitCalibration(dots: dots, fields: const [Vec3.zero]),
      throwsArgumentError,
    );
  });
}
