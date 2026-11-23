import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/data/android_uncalibrated_source.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

void main() {
  test('decodes android event', () {
    final s = fieldSampleFromAndroidEvent(<double>[1.5, -2, 30, 2e9]);
    expect(s.field, const Vec3(1.5, -2, 30));
    expect(s.timestamp, const Duration(seconds: 2));
  });

  test('rejects malformed event', () {
    expect(
      () => fieldSampleFromAndroidEvent(<double>[1, 2]),
      throwsFormatException,
    );
    expect(() => fieldSampleFromAndroidEvent('x'), throwsFormatException);
  });
}
