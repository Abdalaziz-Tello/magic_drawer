import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

void main() {
  test('vec3 length and dot', () {
    expect(const Vec3(3, 0, 4).length, 5);
    expect(const Vec3(1, 2, 3).dot(const Vec3(4, 5, 6)), 32);
  });

  test('vec3 arithmetic and equality', () {
    expect(const Vec3(1, 2, 3) + const Vec3(1, 1, 1), const Vec3(2, 3, 4));
    expect(const Vec3(1, 2, 3) - const Vec3(1, 1, 1), const Vec3(0, 1, 2));
    expect(const Vec3(1, 2, 3) * 2, const Vec3(2, 4, 6));
    expect(const Vec3(1, 2, 3).isFinite, isTrue);
    expect(const Vec3(double.nan, 0, 0).isFinite, isFalse);
  });
}
