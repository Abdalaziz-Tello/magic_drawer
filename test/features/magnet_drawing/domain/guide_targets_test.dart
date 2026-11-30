import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/guide_targets.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

GuideTarget _target(String id) => guideTargets.firstWhere((t) => t.id == id);

void main() {
  test('target ids are unique', () {
    final ids = guideTargets.map((t) => t.id).toSet();
    expect(ids, hasLength(guideTargets.length));
  });

  test('a perfect trace has ~zero error', () {
    for (final t in guideTargets) {
      final ink = [resamplePolylines(t.polylines, 0.1)];
      expect(traceErrorCm(ink, t), lessThan(0.05), reason: t.id);
    }
  });

  test('a trace shifted by 0.5 cm scores ~0.5 cm', () {
    final t = _target('hline');
    final ink = [
      for (final p in resamplePolylines(t.polylines, 0.1))
        Vec3(p.x, p.y + 0.5, 0),
    ];
    expect(traceErrorCm([ink], t), closeTo(0.5, 0.01));
  });

  test('a half-drawn line is penalised for the missing part', () {
    final t = _target('hline'); // (3,4) → (9,4)
    final half = [for (var x = 3.0; x <= 6; x += 0.1) Vec3(x, 4, 0)];
    // drawn→target = 0; target→drawn averages 0 over the first half and
    // 1.5 over the second → 0.75; symmetric mean ≈ 0.375.
    expect(traceErrorCm([half], t), closeTo(0.375, 0.03));
  });

  test('nothing drawn gives null', () {
    expect(traceErrorCm(const [], _target('circle')), isNull);
    expect(traceErrorCm(const [[]], _target('circle')), isNull);
  });

  test('z is ignored', () {
    final t = _target('vline');
    final ink = [
      for (final p in resamplePolylines(t.polylines, 0.1)) Vec3(p.x, p.y, 3),
    ];
    expect(traceErrorCm([ink], t), lessThan(0.05));
  });
}
