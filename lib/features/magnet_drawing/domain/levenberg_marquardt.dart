import 'dart:math' as math;

/// Result of [levenbergMarquardt].
final class LmResult {
  const LmResult({
    required this.params,
    required this.rms,
    required this.iterations,
    required this.converged,
  });

  final List<double> params;

  /// `sqrt(mean(residual²))` at [params].
  final double rms;
  final int iterations;
  final bool converged;
}

/// Bounded Levenberg–Marquardt least squares for small problems (≤ ~6
/// params). Uses a central-difference Jacobian and clamps to bounds after
/// each step.
LmResult levenbergMarquardt({
  required List<double> Function(List<double>) residuals,
  required List<double> initial,
  List<double>? lower,
  List<double>? upper,
  int maxIterations = 50,
}) {
  final n = initial.length;
  List<double> clamp(List<double> p) => [
    for (var i = 0; i < n; i++)
      p[i].clamp(
        lower?[i] ?? double.negativeInfinity,
        upper?[i] ?? double.infinity,
      ),
  ];

  double cost(List<double> r) => r.fold(0.0, (s, v) => s + v * v);

  var p = clamp(initial);
  var r = residuals(p);
  var c = cost(r);
  var lambda = 1e-3;
  var converged = false;
  var iter = 0;

  for (; iter < maxIterations && !converged; iter++) {
    final m = r.length;
    // Jacobian (m × n), central differences.
    final jac = List.generate(m, (_) => List<double>.filled(n, 0));
    for (var j = 0; j < n; j++) {
      final h = 1e-4 * math.max(1.0, p[j].abs());
      final pp = [...p]..[j] = p[j] + h;
      final pm = [...p]..[j] = p[j] - h;
      final rp = residuals(pp);
      final rm = residuals(pm);
      for (var i = 0; i < m; i++) {
        jac[i][j] = (rp[i] - rm[i]) / (2 * h);
      }
    }
    // JᵀJ and Jᵀr.
    final jtj = List.generate(n, (_) => List<double>.filled(n, 0));
    final jtr = List<double>.filled(n, 0);
    for (var i = 0; i < m; i++) {
      for (var a = 0; a < n; a++) {
        jtr[a] += jac[i][a] * r[i];
        for (var b = 0; b < n; b++) {
          jtj[a][b] += jac[i][a] * jac[i][b];
        }
      }
    }

    var improved = false;
    for (var attempt = 0; attempt < 10 && !improved; attempt++) {
      final a = [
        for (var x = 0; x < n; x++)
          [
            for (var y = 0; y < n; y++)
              jtj[x][y] + (x == y ? lambda * (jtj[x][x] + 1e-12) : 0),
          ],
      ];
      final delta = _solve(a, [for (final v in jtr) -v]);
      if (delta == null) {
        lambda *= 10;
        continue;
      }
      final candidate = clamp([for (var i = 0; i < n; i++) p[i] + delta[i]]);
      final rc = residuals(candidate);
      final cc = cost(rc);
      if (cc.isFinite && cc < c) {
        final stepSize = math.sqrt(
          [for (var i = 0; i < n; i++) math.pow(candidate[i] - p[i], 2)]
              .fold(0.0, (s, v) => s + v),
        );
        converged = (c - cc) <= 1e-12 * (1 + c) || stepSize < 1e-10;
        p = candidate;
        r = rc;
        c = cc;
        lambda = math.max(lambda / 10, 1e-12);
        improved = true;
      } else {
        lambda *= 10;
      }
    }
    if (!improved) {
      converged = true; // No downhill step left at any damping.
    }
  }

  return LmResult(
    params: p,
    rms: r.isEmpty ? 0 : math.sqrt(c / r.length),
    iterations: iter,
    converged: converged,
  );
}

/// Gaussian elimination with partial pivoting; null when singular.
List<double>? _solve(List<List<double>> a, List<double> b) {
  final n = b.length;
  final m = [
    for (var i = 0; i < n; i++) [...a[i], b[i]],
  ];
  for (var col = 0; col < n; col++) {
    var pivot = col;
    for (var row = col + 1; row < n; row++) {
      if (m[row][col].abs() > m[pivot][col].abs()) pivot = row;
    }
    if (m[pivot][col].abs() < 1e-300) return null;
    final tmp = m[col];
    m[col] = m[pivot];
    m[pivot] = tmp;
    for (var row = col + 1; row < n; row++) {
      final f = m[row][col] / m[col][col];
      for (var k = col; k <= n; k++) {
        m[row][k] -= f * m[col][k];
      }
    }
  }
  final x = List<double>.filled(n, 0);
  for (var row = n - 1; row >= 0; row--) {
    var s = m[row][n];
    for (var k = row + 1; k < n; k++) {
      s -= m[row][k] * x[k];
    }
    x[row] = s / m[row][row];
  }
  return x.every((v) => v.isFinite) ? x : null;
}
