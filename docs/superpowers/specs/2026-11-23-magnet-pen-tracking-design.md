# Magnet Pen Tracking — PoC Design

Date: 2026-11-23
Status: draft, awaiting owner approval (builder check done)

## Intent

Let someone draw on ordinary paper and have a phone lying beside the paper
reproduce the drawing live. The only extra hardware is a cheap magnet on the
pen. Commercial "smart paper" products need special paper or an electronic
pen. This project uses the phone's magnetometer instead.

The owner wants to make this real: a **proof of concept first, then a
product**. This document covers only the PoC. The PoC's job is to prove (or
disprove) cheaply that a phone magnetometer can track a pen-mounted magnet
well enough to reproduce a recognizable shape.

## Goals (PoC)

- With the phone lying flat and still, the user draws a simple shape (circle,
  square, letter) in a small area beside the phone. The screen shows a shape
  someone would recognize as the same one. Size and position may be somewhat
  off.
- Works on **both** of the owner's test devices: an iPhone and a Samsung
  (Android) phone. If one fails, we must be able to tell whether the cause is
  the hardware or our code.
- On-screen **sliders for tuning sensitivity** (see "Sliders").
- **Modernize the project**, which was created against older tooling (see
  "Project modernization").
- Show live diagnostics (raw field, saturation, fit quality) so we can learn
  the real working range on each phone.

## Non-goals (PoC)

- Pen-up / pen-down. One continuous line is fine. (We still compute the
  magnet's height, which is the likely route to pen-lift detection later.
  See "Later".)
- Large drawing areas. The expected working range is about 10–15 cm from the
  phone's sensor.
- Saving, exporting, sharing, history, accounts.
- Polished UI, onboarding, branding.
- Tolerating a phone that moves during drawing.

## Anti-goals

- **Lines that look plausible but are really drift.** The current
  `magnetometer_page.dart` adds the field change to the cursor on every
  sample, treating the signal as a velocity. A stationary magnet then moves
  the cursor. The new pipeline must map the field to an **absolute
  position**: a stationary magnet gives a stationary cursor.
- Silently working on only one platform. Each platform's sensor source must be
  visible in the diagnostics.
- Hiding failure. If the fit is poor or the sensor saturates, the UI says so
  instead of drawing garbage confidently.

## Constraints and facts found

- Flutter 3.50.1 (stable) is installed. The project's pubspec says
  `sdk: ^3.7.0`, `sensors_plus: ^6.1.1`, `flutter_lints: ^5.0.0`.
  Android: AGP 8.7.0, Kotlin 1.8.22, Gradle 8.10.2. iOS deployment target
  12.0. The app package is `magic_sketch`.
- **Android:** `sensors_plus` (checked in 7.1.1 source) uses
  `Sensor.TYPE_MAGNETIC_FIELD`. That is Android's *calibrated* field: the OS
  continuously estimates hard-iron offset and subtracts it, so it gradually
  absorbs a nearby magnet. We therefore need
  `TYPE_MAGNETIC_FIELD_UNCALIBRATED` through our own native code.
- **iOS:** `sensors_plus` uses `CMMotionManager.startMagnetometerUpdates`,
  which returns the raw (uncalibrated) field. That is what we want, so iOS
  needs no native code.
- Magnet field decays as 1/r³, so range is short and the field changes very
  unevenly across the area. Phone magnetometers saturate (often around
  ±2000–4900 µT, device-dependent) if the magnet comes too close.
- The phone must stay still. Rotating it changes the Earth-field component on
  each axis.
- Existing bug for reference: `_getFilteredValue` chooses the axis with
  `value == event.x`, so its moving average mixes axes. The page is being
  replaced, so this is not fixed in place.
- `test/widget_test.dart` is the default counter test and fails against the
  current app.

## Approaches considered

- **A. Lookup table (fingerprinting).** Record the field at a grid of touch
  points and interpolate at runtime. Simplest, but 1/r³ non-linearity bends
  shapes between grid points, and it cannot extrapolate outside the grid.
- **B. Pure dipole physics.** Solve the magnetic-dipole equation for position
  with no calibration. Needs values we don't know (sensor location inside each
  phone, magnet strength, magnet height above sensor), so errors distort every
  shape.
- **C. Dipole physics plus a short calibration — CHOSEN by the owner.** Use
  B's model and fit its unknown parameters from 5 touches at known spots.
  The model has the right shape everywhere, calibration makes it accurate per
  phone and per magnet, and one codebase serves both platforms.

## Design

### Physical setup (user-facing)

- **Phone is raised 3–5 cm** (lying flat, screen up, portrait, on a book,
  box or later a stand). The paper lies on the table against the support,
  on the phone's **right** side. The phone's right edge is flush with the
  support's right edge, so the paper starts directly below the phone's edge.
  Chosen by the owner after review: with the phone at table level, the
  magnet and sensor share a plane, so a vertical dipole's field carries
  almost no direction information (only distance) and has a mirror
  ambiguity. Raising the sensor above the magnet gives a strong horizontal
  component and removes the ambiguity, because the magnet is always below
  the sensor.
  (Rejected alternative: phone under a clipboard, which gives strong
  tracking, but the screen is hidden and the area is limited to the phone's
  size.)
  The app's setup screen says how high the phone should be. The calibration
  fit (`sz`) absorbs the exact height.
