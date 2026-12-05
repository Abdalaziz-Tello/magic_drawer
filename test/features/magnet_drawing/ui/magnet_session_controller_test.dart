import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/calibration_layout.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/calibration_params.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/guide_targets.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/session_log.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/tuning_settings.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';
import 'package:magic_sketch/features/magnet_drawing/ui/magnet_session_controller.dart';

import '../support/memory_line_sink.dart';
import '../support/synthetic.dart';

const earth = Vec3(20, -5, 40);

/// Stronger magnet with the sensor near the layout so every dot is in range.
const e2eParams = CalibrationParams(k: 40000, sensor: Vec3(-3.5, 6, 4.5));

/// Drives a controller with synthetic 100 Hz samples.
final class Rig {
  Rig({SessionRecorder? recorder})
    : controller = MagnetSessionController(
        source: FakeMagnetometerSource(),
        recorder: recorder,
        sessionId: 'test-session',
      ) {
    source = controller.source as FakeMagnetometerSource;
  }

  final MagnetSessionController controller;
  late final FakeMagnetometerSource source;
  final rng = math.Random(42);
  var tMs = 0;

  void emitRaw(Vec3 raw) {
    source.add(raw, Duration(milliseconds: tMs));
    tMs += 10;
  }

  void emitFor(int ms, Vec3 Function() raw) {
    for (var i = 0; i < ms ~/ 10; i++) {
      emitRaw(raw());
    }
  }

  /// Calibrates on every dot; ends in the drawing phase.
  void calibrate() {
    for (final d in calibrationDots) {
      emitFor(300, () => earth);
      emitFor(1200, () => magnetAt(d));
    }
  }

  Vec3 magnetAt(Vec3 p) =>
      earth + synthField(p, params: e2eParams, noiseUt: 0.3, rng: rng);

  /// start → first sample → setup → baseline (2.1 s of Earth field).
  Future<void> throughBaseline(WidgetTester t) async {
    await controller.start();
    emitRaw(earth);
    expect(controller.phase, SessionPhase.setup);
    controller.beginBaseline();
    emitFor(2100, () => earth);
  }
}

