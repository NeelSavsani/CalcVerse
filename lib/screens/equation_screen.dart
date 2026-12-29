import 'package:flutter/material.dart';

import '../utils/equation_solver.dart';
import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';

class EquationScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const EquationScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<EquationScreen> createState() => _EquationScreenState();
}

class _EquationScreenState extends State<EquationScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  static const int _minLinearVars = 2;
  static const int _maxLinearVars = 8;
  static const int _minPolyDegree = 2;
  static const int _maxPolyDegree = 8;
  static const List<String> _basicVarNames = ['x', 'y', 'z'];
  static const List<String> _polyLabels = [
    'a',
    'b',
    'c',
    'd',
    'e',
    'f',
    'g',
    'h',
    'i',
  ];
  static const List<String> _subDigits = [
    '₀',
    '₁',
    '₂',
    '₃',
    '₄',
    '₅',
    '₆',
    '₇',
    '₈',
    '₉',
  ];
  static const List<String> _superDigits = [
    '⁰',
    '¹',
    '²',
    '³',
    '⁴',
    '⁵',
    '⁶',
    '⁷',
    '⁸',
    '⁹',
  ];

  static String _toSubscript(int number) {
    return number
        .toString()
        .split('')
        .map((ch) => _subDigits[int.parse(ch)])
        .join();
  }

  static String _toSuperscript(int number) {
    return number
        .toString()
        .split('')
        .map((ch) => _superDigits[int.parse(ch)])
        .join();
  }

  String _varName(int index, int count) {
    if (count <= 3) {
      return _basicVarNames[index];
    }
    return 'x${_toSubscript(index + 1)}';
  }

  int selectedTab = 0; // 0: Linear, 1: Polynomial
  int linearVarCount = 3; // 2..8
  bool isCustomLinear = false;
  int polyDegree = 2; // 2..8
  bool isCustomPoly = false;

  bool isLinearMenuOpen = false;
  bool isPolyMenuOpen = false;
  bool _didRestoreHistory = false;
  bool _isLinearLimitExceeded = false;
  bool _isPolyLimitExceeded = false;

  final TextEditingController _customNController = TextEditingController(
    text: '3',
  );
  final TextEditingController _customDegreeController = TextEditingController(
    text: '2',
  );

  // Dynamic matrix: linearVarCount rows x (linearVarCount + 1) columns
  // where last column is the RHS constant.
  final List<List<TextEditingController>> _linearControllers = List.generate(
    3,
    (_) => List.generate(4, (_) => TextEditingController()),
  );

  // Dynamic polynomial controllers: polyDegree + 1 coefficients
  final List<TextEditingController> _polyControllers = List.generate(
    3,
    (_) => TextEditingController(),
  );

  LinearSolution? _linearSolution;
  String? _linearError;

  PolynomialSolution? _polySolution;
  String? _polyError;

  void _syncLinearControllers(int newCount) {
    final int target = newCount.clamp(_minLinearVars, _maxLinearVars);
    final int oldRows = _linearControllers.length;
    final int oldCols = oldRows > 0 ? _linearControllers.first.length : 0;

    final List<List<String>> oldCoeffs = List.generate(
      oldRows,
      (r) => List.generate(
        oldCols > 0 ? oldCols - 1 : 0,
        (c) => _linearControllers[r][c].text,
      ),
    );
    final List<String> oldRhs = List.generate(
      oldRows,
      (r) => oldCols > 0 ? _linearControllers[r][oldCols - 1].text : '',
    );

    for (final row in _linearControllers) {
      for (final c in row) {
        c.dispose();
      }
    }
    _linearControllers
      ..clear()
      ..addAll(
        List.generate(
          target,
          (r) => List.generate(target + 1, (c) {
            String initial = '';
            if (r < oldRows) {
              if (c == target) {
                initial = oldRhs[r];
              } else if (c < oldCols - 1) {
                initial = oldCoeffs[r][c];
              }
            }
            return TextEditingController(text: initial);
          }),
        ),
      );
    linearVarCount = target;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didRestoreHistory) {
      return;
    }
    _didRestoreHistory = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is HistoryItem && args.mode == HistoryMode.equation) {
      _restoreFromHistory(args);
    }
  }

  void _syncPolyControllers(int newDegree) {
    final int target = newDegree.clamp(_minPolyDegree, _maxPolyDegree);
    final List<String> oldValues =
        _polyControllers.map((c) => c.text).toList();
    for (final c in _polyControllers) {
      c.dispose();
    }
    _polyControllers
      ..clear()
      ..addAll(
        List.generate(
          target + 1,
          (i) => TextEditingController(
            text: i < oldValues.length ? oldValues[i] : '',
          ),
        ),
      );
    polyDegree = target;
  }

  void _showToast(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _showMaxEquationsToast() =>
      _showToast('Up to $_maxLinearVars equations are allowed.');

  void _showMaxDegreeToast() =>
      _showToast('Up to degree $_maxPolyDegree is allowed.');

  void _restoreFromHistory(HistoryItem item) {
    final Map<String, dynamic> inputs = item.inputs;
    selectedTab = ((inputs['tab'] as num?)?.toInt() ?? 0).clamp(0, 1);

    if (selectedTab == 0) {
      final int restoredCount =
          ((inputs['linearVarCount'] as num?)?.toInt() ?? 3).clamp(
            _minLinearVars,
            _maxLinearVars,
          );
      isCustomLinear =
          (inputs['isCustomLinear'] as bool?) ??
          (restoredCount != 2 && restoredCount != 3);
      _customNController.text = restoredCount.toString();
      _syncLinearControllers(restoredCount);
      final Object? rowsObj = inputs['linearRows'];
      if (rowsObj is List) {
        for (int r = 0; r < linearVarCount && r < rowsObj.length; r++) {
          final Object? row = rowsObj[r];
          if (row is List) {
            for (int c = 0; c <= linearVarCount && c < row.length; c++) {
              _linearControllers[r][c].text = row[c]?.toString() ?? '';
            }
          }
        }
      }
      final List<List<double>>? matrix = _parseLinearMatrix();
      if (matrix != null) {
        _linearSolution = solveLinearSystem(matrix);
        _linearError = null;
      }
    } else {
      final int restoredDegree =
          ((inputs['polyDegree'] as num?)?.toInt() ?? 2)
              .clamp(_minPolyDegree, _maxPolyDegree);
      isCustomPoly = (inputs['isCustomPoly'] as bool?) ??
          (restoredDegree != 2 && restoredDegree != 3);
      _customDegreeController.text = restoredDegree.toString();
      _syncPolyControllers(restoredDegree);
      final Object? coeffsObj = inputs['polyCoeffs'];
      if (coeffsObj is List) {
        for (int i = 0; i <= polyDegree && i < coeffsObj.length; i++) {
          _polyControllers[i].text = coeffsObj[i]?.toString() ?? '';
        }
      }
      final List<double>? coeffs = _parsePolyCoeffs();
      if (coeffs != null) {
        _polySolution = solvePolynomial(coeffs);
        _polyError = null;
      }
    }
  }

  @override
  void dispose() {
    _customNController.dispose();
    _customDegreeController.dispose();
    for (final row in _linearControllers) {
      for (final c in row) {
        c.dispose();
      }
    }
    for (final c in _polyControllers) {
      c.dispose();
    }
    super.dispose();
  }

  List<List<double>>? _parseLinearMatrix() {
    final List<List<double>> matrix = [];
    for (int r = 0; r < linearVarCount; r++) {
      final List<double> row = [];
      for (int c = 0; c <= linearVarCount; c++) {
        final double? val = double.tryParse(
          _linearControllers[r][c].text.trim(),
        );
        if (val == null || !val.isFinite) {
          return null;
        }
        row.add(val);
      }
      matrix.add(row);
    }
    return matrix;
  }

  List<double>? _parsePolyCoeffs() {
    final List<double> coeffs = [];
    for (int i = 0; i <= polyDegree; i++) {
      final double? val = double.tryParse(_polyControllers[i].text.trim());
      if (val == null || !val.isFinite) {
        return null;
      }
      coeffs.add(val);
    }
    return coeffs;
  }

  String _formatPolynomialFormula(List<String> rawCoeffs) {
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i <= polyDegree; i++) {
      final int power = polyDegree - i;
      final String raw = rawCoeffs[i].trim();
      final String varPart = switch (power) {
        0 => '',
        1 => 'x',
        _ => 'x${_toSuperscript(power)}',
      };
      if (i == 0) {
        final String leadText = raw.isEmpty ? _polyLabels[i] : raw;
        buffer.write('$leadText$varPart');
      } else if (raw.startsWith('-') && raw.length > 1) {
        buffer.write(' − ${raw.substring(1)}$varPart');
      } else {
        final String coeffText = raw.isEmpty ? _polyLabels[i] : raw;
        buffer.write(' + $coeffText$varPart');
      }
    }
    buffer.write(' = 0');
    return buffer.toString();
  }

  void _clearCurrent() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (selectedTab == 0) {
        for (int r = 0; r < linearVarCount; r++) {
          for (int c = 0; c <= linearVarCount; c++) {
            _linearControllers[r][c].clear();
          }
        }
        _linearSolution = null;
        _linearError = null;
        if (_isLinearLimitExceeded) {
          _isLinearLimitExceeded = false;
          _customNController.text = linearVarCount.toString();
        }
      } else {
        for (int i = 0; i <= polyDegree; i++) {
          _polyControllers[i].clear();
        }
        _polySolution = null;
        _polyError = null;
        if (_isPolyLimitExceeded) {
          _isPolyLimitExceeded = false;
          _customDegreeController.text = polyDegree.toString();
        }
      }
    });
  }

  void _calculateLinear() {
    FocusManager.instance.primaryFocus?.unfocus();
    final List<List<double>>? matrix = _parseLinearMatrix();
    if (matrix == null) {
      setState(() {
        _linearSolution = null;
        _linearError = 'Please enter valid numbers in all equation fields.';
      });
      return;
    }

    final LinearSolution solution = solveLinearSystem(matrix);
    setState(() {
      _linearError = null;
      _linearSolution = solution;
    });

    final List<List<String>> rawRows = List.generate(
      linearVarCount,
      (r) => [
        for (int c = 0; c <= linearVarCount; c++)
          _linearControllers[r][c].text.trim(),
      ],
    );

    final String eqSummary = rawRows
        .map((row) {
          final StringBuffer sb = StringBuffer();
          for (int c = 0; c < linearVarCount; c++) {
            if (c > 0) sb.write(' + ');
            sb.write('${row[c]}${_varName(c, linearVarCount)}');
          }
          sb.write(' = ${row[linearVarCount]}');
          return sb.toString();
        })
        .join('  |  ');

    final String resultText = switch (solution.status) {
      LinearStatus.unique => [
        for (int i = 0; i < linearVarCount; i++)
          '${_varName(i, linearVarCount)} = ${formatEquationNumber(solution.values[i])}',
      ].join(', '),
      LinearStatus.infinite => 'Infinite Solutions',
      LinearStatus.none => 'No Solution',
    };

    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.equation,
        expression: 'Linear ($linearVarCount vars): $eqSummary',
        displayExpression: 'Linear ($linearVarCount vars) • $eqSummary',
        result: resultText,
        displayResult: resultText,
        timestamp: DateTime.now(),
        inputs: {
          'tab': 0,
          'isCustomLinear': isCustomLinear,
          'linearVarCount': linearVarCount,
          'linearRows': rawRows,
        },
      ),
    );
  }

  void _calculatePolynomial() {
    FocusManager.instance.primaryFocus?.unfocus();
    final List<double>? coeffs = _parsePolyCoeffs();
    if (coeffs == null) {
      setState(() {
        _polySolution = null;
        _polyError = 'Please enter valid numbers for all coefficients.';
      });
      return;
    }

    if (coeffs[0].abs() < 1e-12) {
      setState(() {
        _polySolution = null;
        _polyError = "Leading coefficient 'a' cannot be 0.";
      });
      return;
    }

    final PolynomialSolution? solution = solvePolynomial(coeffs);
    if (solution == null) {
      setState(() {
        _polySolution = null;
        _polyError = 'Could not solve this polynomial equation.';
      });
      return;
    }

    setState(() {
      _polyError = null;
      _polySolution = solution;
    });

    final List<String> rawCoeffs = [
      for (int i = 0; i <= polyDegree; i++) _polyControllers[i].text.trim(),
    ];
    final String formula = _formatPolynomialFormula(rawCoeffs);
    final String resultText = [
      for (int i = 0; i < solution.roots.length; i++)
        'x${_toSubscript(i + 1)} = ${formatComplexRoot(solution.roots[i])}',
    ].join(', ');

    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.equation,
        expression: formula,
        displayExpression: 'Polynomial • $formula',
        result: resultText,
        displayResult: resultText,
        timestamp: DateTime.now(),
        inputs: {
          'tab': 1,
          'isCustomPoly': isCustomPoly,
          'polyDegree': polyDegree,
          'polyCoeffs': rawCoeffs,
        },
      ),
    );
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

  Widget _buildSegmentTab({
    required String label,
    required int index,
    required bool isDark,
    required Color mutedText,
  }) {
    final bool isActive = selectedTab == index;
    final Color activeBg = isDark
        ? const Color(0xFF172B4E)
        : const Color(0xFFE0F2FE);
    final Color activeText = isDark
        ? const Color(0xFF22D3EE)
        : const Color(0xFF0284C7);

    return Expanded(
      child: Material(
        color: isActive ? activeBg : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => selectedTab = index);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? activeText : mutedText,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionRow({
    required VoidCallback onClear,
    required VoidCallback? onCalculate,
    required Color clearBtnBg,
    required Color clearBtnBorder,
    required Color clearBtnText,
    bool calculateEnabled = true,
  }) {
    const LinearGradient calcGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xFF2EE6D6), Color(0xFF38BDF8), Color(0xFFA78BFA)],
    );

    return Row(
      children: [
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: onClear,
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
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 120),
            opacity: calculateEnabled ? 1.0 : 0.45,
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
                    onTap: calculateEnabled ? onCalculate : null,
                    child: const Center(
                      child: Text(
                        'Calculate Roots',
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
        ),
      ],
    );
  }

  Widget _buildPillNumberInput({
    required TextEditingController controller,
    required String hint,
    required Color fillColor,
    required Color textColor,
    required Color hintColor,
    required VoidCallback onChanged,
    bool enabled = true,
    double fontSize = 16,
    EdgeInsetsGeometry contentPadding = const EdgeInsets.symmetric(
      horizontal: 8,
      vertical: 11,
    ),
  }) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: enabled ? 1.0 : 0.45,
      child: Container(
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: TextField(
          controller: controller,
          enabled: enabled,
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: fontSize - 1,
              fontWeight: FontWeight.w500,
              color: hintColor.withValues(alpha: 0.6),
            ),
            isDense: true,
            border: InputBorder.none,
            contentPadding: contentPadding,
          ),
          onChanged: (_) => onChanged(),
        ),
      ),
    );
  }

  Widget _buildDropdownCard<T>({
    required String topLeft,
    String? topRight,
    required String selectedLabel,
    required List<({T value, String label})> options,
    required T selectedValue,
    required bool isOpen,
    required VoidCallback onOpened,
    required VoidCallback onCanceled,
    required ValueChanged<T> onSelected,
    Widget? selectorTrailing,
    required String bottomLeft,
    required String bottomRight,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
    required Color cyan,
  }) {
    final Color activeBg = isDark
        ? const Color(0xFF182B4E)
        : const Color(0xFFE0F2FE);

    final Widget dropdownWidget = Theme(
      data: Theme.of(context).copyWith(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<T>(
        tooltip: topLeft,
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        elevation: 12,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        menuPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        constraints: const BoxConstraints(minWidth: 240),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor, width: 1),
        ),
        onOpened: onOpened,
        onCanceled: onCanceled,
        onSelected: onSelected,
        itemBuilder: (context) {
          return options.map((opt) {
            final bool isCurrent = opt.value == selectedValue;
            final Color itemColor = isCurrent ? cyan : primaryText;
            return PopupMenuItem<T>(
              value: opt.value,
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
                        opt.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isCurrent
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: itemColor,
                        ),
                      ),
                    ),
                    if (isCurrent) Icon(Icons.check, size: 17, color: cyan),
                  ],
                ),
              ),
            );
          }).toList();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: inputBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor.withValues(alpha: 0.7),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedLabel,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: primaryText,
                  ),
                ),
              ),
              Icon(
                isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                size: 20,
                color: mutedText,
              ),
            ],
          ),
        ),
      ),
    );

    return _buildCard(
      color: cardColor,
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  topLeft,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: mutedText,
                  ),
                ),
              ),
              if (topRight != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    topRight,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: cyan,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (selectorTrailing != null)
            Row(
              children: [
                Expanded(child: dropdownWidget),
                const SizedBox(width: 10),
                selectorTrailing,
              ],
            )
          else
            dropdownWidget,
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                bottomLeft,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: mutedText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  bottomRight,
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: primaryText,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSolutionTile({
    required String label,
    required String value,
    required Color bgColor,
    required Color mutedText,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge({
    required String label,
    required Color bg,
    required Color text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: text,
        ),
      ),
    );
  }

  Widget _buildLinearTab({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
    required Color cyan,
    required Color clearBtnBg,
    required Color clearBtnBorder,
    required Color clearBtnText,
  }) {
    final String activeVars = List.generate(
      linearVarCount,
      (i) => _varName(i, linearVarCount),
    ).join(', ');
    final String selectedLabel = isCustomLinear
        ? 'Custom number (n)'
        : '$linearVarCount Variables ($activeVars)';

    final Color badgeBg = _linearSolution?.status == LinearStatus.unique
        ? (isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1))
        : _linearSolution?.status == LinearStatus.infinite
        ? (isDark ? const Color(0xFF3E3012) : const Color(0xFFFEF3C7))
        : clearBtnBg;
    final Color badgeText = _linearSolution?.status == LinearStatus.unique
        ? (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E))
        : _linearSolution?.status == LinearStatus.infinite
        ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309))
        : clearBtnText;

    final int selectedDropdownValue = isCustomLinear ? -1 : linearVarCount;

    Widget buildEqRow(int r) {
      final bool useWrap = linearVarCount >= 4;

      Widget makeInput(int col, {required bool isRhs}) {
        return _buildPillNumberInput(
          controller: _linearControllers[r][col],
          hint: '0',
          fillColor: inputBg,
          textColor: isRhs ? cyan : primaryText,
          hintColor: mutedText,
          enabled: !_isLinearLimitExceeded,
          fontSize: useWrap ? 14.5 : 15.5,
          onChanged: () {
            if (_linearSolution != null || _linearError != null) {
              setState(() {
                _linearSolution = null;
                _linearError = null;
              });
            }
          },
        );
      }

      if (!useWrap) {
        final List<Widget> children = [];
        for (int c = 0; c < linearVarCount; c++) {
          children.add(Expanded(child: makeInput(c, isRhs: false)));
          children.add(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(
                c < linearVarCount - 1
                    ? '${_varName(c, linearVarCount)} +'
                    : '${_varName(c, linearVarCount)} =',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: c == linearVarCount - 1 ? cyan : mutedText,
                ),
              ),
            ),
          );
        }
        children.add(Expanded(child: makeInput(linearVarCount, isRhs: true)));
        return Row(children: children);
      }

      final List<Widget> terms = [];
      for (int c = 0; c < linearVarCount - 1; c++) {
        terms.add(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 60, child: makeInput(c, isRhs: false)),
              Padding(
                padding: const EdgeInsets.only(left: 5, right: 2),
                child: Text(
                  '${_varName(c, linearVarCount)} +',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: mutedText,
                  ),
                ),
              ),
            ],
          ),
        );
      }
      terms.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 60,
              child: makeInput(linearVarCount - 1, isRhs: false),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(
                '${_varName(linearVarCount - 1, linearVarCount)} =',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: cyan,
                ),
              ),
            ),
            SizedBox(
              width: 66,
              child: makeInput(linearVarCount, isRhs: true),
            ),
          ],
        ),
      );

      return Wrap(
        spacing: 6,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: terms,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDropdownCard<int>(
          topLeft: 'Unknown Variables',
          selectedLabel: selectedLabel,
          options: const [
            (value: 2, label: '2 Variables (x, y)'),
            (value: 3, label: '3 Variables (x, y, z)'),
            (value: -1, label: 'Custom number (n)'),
          ],
          selectedValue: selectedDropdownValue,
          isOpen: isLinearMenuOpen,
          onOpened: () => setState(() => isLinearMenuOpen = true),
          onCanceled: () => setState(() => isLinearMenuOpen = false),
          onSelected: (value) {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() {
              isLinearMenuOpen = false;
              if (value == -1) {
                isCustomLinear = true;
                _customNController.text = linearVarCount.toString();
              } else {
                isCustomLinear = false;
                _syncLinearControllers(value);
                _customNController.text = value.toString();
              }
              _isLinearLimitExceeded = false;
              _linearSolution = null;
              _linearError = null;
            });
          },
          selectorTrailing: isCustomLinear
              ? SizedBox(
                  width: 72,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _isLinearLimitExceeded ? clearBtnBg : inputBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _isLinearLimitExceeded
                            ? clearBtnText
                            : borderColor.withValues(alpha: 0.7),
                        width: _isLinearLimitExceeded ? 1.5 : 1,
                      ),
                    ),
                    child: TextField(
                      key: const Key('custom_linear_n_field'),
                      controller: _customNController,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _isLinearLimitExceeded
                            ? clearBtnText
                            : primaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: 'n',
                        hintStyle: TextStyle(
                          fontSize: 15,
                          color: mutedText.withValues(alpha: 0.6),
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 14,
                        ),
                      ),
                      onChanged: (raw) {
                        final String trimmed = raw.trim();
                        if (trimmed.isEmpty) {
                          if (_isLinearLimitExceeded) {
                            setState(() {
                              _isLinearLimitExceeded = false;
                              _linearError = null;
                            });
                          }
                          return;
                        }
                        final int? parsed = int.tryParse(trimmed);
                        if (parsed != null && parsed > _maxLinearVars) {
                          setState(() {
                            _isLinearLimitExceeded = true;
                            _linearSolution = null;
                            _linearError = null;
                          });
                          _showMaxEquationsToast();
                          return;
                        }
                        if (parsed == null || parsed < _minLinearVars) {
                          setState(() {
                            _isLinearLimitExceeded = false;
                            _linearSolution = null;
                            _linearError =
                                'Enter a number between $_minLinearVars and $_maxLinearVars.';
                          });
                          return;
                        }
                        setState(() {
                          _isLinearLimitExceeded = false;
                          _syncLinearControllers(parsed);
                          _linearSolution = null;
                          _linearError = null;
                        });
                      },
                    ),
                  ),
                )
              : null,
          bottomLeft: 'Variables',
          bottomRight: activeVars,
          isDark: isDark,
          cardColor: cardColor,
          borderColor: borderColor,
          inputBg: inputBg,
          primaryText: primaryText,
          mutedText: mutedText,
          cyan: cyan,
        ),
        const SizedBox(height: 12),
        for (int r = 0; r < linearVarCount; r++) ...[
          _buildCard(
            color: cardColor,
            borderColor: borderColor,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Equation ${r + 1}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: mutedText,
                  ),
                ),
                const SizedBox(height: 10),
                buildEqRow(r),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 2),
        _buildActionRow(
          onClear: _clearCurrent,
          onCalculate: _calculateLinear,
          calculateEnabled: !_isLinearLimitExceeded,
          clearBtnBg: clearBtnBg,
          clearBtnBorder: clearBtnBorder,
          clearBtnText: clearBtnText,
        ),
        if (_linearError != null) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              _linearError!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: clearBtnText,
              ),
            ),
          ),
        ],
        if (_linearSolution != null) ...[
          const SizedBox(height: 14),
          _buildCard(
            color: cardColor,
            borderColor: borderColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Solution',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _buildStatusBadge(
                            label: _linearSolution!.badgeLabel,
                            bg: badgeBg,
                            text: badgeText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_linearSolution!.status == LinearStatus.unique)
                  linearVarCount <= 3
                      ? Row(
                          children: [
                            for (int i = 0; i < linearVarCount; i++) ...[
                              Expanded(
                                child: _buildSolutionTile(
                                  label: _varName(i, linearVarCount),
                                  value: formatEquationNumber(
                                    _linearSolution!.values[i],
                                  ),
                                  bgColor: inputBg,
                                  mutedText: mutedText,
                                  valueColor: cyan,
                                ),
                              ),
                              if (i < linearVarCount - 1)
                                const SizedBox(width: 10),
                            ],
                          ],
                        )
                      : GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: linearVarCount,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                mainAxisExtent: 80,
                              ),
                          itemBuilder: (context, index) {
                            return _buildSolutionTile(
                              label: _varName(index, linearVarCount),
                              value: formatEquationNumber(
                                _linearSolution!.values[index],
                              ),
                              bgColor: inputBg,
                              mutedText: mutedText,
                              valueColor: cyan,
                            );
                          },
                        )
                else
                  Text(
                    _linearSolution!.status == LinearStatus.infinite
                        ? 'This system is dependent and has infinitely many solutions.'
                        : 'This system is inconsistent and has no solution.',
                    style: TextStyle(fontSize: 13.5, color: mutedText),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPolynomialTab({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
    required Color cyan,
    required Color clearBtnBg,
    required Color clearBtnBorder,
    required Color clearBtnText,
  }) {
    final String selectedLabel = isCustomPoly
        ? 'Custom degree (n)'
        : switch (polyDegree) {
            2 => 'Degree 2: Quadratic (x²)',
            _ => 'Degree 3: Cubic (x³)',
          };
    final int selectedDropdownValue = isCustomPoly ? -1 : polyDegree;
    final String formulaPreview = _formatPolynomialFormula([
      for (int i = 0; i <= polyDegree; i++) _polyControllers[i].text,
    ]);

    final Color realBadgeBg = isDark
        ? const Color(0xFF0C3B47)
        : const Color(0xFFCCFBF1);
    final Color realBadgeText = isDark
        ? const Color(0xFF2DD4BF)
        : const Color(0xFF0F766E);
    final Color complexBadgeBg = isDark
        ? const Color(0xFF2A1F52)
        : const Color(0xFFEDE9FE);
    final Color complexBadgeText = isDark
        ? const Color(0xFFC4B5FD)
        : const Color(0xFF6D28D9);

    final Color badgeBg = _polySolution?.hasComplex == true
        ? complexBadgeBg
        : realBadgeBg;
    final Color badgeText = _polySolution?.hasComplex == true
        ? complexBadgeText
        : realBadgeText;

    String solutionHeaderBadge(PolynomialSolution sol) {
      if (!sol.hasComplex && sol.badgeLabel == 'Real Roots') {
        return '${sol.roots.length} Real Roots';
      }
      return sol.badgeLabel;
    }

    final Widget degreeDropdown = Theme(
      data: Theme.of(context).copyWith(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<int>(
        tooltip: 'Select Polynomial Degree',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        elevation: 12,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        menuPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        constraints: const BoxConstraints(minWidth: 240),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor, width: 1),
        ),
        onOpened: () => setState(() => isPolyMenuOpen = true),
        onCanceled: () => setState(() => isPolyMenuOpen = false),
        onSelected: (value) {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() {
            isPolyMenuOpen = false;
            if (value == -1) {
              isCustomPoly = true;
              _customDegreeController.text = polyDegree.toString();
            } else {
              isCustomPoly = false;
              _syncPolyControllers(value);
              _customDegreeController.text = value.toString();
            }
            _isPolyLimitExceeded = false;
            _polySolution = null;
            _polyError = null;
          });
        },
        itemBuilder: (context) {
          final Color activeBg = isDark
              ? const Color(0xFF182B4E)
              : const Color(0xFFE0F2FE);
          const options = [
            (value: 2, label: 'Degree 2: Quadratic (x²)'),
            (value: 3, label: 'Degree 3: Cubic (x³)'),
            (value: -1, label: 'Custom degree (n)'),
          ];
          return options.map((opt) {
            final bool isCurrent = opt.value == selectedDropdownValue;
            final Color itemColor = isCurrent ? cyan : primaryText;
            return PopupMenuItem<int>(
              value: opt.value,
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
                        opt.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isCurrent
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: itemColor,
                        ),
                      ),
                    ),
                    if (isCurrent) Icon(Icons.check, size: 17, color: cyan),
                  ],
                ),
              ),
            );
          }).toList();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: inputBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor.withValues(alpha: 0.7),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedLabel,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: primaryText,
                  ),
                ),
              ),
              Icon(
                isPolyMenuOpen
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                size: 20,
                color: mutedText,
              ),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCard(
          color: cardColor,
          borderColor: borderColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Select Polynomial Degree',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: mutedText,
                ),
              ),
              const SizedBox(height: 10),
              if (isCustomPoly)
                Row(
                  children: [
                    Expanded(child: degreeDropdown),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 72,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _isPolyLimitExceeded ? clearBtnBg : inputBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _isPolyLimitExceeded
                                ? clearBtnText
                                : borderColor.withValues(alpha: 0.7),
                            width: _isPolyLimitExceeded ? 1.5 : 1,
                          ),
                        ),
                        child: TextField(
                          key: const Key('custom_poly_degree_field'),
                          controller: _customDegreeController,
                          textAlign: TextAlign.center,
                          keyboardType: TextInputType.number,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _isPolyLimitExceeded
                                ? clearBtnText
                                : primaryText,
                          ),
                          decoration: InputDecoration(
                            hintText: 'n',
                            hintStyle: TextStyle(
                              fontSize: 15,
                              color: mutedText.withValues(alpha: 0.6),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 14,
                            ),
                          ),
                          onChanged: (raw) {
                            final String trimmed = raw.trim();
                            if (trimmed.isEmpty) {
                              if (_isPolyLimitExceeded) {
                                setState(() {
                                  _isPolyLimitExceeded = false;
                                  _polyError = null;
                                });
                              }
                              return;
                            }
                            final int? parsed = int.tryParse(trimmed);
                            if (parsed != null && parsed > _maxPolyDegree) {
                              setState(() {
                                _isPolyLimitExceeded = true;
                                _polySolution = null;
                                _polyError = null;
                              });
                              _showMaxDegreeToast();
                              return;
                            }
                            if (parsed == null || parsed < _minPolyDegree) {
                              setState(() {
                                _isPolyLimitExceeded = false;
                                _polySolution = null;
                                _polyError =
                                    'Enter a degree between $_minPolyDegree and $_maxPolyDegree.';
                              });
                              return;
                            }
                            setState(() {
                              _isPolyLimitExceeded = false;
                              _syncPolyControllers(parsed);
                              _polySolution = null;
                              _polyError = null;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                )
              else
                degreeDropdown,
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: inputBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formulaPreview,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: cyan,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildCard(
          color: cardColor,
          borderColor: borderColor,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double itemWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 14,
                children: [
                  for (int i = 0; i <= polyDegree; i++)
                    SizedBox(
                      width: itemWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            polyDegree - i == 0
                                ? 'Constant ${_polyLabels[i]}'
                                : polyDegree - i == 1
                                ? 'Coeff ${_polyLabels[i]} (x)'
                                : 'Coeff ${_polyLabels[i]} (x${_toSuperscript(polyDegree - i)})',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: mutedText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          AnimatedOpacity(
                            duration: const Duration(milliseconds: 120),
                            opacity: _isPolyLimitExceeded ? 0.45 : 1.0,
                            child: Container(
                              decoration: BoxDecoration(
                                color: inputBg,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: TextField(
                                controller: _polyControllers[i],
                                enabled: !_isPolyLimitExceeded,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: primaryText,
                                ),
                                decoration: InputDecoration(
                                  hintText: i == 0 ? '1' : '0',
                                  hintStyle: TextStyle(
                                    color: mutedText.withValues(alpha: 0.6),
                                    fontWeight: FontWeight.w500,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 13,
                                  ),
                                ),
                                onChanged: (_) {
                                  setState(() {
                                    _polySolution = null;
                                    _polyError = null;
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        _buildActionRow(
          onClear: _clearCurrent,
          onCalculate: _calculatePolynomial,
          calculateEnabled: !_isPolyLimitExceeded,
          clearBtnBg: clearBtnBg,
          clearBtnBorder: clearBtnBorder,
          clearBtnText: clearBtnText,
        ),
        if (_polyError != null) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              _polyError!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: clearBtnText,
              ),
            ),
          ),
        ],
        if (_polySolution != null) ...[
          const SizedBox(height: 14),
          _buildCard(
            color: cardColor,
            borderColor: borderColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Solution',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _buildStatusBadge(
                            label: solutionHeaderBadge(_polySolution!),
                            bg: badgeBg,
                            text: badgeText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _polySolution!.roots.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 84,
                  ),
                  itemBuilder: (context, index) {
                    final ComplexNumber root = _polySolution!.roots[index];
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: inputBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'x${_toSubscript(index + 1)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: mutedText,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: ShapeDecoration(
                                  color: root.isReal
                                      ? realBadgeBg
                                      : complexBadgeBg,
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  root.isReal ? 'Real' : 'Complex',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: root.isReal
                                        ? realBadgeText
                                        : complexBadgeText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatComplexRoot(root),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: cyan,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color bgColor = isDark
        ? const Color(0xFF0B1426)
        : const Color(0xFFF3F6FB);
    final Color cardColor = isDark ? const Color(0xFF101E38) : Colors.white;
    final Color borderColor = isDark
        ? const Color(0xFF1E3156)
        : const Color(0xFFDCE5F2);
    final Color inputBg = isDark
        ? const Color(0xFF162646)
        : const Color(0xFFF1F5F9);
    final Color headerBtnBg = isDark ? const Color(0xFF152441) : Colors.white;
    final Color primaryText = isDark ? Colors.white : const Color(0xFF0F172A);
    final Color mutedText = isDark
        ? const Color(0xFF8EA0BE)
        : const Color(0xFF64748B);
    final Color cyan = isDark
        ? const Color(0xFF22D3EE)
        : const Color(0xFF0284C7);

    final Color clearBtnBg = isDark
        ? const Color(0xFF3A1F2E)
        : const Color(0xFFFEE2E2);
    final Color clearBtnBorder = isDark
        ? const Color(0xFF562C42)
        : const Color(0xFFFECACA);
    final Color clearBtnText = isDark
        ? const Color(0xFFFB7185)
        : const Color(0xFFDC2626);

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(currentRoute: AppDrawer.equationRoute),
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
                      Future.delayed(const Duration(milliseconds: 100), () {
                        if (mounted) {
                          scaffoldKey.currentState?.openDrawer();
                        }
                      });
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Equation Solver',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildCircleIconButton(
                    icon: Icons.history,
                    bgColor: headerBtnBg,
                    borderColor: borderColor,
                    iconColor: primaryText,
                    tooltip: 'History',
                    onTap: () =>
                        Navigator.pushNamed(context, AppDrawer.historyRoute),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // SEGMENTED TABS
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: Row(
                  children: [
                    _buildSegmentTab(
                      label: 'Linear',
                      index: 0,
                      isDark: isDark,
                      mutedText: mutedText,
                    ),
                    _buildSegmentTab(
                      label: 'Polynomial',
                      index: 1,
                      isDark: isDark,
                      mutedText: mutedText,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              if (selectedTab == 0)
                _buildLinearTab(
                  isDark: isDark,
                  cardColor: cardColor,
                  borderColor: borderColor,
                  inputBg: inputBg,
                  primaryText: primaryText,
                  mutedText: mutedText,
                  cyan: cyan,
                  clearBtnBg: clearBtnBg,
                  clearBtnBorder: clearBtnBorder,
                  clearBtnText: clearBtnText,
                )
              else
                _buildPolynomialTab(
                  isDark: isDark,
                  cardColor: cardColor,
                  borderColor: borderColor,
                  inputBg: inputBg,
                  primaryText: primaryText,
                  mutedText: mutedText,
                  cyan: cyan,
                  clearBtnBg: clearBtnBg,
                  clearBtnBorder: clearBtnBorder,
                  clearBtnText: clearBtnText,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
