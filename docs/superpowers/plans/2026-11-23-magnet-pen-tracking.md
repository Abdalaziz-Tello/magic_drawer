# Magnet Pen Tracking PoC Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A phone raised 3–5 cm beside paper tracks a pen-tip magnet with its magnetometer and redraws the strokes live. Works on iPhone and Samsung, with tuning sliders, on a modernized Flutter project.

**Architecture:** Raw magnetometer samples come from a per-platform source: iOS through `sensors_plus`, Android through our own Kotlin `EventChannel` reading `TYPE_MAGNETIC_FIELD_UNCALIBRATED`. They flow into a pure-Dart domain layer: baseline subtraction, a dipole model, a Levenberg–Marquardt calibration fit and a per-sample position solver, and a One-Euro filter. A `ChangeNotifier` session controller runs the setup → baseline → calibrate → draw flow, and simple widgets render it.

**Tech Stack:** Flutter 3.50.1 / Dart 3.14, `sensors_plus` ^7.1.1, Kotlin (Android `SensorManager`), `flutter_test`. No other new dependencies.

**Spec:** `docs/superpowers/specs/2026-11-23-magnet-pen-tracking-design.md`

## Global Constraints

- Units: lengths in **cm**, fields in **µT**, everywhere in the domain.
- Frame: origin at the phone's bottom-right corner projected onto the table; +x away from the phone across the paper, +y toward the phone's top, +z up. Phone lies screen-up in portrait, so phone sensor axes equal frame axes (same on Android and iOS).
- Magnet moment assumed vertical: model `B = k·(3(ẑ·r̂)r̂ − ẑ)/|r|³`, `r = sensor − magnet`; `k` (µT·cm³) absorbs strength and polarity.
- `lib/features/magnet_drawing/domain/**` must not import `package:flutter` or `dart:ui`.
- No new pub dependencies beyond upgrading `sensors_plus` and `flutter_lints`. No state-management package; use `ChangeNotifier`/`ValueNotifier`.
- Android: do **not** declare `HIGH_SAMPLING_RATE_SENSORS`; use `SENSOR_DELAY_FASTEST`.
- Slider settings are in-memory only.
- Accelerometer and gyroscope pages stay functionally as they are. The old `MagnetometerPage` is deleted.
- `flutter analyze` reports no issues at the end of every task.

## Review Focus

1. **Magnet leaves range mid-drawing, then returns.** Expected: no line jumps from the last point to the new one; a new stroke starts. → Task 7 test `gap starts a new stroke`.
2. **Magnet too close to the phone (sensor saturates).** Expected: nothing is drawn and the status is `saturated`. → Task 7 test `saturated sample is not drawn`.
3. **User moves the pen or isn't on the dot during calibration.** Expected: the dot isn't captured until the field is steady; a bad 5-point fit is rejected with its RMS shown. → Task 6 tests `moving field never captures`, `garbage fields are rejected`.
4. **Solver meets a field with no physical solution, or a near-singular one (r → 0).** Expected: a finite position with a large residual (marked `poorFit`), never NaN. → Task 5 test `never returns NaN`.
5. **No magnetometer (simulator, or a device without one).** Expected: a clear "no magnetometer" message within 2 s, not an endless spinner. → Task 8 test `no samples shows unavailable`.

---

## File Structure

