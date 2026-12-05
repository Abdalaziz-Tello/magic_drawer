import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/position_solver.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

import '../support/synthetic.dart';

/// 7×9 grid over the test area x ∈ [1, 7], y ∈ [8, 16], z = 0.
List<Vec3> testGrid() => [
  for (var i = 0; i < 7; i++)
    for (var j = 0; j < 9; j++) Vec3(1.0 + i, 8.0 + j, 0),
];

double planarError(Vec3 a, Vec3 b) =>
    math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));

void main() {
  final solver = PositionSolver(testParams);

  test('recovers positions noise-free within 3 mm', () {
    for (final p in testGrid()) {
      final r = solver.solve(synthField(p));
      expect(planarError(r.position, p), lessThan(0.3), reason: '$p');
    }
  });

  test('recovers positions with 1 µT noise within 1 cm where |B| ≥ 20 µT', () {
    // Physics limit (measured): single samples at |B| ≈ 10 µT with 1 µT
    // noise can be off by ~2.5 cm. The usable area is where the field is
    // strong; the pipeline's smoothing averages noise further.
    final rng = math.Random(42);
    var checked = 0;
    for (final p in testGrid()) {
      if (synthField(p).length < 20) continue;
      checked++;
      final f = synthField(p, noiseUt: 1, rng: rng);
      final e = planarError(solver.solve(f).position, p);
      expect(e, lessThan(1.0), reason: '$p');
    }
    expect(checked, greaterThan(30));
  });

  test('10° magnet tilt costs at most ~1 cm on average', () {
    // Tilt is a systematic error: it shifts the drawing, keeping its shape.
    final rng = math.Random(42);
    var sum = 0.0;
    for (final p in testGrid()) {
      final f = synthField(p, moment: tiltedMoment(10, rng));
      sum += planarError(solver.solve(f).position, p);
    }
    expect(sum / testGrid().length, lessThan(1.2));
  });

  test('never flips above sensor', () {
    final rng = math.Random(42);
    for (final p in testGrid()) {
      final r = solver.solve(synthField(p, noiseUt: 1, rng: rng));
      expect(r.position.z, lessThanOrEqualTo(testParams.sensor.z - 0.5));
    }
  });

  test('never returns NaN', () {
    for (final f in [
      Vec3.zero,
      const Vec3(1e6, -1e6, 1e6),
      const Vec3(0, 0, -5000),
    ]) {
      final r = solver.solve(f);
      expect(r.position.isFinite && r.residualUt.isFinite, isTrue);
    }
  });

  test('warm start tracks a circle without losing lock', () {
    final rng = math.Random(42);
    Vec3? last;
    var sum = 0.0;
    for (var i = 0; i < 100; i++) {
      final a = 2 * math.pi * i / 100;
      final p = Vec3(4 + 2 * math.cos(a), 12 + 2 * math.sin(a), 0);
      final f = synthField(p, noiseUt: 1, rng: rng);
      final warm = solver.solve(f, warmStart: last);
      final cold = solver.solve(f);
      expect(
        warm.residualUt,
        lessThanOrEqualTo(cold.residualUt + 0.01),
        reason: 'step $i',
      );
      sum += planarError(warm.position, p);
      last = warm.position;
    }
    expect(sum / 100, lessThan(0.5));
  });
}
