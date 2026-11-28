# Sensor Visualizer

A small Flutter app that draws from the phone's own motion. A cursor starts at the centre of the screen, every sensor reading nudges it, and the trail it leaves behind is the drawing. Three sensors, three pages, one canvas.

## How it works

Each page subscribes to one `sensors_plus` stream and turns every event into a point:

```dart
final newPosition = _currentPosition + Offset(event.x * 0.5, event.y * 0.5);
```

The position is clamped to the screen with a 20px margin, appended to the point list, and the whole list is repainted as one stroked `Path` with a glowing cursor at the head. Listening starts and stops on demand, so you can frame a drawing instead of recording everything.

| Page | Stream | What the motion feels like |
| --- | --- | --- |
| Accelerometer | `accelerometerEvents` | tilt — gravity pulls the cursor downhill |
| Gyroscope | `gyroscopeEvents` | rotation — twisting the device steers it |
| Magnetometer | `magnetometerEvents` | heading — the cursor answers to where the phone points |

Before a page subscribes, `SensorChecker` asks whether that sensor exists on this device, so an unsupported sensor says so instead of showing a blank canvas.

## Run it

```bash
flutter pub get
flutter run
```

Use a real device. Emulators report no motion, so there is nothing to draw.

## Layout

```
lib/
  main.dart                   app shell and drawer navigation
  pages/
    accelerometer_page.dart
    gyroscope_page.dart
    magnetometer_page.dart
  painters/
    sketch_painter.dart       the canvas — path plus cursor
  utils/
    sensor_checker.dart       sensor availability
```

Built with Flutter and [sensors_plus](https://pub.dev/packages/sensors_plus).
