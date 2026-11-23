import 'dart:io';

import '../domain/field_sample.dart';
import 'android_uncalibrated_source.dart';
import 'ios_magnetometer_source.dart';

/// Describes where samples come from, shown in diagnostics.
final class SourceInfo {
  const SourceInfo({required this.label, this.maxRangeUt});

  /// One of `android-uncalibrated`, `android-calibrated`, `ios-raw`.
  final String label;

  /// Sensor full-scale range in µT, when the platform reports it.
  final double? maxRangeUt;
}

/// A stream of raw (not hard-iron-corrected) magnetometer samples.
abstract interface class MagnetometerSource {
  Stream<FieldSample> samples();
  Future<SourceInfo> info();
}

/// Picks the right source for the running platform.
MagnetometerSource createPlatformMagnetometerSource() => Platform.isAndroid
    ? AndroidUncalibratedSource()
    : IosMagnetometerSource();
