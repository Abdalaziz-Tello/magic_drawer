/// User-tunable sensitivity settings (in memory only for the PoC).
final class TuningSettings {
  const TuningSettings({
    this.noiseFloorUt = 5,
    this.smoothing = 0.5,
    this.scalePxPerCm = 40,
    this.maxFitErrorUt = 10,
  });

  static const noiseFloorRange = (0.0, 50.0);
  static const smoothingRange = (0.0, 1.0);
  static const scaleRange = (10.0, 80.0);
  static const maxFitErrorRange = (1.0, 50.0);

  /// Fields weaker than this (µT) count as "magnet out of range".
  final double noiseFloorUt;

  /// 0 = responsive/jittery, 1 = smooth/laggy.
  final double smoothing;

  /// Screen pixels per paper centimetre.
  final double scalePxPerCm;

  /// Solves with a larger residual (µT) are not drawn.
  final double maxFitErrorUt;

  TuningSettings copyWith({
    double? noiseFloorUt,
    double? smoothing,
    double? scalePxPerCm,
    double? maxFitErrorUt,
  }) => TuningSettings(
    noiseFloorUt: noiseFloorUt ?? this.noiseFloorUt,
    smoothing: smoothing ?? this.smoothing,
    scalePxPerCm: scalePxPerCm ?? this.scalePxPerCm,
    maxFitErrorUt: maxFitErrorUt ?? this.maxFitErrorUt,
  );

  @override
  bool operator ==(Object other) =>
      other is TuningSettings &&
      other.noiseFloorUt == noiseFloorUt &&
      other.smoothing == smoothing &&
      other.scalePxPerCm == scalePxPerCm &&
      other.maxFitErrorUt == maxFitErrorUt;

  @override
  int get hashCode =>
      Object.hash(noiseFloorUt, smoothing, scalePxPerCm, maxFitErrorUt);
}
