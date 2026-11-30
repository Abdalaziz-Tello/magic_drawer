# Magnet session log format (schema 1)

Every Magnet Draw session writes one file,
`<documents>/magnet_sessions/<sessionId>.jsonl`, with one JSON object per
line. Export the files from the **Recorded Sessions** screen.

- `sessionId` looks like `20261130T101530Z-3fa2` (UTC start time, random suffix), so file names sort by time.
- Units: field in µT, positions in cm (table frame, origin = the phone's bottom-right corner, x to the right, y up along the phone), `t` in µs.
- `t` is the **sensor** timestamp, on the same clock as the samples. On iOS that is wall-clock epoch time. On Android it is time since boot. Use differences, not absolute values.
- Numbers are rounded to 3 decimals. Non-finite values become `null`.
- The header is always the first line. Everything else is in time order, except `device`, which arrives asynchronously.

## Events

| `type` | Fields | When |
|---|---|---|
| `header` | `schema`, `sessionId`, `startedAt` (ISO UTC), `units`, `source {label, maxRangeUt, saturationUt}`, `calibrationDots [[x,y,z]…]`, `settings` | Once, once the sensor is known |
| `device` | `info {platform, model, osVersion, …}` | Once, shortly after the header |
| `phase` | `t`, `phase` (`setup`, `baseline`, `calibrating`, `calibrationFailed`, `drawing`) | On each phase change |
| `s` | `t`, `b [x,y,z]` raw field; while drawing also `st` (status), `p [x,y,z]` filtered position, `r` solver residual µT | Every sample during baseline, calibration and drawing |
| `baseline` | `t`, `field [x,y,z]` | When the Earth-field baseline is captured |
| `dot` | `t`, `index`, `field [x,y,z]` (baseline removed) | When a calibration dot is captured |
| `calibration` | `t`, `fields`, `k`, `sensor [x,y,z]`, `rmsUt`, `accepted` | After all dots |
| `settings` | `t`, `noiseFloorUt`, `smoothing`, `scalePxPerCm`, `maxFitErrorUt` | When the Tune sliders change |
| `clear` | `t` | Canvas cleared (also at the start of each trial) |
| `trialStart` | `t`, `target` | The user picked a shape to trace |
| `trialEnd` | `t`, `target`, `completed`, `errorCm` | Done (`completed: true`) or cancelled |

## Ground truth from guided trials

Between a `trialStart` and its `trialEnd`, the pen was tracing the target with
that id. The target's exact coordinates are in
`lib/features/magnet_drawing/domain/guide_targets.dart` and printed 1:1 on
`docs/guide_sheet.svg`. To regenerate the sheet after changing the targets or
the dots, run `dart run tool/generate_guide_sheet.dart`.

`errorCm` is the symmetric mean (chamfer) distance between the drawn ink and
the target. It penalises both stray ink and missing parts of the shape.

Raw samples (`b`) plus the baseline and calibration are enough to re-run the
whole pipeline offline with different settings or a learned correction.

## Changing the format

Add fields freely. Readers must ignore unknown keys. If you rename or remove
a field, or change its meaning, bump `SessionRecorder.schemaVersion`.