```
lib/main.dart                                   (modify) home + drawer entries
lib/pages/magnetometer_page.dart                (delete)
lib/features/magnet_drawing/
  domain/vec3.dart                              Vec3 value type
  domain/field_sample.dart                      FieldSample (raw µT + timestamp)
  domain/dipole_model.dart                      dipoleField()
  domain/calibration_params.dart                CalibrationParams
  domain/levenberg_marquardt.dart               generic bounded LM
  domain/position_solver.dart                   PositionSolver, SolveResult
  domain/calibration.dart                       fitCalibration(), CalibrationOutcome
  domain/calibration_layout.dart                calibrationDots constant
  domain/stability_detector.dart                StabilityDetector
  domain/baseline_estimator.dart                BaselineEstimator
  domain/one_euro_filter.dart                   OneEuroFilter
  domain/tuning_settings.dart                   TuningSettings
  domain/tracking_pipeline.dart                 TrackingPipeline, TrackFrame, TrackStatus
  domain/drawing.dart                           Drawing (strokes)
  domain/rate_meter.dart                        RateMeter (Hz)
  data/magnetometer_source.dart                 interface + SourceInfo + factory
  data/android_uncalibrated_source.dart         EventChannel/MethodChannel client
  data/ios_magnetometer_source.dart             sensors_plus wrapper
  ui/raw_view_screen.dart                       live bx/by/bz/|B| + chart
  ui/field_chart_painter.dart                   scrolling line chart
  ui/magnet_session_controller.dart             flow state machine
  ui/magnet_draw_screen.dart                    switches view by phase
  ui/setup_view.dart, ui/baseline_view.dart, ui/calibration_view.dart
  ui/draw_view.dart, ui/tune_panel.dart, ui/stroke_painter.dart
android/app/src/main/kotlin/com/example/magic_sketch/MainActivity.kt
android/app/src/main/kotlin/com/example/magic_sketch/MagnetometerStreamHandler.kt
test/widget_test.dart                           (replace)
test/features/magnet_drawing/...                mirrors lib/
test/features/magnet_drawing/support/synthetic.dart   synthetic field generator + FakeMagnetometerSource
```

---

## Milestone 1: modernize, raw sensor on both phones, checkpoint

### Task 1: Modernize the project

**Files:**
- Regenerate: `android/`, `ios/`
- Modify: `pubspec.yaml`, `lib/**` (analyzer fixes only), `ios/Runner/Info.plist`
- Replace: `test/widget_test.dart`

**Interfaces:** Produces: an app that builds on Flutter 3.50.1 with `sensors_plus` 7.x; `package:magic_sketch/main.dart` exports `MyApp`.

- [ ] **Step 1: Regenerate the platform folders from the current template.** Run `git rm -r -q android ios && flutter create --org com.example --project-name magic_sketch --platforms android,ios .` Then check with `git diff --stat HEAD -- android ios` that the only meaningful differences are template upgrades. The expected template values are AGP `9.3.1`, Kotlin `2.4.20`, Gradle `9.5.0`, JVM 17, iOS `15.0`, and a new `SceneDelegate.swift`. The old project had no custom native code or plist keys; if `git diff` shows any, re-apply them.
- [ ] **Step 2: Update `pubspec.yaml`:** `sdk: ^3.14.0`, `sensors_plus: ^7.1.1`, `flutter_lints: ^6.0.0`. Run `flutter pub upgrade`.
- [ ] **Step 3: Add the motion description.** Add `NSMotionUsageDescription` = `"Magic Drawer reads the magnetometer to track your pen."` to `ios/Runner/Info.plist`.
- [ ] **Step 4: Replace `test/widget_test.dart`** with:

```dart
testWidgets('app starts on home with drawer entries', (tester) async {
  await tester.pumpWidget(const MyApp());
  expect(find.text('Sensor Visualizer'), findsOneWidget);
});
```
(Task 9 extends this test with the new drawer entries.)

- [ ] **Step 5: Analyze and test.** Run `flutter analyze` and fix every issue in the existing code; `withOpacity` → `withValues(alpha:)` and similar. Then run `flutter test`. Expected: no issues, all tests pass.
- [ ] **Step 6: Verify both platforms build.** Run `flutter build apk --debug` and `flutter build ios --debug --no-codesign`. Both must succeed.
- [ ] **Step 7: Commit:** `chore: modernize to Flutter 3.50 toolchain and sensors_plus 7`

### Task 2: Field sample types and platform magnetometer sources

**Files:**
- Create: `domain/vec3.dart`, `domain/field_sample.dart`, `domain/rate_meter.dart`, `data/magnetometer_source.dart`, `data/android_uncalibrated_source.dart`, `data/ios_magnetometer_source.dart`, `MagnetometerStreamHandler.kt`
- Modify: `MainActivity.kt`
- Test: `test/features/magnet_drawing/domain/vec3_test.dart`, `.../domain/rate_meter_test.dart`, `.../data/android_uncalibrated_source_test.dart`

