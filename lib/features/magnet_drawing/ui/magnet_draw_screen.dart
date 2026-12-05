import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/magnetometer_source.dart';
import '../data/session_log_store.dart';
import '../domain/session_log.dart';
import 'baseline_view.dart';
import 'calibration_view.dart';
import 'draw_view.dart';
import 'magnet_session_controller.dart';
import 'setup_view.dart';

/// Entry screen for magnet drawing; shows the view for the current phase.
class MagnetDrawScreen extends StatefulWidget {
  const MagnetDrawScreen({super.key, this.source, this.store});

  final MagnetometerSource? source;

  /// Where session logs go; defaults to the app documents directory.
  final SessionLogStore? store;

  @override
  State<MagnetDrawScreen> createState() => _MagnetDrawScreenState();
}

class _MagnetDrawScreenState extends State<MagnetDrawScreen> {
  final String _sessionId = newSessionId(DateTime.now(), math.Random());
  late final SessionRecorder _recorder = SessionRecorder(
    (widget.store ?? SessionLogStore()).open(_sessionId),
  );
  late final MagnetSessionController _c = MagnetSessionController(
    source: widget.source ?? createPlatformMagnetometerSource(),
    recorder: _recorder,
    sessionId: _sessionId,
  );
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
    unawaited(_startSession());
  }

  Future<void> _startSession() async {
    await _c.start();
    try {
      _recorder.device(await readDeviceInfo());
    } on Object catch (e) {
      // Device info only enriches the log; recording continues without it.
      debugPrint('Device info unavailable: $e');
    }
  }

  void _onChange() {
    if (mounted) setState(() => _revision++);
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Magnet Draw')),
      body: switch (_c.phase) {
        SessionPhase.waitingForSensor => const Center(
          child: CircularProgressIndicator(),
        ),
        SessionPhase.sensorUnavailable => const Center(
          child: Text('No magnetometer found on this device'),
        ),
        SessionPhase.setup => SetupView(onContinue: _c.beginBaseline),
        SessionPhase.baseline => BaselineView(progress: _c.baselineProgress),
        SessionPhase.calibrating => CalibrationView(
          dotIndex: _c.currentDotIndex,
          magnitudeUt: _c.magnetField.length,
          onStartOver: _c.recalibrate,
        ),
        SessionPhase.calibrationFailed => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Calibration did not fit well '
                  '(error ${_c.calibration?.rmsUt.toStringAsFixed(1)} µT).\n'
                  'Check the dot positions and keep the phone still.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _c.recalibrate,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
        SessionPhase.drawing => DrawView(controller: _c, revision: _revision),
      },
    );
  }
}
