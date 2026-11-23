import 'package:sensors_plus/sensors_plus.dart';

import '../domain/field_sample.dart';
import '../domain/vec3.dart';
import 'magnetometer_source.dart';

/// iOS does not report the magnetometer's full-scale range; treat any axis at
/// or above this as saturated. Tuned at the on-device checkpoint.
const double iosSaturationUt = 1900;

/// `sensors_plus` on iOS uses `CMMotionManager.startMagnetometerUpdates`,
/// which is the raw, uncalibrated field we need.
final class IosMagnetometerSource implements MagnetometerSource {
  @override
  Stream<FieldSample> samples() =>
      magnetometerEventStream(samplingPeriod: SensorInterval.fastestInterval)
          .map(
            (e) => FieldSample(
              field: Vec3(e.x, e.y, e.z),
              timestamp: Duration(
                microseconds: e.timestamp.microsecondsSinceEpoch,
              ),
            ),
          );

  @override
  Future<SourceInfo> info() async => const SourceInfo(label: 'ios-raw');
}
