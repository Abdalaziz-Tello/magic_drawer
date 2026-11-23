import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sketch/features/magnet_drawing/domain/one_euro_filter.dart';

import '../support/synthetic.dart';

void main() {
  test('one-euro passes constant', () {
    final f = OneEuroFilter(minCutoffHz: 1);
    late double out;
    for (var i = 0; i < 100; i++) {
      out = f.filter(5, Duration(milliseconds: 10 * i));
    }
    expect(out, closeTo(5, 1e-9));
  });

  test('one-euro smooths noise', () {
    final f = OneEuroFilter(minCutoffHz: 1);
    final rng = math.Random(42);
    var sumIn = 0.0, sumOut = 0.0;
    for (var i = 0; i < 500; i++) {
      final v = gaussian(rng);
      final o = f.filter(v, Duration(milliseconds: 10 * i));
      if (i > 100) {
        sumIn += v * v;
        sumOut += o * o;
      }
    }
    expect(math.sqrt(sumOut), lessThan(math.sqrt(sumIn) * 0.5));
  });

  test('smoothing maps to cutoff range', () {
    expect(smoothingToMinCutoffHz(0), closeTo(5, 1e-9));
    expect(smoothingToMinCutoffHz(1), closeTo(0.3, 1e-9));
  });
}
