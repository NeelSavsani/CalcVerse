import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../utils/matrix_math.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';

class MatrixScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const MatrixScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<MatrixScreen> createState() => _MatrixScreenState();
}

class _MatrixScreenState extends State<MatrixScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  static const List<int> _sizes = [1, 2, 3, 4, 5];

  MatrixOperation selectedOp = MatrixOperation.add;
  int rowsA = 2;
  int colsA = 2;
  int rowsB = 2;
  int colsB = 2;

  bool _isOpMenuOpen = false;
  bool _didRestoreHistory = false;

  late List<List<TextEditingController>> _controllersA;
  late List<List<TextEditingController>> _controllersB;

  Matrix? _resultMatrix;
  double? _resultScalar;
  String? _scalarLabel;
  double? _inverseDet;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controllersA = _buildControllers(rowsA, colsA);
    _controllersB = _buildControllers(rowsB, colsB);
  }

  List<List<TextEditingController>> _buildControllers(
    int rows,
    int cols, {
    List<List<String>>? previous,
  }) {
    return List.generate(
      rows,
      (r) => List.generate(
        cols,
        (c) => TextEditingController(
          text: (previous != null &&
                  r < previous.length &&
                  c < previous[r].length)
              ? previous[r][c]
              : '',
        ),
      ),
    );
  }

  void _disposeControllers(List<List<TextEditingController>> grid) {
    for (final row in grid) {
      for (final c in row) {
        c.dispose();
      }
    }
  }

  void _resizeMatrixA(int newRows, int newCols) {
    final List<List<String>> prev =
        _controllersA.map((r) => r.map((c) => c.text).toList()).toList();
    _disposeControllers(_controllersA);
    rowsA = newRows;
    colsA = newCols;
    _controllersA = _buildControllers(rowsA, colsA, previous: prev);
    _clearResult();
  }

  void _resizeMatrixB(int newRows, int newCols) {
    final List<List<String>> prev =
        _controllersB.map((r) => r.map((c) => c.text).toList()).toList();
    _disposeControllers(_controllersB);
    rowsB = newRows;
    colsB = newCols;
    _controllersB = _buildControllers(rowsB, colsB, previous: prev);
    _clearResult();
  }

  void _clearResult() {
    _resultMatrix = null;
    _resultScalar = null;
    _scalarLabel = null;
    _inverseDet = null;
    _errorMessage = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didRestoreHistory) {
      return;
    }
    _didRestoreHistory = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is HistoryItem && args.mode == HistoryMode.matrix) {
      _restoreFromHistory(args);
    }
  }

  void _restoreFromHistory(HistoryItem item) {
    final Map<String, dynamic> inputs = item.inputs;
    selectedOp = MatrixOperation.fromName(inputs['op'] as String?);
    final int rA = ((inputs['rowsA'] as num?)?.toInt() ?? 2).clamp(1, 5);
    final int cA = ((inputs['colsA'] as num?)?.toInt() ?? 2).clamp(1, 5);
    final int rB = ((inputs['rowsB'] as num?)?.toInt() ?? 2).clamp(1, 5);
    final int cB = ((inputs['colsB'] as num?)?.toInt() ?? 2).clamp(1, 5);

    _disposeControllers(_controllersA);
    _disposeControllers(_controllersB);
    rowsA = rA;
    colsA = cA;
    rowsB = rB;
    colsB = cB;
    _controllersA = _buildControllers(rowsA, colsA);
    _controllersB = _buildControllers(rowsB, colsB);

    final Object? matA = inputs['matrixA'];
    if (matA is List) {
      for (int r = 0; r < rowsA && r < matA.length; r++) {
        final Object? row = matA[r];
        if (row is List) {
          for (int c = 0; c < colsA && c < row.length; c++) {
            _controllersA[r][c].text = row[c]?.toString() ?? '';
          }
        }
      }
    }

    final Object? matB = inputs['matrixB'];
    if (matB is List) {
      for (int r = 0; r < rowsB && r < matB.length; r++) {
        final Object? row = matB[r];
        if (row is List) {
          for (int c = 0; c < colsB && c < row.length; c++) {
            _controllersB[r][c].text = row[c]?.toString() ?? '';
          }
        }
      }
    }

    _executeCalculation(saveToHistory: false);
  }

  @override
  void dispose() {
    _disposeControllers(_controllersA);
    _disposeControllers(_controllersB);
    super.dispose();
  }

  Matrix? _parseMatrix(List<List<TextEditingController>> grid) {
    final Matrix result = [];
    for (final rowCtrls in grid) {
      final List<double> row = [];
      for (final ctrl in rowCtrls) {
        final double? val = double.tryParse(ctrl.text.trim());
        if (val == null || !val.isFinite) {
          return null;
        }
        row.add(val);
      }
      result.add(row);
    }
    return result;
  }

  ({bool valid, String message}) _checkCompatibility() {
    switch (selectedOp) {
      case MatrixOperation.add:
        final bool ok = rowsA == rowsB && colsA == colsB;
        return (
          valid: ok,
          message: ok
              ? 'A ($rowsA×$colsA) + B ($rowsB×$colsB) = Valid ($rowsA×$colsA)'
              : 'Incompatible: A and B must have the same dimensions.',
        );
      case MatrixOperation.subtract:
        final bool ok = rowsA == rowsB && colsA == colsB;
        return (
          valid: ok,
          message: ok
              ? 'A ($rowsA×$colsA) − B ($rowsB×$colsB) = Valid ($rowsA×$colsA)'
              : 'Incompatible: A and B must have the same dimensions.',
        );
      case MatrixOperation.multiply:
        final bool ok = colsA == rowsB;
        return (
          valid: ok,
          message: ok
              ? 'Dimensions compatible • A ($rowsA×$colsA) × B ($rowsB×$colsB) = ($rowsA×$colsB)'
              : 'Incompatible: Cols of A ($colsA) must equal Rows of B ($rowsB).',
        );
      case MatrixOperation.transpose:
        return (
          valid: true,
          message: 'Preview: ($rowsA × $colsA) → ($colsA × $rowsA)',
        );
      case MatrixOperation.adjoint:
      case MatrixOperation.determinant:
        final bool ok = rowsA == colsA;
        return (
          valid: ok,
          message: ok
              ? 'Square matrix ($rowsA × $colsA) = Valid'
              : 'Requires a square matrix (Rows = Cols).',
        );
      case MatrixOperation.inverse:
        final bool ok = rowsA == colsA;
        if (!ok) {
          return (
            valid: false,
            message: 'Requires a square matrix (Rows = Cols).',
          );
        }
        if (_inverseDet != null) {
          final String detStr = formatMatrixNumber(_inverseDet!);
          if (_inverseDet!.abs() < 1e-10) {
            return (
              valid: false,
              message: 'det(A) = $detStr (Singular, not invertible)',
            );
          }
          return (
            valid: true,
            message: 'det(A) = $detStr ≠ 0 (Non-singular, invertible)',
          );
        }
        return (
          valid: true,
          message: 'Square matrix ($rowsA × $colsA) = Valid',
        );
    }
  }

  void _clearAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      for (final row in _controllersA) {
        for (final c in row) {
          c.clear();
        }
      }
      for (final row in _controllersB) {
        for (final c in row) {
          c.clear();
        }
      }
      _clearResult();
    });
  }

  String _formatMatrixInline(Matrix m) {
    return '[${m.map((r) => '[${r.map(formatMatrixNumber).join(', ')}]').join(', ')}]';
  }

  void _executeCalculation({bool saveToHistory = true}) {
    final compat = _checkCompatibility();
    // Skip stale inverse det check when recalculating
    if (selectedOp != MatrixOperation.inverse && !compat.valid) {
      _clearResult();
      _errorMessage = compat.message;
      return;
    }
    if (selectedOp == MatrixOperation.inverse && rowsA != colsA) {
      _clearResult();
      _errorMessage = 'Requires a square matrix (Rows = Cols).';
      return;
    }

    final Matrix? matA = _parseMatrix(_controllersA);
    if (matA == null) {
      _clearResult();
      _errorMessage = 'Please enter valid numbers in all Matrix A cells.';
      return;
    }

    Matrix? matB;
    if (selectedOp.needsMatrixB) {
      matB = _parseMatrix(_controllersB);
      if (matB == null) {
        _clearResult();
        _errorMessage = 'Please enter valid numbers in all Matrix B cells.';
        return;
      }
    }

    _clearResult();

    String resultSummary = '';
    switch (selectedOp) {
      case MatrixOperation.add:
        _resultMatrix = addMatrices(matA, matB!);
        resultSummary = _formatMatrixInline(_resultMatrix!);
        break;
      case MatrixOperation.subtract:
        _resultMatrix = subtractMatrices(matA, matB!);
        resultSummary = _formatMatrixInline(_resultMatrix!);
        break;
      case MatrixOperation.multiply:
        _resultMatrix = multiplyMatrices(matA, matB!);
        resultSummary = _formatMatrixInline(_resultMatrix!);
        break;
      case MatrixOperation.transpose:
        _resultMatrix = transposeMatrix(matA);
        resultSummary = _formatMatrixInline(_resultMatrix!);
        break;
      case MatrixOperation.adjoint:
        _resultMatrix = adjointMatrix(matA);
        resultSummary = _formatMatrixInline(_resultMatrix!);
        break;
      case MatrixOperation.determinant:
        _resultScalar = matrixDeterminant(matA);
        _scalarLabel = 'det(A)';
        resultSummary = formatMatrixNumber(_resultScalar!);
        break;
      case MatrixOperation.inverse:
        final double det = matrixDeterminant(matA);
        _inverseDet = det;
        final Matrix? inv = inverseMatrix(matA);
        if (inv == null) {
          _errorMessage = 'Matrix is singular (det = 0) and has no inverse.';
          return;
        }
        _resultMatrix = inv;
        resultSummary = _formatMatrixInline(_resultMatrix!);
        break;
    }

    if (saveToHistory) {
      final List<List<String>> rawA =
          _controllersA.map((r) => r.map((c) => c.text.trim()).toList()).toList();
      final List<List<String>> rawB =
          _controllersB.map((r) => r.map((c) => c.text.trim()).toList()).toList();
      final String expr = selectedOp.needsMatrixB
          ? '${selectedOp.label} • A($rowsA×$colsA), B($rowsB×$colsB)'
          : '${selectedOp.label} • A($rowsA×$colsA)';

      HistoryStore.instance.add(
        HistoryItem(
          mode: HistoryMode.matrix,
          expression: expr,
          displayExpression: expr,
          result: resultSummary,
          displayResult: resultSummary,
          timestamp: DateTime.now(),
          inputs: {
            'op': selectedOp.name,
            'rowsA': rowsA,
            'colsA': colsA,
            'rowsB': rowsB,
            'colsB': colsB,
            'matrixA': rawA,
            'matrixB': rawB,
          },
        ),
      );
    }
  }

  void _onCalculatePressed() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _executeCalculation(saveToHistory: true);
    });
  }

  Widget _buildCircleIconButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color bgColor,
    required Color borderColor,
    required Color iconColor,
    String? tooltip,
  }) {
    final Widget button = Material(
      color: bgColor,
      shape: CircleBorder(side: BorderSide(color: borderColor, width: 1)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: iconColor, size: 20),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip, child: button);
    }
    return button;
  }

  Widget _buildCard({
    required Color color,
    required Color borderColor,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: child,
    );
  }

  Widget _buildSizePill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: ShapeDecoration(
        color: bg,
        shape: const StadiumBorder(),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildDimDropdown({
    required String prefix,
    required int value,
    required ValueChanged<int> onChanged,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
    required Color accent,
  }) {
    final Color activeBg =
        isDark ? const Color(0xFF182B4E) : const Color(0xFFE0F2FE);
    return Expanded(
      child: Theme(
        data: Theme.of(context).copyWith(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: PopupMenuButton<int>(
          tooltip: '$prefix size',
          position: PopupMenuPosition.under,
          offset: const Offset(0, 6),
          elevation: 12,
          color: cardColor,
          surfaceTintColor: Colors.transparent,
          menuPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          constraints: const BoxConstraints(minWidth: 110),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: borderColor, width: 1),
          ),
          onSelected: onChanged,
          itemBuilder: (context) {
            return _sizes.map((s) {
              final bool isCurrent = s == value;
              return PopupMenuItem<int>(
                value: s,
                height: 40,
                padding: EdgeInsets.zero,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isCurrent ? activeBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$prefix $s',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                isCurrent ? FontWeight.w600 : FontWeight.w500,
                            color: isCurrent ? accent : primaryText,
                          ),
                        ),
                      ),
                      if (isCurrent) Icon(Icons.check, size: 16, color: accent),
                    ],
                  ),
                ),
              );
            }).toList();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: inputBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: borderColor.withValues(alpha: 0.7),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Text(
                  '$prefix ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: mutedText,
                  ),
                ),
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: primaryText,
                  ),
                ),
                const Spacer(),
                Icon(Icons.keyboard_arrow_down, size: 18, color: mutedText),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBracketedInputCard({
    required String title,
    required int rows,
    required int cols,
    required List<List<TextEditingController>> controllers,
    required Color bracketColor,
    required Color badgeBg,
    required Color badgeText,
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
  }) {
    final double fontSize = cols >= 5 ? 13 : (cols == 4 ? 14.5 : 16);
    final double horizGap = cols >= 4 ? 6 : 10;

    return _buildCard(
      color: cardColor,
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              const SizedBox(width: 8),
              _buildSizePill('$rows × $cols', badgeBg, badgeText),
            ],
          ),
          const SizedBox(height: 14),
          CustomPaint(
            painter: _MatrixBracketPainter(color: bracketColor),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  for (int r = 0; r < rows; r++) ...[
                    Row(
                      children: [
                        for (int c = 0; c < cols; c++) ...[
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: inputBg,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: TextField(
                                controller: controllers[r][c],
                                textAlign: TextAlign.center,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.bold,
                                  color: primaryText,
                                ),
                                decoration: InputDecoration(
                                  hintText: '0',
                                  hintStyle: TextStyle(
                                    color: mutedText.withValues(alpha: 0.55),
                                    fontWeight: FontWeight.w500,
                                  ),
                                  isDense: true,
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: cols >= 4 ? 4 : 8,
                                    vertical: cols >= 4 ? 10 : 12,
                                  ),
                                ),
                                onChanged: (_) {
                                  if (_resultMatrix != null ||
                                      _resultScalar != null ||
                                      _inverseDet != null ||
                                      _errorMessage != null) {
                                    setState(_clearResult);
                                  }
                                },
                              ),
                            ),
                          ),
                          if (c < cols - 1) SizedBox(width: horizGap),
                        ],
                      ],
                    ),
                    if (r < rows - 1) const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
    required Color cyan,
    required Color mint,
  }) {
    final Color pillBg =
        isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1);
    final Color pillText =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);

    final bool isScalar = _resultScalar != null;
    final String badgeText = isScalar
        ? 'Scalar'
        : '${_resultMatrix!.length} × ${_resultMatrix!.first.length}';

    return _buildCard(
      color: cardColor,
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Result',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              const Spacer(),
              _buildSizePill(badgeText, pillBg, pillText),
            ],
          ),
          const SizedBox(height: 16),
          if (isScalar)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: inputBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Text(
                    _scalarLabel ?? 'Result',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: mutedText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatMatrixNumber(_resultScalar!),
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: cyan,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _resultMatrix!.first.length >= 4 ? double.infinity : 260,
                ),
                child: CustomPaint(
                  painter: _MatrixBracketPainter(color: mint),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int r = 0; r < _resultMatrix!.length; r++) ...[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (int c = 0;
                                  c < _resultMatrix![r].length;
                                  c++) ...[
                                Flexible(
                                  child: Container(
                                    constraints: BoxConstraints(
                                      minWidth:
                                          _resultMatrix![r].length >= 4 ? 42 : 52,
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: _resultMatrix![r].length >= 4
                                          ? 6
                                          : 10,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: inputBg,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        formatMatrixNumber(
                                          _resultMatrix![r][c],
                                        ),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: _resultMatrix![r].length >= 4
                                              ? 14.5
                                              : 17,
                                          fontWeight: FontWeight.bold,
                                          color: cyan,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (c < _resultMatrix![r].length - 1)
                                  SizedBox(
                                    width:
                                        _resultMatrix![r].length >= 4 ? 6 : 10,
                                  ),
                              ],
                            ],
                          ),
                          if (r < _resultMatrix!.length - 1)
                            const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color bgColor =
        isDark ? const Color(0xFF0B1426) : const Color(0xFFF3F6FB);
    final Color cardColor =
        isDark ? const Color(0xFF101E38) : Colors.white;
    final Color borderColor =
        isDark ? const Color(0xFF1E3156) : const Color(0xFFDCE5F2);
    final Color inputBg =
        isDark ? const Color(0xFF162646) : const Color(0xFFF1F5F9);
    final Color headerBtnBg =
        isDark ? const Color(0xFF152441) : Colors.white;
    final Color primaryText =
        isDark ? Colors.white : const Color(0xFF0F172A);
    final Color mutedText =
        isDark ? const Color(0xFF8EA0BE) : const Color(0xFF64748B);

    final Color cyan =
        isDark ? const Color(0xFF22D3EE) : const Color(0xFF0284C7);
    final Color mint =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final Color violet =
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);

    final Color badgeABg =
        isDark ? const Color(0xFF0C3B47) : const Color(0xFFE0F2FE);
    final Color badgeBBg =
        isDark ? const Color(0xFF2A1F52) : const Color(0xFFEDE9FE);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final compat = _checkCompatibility();

    const LinearGradient calcGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xFF2EE6D6), Color(0xFF38BDF8), Color(0xFFA78BFA)],
    );

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.matrixRoute,
      ),
      bottomNavigationBar: const BottomBannerAd(),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // HEADER
              Row(
                children: [
                  _buildCircleIconButton(
                    icon: Icons.menu,
                    bgColor: headerBtnBg,
                    borderColor: borderColor,
                    iconColor: primaryText,
                    tooltip: 'Menu',
                    onTap: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      Future.delayed(
                        const Duration(milliseconds: 100),
                        () {
                          if (mounted) {
                            scaffoldKey.currentState?.openDrawer();
                          }
                        },
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Matrix Calculator',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                  ),
                  _buildCircleIconButton(
                    icon: Icons.history,
                    bgColor: headerBtnBg,
                    borderColor: borderColor,
                    iconColor: primaryText,
                    tooltip: 'History',
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppDrawer.historyRoute,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // OPERATION DROPDOWN
              Theme(
                data: Theme.of(context).copyWith(
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                ),
                child: PopupMenuButton<MatrixOperation>(
                  tooltip: 'Select operation',
                  position: PopupMenuPosition.under,
                  offset: const Offset(0, 6),
                  elevation: 12,
                  color: cardColor,
                  surfaceTintColor: Colors.transparent,
                  menuPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  constraints: const BoxConstraints(minWidth: 280),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: borderColor, width: 1),
                  ),
                  onOpened: () => setState(() => _isOpMenuOpen = true),
                  onCanceled: () => setState(() => _isOpMenuOpen = false),
                  onSelected: (op) {
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() {
                      _isOpMenuOpen = false;
                      selectedOp = op;
                      _clearResult();
                    });
                  },
                  itemBuilder: (context) {
                    final Color activeBg = isDark
                        ? const Color(0xFF182B4E)
                        : const Color(0xFFE0F2FE);
                    return MatrixOperation.values.map((op) {
                      final bool isCurrent = op == selectedOp;
                      return PopupMenuItem<MatrixOperation>(
                        value: op,
                        height: 44,
                        padding: EdgeInsets.zero,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: isCurrent ? activeBg : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  op.label,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isCurrent
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isCurrent ? cyan : primaryText,
                                  ),
                                ),
                              ),
                              if (isCurrent)
                                Icon(Icons.check, size: 17, color: cyan),
                            ],
                          ),
                        ),
                      );
                    }).toList();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: borderColor, width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.grid_on_rounded, color: cyan, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            selectedOp.label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                        ),
                        Icon(
                          _isOpMenuOpen
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: mutedText,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // CONFIGURATION CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Configuration',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Matrix A Size',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: mutedText,
                          ),
                        ),
                        Text(
                          '$rowsA × $colsA',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: cyan,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildDimDropdown(
                          prefix: 'Rows',
                          value: rowsA,
                          onChanged: (r) =>
                              setState(() => _resizeMatrixA(r, colsA)),
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          inputBg: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
                          accent: cyan,
                        ),
                        const SizedBox(width: 10),
                        _buildDimDropdown(
                          prefix: 'Cols',
                          value: colsA,
                          onChanged: (c) =>
                              setState(() => _resizeMatrixA(rowsA, c)),
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          inputBg: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
                          accent: cyan,
                        ),
                      ],
                    ),
                    if (selectedOp.needsMatrixB) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: borderColor.withValues(alpha: 0.7),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Matrix B Size',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: mutedText,
                            ),
                          ),
                          Text(
                            '$rowsB × $colsB',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: violet,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildDimDropdown(
                            prefix: 'Rows',
                            value: rowsB,
                            onChanged: (r) =>
                                setState(() => _resizeMatrixB(r, colsB)),
                            isDark: isDark,
                            cardColor: cardColor,
                            borderColor: borderColor,
                            inputBg: inputBg,
                            primaryText: primaryText,
                            mutedText: mutedText,
                            accent: violet,
                          ),
                          const SizedBox(width: 10),
                          _buildDimDropdown(
                            prefix: 'Cols',
                            value: colsB,
                            onChanged: (c) =>
                                setState(() => _resizeMatrixB(rowsB, c)),
                            isDark: isDark,
                            cardColor: cardColor,
                            borderColor: borderColor,
                            inputBg: inputBg,
                            primaryText: primaryText,
                            mutedText: mutedText,
                            accent: violet,
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: compat.valid ? badgeABg : clearBtnBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            compat.valid
                                ? Icons.check_circle_outline_rounded
                                : Icons.error_outline_rounded,
                            size: 16,
                            color: compat.valid ? mint : clearBtnText,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              compat.message,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: compat.valid ? mint : clearBtnText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // MATRIX A INPUT CARD
              _buildBracketedInputCard(
                title: 'Matrix A',
                rows: rowsA,
                cols: colsA,
                controllers: _controllersA,
                bracketColor: cyan,
                badgeBg: badgeABg,
                badgeText: cyan,
                cardColor: cardColor,
                borderColor: borderColor,
                inputBg: inputBg,
                primaryText: primaryText,
                mutedText: mutedText,
              ),

              if (selectedOp.needsMatrixB) ...[
                const SizedBox(height: 14),
                // MATRIX B INPUT CARD
                _buildBracketedInputCard(
                  title: 'Matrix B',
                  rows: rowsB,
                  cols: colsB,
                  controllers: _controllersB,
                  bracketColor: violet,
                  badgeBg: badgeBBg,
                  badgeText: violet,
                  cardColor: cardColor,
                  borderColor: borderColor,
                  inputBg: inputBg,
                  primaryText: primaryText,
                  mutedText: mutedText,
                ),
              ],

              const SizedBox(height: 14),

              // ACTION ROW
              Row(
                children: [
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _clearAll,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: clearBtnBg,
                        foregroundColor: clearBtnText,
                        elevation: 2,
                        shadowColor: Colors.black.withValues(alpha: 0.3),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                          side: BorderSide(color: clearBtnBorder, width: 1.5),
                        ),
                      ),
                      child: const Text(
                        'Clear All',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(24),
                        child: Ink(
                          decoration: BoxDecoration(
                            gradient: calcGradient,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: _onCalculatePressed,
                            child: const Center(
                              child: Text(
                                'Calculate',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0B1426),
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: clearBtnText,
                    ),
                  ),
                ),
              ],

              if (_resultMatrix != null || _resultScalar != null) ...[
                const SizedBox(height: 14),
                _buildResultCard(
                  isDark: isDark,
                  cardColor: cardColor,
                  borderColor: borderColor,
                  inputBg: inputBg,
                  primaryText: primaryText,
                  mutedText: mutedText,
                  cyan: cyan,
                  mint: mint,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MatrixBracketPainter extends CustomPainter {
  final Color color;

  _MatrixBracketPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const double arm = 9;
    const double r = 4;

    final Path left = Path()
      ..moveTo(arm, 0)
      ..lineTo(r, 0)
      ..quadraticBezierTo(0, 0, 0, r)
      ..lineTo(0, size.height - r)
      ..quadraticBezierTo(0, size.height, r, size.height)
      ..lineTo(arm, size.height);

    final Path right = Path()
      ..moveTo(size.width - arm, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(size.width - arm, size.height);

    canvas.drawPath(left, paint);
    canvas.drawPath(right, paint);
  }

  @override
  bool shouldRepaint(covariant _MatrixBracketPainter oldDelegate) =>
      oldDelegate.color != color;
}