**Interfaces — Produces:**
- `final class Vec3 { const Vec3(this.x, this.y, this.z); static const zero; final double x, y, z; Vec3 operator +(Vec3), operator -(Vec3), operator *(double); double dot(Vec3); double get length; bool get isFinite; }`, with value equality.
- `final class FieldSample { const FieldSample({required Vec3 field, required Duration timestamp}); }`, where `field` is the raw µT reading.
- `final class RateMeter { double add(Duration t); }`, which returns samples per second over the trailing 1 s.
- `final class SourceInfo { const SourceInfo({required String label, double? maxRangeUt}); }`. Labels are exactly `android-uncalibrated`, `android-calibrated` or `ios-raw`.
- `abstract interface class MagnetometerSource { Stream<FieldSample> samples(); Future<SourceInfo> info(); }`
- `MagnetometerSource createPlatformMagnetometerSource()`, which picks Android or iOS through `Platform`.
- `FieldSample fieldSampleFromAndroidEvent(Object? event)`. The event is `List<double>` `[x, y, z, timestampNanos]`; anything else throws `FormatException`.
- Channels: `EventChannel('magic_sketch/magnetometer/events')`, `MethodChannel('magic_sketch/magnetometer')` with method `info` → `{'label': String, 'maxRange': double}`.

- [ ] **Step 1: Write the failing tests.**

```dart
test('decodes android event', () {
  final s = fieldSampleFromAndroidEvent(<double>[1.5, -2, 30, 2e9]);
  expect(s.field, const Vec3(1.5, -2, 30));
  expect(s.timestamp, const Duration(seconds: 2));
});
test('rejects malformed event', () {
  expect(() => fieldSampleFromAndroidEvent(<double>[1, 2]), throwsFormatException);
  expect(() => fieldSampleFromAndroidEvent('x'), throwsFormatException);
});
test('rate meter reports ~100 Hz for 10 ms spacing', () {
  final m = RateMeter();
  late double hz;
  for (var i = 0; i <= 200; i++) { hz = m.add(Duration(milliseconds: 10 * i)); }
  expect(hz, closeTo(100, 2));
});
test('vec3 length and dot', () {
  expect(const Vec3(3, 0, 4).length, 5);
  expect(const Vec3(1, 2, 3).dot(const Vec3(4, 5, 6)), 32);
});
```

- [ ] **Step 2: Run** `flutter test test/features/magnet_drawing` and confirm it fails (symbols not defined).
- [ ] **Step 3: Implement the Dart types and sources.** The iOS source uses `magnetometerEventStream(samplingPeriod: SensorInterval.fastestInterval)` and builds the timestamp from `event.timestamp.microsecondsSinceEpoch`. Its `info()` returns `SourceInfo(label: 'ios-raw')`.
- [ ] **Step 4: Implement the Android side.** `MagnetometerStreamHandler.kt` implements `EventChannel.StreamHandler`. `onListen` registers `TYPE_MAGNETIC_FIELD_UNCALIBRATED` at `SENSOR_DELAY_FASTEST`, falling back to `TYPE_MAGNETIC_FIELD`. It emits `doubleArrayOf(values[0], values[1], values[2], event.timestamp.toDouble())` on the main thread. `onCancel` unregisters. `MainActivity.configureFlutterEngine` wires both channels; `info` reports the chosen sensor's label and `maximumRange`.
- [ ] **Step 5: Run the tests and analyzer.** `flutter test test/features/magnet_drawing && flutter analyze` should pass.
- [ ] **Step 6: Commit:** `feat(magnet): platform magnetometer sources with Android uncalibrated sensor`

### Task 3: Raw view screen

**Files:**
- Create: `ui/raw_view_screen.dart`, `ui/field_chart_painter.dart`
- Modify: `lib/main.dart` (drawer entry "Raw Magnetometer")

**Interfaces:** Consumes `MagnetometerSource`, `RateMeter`. Produces `RawViewScreen({MagnetometerSource? source})` (default `createPlatformMagnetometerSource()`).