void main() {
  testWidgets('no samples shows unavailable', (t) async {
    final c = MagnetSessionController(source: FakeMagnetometerSource());
    await c.start();
    expect(c.phase, SessionPhase.waitingForSensor);
    await t.pump(const Duration(seconds: 2));
    expect(c.phase, SessionPhase.sensorUnavailable);
    c.dispose();
  });

  testWidgets('full flow reaches drawing and draws a circle', (t) async {
    final rig = Rig();
    await rig.throughBaseline(t);
    expect(rig.controller.phase, SessionPhase.calibrating);

    for (var i = 0; i < calibrationDots.length; i++) {
      expect(rig.controller.currentDotIndex, i);
      rig.emitFor(300, () => earth); // pen lifted between dots
      rig.emitFor(1200, () => rig.magnetAt(calibrationDots[i]));
    }
    expect(
      rig.controller.phase,
      SessionPhase.drawing,
      reason: 'rms ${rig.controller.calibration?.rmsUt}',
    );

    final centre = calibrationDots.last;
    for (var i = 0; i < 400; i++) {
      final a = 2 * math.pi * i / 400;
      rig.emitRaw(
        rig.magnetAt(
          Vec3(centre.x + 2 * math.cos(a), centre.y + 2 * math.sin(a), 0),
        ),
      );
    }
    expect(rig.controller.drawing.strokes.length, 1);
    expect(rig.controller.drawing.strokes.single.length, greaterThan(200));
    rig.controller.dispose();
  });

  testWidgets('staying on a dot does not capture the next one', (t) async {
    final rig = Rig();
    await rig.throughBaseline(t);
    rig.emitFor(3500, () => rig.magnetAt(calibrationDots[0]));
    expect(rig.controller.currentDotIndex, 1);
    rig.controller.dispose();
  });

  testWidgets('bad calibration goes to calibrationFailed', (t) async {
    final rig = Rig();
    await rig.throughBaseline(t);
    final rng = math.Random(7);
    for (var i = 0; i < calibrationDots.length; i++) {
      final garbage = Vec3(
        (rng.nextDouble() * 2 - 1) * 60,
        (rng.nextDouble() * 2 - 1) * 60,
        (rng.nextDouble() * 2 - 1) * 60,
      );
      rig.emitFor(300, () => earth);
      rig.emitFor(1200, () => earth + garbage);
    }
    expect(rig.controller.phase, SessionPhase.calibrationFailed);
    rig.controller.dispose();
  });

  testWidgets('recalibrate returns to baseline and keeps settings', (t) async {
    final rig = Rig();
    await rig.throughBaseline(t);
    const s = TuningSettings(scalePxPerCm: 70);
    rig.controller.updateSettings(s);
    rig.controller.recalibrate();
    expect(rig.controller.phase, SessionPhase.baseline);
    expect(rig.controller.settings, s);
    rig.controller.dispose();
  });

  testWidgets('records the whole session to the log', (t) async {
    final sink = MemoryLineSink();
    final rig = Rig(recorder: SessionRecorder(sink));
    await rig.throughBaseline(t);
    rig.calibrate();
    expect(rig.controller.phase, SessionPhase.drawing);
    for (var i = 0; i < 50; i++) {
      rig.emitRaw(rig.magnetAt(calibrationDots.last));
    }
    rig.controller.updateSettings(const TuningSettings(smoothing: 0.9));
    rig.controller.dispose();

    final e = sink.events;
    expect(e.first, containsPair('type', 'header'));
    expect(e.first, containsPair('sessionId', 'test-session'));
    expect(
      [for (final p in sink.ofType('phase')) p['phase']],
      ['setup', 'baseline', 'calibrating', 'drawing'],
    );
    expect(sink.ofType('baseline'), hasLength(1));
    expect(sink.ofType('dot'), hasLength(calibrationDots.length));
    expect(sink.ofType('calibration').single, containsPair('accepted', true));
    expect(sink.ofType('settings').single, containsPair('smoothing', 0.9));

    final drawing = sink.ofType('s').where((s) => s.containsKey('st'));
    // Calibration completes mid-dot, so a few dot samples are drawn too.
    expect(drawing.length, greaterThanOrEqualTo(50));
    expect(drawing.last, containsPair('st', 'tracking'));
    expect(drawing.last['p'], isA<List<Object?>>());
    expect(sink.closeCount, 1);
  });

  testWidgets('guided trial scores the trace and logs start/end', (t) async {
    final sink = MemoryLineSink();
    final rig = Rig(recorder: SessionRecorder(sink));
    await rig.throughBaseline(t);
    rig.calibrate();
    final circle = guideTargets.firstWhere((g) => g.id == 'circle');

    rig.controller.startTrial(circle);
    expect(rig.controller.activeTarget, circle);
    rig.emitFor(500, () => earth); // pen lifted: settle the filter
    for (var i = 0; i <= 600; i++) {
      final a = 2 * math.pi * i / 600;
      rig.emitRaw(
        rig.magnetAt(Vec3(6 + 2.5 * math.cos(a), 6 + 2.5 * math.sin(a), 0)),
      );
    }
    final error = rig.controller.finishTrial();
    expect(error, isNotNull);
    expect(error, lessThan(0.5));
    expect(rig.controller.activeTarget, isNull);

    rig.controller.startTrial(circle);
    rig.controller.recalibrate(); // cancels the running trial
    expect(rig.controller.activeTarget, isNull);
    rig.controller.dispose();

    expect(
      [for (final s in sink.ofType('trialStart')) s['target']],
      ['circle', 'circle'],
    );
    final ends = sink.ofType('trialEnd');
    expect(ends[0], containsPair('completed', true));
    expect(ends[0]['errorCm'], closeTo(error!, 1e-3));
    expect(ends[1], containsPair('completed', false));
  });

  testWidgets('dispose cancels subscription', (t) async {
    final rig = Rig();
    await rig.controller.start();
    expect(rig.source.hasListener, isTrue);
    rig.controller.dispose();
    expect(rig.source.hasListener, isFalse);
  });
}
