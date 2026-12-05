import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/drawing.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/field_sample.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/tracking_pipeline.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/tuning_settings.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

import '../support/synthetic.dart';

const earth = Vec3(20, -5, 40);
const saturation = 4900.0;

/// Feeds the pipeline at 100 Hz; returns frames.
final class Rig {
  Rig({this.settings = const TuningSettings()});

  TuningSettings settings;
  final pipeline = TrackingPipeline(
    baseline: earth,
    params: testParams,
    saturationUt: saturation,
  );
  final drawing = Drawing();
  final rng = math.Random(42);
  var _tMs = 0;

  TrackFrame feedRaw(Vec3 raw) {
    final f = pipeline.process(
      FieldSample(
        field: raw,
        timestamp: Duration(milliseconds: _tMs),
      ),
      settings,
    );
    _tMs += 10;
    drawing.add(f);
    return f;
  }

  TrackFrame feedMagnet(Vec3 magnet, {double noiseUt = 1}) =>
      feedRaw(earth + synthField(magnet, noiseUt: noiseUt, rng: rng));
}

void main() {
  test('stationary magnet gives stationary cursor', () {
    final rig = Rig();
    Vec3? first;
    for (var i = 0; i < 300; i++) {
      final f = rig.feedMagnet(const Vec3(4, 12, 0));
      expect(f.status, TrackStatus.tracking);
      if (i == 50) first = f.position;
      if (i > 50) {
        final d = f.position! - first!;
        expect(math.sqrt(d.x * d.x + d.y * d.y), lessThan(0.5), reason: '$i');
      }
    }
  });

  test('saturated sample is not drawn', () {
    final rig = Rig();
    final f = rig.feedRaw(const Vec3(0, 0, saturation));
    expect(f.status, TrackStatus.saturated);
    expect(f.position, isNull);
    expect(rig.drawing.strokes, isEmpty);
  });

  test('gap starts a new stroke', () {
    final rig = Rig();
    for (var i = 0; i < 100; i++) {
      rig.feedMagnet(const Vec3(2, 10, 0));
    }
    for (var i = 0; i < 50; i++) {
      expect(rig.feedRaw(earth).status, TrackStatus.outOfRange);
    }
    for (var i = 0; i < 100; i++) {
      rig.feedMagnet(const Vec3(6, 14, 0));
    }
    expect(rig.drawing.strokes.length, 2);
  });

  test('poor fit is not drawn', () {
    final rig = Rig(settings: const TuningSettings(maxFitErrorUt: 1));
    // 3 unknowns fit any field direction; only out-of-bounds fields
    // (strong pure −z would need the magnet level with the sensor) fail.
    final f = rig.feedRaw(earth + const Vec3(0, 0, -3000));
    expect(f.status, TrackStatus.poorFit);
    expect(rig.drawing.strokes, isEmpty);
  });

  test('changing smoothing mid-stream keeps drawing', () {
    final rig = Rig();
    for (var i = 0; i < 200; i++) {
      rig.settings = rig.settings.copyWith(smoothing: i.isEven ? 0.0 : 1.0);
      rig.feedMagnet(Vec3(3 + i / 100, 12, 0));
    }
    expect(rig.drawing.strokes.length, 1);
  });

  test('synthetic circle reproduces a circle', () {
    final rig = Rig();
    for (var i = 0; i < 400; i++) {
      final a = 2 * math.pi * i / 400;
      rig.feedMagnet(Vec3(4 + 2 * math.cos(a), 12 + 2 * math.sin(a), 0));
    }
    final pts = rig.drawing.strokes.expand((s) => s).skip(40).toList();
    expect(pts.length, greaterThan(300));
    final cx = pts.map((p) => p.x).reduce((a, b) => a + b) / pts.length;
    final cy = pts.map((p) => p.y).reduce((a, b) => a + b) / pts.length;
    expect(
      math.sqrt(math.pow(cx - 4, 2) + math.pow(cy - 12, 2)),
      lessThan(0.7),
    );
    for (final p in pts) {
      final r = math.sqrt(math.pow(p.x - cx, 2) + math.pow(p.y - cy, 2));
      expect(r, closeTo(2, 0.7));
    }
  });
}
