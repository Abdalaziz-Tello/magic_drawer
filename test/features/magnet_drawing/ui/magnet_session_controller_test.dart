import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/calibration_layout.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/calibration_params.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/tuning_settings.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';
import 'package:magic_sketch/features/magnet_drawing/ui/magnet_session_controller.dart';

import '../support/synthetic.dart';

const earth = Vec3(20, -5, 40);

/// Stronger magnet with the sensor near the layout so every dot is in range.
const e2eParams = CalibrationParams(k: 40000, sensor: Vec3(-3.5, 6, 4.5));

/// Drives a controller with synthetic 100 Hz samples.
final class Rig {
  Rig() : controller = MagnetSessionController(source: FakeMagnetometerSource()) {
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
    expect(rig.controller.phase, SessionPhase.drawing,
        reason: 'rms ${rig.controller.calibration?.rmsUt}');

    final centre = calibrationDots.last;
    for (var i = 0; i < 400; i++) {
      final a = 2 * math.pi * i / 400;
      rig.emitRaw(rig.magnetAt(
        Vec3(centre.x + 2 * math.cos(a), centre.y + 2 * math.sin(a), 0),
      ));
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

  testWidgets('dispose cancels subscription', (t) async {
    final rig = Rig();
    await rig.controller.start();
    expect(rig.source.hasListener, isTrue);
    rig.controller.dispose();
    expect(rig.source.hasListener, isFalse);
  });
}
