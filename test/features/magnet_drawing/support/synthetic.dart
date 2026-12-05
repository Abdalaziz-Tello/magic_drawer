import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/data/magnetometer_source.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/calibration_params.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/dipole_model.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/field_sample.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

/// ≈ 8×3 mm N42 disc, sensor near the top of the phone, phone raised 4.5 cm.
const testParams = CalibrationParams(k: 15000, sensor: Vec3(-3.5, 13, 4.5));

/// Gaussian sample via Box–Muller.
double gaussian(math.Random rng) {
  final u1 = 1 - rng.nextDouble();
  final u2 = rng.nextDouble();
  return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
}

/// Field the sensor sees (baseline already removed) for a magnet at [magnet].
Vec3 synthField(
  Vec3 magnet, {
  CalibrationParams params = testParams,
  double noiseUt = 0,
  math.Random? rng,
  Vec3 moment = const Vec3(0, 0, 1),
}) {
  final f = dipoleField(
    sensor: params.sensor,
    magnet: magnet,
    k: params.k,
    moment: moment,
  );
  if (noiseUt == 0) return f;
  final r = rng ?? math.Random(42);
  return f +
      Vec3(gaussian(r) * noiseUt, gaussian(r) * noiseUt, gaussian(r) * noiseUt);
}

/// Unit vector tilted [degrees] from +z toward a random azimuth.
Vec3 tiltedMoment(double degrees, math.Random rng) {
  final t = degrees * math.pi / 180;
  final a = rng.nextDouble() * 2 * math.pi;
  return Vec3(
    math.sin(t) * math.cos(a),
    math.sin(t) * math.sin(a),
    math.cos(t),
  );
}

Matcher vecCloseTo(Vec3 expected, [double tol = 1e-6]) => predicate<Vec3>(
  (v) =>
      (v.x - expected.x).abs() <= tol &&
      (v.y - expected.y).abs() <= tol &&
      (v.z - expected.z).abs() <= tol,
  'within $tol of $expected',
);

/// Test double for [MagnetometerSource] driven by the test.
final class FakeMagnetometerSource implements MagnetometerSource {
  FakeMagnetometerSource({
    this.sourceInfo = const SourceInfo(label: 'fake', maxRangeUt: 4900),
  });

  final SourceInfo sourceInfo;
  final StreamController<FieldSample> _controller =
      StreamController<FieldSample>.broadcast(sync: true);

  bool get hasListener => _controller.hasListener;

  void add(Vec3 field, Duration t) =>
      _controller.add(FieldSample(field: field, timestamp: t));

  @override
  Stream<FieldSample> samples() => _controller.stream;

  @override
  Future<SourceInfo> info() async => sourceInfo;
}
