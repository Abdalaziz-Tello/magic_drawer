import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/calibration.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/calibration_params.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/field_sample.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/session_log.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/tracking_pipeline.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/tuning_settings.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

import '../support/memory_line_sink.dart';

void _header(SessionRecorder r) => r.header(
  sessionId: 'id-1',
  startedAt: DateTime.utc(2026, 11, 30, 10),
  sourceLabel: 'fake',
  maxRangeUt: null,
  saturationUt: 1900,
  calibrationDots: const [Vec3(1, 2, 0)],
  settings: const TuningSettings(),
);

void main() {
  test('events before the header are dropped; header is first', () {
    final sink = MemoryLineSink();
    final r = SessionRecorder(sink)..phase(Duration.zero, 'setup');
    _header(r);
    r.phase(const Duration(milliseconds: 5), 'baseline');

    final e = sink.events;
    expect(e, hasLength(2));
    expect(e[0], containsPair('type', 'header'));
    expect(e[0], containsPair('schema', SessionRecorder.schemaVersion));
    expect(e[0], containsPair('startedAt', '2026-11-30T10:00:00.000Z'));
    expect(e[0]['source'], {
      'label': 'fake',
      'maxRangeUt': null,
      'saturationUt': 1900.0,
    });
    expect(e[1], {'type': 'phase', 't': 5000, 'phase': 'baseline'});
  });

  test('samples round to 3 decimals and carry pipeline output', () {
    final sink = MemoryLineSink();
    final r = SessionRecorder(sink);
    _header(r);
    const s = FieldSample(
      field: Vec3(1.23456, -2, 3),
      timestamp: Duration(microseconds: 42),
    );
    r
      ..sample(s)
      ..sample(
        s,
        frame: const TrackFrame(
          rawField: Vec3.zero,
          magnetField: Vec3.zero,
          status: TrackStatus.tracking,
          position: Vec3(6, 6.00049, 0.1),
          residualUt: double.infinity,
        ),
      );
    final samples = sink.ofType('s');
    expect(samples[0], {
      'type': 's',
      't': 42,
      'b': [1.235, -2.0, 3.0],
    });
    expect(samples[1], containsPair('st', 'tracking'));
    expect(samples[1], containsPair('p', [6.0, 6.0, 0.1]));
    expect(samples[1], containsPair('r', null), reason: 'non-finite → null');
  });

  test('calibration, trials and close', () async {
    final sink = MemoryLineSink();
    final r = SessionRecorder(sink);
    _header(r);
    r
      ..calibration(
        Duration.zero,
        const [Vec3(1, 1, 1)],
        const CalibrationOutcome(
          params: CalibrationParams(k: 15000, sensor: Vec3(-3.5, 13, 4.5)),
          rmsUt: 1.5,
        ),
      )
      ..trialStart(Duration.zero, 'circle')
      ..trialEnd(Duration.zero, 'circle', completed: true, errorCm: 0.25);

    expect(sink.ofType('calibration').single, containsPair('accepted', true));
    expect(sink.ofType('trialEnd').single, {
      'type': 'trialEnd',
      't': 0,
      'target': 'circle',
      'completed': true,
      'errorCm': 0.25,
    });

    await r.close();
    await r.close();
    r.clear(Duration.zero);
    expect(sink.closeCount, 1);
    expect(sink.ofType('clear'), isEmpty);
  });

  test('newSessionId sorts by time and is unique-ish', () {
    final id = newSessionId(DateTime.utc(2026, 1, 2, 3, 4, 5), math.Random(1));
    expect(id, matches(RegExp(r'^20260102T030405Z-[0-9a-f]{4}$')));
  });
}
