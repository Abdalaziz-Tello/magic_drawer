// Generates docs/guide_sheet.svg: a 1:1 A4 sheet with the calibration dots
// and every guided-trace target, from the same constants the app uses.
//
//   dart run tool/generate_guide_sheet.dart
import 'dart:io';

import 'package:magic_sketch/features/magnet_drawing/domain/calibration_layout.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/guide_targets.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/vec3.dart';

const _pageWmm = 210.0;
const _pageHmm = 297.0;
const _colors = ['#d62728', '#1f77b4', '#2ca02c', '#9467bd', '#ff7f0e'];

/// Table frame (cm, origin = paper's bottom-left corner, y up) → SVG mm.
String _pt(Vec3 p) =>
    '${(p.x * 10).toStringAsFixed(2)},${(_pageHmm - p.y * 10).toStringAsFixed(2)}';

String _text(
  double xMm,
  double yMm,
  String s, {
  double size = 4,
  String fill = '#000',
}) =>
    '<text x="$xMm" y="$yMm" font-family="Helvetica, Arial, sans-serif" '
    'font-size="$size" fill="$fill">$s</text>';

void main() {
  final out = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<svg xmlns="http://www.w3.org/2000/svg" '
      'width="${_pageWmm}mm" height="${_pageHmm}mm" '
      'viewBox="0 0 $_pageWmm $_pageHmm">',
    )
    ..writeln('<rect width="$_pageWmm" height="$_pageHmm" fill="#fff"/>');

  // Instructions.
  var y = 15.0;
  for (final line in [
    'Magic Sketch - guide sheet (generated; do not edit by hand)',
    'Print at 100% / actual size, NOT "fit to page". The bar below must be exactly 10 cm.',
    "Put the paper's LEFT edge against the phone's right edge (book edge), bottom edges level.",
    'Calibrate on the numbered dots, then in the app tap Trace, pick a shape and trace it here.',
  ]) {
    out.writeln(_text(10, y, line, size: y == 15 ? 5 : 3.6));
    y += 7;
  }

  // 10 cm scale bar with cm ticks.
  const barY = 55.0;
  out.writeln(
    '<line x1="20" y1="$barY" x2="120" y2="$barY" '
    'stroke="#000" stroke-width="0.5"/>',
  );
  for (var i = 0; i <= 10; i++) {
    final x = 20 + i * 10;
    out.writeln(
      '<line x1="$x" y1="${barY - (i % 5 == 0 ? 4 : 2)}" '
      'x2="$x" y2="$barY" stroke="#000" stroke-width="0.4"/>',
    );
  }
  out.writeln(_text(124, barY + 1.5, '10 cm'));

  // Origin corner marker (phone's bottom-right corner).
  out
    ..writeln(
      '<path d="M 0.5,${_pageHmm - 15} L 0.5,${_pageHmm - 0.5} '
      'L 15,${_pageHmm - 0.5}" fill="none" stroke="#000" stroke-width="0.8"/>',
    )
    ..writeln(_text(3, _pageHmm - 10, 'origin (0,0) =', size: 2.8))
    ..writeln(_text(3, _pageHmm - 6, 'phone corner', size: 2.8));

  // Targets, each in its own colour, with a legend.
  for (var i = 0; i < guideTargets.length; i++) {
    final t = guideTargets[i];
    final c = _colors[i % _colors.length];
    for (final line in t.polylines) {
      out.writeln(
        '<polyline points="${line.map(_pt).join(' ')}" fill="none" '
        'stroke="$c" stroke-width="0.6" stroke-linejoin="round" '
        'stroke-linecap="round" opacity="0.8"/>',
      );
    }
    out.writeln(_text(150, 80.0 + i * 7, '— ${t.label}', size: 4, fill: c));
  }

  // Calibration dots last so they sit on top.
  for (var i = 0; i < calibrationDots.length; i++) {
    final d = calibrationDots[i];
    final xy = _pt(d).split(',');
    out
      ..writeln('<circle cx="${xy[0]}" cy="${xy[1]}" r="1.5" fill="#000"/>')
      ..writeln(
        _text(
          double.parse(xy[0]) + 2.5,
          double.parse(xy[1]) - 2.5,
          '${i + 1}',
          size: 4.5,
        ),
      );
  }

  out.writeln('</svg>');
  final file = File('docs/guide_sheet.svg')..writeAsStringSync(out.toString());
  stdout.writeln('Wrote ${file.path}');
}
