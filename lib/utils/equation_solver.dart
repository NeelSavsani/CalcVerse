import 'dart:math';

enum LinearStatus { unique, infinite, none }

class LinearSolution {
  final LinearStatus status;
  final List<double> values;

  const LinearSolution({
    required this.status,
    required this.values,
  });

  String get badgeLabel => switch (status) {
        LinearStatus.unique => 'Unique Solution',
        LinearStatus.infinite => 'Infinite Solutions',
        LinearStatus.none => 'No Solution',
      };
}

class ComplexNumber {
  final double real;
  final double imag;

  const ComplexNumber(this.real, this.imag);

  ComplexNumber operator +(ComplexNumber other) =>
      ComplexNumber(real + other.real, imag + other.imag);

  ComplexNumber operator -(ComplexNumber other) =>
      ComplexNumber(real - other.real, imag - other.imag);

  ComplexNumber operator *(ComplexNumber other) => ComplexNumber(
        real * other.real - imag * other.imag,
        real * other.imag + imag * other.real,
      );

  ComplexNumber operator /(ComplexNumber other) {
    final double denom = other.real * other.real + other.imag * other.imag;
    if (denom == 0) {
      return const ComplexNumber(0, 0);
    }
    return ComplexNumber(
      (real * other.real + imag * other.imag) / denom,
      (imag * other.real - real * other.imag) / denom,
    );
  }

  double get magnitude => sqrt(real * real + imag * imag);
  bool get isReal => imag.abs() < 1e-6;
}

class PolynomialSolution {
  final String badgeLabel;
  final List<ComplexNumber> roots;
  final bool hasComplex;

  const PolynomialSolution({
    required this.badgeLabel,
    required this.roots,
    required this.hasComplex,
  });
}

