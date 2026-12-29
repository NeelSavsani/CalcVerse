import 'dart:math';

enum MatrixOperation {
  add('Addition (A + B)', true),
  subtract('Subtraction (A − B)', true),
  multiply('Matrix Multiplication (A × B)', true),
  transpose('Transpose (Aᵀ)', false),
  adjoint('Adjoint (adj(A))', false),
  inverse('Inverse (A⁻¹)', false),
  determinant('Determinant (det(A))', false);

  final String label;
  final bool needsMatrixB;
  const MatrixOperation(this.label, this.needsMatrixB);

  static MatrixOperation fromName(String? name) {
    return MatrixOperation.values.firstWhere(
      (op) => op.name == name,
      orElse: () => MatrixOperation.add,
    );
  }
}

typedef Matrix = List<List<double>>;

String formatMatrixNumber(double value, {int maxDecimals = 4}) {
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

Matrix addMatrices(Matrix a, Matrix b) {
  final int rows = a.length;
  final int cols = a.first.length;
  return List.generate(
    rows,
    (r) => List.generate(cols, (c) => a[r][c] + b[r][c]),
  );
}

Matrix subtractMatrices(Matrix a, Matrix b) {
  final int rows = a.length;
  final int cols = a.first.length;
  return List.generate(
    rows,
    (r) => List.generate(cols, (c) => a[r][c] - b[r][c]),
  );
}

Matrix multiplyMatrices(Matrix a, Matrix b) {
  final int rowsA = a.length;
  final int colsA = a.first.length;
  final int colsB = b.first.length;
  return List.generate(
    rowsA,
    (r) => List.generate(colsB, (c) {
      double sum = 0;
      for (int k = 0; k < colsA; k++) {
        sum += a[r][k] * b[k][c];
      }
      return sum.abs() < 1e-9 ? 0.0 : sum;
    }),
  );
}

Matrix transposeMatrix(Matrix a) {
  final int rows = a.length;
  final int cols = a.first.length;
  return List.generate(
    cols,
    (c) => List.generate(rows, (r) => a[r][c]),
  );
}

double matrixDeterminant(Matrix a) {
  final int n = a.length;
  if (n == 1) {
    return a[0][0];
  }
  if (n == 2) {
    final double d = a[0][0] * a[1][1] - a[0][1] * a[1][0];
    return d.abs() < 1e-9 ? 0.0 : d;
  }

  final Matrix m = a.map((row) => List<double>.from(row)).toList();
  double det = 1.0;

  for (int col = 0; col < n; col++) {
    int pivotRow = col;
    double maxVal = m[col][col].abs();
    for (int r = col + 1; r < n; r++) {
      final double v = m[r][col].abs();
      if (v > maxVal) {
        maxVal = v;
        pivotRow = r;
      }
    }

    if (maxVal < 1e-12) {
      return 0.0;
    }

    if (pivotRow != col) {
      final List<double> temp = m[col];
      m[col] = m[pivotRow];
      m[pivotRow] = temp;
      det = -det;
    }

    final double pivot = m[col][col];
    det *= pivot;

    for (int r = col + 1; r < n; r++) {
      final double factor = m[r][col] / pivot;
      for (int c = col; c < n; c++) {
        m[r][c] -= factor * m[col][c];
      }
    }
  }

  return det.abs() < 1e-9 ? 0.0 : det;
}

Matrix _minorMatrix(Matrix a, int skipRow, int skipCol) {
  final Matrix minor = [];
  for (int r = 0; r < a.length; r++) {
    if (r == skipRow) continue;
    final List<double> row = [];
    for (int c = 0; c < a[r].length; c++) {
      if (c == skipCol) continue;
      row.add(a[r][c]);
    }
    minor.add(row);
  }
  return minor;
}

Matrix adjointMatrix(Matrix a) {
  final int n = a.length;
  if (n == 1) {
    return [
      [1.0],
    ];
  }
  final Matrix cofactors = List.generate(
    n,
    (r) => List.generate(n, (c) {
      final double sign = pow(-1, r + c).toDouble();
      final double d = matrixDeterminant(_minorMatrix(a, r, c));
      final double val = sign * d;
      return val.abs() < 1e-9 ? 0.0 : val;
    }),
  );
  return transposeMatrix(cofactors);
}

Matrix? inverseMatrix(Matrix a) {
  final double det = matrixDeterminant(a);
  if (det.abs() < 1e-10) {
    return null;
  }
  final Matrix adj = adjointMatrix(a);
  return adj
      .map(
        (row) => row
            .map((v) => (v / det).abs() < 1e-9 ? 0.0 : v / det)
            .toList(),
      )
      .toList();
}
