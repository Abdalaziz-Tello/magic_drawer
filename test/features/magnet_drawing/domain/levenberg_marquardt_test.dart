import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/levenberg_marquardt.dart';

void main() {
  test('LM minimizes bounded quadratic', () {
    final r = levenbergMarquardt(
      residuals: (p) => [p[0] - 3, p[1] + 1],
      initial: [0, 0],
      lower: [-10, 0],
      upper: [10, 10],
    );
    expect(r.params[0], closeTo(3, 1e-6));
    expect(r.params[1], closeTo(0, 1e-9));
  });

  test('LM solves Rosenbrock', () {
    final r = levenbergMarquardt(
      residuals: (p) => [10 * (p[1] - p[0] * p[0]), 1 - p[0]],
      initial: [-1.2, 1],
      maxIterations: 200,
    );
    expect(r.params[0], closeTo(1, 1e-4));
    expect(r.params[1], closeTo(1, 1e-4));
    expect(r.rms, lessThan(1e-6));
  });
}