String formatEquationNumber(double value, {int maxDecimals = 4}) {
  if (!value.isFinite) {
    return 'Undefined';
  }
  final double cleaned = value.abs() < 1e-9 ? 0.0 : value;
  if (cleaned == 0) {
    return '0';
  }
  if ((cleaned - cleaned.roundToDouble()).abs() < 1e-8 &&
      cleaned.abs() < 1e12) {
    return cleaned.round().toString();
  }
  final String fixed = cleaned.toStringAsFixed(maxDecimals);
  return fixed
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

String formatComplexRoot(ComplexNumber root) {
  if (root.isReal) {
    return formatEquationNumber(root.real);
  }
  final double r = root.real.abs() < 1e-7 ? 0.0 : root.real;
  final double i = root.imag.abs();
  final String imagPart =
      (i - 1.0).abs() < 1e-7 ? 'i' : '${formatEquationNumber(i)}i';
  if (r == 0.0) {
    return root.imag < 0 ? '-$imagPart' : imagPart;
  }
  final String sign = root.imag < 0 ? ' − ' : ' + ';
  return '${formatEquationNumber(r)}$sign$imagPart';
}

/// Solves an n x n linear system A * x = b using Gaussian elimination
/// with partial pivoting.
LinearSolution solveLinearSystem(List<List<double>> augmented) {
  final int n = augmented.length;
  final List<List<double>> m =
      augmented.map((row) => List<double>.from(row)).toList();

  const double eps = 1e-10;
  int pivotRow = 0;

  for (int col = 0; col < n && pivotRow < n; col++) {
    int maxRow = pivotRow;
    double maxVal = m[pivotRow][col].abs();
    for (int r = pivotRow + 1; r < n; r++) {
      final double v = m[r][col].abs();
      if (v > maxVal) {
        maxVal = v;
        maxRow = r;
      }
    }

    if (maxVal < eps) {
      continue;
    }

    if (maxRow != pivotRow) {
      final List<double> temp = m[pivotRow];
      m[pivotRow] = m[maxRow];
      m[maxRow] = temp;
    }

    final double pivot = m[pivotRow][col];
    for (int c = col; c <= n; c++) {
      m[pivotRow][c] /= pivot;
    }

    for (int r = 0; r < n; r++) {
      if (r == pivotRow) continue;
      final double factor = m[r][col];
      if (factor.abs() < eps) continue;
      for (int c = col; c <= n; c++) {
        m[r][c] -= factor * m[pivotRow][c];
      }
    }

    pivotRow++;
  }

  for (int r = 0; r < n; r++) {
    bool allZeroCoeffs = true;
    for (int c = 0; c < n; c++) {
      if (m[r][c].abs() >= eps) {
        allZeroCoeffs = false;
        break;
      }
    }
    if (allZeroCoeffs && m[r][n].abs() >= eps) {
      return const LinearSolution(status: LinearStatus.none, values: []);
    }
  }

  if (pivotRow < n) {
    return const LinearSolution(status: LinearStatus.infinite, values: []);
  }

  final List<double> solution = List<double>.generate(
    n,
    (i) => m[i][n].abs() < 1e-9 ? 0.0 : m[i][n],
  );
  return LinearSolution(status: LinearStatus.unique, values: solution);
}

ComplexNumber _evalPoly(List<double> normCoeffs, ComplexNumber z) {
  ComplexNumber acc = ComplexNumber(normCoeffs[0], 0);
  for (int i = 1; i < normCoeffs.length; i++) {
    acc = acc * z + ComplexNumber(normCoeffs[i], 0);
  }
  return acc;
}

/// Solves a polynomial equation a_0 x^d + a_1 x^{d-1} + ... + a_d = 0
/// where [coeffs] has leading coefficient first.
PolynomialSolution? solvePolynomial(List<double> coeffs) {
  int start = 0;
  while (start < coeffs.length && coeffs[start].abs() < 1e-12) {
    start++;
  }
  final int degree = coeffs.length - start - 1;
  if (degree <= 0) {
    return null;
  }

  final double lead = coeffs[start];
  final List<double> norm =
      coeffs.sublist(start).map((c) => c / lead).toList();

  if (degree == 1) {
    final double x = -norm[1];
    return PolynomialSolution(
      badgeLabel: 'Linear Root',
      roots: [ComplexNumber(x, 0)],
      hasComplex: false,
    );
  }

  if (degree == 2) {
    final double b = norm[1];
    final double c = norm[2];
    final double disc = b * b - 4 * c;
    if (disc.abs() < 1e-10) {
      final double r = -b / 2;
      return PolynomialSolution(
        badgeLabel: 'Repeated Root',
        roots: [ComplexNumber(r, 0), ComplexNumber(r, 0)],
        hasComplex: false,
      );
    }
    if (disc > 0) {
      final double s = sqrt(disc);
      return PolynomialSolution(
        badgeLabel: 'Real Roots',
        roots: [
          ComplexNumber((-b + s) / 2, 0),
          ComplexNumber((-b - s) / 2, 0),
        ],
        hasComplex: false,
      );
    }
    final double real = -b / 2;
    final double imag = sqrt(-disc) / 2;
    return PolynomialSolution(
      badgeLabel: 'Complex Roots',
      roots: [
        ComplexNumber(real, imag),
        ComplexNumber(real, -imag),
      ],
      hasComplex: true,
    );
  }

  // Degree 3 and 4: Durand-Kerner (Weierstrass) complex root finder
  double maxCoeff = 0;
  for (int i = 1; i < norm.length; i++) {
    maxCoeff = max(maxCoeff, norm[i].abs());
  }
  final double radius = 1.0 + maxCoeff;
  final List<ComplexNumber> roots = List<ComplexNumber>.generate(degree, (k) {
    final double angle = 2 * pi * k / degree + 0.123456;
    return ComplexNumber(radius * cos(angle), radius * sin(angle));
  });

  for (int iter = 0; iter < 1500; iter++) {
    double maxDelta = 0;
    for (int i = 0; i < degree; i++) {
      ComplexNumber denom = const ComplexNumber(1, 0);
      for (int j = 0; j < degree; j++) {
        if (i == j) continue;
        final ComplexNumber diff = roots[i] - roots[j];
        if (diff.magnitude < 1e-15) {
          denom = denom * const ComplexNumber(1e-15, 0);
        } else {
          denom = denom * diff;
        }
      }
      final ComplexNumber delta = _evalPoly(norm, roots[i]) / denom;
      roots[i] = roots[i] - delta;
      maxDelta = max(maxDelta, delta.magnitude);
    }
    if (maxDelta < 1e-12) {
      break;
    }
  }

  final List<ComplexNumber> cleaned = roots.map((r) {
    if (r.imag.abs() < 1e-5) {
      return ComplexNumber(r.real.abs() < 1e-9 ? 0.0 : r.real, 0);
    }
    return ComplexNumber(r.real.abs() < 1e-9 ? 0.0 : r.real, r.imag);
  }).toList();

  cleaned.sort((a, b) {
    if (a.isReal && !b.isReal) return -1;
    if (!a.isReal && b.isReal) return 1;
    final int cmpReal = b.real.compareTo(a.real);
    if (cmpReal != 0) return cmpReal;
    return b.imag.compareTo(a.imag);
  });

  final bool hasComplex = cleaned.any((r) => !r.isReal);
  bool hasRepeated = false;
  for (int i = 0; i < cleaned.length; i++) {
    for (int j = i + 1; j < cleaned.length; j++) {
      if ((cleaned[i] - cleaned[j]).magnitude < 1e-4) {
        hasRepeated = true;
      }
    }
  }

  final String badge = hasComplex
      ? 'Complex Roots'
      : hasRepeated
          ? 'Repeated Roots'
          : 'Real Roots';

  return PolynomialSolution(
    badgeLabel: badge,
    roots: cleaned,
    hasComplex: hasComplex,
  );
}