- Magnet: small axially-magnetized neodymium disc or ring (~6–10 mm) fixed
  **just above the nib** (within ~1 cm of the paper), flat face up, so its
  magnetic axis stays roughly vertical and pen tilt barely shifts it
  sideways. (Designer's call after review: a cap-end magnet sits 12–14 cm
  above the paper, gives only a few µT at the sensor and moves several cm
  with tilt.) (Owner hasn't confirmed which magnet they have. The design
  works with any magnet; calibration absorbs strength and polarity.)
- Coordinate frame: phone coordinates in **centimetres**, origin at the phone's
  **bottom-right corner projected straight down onto the table** (portrait,
  screen up). +x points away from the phone across the paper, +y points
  toward the top of the phone, +z points up. The paper is the plane z = 0.
  The sensor is at roughly z = 3–5 cm. The solver constrains the magnet to
  z < sensor height. All paper positions are in this frame.

### Calibration sheet

The user makes the calibration reference once with a ruler (the app shows the
layout and measurements): five dots on the paper, in cm, relative to the
phone's bottom-right corner:

    P1 (3, 2)   P2 (9, 2)   P3 (3, 10)   P4 (9, 10)   P5 (6, 6)

The paper is aligned with the phone edge and bottom. (Builder's call: if
early diagnostics show the range is shorter, shrink this layout. The dot
coordinates live in one constant.)

### Pipeline

```
MagnetometerSource ─► baseline subtraction ─► noise floor gate ─► smoothing
   (raw µT, per platform)                         │
                                                  ▼
                       DipoleSolver (per sample, using CalibrationParams)
                                                  │  → (x, y, z) cm + residual
                                                  ▼
                       scale cm→px ─► stroke points ─► canvas
```

1. **MagnetometerSource** (interface, `Stream<FieldSample>`; a FieldSample has
   bx, by, bz in µT, timestamp, source label).
   - `IosMagnetometerSource`: wraps `sensors_plus` `magnetometerEventStream`
     at the fastest available sampling period.
   - `AndroidUncalibratedMagnetometerSource`: an `EventChannel` implemented in
     `MainActivity.kt`. It registers `TYPE_MAGNETIC_FIELD_UNCALIBRATED` at
     `SENSOR_DELAY_FASTEST` and emits `values[0..2]` (the uncalibrated
     readings, not bias-corrected). It also sends `Sensor.getMaximumRange()`
     once so we can detect saturation. Android 12+ caps non-privileged
     apps at 200 Hz. That is enough, so we do **not** declare
     `HIGH_SAMPLING_RATE_SENSORS`. Report the measured rate in diagnostics. If the device lacks the uncalibrated
     sensor, fall back to `TYPE_MAGNETIC_FIELD` and label the source as
     such in diagnostics.
2. **Baseline.** Step one of each session: "move the magnet far away and keep
   the phone still". Average about 2 s of samples into `B0` (Earth field plus
   phone hard-iron offset). From then on the signal is `B = raw − B0`.
3. **Noise floor gate** (slider). If |B| is below the floor, the magnet is
   out of range: hold the cursor and don't add points.
4. **Smoothing** (slider). A One-Euro filter on the solved position (low lag
   when moving fast, strong smoothing when slow). Builder may choose a simple
   exponential moving average if One-Euro proves unnecessary.
5. **DipoleModel / DipoleSolver** (pure Dart, no Flutter imports):
   - Point-dipole field: `B(r) = k · (3(m̂·r̂)r̂ − m̂) / |r|³`, where `r` is
     the vector from the magnet to the sensor.
   - Magnet moment assumed vertical (`m̂ = ±z`). The scalar `k` absorbs
     strength, units and polarity (sign).
   - Unknown per-session **CalibrationParams**: `k`, sensor position inside
     the phone `(sx, sy)`, and sensor-plane height relative to magnet
     `sz` (absorbs support height, phone thickness and the magnet's height
     above the nib; initial guess 4 cm).
   - **Runtime solve**: for each sample, find magnet position `(x, y, z)`
     minimizing ‖B_model − B_measured‖² using Levenberg–Marquardt
     (3 unknowns, 3 equations), warm-started from the previous solution.
     Output the position plus the residual. z is constrained below the
     sensor (no mirror solutions). Solving z absorbs small tilts and lifts,
     and later becomes the pen-lift signal.
   - **Calibration fit**: the user holds the pen on each of P1–P5 for about
     1 s (the app averages the samples). Fit `(k, sx, sy, sz)` with
     Levenberg–Marquardt over 15 equations, with the magnet's z fixed at 0
     at those points. Initial guess: sensor near the top-centre of the phone,
     `k` from the magnitude at P5, both signs tried, best one kept. Report
     the RMS residual. If it is above a threshold, tell the user and offer to
     redo it.
   - Small hand-written 3×3 / 4×4 linear algebra. No new math dependency.
