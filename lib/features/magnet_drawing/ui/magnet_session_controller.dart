import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/ios_magnetometer_source.dart';
import '../data/magnetometer_source.dart';
import '../domain/baseline_estimator.dart';
import '../domain/calibration.dart';
import '../domain/calibration_layout.dart';
import '../domain/drawing.dart';
import '../domain/field_sample.dart';
import '../domain/guide_targets.dart';
import '../domain/rate_meter.dart';
import '../domain/session_log.dart';
import '../domain/stability_detector.dart';
import '../domain/tracking_pipeline.dart';
import '../domain/tuning_settings.dart';
import '../domain/vec3.dart';

enum SessionPhase {
  setup,
  waitingForSensor,
  sensorUnavailable,
  baseline,
  calibrating,
  calibrationFailed,
  drawing,
}

/// Runs the setup → baseline → calibrate → draw flow over a sample stream.
final class MagnetSessionController extends ChangeNotifier {
  MagnetSessionController({
    required this.source,
    this.saturationFallbackUt = iosSaturationUt,
    this.sensorTimeout = const Duration(seconds: 2),
    this._recorder,
    this.sessionId = 'unsaved',
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final MagnetometerSource source;
  final double saturationFallbackUt;
  final Duration sensorTimeout;

  /// Id written to the session log header.
  final String sessionId;
  final SessionRecorder? _recorder;
  final DateTime Function() _now;

  SessionPhase _phase = SessionPhase.waitingForSensor;
  SourceInfo? _sourceInfo;
  final RateMeter _rateMeter = RateMeter();
  double _sampleRateHz = 0;
  StreamSubscription<FieldSample>? _sub;
  Timer? _sensorTimer;
  Timer? _notifyTimer;
  bool _disposed = false;

  BaselineEstimator _baselineEstimator = BaselineEstimator();
  Vec3? _baseline;
  StabilityDetector? _detector;
  final List<Vec3> _capturedFields = [];
  CalibrationOutcome? _calibration;
  TrackingPipeline? _pipeline;
  TrackFrame? _lastFrame;
  Vec3 _lastRaw = Vec3.zero;
  final Drawing drawing = Drawing();
  TuningSettings _settings = const TuningSettings();
  Duration _lastT = Duration.zero;
  GuideTarget? _activeTarget;

  SessionPhase get phase => _phase;
  SourceInfo? get sourceInfo => _sourceInfo;
  double get sampleRateHz => _sampleRateHz;
  double get baselineProgress => _baselineEstimator.progress;
  int get currentDotIndex => _capturedFields.length;
  CalibrationOutcome? get calibration => _calibration;
  TrackFrame? get lastFrame => _lastFrame;
  TuningSettings get settings => _settings;

  /// Shape being traced in a guided trial, if any.
  GuideTarget? get activeTarget => _activeTarget;

  /// Latest field with the baseline removed (raw if no baseline yet), µT.
  Vec3 get magnetField => _lastRaw - (_baseline ?? Vec3.zero);

  double get saturationUt {
    final max = _sourceInfo?.maxRangeUt;
    return max != null ? max * 0.95 : saturationFallbackUt;
  }

  Future<void> start() async {
    _phase = SessionPhase.waitingForSensor;
    _sub = source.samples().listen(
      _onSample,
      onError: (Object _) {
        if (_phase == SessionPhase.waitingForSensor) {
          _setPhase(SessionPhase.sensorUnavailable);
        }
      },
    );
    _sensorTimer = Timer(sensorTimeout, () {
      if (_phase == SessionPhase.waitingForSensor) {
        _setPhase(SessionPhase.sensorUnavailable);
      }
    });
    try {
      _sourceInfo = await source.info();
    } on Object {
      _sourceInfo = const SourceInfo(label: 'unknown');
    }
    if (_disposed) return;
    _recorder?.header(
      sessionId: sessionId,
      startedAt: _now(),
      sourceLabel: _sourceInfo!.label,
      maxRangeUt: _sourceInfo!.maxRangeUt,
      saturationUt: saturationUt,
      calibrationDots: calibrationDots,
      settings: _settings,
    );
    _notifyNow();
  }

  void beginBaseline() {
    _baselineEstimator = BaselineEstimator();
    _baseline = null;
    _pipeline = null;
    _setPhase(SessionPhase.baseline);
  }

  void recalibrate() {
    if (_activeTarget != null) cancelTrial();
    drawing.clear();
    _lastFrame = null;
    beginBaseline();
  }

  void clearDrawing() {
    drawing.clear();
    _recorder?.clear(_lastT);
    _notifyNow();
  }

  void updateSettings(TuningSettings s) {
    if (s == _settings) return;
    _settings = s;
    _recorder?.settings(_lastT, s);
    _notifyNow();
  }

  /// Starts a guided trial: clears the canvas and asks the user to trace
  /// [target] on the printed guide sheet. Ends any running trial first.
  void startTrial(GuideTarget target) {
    if (_activeTarget != null) cancelTrial();
    drawing.clear();
    _recorder?.clear(_lastT);
    _activeTarget = target;
    _recorder?.trialStart(_lastT, target.id);
    _notifyNow();
  }

  /// Ends the trial and returns the trace error in cm (null if nothing was
  /// drawn).
  double? finishTrial() {
    final target = _activeTarget;
    if (target == null) return null;
    final error = traceErrorCm(drawing.strokes, target);
    _recorder?.trialEnd(_lastT, target.id, completed: true, errorCm: error);
    _activeTarget = null;
    _notifyNow();
    return error;
  }

  void cancelTrial() {
    final target = _activeTarget;
    if (target == null) return;
    _recorder?.trialEnd(_lastT, target.id, completed: false);
    _activeTarget = null;
    _notifyNow();
  }

  void _onSample(FieldSample s) {
    _lastRaw = s.field;
    _lastT = s.timestamp;
    _sampleRateHz = _rateMeter.add(s.timestamp);
    switch (_phase) {
      case SessionPhase.waitingForSensor:
        _sensorTimer?.cancel();
        _setPhase(SessionPhase.setup);
      case SessionPhase.baseline:
        _recorder?.sample(s);
        if (_baselineEstimator.add(s)) {
          _baseline = _baselineEstimator.baseline;
          _recorder?.baseline(s.timestamp, _baseline!);
          _startCalibration();
        }
      case SessionPhase.calibrating:
        _recorder?.sample(s);
        _calibrationSample(s);
      case SessionPhase.drawing:
        final f = _pipeline!.process(s, _settings);
        _recorder?.sample(s, frame: f);
        _lastFrame = f;
        drawing.add(f);
      case SessionPhase.setup ||
          SessionPhase.sensorUnavailable ||
          SessionPhase.calibrationFailed:
        break;
    }
    _scheduleNotify();
  }

  void _startCalibration() {
    _capturedFields.clear();
    _calibration = null;
    _detector = StabilityDetector(minMagnitudeUt: _settings.noiseFloorUt * 2);
    _setPhase(SessionPhase.calibrating);
  }

  void _calibrationSample(FieldSample s) {
    final field = s.field - _baseline!;
    final mean = _detector!.add(field, s.timestamp);
    if (mean == null) return;
    // Don't re-capture the previous dot while the pen is still on it.
    if (_capturedFields.isNotEmpty) {
      final prev = _capturedFields.last;
      if ((mean - prev).length < 0.25 * prev.length + 3) return;
    }
    _capturedFields.add(mean);
    _recorder?.dotCaptured(s.timestamp, _capturedFields.length - 1, mean);
    _detector!.reset();
    if (_capturedFields.length < calibrationDots.length) {
      _notifyNow();
      return;
    }
    final outcome = fitCalibration(
      dots: calibrationDots,
      fields: _capturedFields,
    );
    _calibration = outcome;
    _recorder?.calibration(s.timestamp, _capturedFields, outcome);
    if (outcome.isAcceptable) {
      _pipeline = TrackingPipeline(
        baseline: _baseline!,
        params: outcome.params,
        saturationUt: saturationUt,
      );
      drawing.clear();
      _setPhase(SessionPhase.drawing);
    } else {
      _setPhase(SessionPhase.calibrationFailed);
    }
  }

  void _setPhase(SessionPhase p) {
    _phase = p;
    _recorder?.phase(_lastT, p.name);
    _notifyNow();
  }

  /// At most one listener notification per 16 ms, always trailing.
  void _scheduleNotify() {
    _notifyTimer ??= Timer(const Duration(milliseconds: 16), () {
      _notifyTimer = null;
      if (!_disposed) notifyListeners();
    });
  }

  void _notifyNow() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _sensorTimer?.cancel();
    _notifyTimer?.cancel();
    // Fire-and-forget: FileLineSink.close never throws.
    unawaited(_recorder?.close());
    super.dispose();
  }
}
