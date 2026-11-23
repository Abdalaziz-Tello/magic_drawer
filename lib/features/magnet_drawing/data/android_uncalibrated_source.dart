import 'package:flutter/services.dart';

import '../domain/field_sample.dart';
import '../domain/vec3.dart';
import 'magnetometer_source.dart';

const _events = EventChannel('magic_sketch/magnetometer/events');
const _methods = MethodChannel('magic_sketch/magnetometer');

/// Decodes a native event `[x, y, z, timestampNanos]`.
FieldSample fieldSampleFromAndroidEvent(Object? event) {
  if (event is! List || event.length != 4 || event.any((e) => e is! num)) {
    throw FormatException('Bad magnetometer event', event);
  }
  final v = [for (final e in event) (e as num).toDouble()];
  return FieldSample(
    field: Vec3(v[0], v[1], v[2]),
    timestamp: Duration(microseconds: (v[3] / 1000).round()),
  );
}

/// Reads `TYPE_MAGNETIC_FIELD_UNCALIBRATED` through our own Kotlin handler,
/// because Android's calibrated sensor gradually absorbs a nearby magnet.
final class AndroidUncalibratedSource implements MagnetometerSource {
  @override
  Stream<FieldSample> samples() =>
      _events.receiveBroadcastStream().map(fieldSampleFromAndroidEvent);

  @override
  Future<SourceInfo> info() async {
    final m = await _methods.invokeMapMethod<String, Object?>('info');
    final range = (m?['maxRange'] as num?)?.toDouble();
    return SourceInfo(
      label: (m?['label'] as String?) ?? 'android-unknown',
      maxRangeUt: range != null && range > 0 ? range : null,
    );
  }
}