6. **Canvas.** Map cm to screen pixels with the **Scale** slider and draw a
   smoothed path (existing `SketchPainter` can be reused/adapted). Points are
   appended only when the gate is open and the fit residual is acceptable.

### Screens / flow

```
Home ─► Magnet Draw
          1. Setup: diagram of phone + paper + 5 dots with cm labels
          2. Baseline: "Move magnet away" → 2 s progress → done
          3. Calibrate: highlight P1..P5 one by one; "hold pen on dot" →
             captures when field is stable for ~1 s → shows fit quality
          4. Draw: canvas + cursor; buttons Clear / Recalibrate;
             "Tune" button opens slider panel; diagnostics strip
```

Draw screen sketch:

```
┌─────────────────────────────┐
│ Magnet Draw   [Clear][Recal]│
│                             │
│        (drawn strokes)      │
│              ●  cursor      │
│                             │
│ src: android-uncal 98 Hz    │
│ |B| 412 µT  z 0.4cm  fit OK │
│ [Tune ▲]                    │
└─────────────────────────────┘
```

### Sliders ("Tune" panel)

My proposal for what "sensitivity" means. Each one has a visible value and a
reset:

| Slider | Range (initial) | Effect |
|---|---|---|
| Noise floor | 0–50 µT (5) | Ignore weaker fields; higher = shorter range, less jitter at the edge |
| Smoothing | 0–1 (0.5) | Jitter vs. lag trade-off (filter cutoff) |
| Scale | 10–80 px/cm (40) | How big the drawing appears on screen |
| Max fit error | 1–50 µT (10) | Above this residual, don't draw (rejects bad solves) |

Values live in memory for the PoC (no persistence dependency). Builder may
tweak ranges after device testing.

### Diagnostics

Always visible on the draw screen: source name and sample rate, raw |B|,
saturation warning (|raw| ≥ 95% of max range on Android; on iOS, a fixed
heuristic threshold the builder sets from observation), solved z, fit
residual. A separate **Raw** view (reachable from Home) shows live bx/by/bz
and |B| with a scrolling chart, for range testing before calibration.

### Project modernization

- pubspec: Dart SDK constraint matching Flutter 3.50's Dart; `sensors_plus`
  to latest 7.x; `flutter_lints` to latest; run `flutter pub upgrade`.
- Android: bring AGP, Kotlin and Gradle wrapper to the versions the current
  Flutter template generates (Kotlin 1.8 triggers Flutter warnings).
  Leave `compileSdk`/`minSdk` on Flutter defaults unless the uncalibrated
  sensor API needs more (it's available since API 18, so it shouldn't).
- iOS: raise deployment target to what current Flutter requires (at least
  13.0). Keep the `NSMotionUsageDescription` if present, add it if not.
- Replace the stale counter `widget_test.dart` with a real smoke test.
- `flutter analyze` clean.
- Structure: new code under `lib/features/magnet_drawing/` split into
  `domain/` (pure Dart: model, solver, calibration, filters), `data/`
  (magnetometer sources) and `ui/` (screens, painter, sliders).
  State: plain `ChangeNotifier`/`ValueNotifier`, no new state-management
  dependency for the PoC.
- Old pages: the accelerometer and gyroscope pages stay as-is under the
  drawer. The old `MagnetometerPage` is replaced by Magnet Draw.

### Testing

- Pure-Dart unit tests for the domain, no device needed:
  - Model: field values against hand-computed dipole cases.
  - Solver: generate synthetic fields from known positions across the working
    area **at the real setup geometry** (magnet height relative to sensor as
    in "Physical setup") with realistic noise (≥ 1 µT RMS per axis, plus a
    small random magnet tilt), and check that the recovered (x, y) is within
    tolerance (for example 3 mm without noise, 1 cm with noise). Include
    points near the phone edge and at the far edge of the area.
  - Solver must constrain the magnet to its known side of the sensor plane
    (no mirror-image solutions); test that it never flips.
  - Calibration: synthetic 5-point data with known `(k, sx, sy, sz)`,
    including negative `k`, and check that the parameters are recovered.
  - Shape round-trip: synthetic circle → field → solver → points form a circle
    (radius error within tolerance).
- Widget smoke test for app start and navigation.
- On-device check (manual, both phones): draw a circle, a square and the
  letter "A" after calibration. That is the PoC success test.

### Milestones

1. Modernize the project; Android uncalibrated source; Raw view on both phones.
   **Checkpoint:** measure the real range and saturation distance per phone
   before going on.
2. Domain: model, solver, calibration, with unit tests.
3. Calibration flow, draw screen, sliders, diagnostics.
4. On-device PoC test on both phones; record the findings in this doc.

## Left to the builder

- Exact LM damping/iteration limits, convergence thresholds.
- One-Euro vs EMA, filter constants.
- Exact saturation heuristic on iOS.
- Slider ranges after device testing; calibration dot layout if range is
  smaller than expected.
- Visual details of screens.

## Later (product stage, not now)

Pen-up/down from solved z; larger area (multiple magnets, or stronger magnet
with saturation handling); persistence and export; motion detection that
warns when the phone moves (accelerometer); a printable calibration sheet;
handling a tilted magnet (fitting the moment direction).