- [ ] **Step 1: Build the screen.** It shows the source label, max range, rate (Hz), bx/by/bz/|B| (µT, 1 decimal) and a 10 s scrolling chart of the four series. A **Zero** button subtracts the current reading so the magnet's own contribution can be read directly. It shows a red "SATURATED" banner when any raw component reaches ≥ 95% of `maxRangeUt` (Android), or ≥ `1900` µT on iOS (constant `iosSaturationUt` in `data/ios_magnetometer_source.dart`, to be tuned in Task 4).
- [ ] **Step 2: Verify.** `flutter analyze` is clean, and `flutter run` on each phone shows a live, changing readout.
- [ ] **Step 3: Commit:** `feat(magnet): raw magnetometer view`

### Task 4: CHECKPOINT: measure on both phones (manual, with the owner)

- [ ] **Step 1: Measure.** On each phone, raised on a 3–5 cm book, press Zero with the magnet away. Then move the magnet along the paper and record:
  - where (y, cm) the field peaks, which tells us the sensor's location;
  - the distance at which |B| drops below ~5 µT (the usable range);
  - the distance at which it saturates;
  - the sample rate;
  - the Android source label.
- [ ] **Step 2: Record the results** in the spec under a new "Checkpoint results" section.
- [ ] **Step 3: Update `domain/calibration_layout.dart`.** Its initial value is the spec's dots (3,2), (9,2), (3,10), (9,10), (6,6) at z = 0. Move the dots so the whole layout lies within the measured usable range and centres on the sensor's y. If the range is < 6 cm, ask the owner before continuing. Also set `iosSaturationUt` from what you observed.
- [ ] **Step 4: Commit:** `docs: record magnetometer checkpoint results`

---

## Milestone 2: domain maths (pure Dart, fully unit tested)

