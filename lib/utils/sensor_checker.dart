import 'package:sensors_plus/sensors_plus.dart';

class SensorChecker {
  static Future<bool> isAccelerometerAvailable() async {
    try {
      await accelerometerEventStream().first.timeout(
        const Duration(seconds: 2),
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> isGyroscopeAvailable() async {
    try {
      await gyroscopeEventStream().first.timeout(const Duration(seconds: 2));
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> isMagnetometerAvailable() async {
    try {
      await magnetometerEventStream().first.timeout(const Duration(seconds: 2));
      return true;
    } catch (e) {
      return false;
    }
  }
}
