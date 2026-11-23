import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/dipole_model.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

import '../support/synthetic.dart';

void main() {
  test('directly below sensor', () {
    expect(
      dipoleField(sensor: const Vec3(0, 0, 5), magnet: Vec3.zero, k: 1000),
      vecCloseTo(const Vec3(0, 0, 16)),
    );
  });

  test('same height', () {
    expect(
      dipoleField(sensor: const Vec3(5, 0, 0), magnet: Vec3.zero, k: 1000),
      vecCloseTo(const Vec3(0, 0, -8)),
    );
  });

  test('diagonal 3-4-5', () {
    expect(
      dipoleField(sensor: const Vec3(3, 0, 4), magnet: Vec3.zero, k: 1000),
      vecCloseTo(const Vec3(11.52, 0, 7.36)),
    );
  });

  test('coincident points stay finite', () {
    expect(
      dipoleField(sensor: Vec3.zero, magnet: Vec3.zero, k: 1000).isFinite,
      isTrue,
    );
  });
}