Shared test support: `test/features/magnet_drawing/support/synthetic.dart` provides:
- `const testParams = CalibrationParams(k: 15000, sensor: Vec3(-3.5, 13, 4.5))` (≈ 8×3 mm N42 disc, sensor near the phone's top);
- `Vec3 synthField(Vec3 magnet, {double noiseUt = 0, Random? rng, Vec3 moment = const Vec3(0, 0, 1)})`;
- `FakeMagnetometerSource` (a `StreamController<FieldSample>`, `add(Vec3 field, Duration t)`, configurable `SourceInfo`).

Test area for accuracy tests: x ∈ [1, 7], y ∈ [8, 16], z = 0. Use a seeded `Random(42)` everywhere.

### Task 5: Dipole model, LM optimizer, position solver

**Files:**
- Create: `domain/dipole_model.dart`, `domain/calibration_params.dart`, `domain/levenberg_marquardt.dart`, `domain/position_solver.dart`, `test/.../support/synthetic.dart`
- Test: `dipole_model_test.dart`, `levenberg_marquardt_test.dart`, `position_solver_test.dart`

**Interfaces — Produces:**
- `Vec3 dipoleField({required Vec3 sensor, required Vec3 magnet, required double k, Vec3 moment = const Vec3(0, 0, 1)})`. `|r|` is clamped to at least 0.05 cm so the result is always finite.
- `final class CalibrationParams { const CalibrationParams({required double k, required Vec3 sensor}); }`
- `final class LmResult { final List<double> params; final double rms; final int iterations; final bool converged; }`
- `LmResult levenbergMarquardt({required List<double> Function(List<double>) residuals, required List<double> initial, List<double>? lower, List<double>? upper, int maxIterations = 50})`. It uses a numeric central-difference Jacobian (h = 1e-4), solves the damped normal equations with Gaussian elimination, and clamps to the bounds after each step. `rms = sqrt(mean(r²))`.
- `final class SolveResult { final Vec3 position; final double residualUt; }`
- `final class PositionSolver { PositionSolver(CalibrationParams params); SolveResult solve(Vec3 magnetField, {Vec3? warmStart}); }`
  - Bounds: x ∈ [−20, 30], y ∈ [−20, 40], z ∈ [−2, sensor.z − 0.5], which keeps the magnet below the sensor so no mirror solution is possible.
  - Without `warmStart`, or when the warm result's residual is > 5 µT, it seeds from the best point of a coarse grid (x 0..14 step 2, y −4..20 step 2, z 0) and keeps the better result.

- [ ] **Step 1: Write the failing tests** (hand-computed values, with k = 1000):

```dart
test('directly below sensor', () => expect(
  dipoleField(sensor: const Vec3(0,0,5), magnet: Vec3.zero, k: 1000),
  vecCloseTo(const Vec3(0, 0, 16))));
test('same height', () => expect(
  dipoleField(sensor: const Vec3(5,0,0), magnet: Vec3.zero, k: 1000),
  vecCloseTo(const Vec3(0, 0, -8))));
test('diagonal 3-4-5', () => expect(
  dipoleField(sensor: const Vec3(3,0,4), magnet: Vec3.zero, k: 1000),
  vecCloseTo(const Vec3(11.52, 0, 7.36))));
test('LM minimizes bounded quadratic', () {
  final r = levenbergMarquardt(residuals: (p) => [p[0] - 3, p[1] + 1],
      initial: [0, 0], lower: [-10, 0], upper: [10, 10]);
  expect(r.params[0], closeTo(3, 1e-6)); expect(r.params[1], closeTo(0, 1e-9));
});
test('recovers positions noise-free within 3 mm', ...);   // 7x9 grid over test area, cold start
test('recovers positions with 1 µT noise within 1 cm', ...); // same grid, noiseUt: 1, moment tilted 10° randomly
test('never flips above sensor', ...);  // every solved z <= sensor.z - 0.5
test('never returns NaN', () {
  final s = PositionSolver(testParams);
  for (final f in [Vec3.zero, const Vec3(1e6, -1e6, 1e6), const Vec3(0, 0, -5000)]) {
    final r = s.solve(f);
    expect(r.position.isFinite && r.residualUt.isFinite, isTrue);
  }
});
test('warm start tracks a circle', ...);  // radius 2 cm centred (4,12,0), 100 steps, noise 1 µT: every point within 1 cm
```
(`vecCloseTo` is a matcher in `synthetic.dart` with tolerance 1e-6 per component.)

- [ ] **Step 2: Run** `flutter test test/features/magnet_drawing/domain` and confirm it fails.
- [ ] **Step 3: Implement** the four files to the signatures above.
- [ ] **Step 4: Run** the tests and confirm they pass. If the 1 µT / 1 cm test fails only at the far edge of the area, report the worst-case error and its location rather than loosening the tolerance silently.
- [ ] **Step 5: Commit:** `feat(magnet): dipole model, LM optimizer and position solver`

### Task 6: Calibration fit and stability detection

**Files:**
- Create: `domain/calibration.dart`, `domain/calibration_layout.dart` (if not created in Task 4), `domain/stability_detector.dart`
- Test: `calibration_test.dart`, `stability_detector_test.dart`

**Interfaces — Produces:**
- `const List<Vec3> calibrationDots` (5 dots, z = 0).
- `final class CalibrationOutcome { final CalibrationParams params; final double rmsUt; bool get isAcceptable => rmsUt <= maxCalibrationRmsUt; }` with `const double maxCalibrationRmsUt = 5.0`.
- `CalibrationOutcome fitCalibration({required List<Vec3> dots, required List<Vec3> fields})`, which throws `ArgumentError` on mismatched or < 4 lengths.
  - Unknowns `(k, sx, sy, sz)` with bounds sx ∈ [−8, 0], sy ∈ [−1, 17], sz ∈ [0.5, 15], k unbounded.
  - It starts from each of sy ∈ {3, 8, 13} (sx = −3.5, sz = 4). For each start, k is first set by the closed form `k = Σ g·B / Σ g·g` (with g = model at k = 1); then LM runs on all four. The lowest RMS wins, so both polarities are handled with no sign search.
- `final class StabilityDetector { StabilityDetector({Duration window = const Duration(seconds: 1), double maxStdUt = 2.0, required double minMagnitudeUt}); Vec3? add(Vec3 magnetField, Duration t); void reset(); }`. It returns the mean field once the trailing `window` has per-axis std ≤ `maxStdUt` and mean magnitude ≥ `minMagnitudeUt`; otherwise it returns `null`.

- [ ] **Step 1: Write the failing tests.**

```dart
test('recovers params from 5 noisy dots', () {
  final dots = [Vec3(1,9,0), Vec3(6,9,0), Vec3(1,15,0), Vec3(6,15,0), Vec3(3.5,12,0)];
  final out = fitCalibration(dots: dots,
      fields: [for (final d in dots) synthField(d, noiseUt: 0.5, rng: Random(42))]);
  expect(out.params.k, closeTo(15000, 750));       // ±5 %
  expect(out.params.sensor.x, closeTo(-3.5, 0.5));
  expect(out.params.sensor.y, closeTo(13, 0.5));
  expect(out.params.sensor.z, closeTo(4.5, 0.5));
  expect(out.isAcceptable, isTrue);
});
test('handles negative polarity', ...);   // fields from k = -15000 → k ≈ -15000
test('garbage fields are rejected', ...); // random fields ±50 µT → isAcceptable false
test('steady field captures after 1 s', ...);   // 100 Hz constant 40 µT + 0.5 µT noise → non-null at t ≥ 1 s, null before
test('moving field never captures', ...);       // field ramps 20 µT/s for 3 s → always null
test('weak field never captures', ...);         // steady 2 µT with minMagnitudeUt 5 → always null
```

- [ ] **Step 2: Run** the tests and confirm they fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the tests and confirm they pass.
- [ ] **Step 5: Commit:** `feat(magnet): calibration fit and stability detector`

### Task 7: Baseline, filtering, tracking pipeline, drawing

**Files:**
- Create: `domain/baseline_estimator.dart`, `domain/one_euro_filter.dart`, `domain/tuning_settings.dart`, `domain/tracking_pipeline.dart`, `domain/drawing.dart`
- Test: one test file per source file

**Interfaces — Produces:**
- `final class BaselineEstimator { BaselineEstimator({Duration duration = const Duration(seconds: 2), double maxStdUt = 3.0}); bool add(FieldSample s); double get progress; Vec3 get baseline; }`. `add` returns true when done. If per-axis std over the collected window exceeds `maxStdUt` at completion, collection restarts and `progress` goes back to 0.
- `final class OneEuroFilter { OneEuroFilter({required double minCutoffHz, double beta = 0.05, double dCutoffHz = 1.0}); double filter(double v, Duration t); void reset(); double minCutoffHz; }`
- `double smoothingToMinCutoffHz(double smoothing) => 5.0 * pow(0.06, smoothing)` (0 → 5 Hz, 1 → 0.3 Hz).
- `final class TuningSettings`, const with `copyWith`. Fields and ranges, copied from the spec:
  - `noiseFloorUt` 0–50 (default 5)
  - `smoothing` 0–1 (default 0.5)
  - `scalePxPerCm` 10–80 (default 40)
  - `maxFitErrorUt` 1–50 (default 10)
- `enum TrackStatus { tracking, outOfRange, saturated, poorFit }`
- `final class TrackFrame { final Vec3 rawField; final Vec3 magnetField; final Vec3? position; final double? residualUt; final TrackStatus status; }`
- `final class TrackingPipeline { TrackingPipeline({required Vec3 baseline, required CalibrationParams params, required double saturationUt}); TrackFrame process(FieldSample s, TuningSettings settings); void reset(); }`. Order of checks:
  1. **Saturated** if any |raw component| ≥ `saturationUt`.
  2. `magnetField = raw − baseline`; **outOfRange** if `|magnetField| < noiseFloorUt`.
  3. Solve, warm-started from the last good position; **poorFit** if the residual > `maxFitErrorUt`.
  4. Otherwise One-Euro filter x and y (the minimum cutoff is read from the settings each call) → **tracking**.

  Any non-tracking status resets the filters and the warm start.
- `final class Drawing { void add(TrackFrame f); List<List<Vec3>> get strokes; void clear(); }`. A tracking frame appends its position to the current stroke; any other status closes the stroke, so the next tracking frame starts a new one.

- [ ] **Step 1: Write the failing tests** (data from `synthField` + `testParams`, 100 Hz):

```dart
test('baseline averages steady field', ...);           // 2 s of (20,-5,40)±0.3 → baseline within 0.1, add() true at 2 s
test('baseline restarts when magnet moves nearby', ...); // big ramp in first 2 s → progress resets, not done at 2 s
test('stationary magnet gives stationary cursor', () {   // the drift anti-goal
  // 3 s at magnet (4,12,0) with 1 µT noise: every tracking position after 0.5 s within 0.5 cm of the first
});
test('saturated sample is not drawn', ...);  // raw z = saturationUt → status saturated, drawing unchanged
test('gap starts a new stroke', ...);        // 1 s at (2,10), 0.5 s magnet far (field < floor), 1 s at (6,14) → strokes.length == 2
test('poor fit is not drawn', ...);          // field not produced by any dipole (e.g. (300, 0, 0) − baseline) with maxFitErrorUt 1 → poorFit
test('changing smoothing mid-stream keeps drawing', ...); // flip settings each frame; no exception, strokes.length == 1
test('synthetic circle reproduces a circle', () {
  // radius 2 cm centred (4,12,0), 4 s at 100 Hz, noise 1 µT, smoothing 0.5:
  // fit centre within 0.7 cm; every point's distance-to-centre within 2 ± 0.7 cm
});
test('one-euro passes constant, smooths noise', ...);
```

- [ ] **Step 2: Run** the tests and confirm they fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter test test/features/magnet_drawing/domain && flutter analyze` and confirm both pass.
- [ ] **Step 5: Commit:** `feat(magnet): tracking pipeline with baseline, filtering and strokes`

---

## Milestone 3: flow and UI

### Task 8: Session controller

**Files:**
- Create: `ui/magnet_session_controller.dart`
- Test: `test/features/magnet_drawing/ui/magnet_session_controller_test.dart`

**Interfaces — Produces:**
- `enum SessionPhase { setup, waitingForSensor, sensorUnavailable, baseline, calibrating, calibrationFailed, drawing }`
- `final class MagnetSessionController extends ChangeNotifier`. Constructor: `MagnetSessionController({required MagnetometerSource source, double saturationFallbackUt = iosSaturationUt})`.
  - Getters: `phase`, `sourceInfo`, `sampleRateHz`, `baselineProgress`, `currentDotIndex` (0–4), `calibration` (`CalibrationOutcome?`), `lastFrame` (`TrackFrame?`), `drawing`, `settings`.
  - Methods: `Future<void> start()`, `void beginBaseline()`, `void recalibrate()` (back to `baseline`), `void clearDrawing()`, `void updateSettings(TuningSettings s)`, `dispose()` (cancels the subscription).
  - Flow:
    1. `start()` subscribes, then goes to `waitingForSensor`.
    2. If no sample arrives within 2 s → `sensorUnavailable`. Otherwise → `setup`.
    3. `beginBaseline()` → `baseline`, feeding `BaselineEstimator`.
    4. When the baseline is done → `calibrating`. Each sample (minus the baseline) goes to `StabilityDetector` (`minMagnitudeUt: settings.noiseFloorUt * 2`). On capture, store the field, advance the dot and reset the detector.
    5. After 5 dots → `fitCalibration`. If acceptable → `drawing` (build `TrackingPipeline`); otherwise → `calibrationFailed`.
    6. In `drawing`, every sample → pipeline → `drawing.add`. `notifyListeners` is throttled to at most once per 16 ms.
  - Saturation threshold: `sourceInfo.maxRangeUt * 0.95` when present, else `saturationFallbackUt`.

- [ ] **Step 1: Write the failing tests** with `FakeMagnetometerSource` and `fakeAsync`:

```dart
test('no samples shows unavailable', ...);      // start(), elapse 2 s → sensorUnavailable
test('full flow reaches drawing and draws a circle', () {
  // emit Earth field (20,-5,40) for 2 s → calibrating;
  // for each calibrationDots[i]: 1.2 s steady at that dot → index advances;
  // → drawing; then 4 s synthetic circle → drawing.strokes has 1 stroke with > 200 points
});  // this is the end-to-end acceptance gate; it uses the dots in calibration_layout.dart
test('bad calibration goes to calibrationFailed', ...);  // 5 dots of random fields
test('recalibrate returns to baseline and keeps settings', ...);
test('dispose cancels subscription', ...);  // fake source reports hasListener == false
```

- [ ] **Step 2: Run** the tests and confirm they fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the tests and confirm they pass.
- [ ] **Step 5: Commit:** `feat(magnet): session controller for setup, baseline, calibration, drawing`

### Task 9: Magnet Draw screens and sliders

**Files:**
- Create: `ui/magnet_draw_screen.dart`, `ui/setup_view.dart`, `ui/baseline_view.dart`, `ui/calibration_view.dart`, `ui/draw_view.dart`, `ui/tune_panel.dart`, `ui/stroke_painter.dart`
- Modify: `lib/main.dart` (drawer: "Magnet Draw", "Raw Magnetometer", "Accelerometer", "Gyroscope"); delete `lib/pages/magnetometer_page.dart`
- Test: `test/widget_test.dart` (drawer entries), `test/features/magnet_drawing/ui/tune_panel_test.dart`

**Interfaces:**
- Consumes: `MagnetSessionController` (Task 8), `calibrationDots`, `TuningSettings`.
- Produces: `MagnetDrawScreen({MagnetometerSource? source})`; `TunePanel({required TuningSettings value, required ValueChanged<TuningSettings> onChanged})`; `StrokePainter({required List<List<Vec3>> strokes, required Vec3? cursor, required double scalePxPerCm, required Vec3 layoutCentre})`. The painter maps cm to px so that `layoutCentre` sits at the canvas centre, with +x right and +y up on screen.

- [ ] **Step 1: Write the failing widget tests.**

```dart
testWidgets('drawer lists the four tools', (t) async {
  await t.pumpWidget(const MyApp());
  await t.tap(find.byTooltip('Open navigation menu')); await t.pumpAndSettle();
  for (final s in ['Magnet Draw', 'Raw Magnetometer', 'Accelerometer', 'Gyroscope']) {
    expect(find.text(s), findsOneWidget);
  }
});
testWidgets('tune panel shows four sliders and reports changes', (t) async {
  // pump TunePanel(value: const TuningSettings(), onChanged: capture)
  // expect 4 Slider widgets; labels 'Noise floor', 'Smoothing', 'Scale', 'Max fit error'
  // drag the 'Scale' slider → captured.scalePxPerCm != 40; tap 'Reset' → captured == const TuningSettings()
});
```

- [ ] **Step 2: Run** the tests and confirm they fail.
- [ ] **Step 3: Implement the views.** The content per phase follows the spec's "Screens / flow":
  - **Setup:** a diagram of the raised phone, the paper and the 5 dots labelled with cm coordinates, plus the text "Raise the phone 3–5 cm (e.g. on a book), paper on its right, magnet just above the pen tip".
  - **Baseline:** "Move the magnet away and keep the phone still", with a progress bar.
  - **Calibration:** the highlighted dot, "Hold the pen tip on dot N", and a live magnitude readout.
  - **Calibration failed:** the RMS value and a "Try again" button.
  - **Draw:** the canvas, a diagnostics strip (`src`, Hz, |B|, z, fit residual, status) with a saturation warning in red, Clear / Recalibrate buttons, and a "Tune" button that opens `TunePanel` in a bottom sheet.
  - **Sensor unavailable:** "No magnetometer found on this device".
- [ ] **Step 4: Verify.** Run `flutter test && flutter analyze` and confirm everything passes with no issues.
- [ ] **Step 5: Commit:** `feat(magnet): magnet draw screens and tuning sliders`

### Task 10: On-device PoC test (manual, with the owner)

- [ ] **Step 1: Run the PoC test.** On each phone, run `flutter run --release`. With the phone raised and the paper placed, do the baseline and calibration, then draw a circle, a square and the letter "A".
- [ ] **Step 2: Record the results.** For each phone, save a screenshot of each shape, note whether it is recognizable (yes/no), the calibration RMS, the slider values used, and any failure (drift, jumps, saturation). Add these to the spec under "PoC results".
- [ ] **Step 3: Commit:** `docs: record PoC on-device results`
