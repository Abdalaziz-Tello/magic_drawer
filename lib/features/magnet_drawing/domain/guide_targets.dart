import 'dart:math' as math;

import 'vec3.dart';

/// A known shape printed on the guide sheet, in cm in the table frame
/// (same frame as [calibrationDots]), for the user to trace.
final class GuideTarget {
  const GuideTarget({
    required this.id,
    required this.label,
    required this.polylines,
  });

  /// Stable id written to session logs; never rename.
  final String id;
  final String label;
  final List<List<Vec3>> polylines;
}

List<Vec3> _circle(Vec3 c, double r, int segments) => [
  for (var i = 0; i <= segments; i++)
    Vec3(
      c.x + r * math.cos(2 * math.pi * i / segments),
      c.y + r * math.sin(2 * math.pi * i / segments),
      0,
    ),
];

/// Shapes on the printed guide sheet (`tool/generate_guide_sheet.dart`).
final List<GuideTarget> guideTargets = [
  const GuideTarget(
    id: 'hline',
    label: 'Horizontal line',
    polylines: [
      [Vec3(3, 4, 0), Vec3(9, 4, 0)],
    ],
  ),
  const GuideTarget(
    id: 'vline',
    label: 'Vertical line',
    polylines: [
      [Vec3(6, 2, 0), Vec3(6, 10, 0)],
    ],
  ),
  const GuideTarget(
    id: 'square',
    label: 'Square',
    polylines: [
      [
        Vec3(3.5, 3.5, 0),
        Vec3(8.5, 3.5, 0),
        Vec3(8.5, 8.5, 0),
        Vec3(3.5, 8.5, 0),
        Vec3(3.5, 3.5, 0),
      ],
    ],
  ),
  GuideTarget(
    id: 'circle',
    label: 'Circle',
    polylines: [_circle(const Vec3(6, 6, 0), 2.5, 72)],
  ),
  const GuideTarget(
    id: 'zigzag',
    label: 'Zigzag',
    polylines: [
      [Vec3(3, 3, 0), Vec3(5, 9, 0), Vec3(7, 3, 0), Vec3(9, 9, 0)],
    ],
  ),
];

double _distXY(Vec3 a, Vec3 b) =>
    math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

double _segmentDistXY(Vec3 p, Vec3 a, Vec3 b) {
  final dx = b.x - a.x;
  final dy = b.y - a.y;
  final len2 = dx * dx + dy * dy;
  if (len2 == 0) return _distXY(p, a);
  final u = (((p.x - a.x) * dx + (p.y - a.y) * dy) / len2).clamp(0.0, 1.0);
  return _distXY(p, Vec3(a.x + u * dx, a.y + u * dy, 0));
}

double _distToPolylines(Vec3 p, List<List<Vec3>> lines) {
  var best = double.infinity;
  for (final line in lines) {
    if (line.length == 1) best = math.min(best, _distXY(p, line.first));
    for (var i = 0; i + 1 < line.length; i++) {
      best = math.min(best, _segmentDistXY(p, line[i], line[i + 1]));
    }
  }
  return best;
}

/// Points every [spacingCm] along [lines].
List<Vec3> resamplePolylines(List<List<Vec3>> lines, double spacingCm) {
  final out = <Vec3>[];
  for (final line in lines) {
    if (line.isEmpty) continue;
    out.add(line.first);
    for (var i = 0; i + 1 < line.length; i++) {
      final a = line[i];
      final b = line[i + 1];
      final n = math.max(1, (_distXY(a, b) / spacingCm).ceil());
      for (var k = 1; k <= n; k++) {
        out.add(a + (b - a) * (k / n));
      }
    }
  }
  return out;
}

/// Symmetric mean (chamfer) distance in cm between what was drawn and the
/// target, in the x–y plane: the mean of drawn→target and target→drawn
/// distances, so both stray ink and missing parts count. Null if nothing
/// was drawn.
double? traceErrorCm(List<List<Vec3>> drawn, GuideTarget target) {
  final ink = [for (final s in drawn) ...s];
  if (ink.isEmpty) return null;
  final inkLines = [
    for (final s in drawn)
      if (s.isNotEmpty) s,
  ];

  var forward = 0.0;
  for (final p in ink) {
    forward += _distToPolylines(p, target.polylines);
  }
  final samples = resamplePolylines(target.polylines, 0.2);
  var backward = 0.0;
  for (final q in samples) {
    backward += _distToPolylines(q, inkLines);
  }
  return (forward / ink.length + backward / samples.length) / 2;
}
