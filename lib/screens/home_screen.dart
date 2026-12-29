import 'package:flutter/material.dart';

import '../utils/calculator_logic.dart';
import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/calc_button.dart';

class HomeScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const HomeScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  static const String backspace = '\u232b';
  static const String divide = '\u00f7';
  static const String multiply = '\u00d7';
  static const String minusSymbol = '\u2212';
  static const String parens = '( )';
  static const String piSymbol = '\u03c0';
  static const String sqrtSymbol = '\u221a';
  static const String asinSymbol = 'sin\u207b\u00b9';
  static const String acosSymbol = 'cos\u207b\u00b9';
  static const String atanSymbol = 'tan\u207b\u00b9';
  static const String powY = 'x\u02b8';
  static const String pow2 = 'x\u00b2';
  static const String pow3 = 'x\u00b3';
  static const String expX = 'e\u02e3';

  static const List<String> _multiCharTokens = [
    'sin\u207b\u00b9(',
    'cos\u207b\u00b9(',
    'tan\u207b\u00b9(',
    'sin(',
    'cos(',
    'tan(',
    'log(',
    'ln(',
    'abs(',
    'e^(',
    '\u221a(',
    'mod',
  ];

  String expression = '';
  String result = '0';
  bool isResultFinal = false;
  bool isModeMenuOpen = false;
  bool isScientific = false;
  bool isDegrees = true;
  bool _didRestoreHistory = false;

  static const List<Map<String, dynamic>> _modeItems = [
    {
      'title': 'Basic',
      'icon': Icons.calculate_outlined,
      'value': 'basic',
    },
    {
      'title': 'Scientific',
      'icon': Icons.functions,
      'value': 'scientific',
    },
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didRestoreHistory) {
      return;
    }
    _didRestoreHistory = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is HistoryItem &&
        (args.mode == HistoryMode.basic ||
            args.mode == HistoryMode.scientific)) {
      isScientific = args.mode == HistoryMode.scientific;
      isDegrees = args.isDegrees;
      expression = args.expression;
      result = args.result;
      isResultFinal = true;
    }
  }

  bool isOperator(String value) {
    return const ['%', 'mod', divide, multiply, '^', '-', '+', '=']
        .contains(value);
  }

  bool isMathOperator(String value) {
    return const ['%', 'mod', divide, multiply, '^', '-', '+'].contains(value);
  }

  bool isParenthesis(String value) {
    return const ['(', ')'].contains(value);
  }

  bool isNumberOrDot(String value) {
    return const ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '00', '.']
        .contains(value);
  }

  bool isValueTerminator(String value) {
    if (value.isEmpty) {
      return false;
    }
    final String last = lastInput(value);
    return RegExp(r'[0-9]').hasMatch(last) ||
        last == ')' ||
        last == piSymbol ||
        last == 'e' ||
        last == '!';
  }

  bool endsWithOperator(String value) {
    if (value.isEmpty) {
      return false;
    }
    return isMathOperator(value[value.length - 1]) || value.endsWith('mod');
  }

  String lastInput(String value) => value[value.length - 1];

  int openParenthesesCount(String value) {
    int count = 0;
    for (final String char in value.split('')) {
      if (char == '(') {
        count++;
      } else if (char == ')') {
        count--;
      }
    }
    return count;
  }

  bool hasBalancedParentheses(String value) =>
      openParenthesesCount(value) == 0;

  bool canCalculateExpression(String value) {
    if (value.isEmpty || endsWithOperator(value)) {
      return false;
    }
    final String lastChar = lastInput(value);
    return lastChar != '(' &&
        lastChar != '.' &&
        hasBalancedParentheses(value);
  }

  bool hasDotInCurrentNumber() {
    for (int i = expression.length - 1; i >= 0; i--) {
      final String char = expression[i];
      if (char == '.') {
        return true;
      }
      if (isMathOperator(char) || isParenthesis(char)) {
        return false;
      }
    }
    return false;
  }

  String formatResult(String value) {
    if (value.contains('.')) {
      final double? number = double.tryParse(value);
      if (number != null &&
          number.isFinite &&
          number.abs() < 1e15 &&
          number == number.truncateToDouble()) {
        return number.toInt().toString();
      }
    }
    return value;
  }

  String formatWithCommas(String value) {
    if (value == 'Error' || value.contains('e') || value.contains('E')) {
      return value;
    }

    final bool isNegative = value.startsWith('-');
    final String unsigned = isNegative ? value.substring(1) : value;
    final List<String> parts = unsigned.split('.');
    final String intPart = parts[0];

    if (intPart.isEmpty || int.tryParse(intPart) == null) {
      return value;
    }

    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      final int remaining = intPart.length - i;
      buffer.write(intPart[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(',');
      }
    }

    final String sign = isNegative ? '-' : '';
    if (parts.length > 1) {
      return '$sign$buffer.${parts[1]}';
    }
    return '$sign$buffer';
  }

  String formatDisplayExpression(String raw) {
    if (raw.isEmpty) {
      return '0';
    }
    return raw.replaceAll('-', minusSymbol);
  }

  String? _prepareExpressionForEval(String value) {
    if (value.isEmpty || endsWithOperator(value)) {
      return null;
    }
    final String lastChar = lastInput(value);
    if (lastChar == '(' || lastChar == '.') {
      return null;
    }

    // Track each '(' as true when opened by a scientific function, false for plain '('.
    final List<bool> parenStack = [];
    for (int i = 0; i < value.length; i++) {
      if (value[i] == '(') {
        final String prefix = value.substring(0, i + 1);
        final bool isSciFunc = _multiCharTokens
            .any((token) => token.endsWith('(') && prefix.endsWith(token));
        parenStack.add(isSciFunc);
      } else if (value[i] == ')') {
        if (parenStack.isEmpty) {
          return null;
        }
        parenStack.removeLast();
      }
    }

    // Auto-close only when every remaining unclosed '(' belongs to a scientific function.
    // Plain grouping parentheses like '(1+1' must be closed explicitly.
    if (parenStack.any((isSciFunc) => !isSciFunc)) {
      return null;
    }

    return value + (')' * parenStack.length);
  }

  void updateResultPreview() {
    final String? prepared = _prepareExpressionForEval(expression);
    if (prepared != null) {
      result = formatResult(calculate(prepared, isDegrees: isDegrees));
    } else {
      result = '0';
    }
  }

  void openHistoryScreen() {
    Navigator.pushNamed(context, AppDrawer.historyRoute);
  }

  void handleSmartParenthesis() {
    if (isResultFinal) {
      expression = '(';
      result = '0';
      isResultFinal = false;
      return;
    }

    if (expression.isEmpty ||
        endsWithOperator(expression) ||
        lastInput(expression) == '(') {
      expression += '(';
    } else if (openParenthesesCount(expression) > 0 &&
        lastInput(expression) != '.') {
      expression += ')';
    } else if (lastInput(expression) != '.') {
      expression += '$multiply(';
    }
    updateResultPreview();
  }

  void onButtonClick(String value) {
    final String token = value == minusSymbol ? '-' : value;

    setState(() {
      if (token == 'AC') {
        expression = '';
        result = '0';
        isResultFinal = false;
        return;
      }

      if (token == backspace) {
        if (expression.isNotEmpty) {
          bool removedMulti = false;
          for (final String multi in _multiCharTokens) {
            if (expression.endsWith(multi)) {
              expression = expression.substring(
                0,
                expression.length - multi.length,
              );
              removedMulti = true;
              break;
            }
          }
          if (!removedMulti) {
            expression = expression.substring(0, expression.length - 1);
          }
          updateResultPreview();
        }
        isResultFinal = false;
        return;
      }

      if (token == parens) {
        handleSmartParenthesis();
        return;
      }

      if (token == '(') {
        if (isResultFinal) {
          expression = '(';
          result = '0';
          isResultFinal = false;
          return;
        }
        if (isValueTerminator(expression)) {
          expression += '$multiply(';
        } else {
          expression += '(';
        }
        updateResultPreview();
        return;
      }

      if (token == ')') {
        if (expression.isEmpty ||
            openParenthesesCount(expression) <= 0 ||
            endsWithOperator(expression) ||
            lastInput(expression) == '(' ||
            lastInput(expression) == '.') {
          return;
        }
        expression += ')';
        updateResultPreview();
        isResultFinal = false;
        return;
      }

      if (token == piSymbol || token == 'e') {
        if (isResultFinal) {
          expression = token;
          isResultFinal = false;
        } else if (isValueTerminator(expression)) {
          expression += '$multiply$token';
        } else {
          expression += token;
        }
        updateResultPreview();
        return;
      }

      final Map<String, String> funcInsertMap = {
        'sin': 'sin(',
        'cos': 'cos(',
        'tan': 'tan(',
        'log': 'log(',
        'ln': 'ln(',
        asinSymbol: '$asinSymbol(',
        acosSymbol: '$acosSymbol(',
        atanSymbol: '$atanSymbol(',
        sqrtSymbol: '$sqrtSymbol(',
        '|x|': 'abs(',
        expX: 'e^(',
      };

      if (funcInsertMap.containsKey(token)) {
        final String insert = funcInsertMap[token]!;
        if (isResultFinal) {
          expression = insert;
          result = '0';
          isResultFinal = false;
        } else if (isValueTerminator(expression)) {
          expression += '$multiply$insert';
        } else {
          expression += insert;
        }
        updateResultPreview();
        return;
      }

      if (token == '1/x') {
        if (isResultFinal) {
          if (result == 'Error') {
            expression = '1$divide(';
            result = '0';
          } else {
            expression = '1$divide($result)';
          }
          isResultFinal = false;
        } else if (isValueTerminator(expression)) {
          expression += '${multiply}1$divide(';
        } else {
          expression += '1$divide(';
        }
        updateResultPreview();
        return;
      }

      if (token == powY || token == pow2 || token == pow3) {
        final String suffix = token == powY
            ? '^'
            : token == pow2
                ? '^2'
                : '^3';
        if (isResultFinal) {
          if (result != 'Error') {
            expression = '$result$suffix';
          }
          isResultFinal = false;
        } else if (isValueTerminator(expression)) {
          expression += suffix;
        }
        updateResultPreview();
        return;
      }

      if (token == 'n!') {
        if (isResultFinal) {
          if (result != 'Error') {
            expression = '$result!';
          }
          isResultFinal = false;
        } else if (isValueTerminator(expression) &&
            lastInput(expression) != '!') {
          expression += '!';
        }
        updateResultPreview();
        return;
      }

      if (token == '=') {
        if (isResultFinal) {
          return;
        }
        final String? prepared = _prepareExpressionForEval(expression);
        if (prepared != null) {
          result = formatResult(calculate(prepared, isDegrees: isDegrees));
          isResultFinal = true;
          if (result != 'Error') {
            HistoryStore.instance.add(
              HistoryItem(
                mode: isScientific
                    ? HistoryMode.scientific
                    : HistoryMode.basic,
                expression: prepared,
                displayExpression: formatDisplayExpression(prepared),
                result: result,
                displayResult: formatWithCommas(result),
                isDegrees: isDegrees,
                timestamp: DateTime.now(),
              ),
            );
          }
        }
        return;
      }

      if (isMathOperator(token)) {
        if (isResultFinal) {
          if (result == 'Error') {
            expression = token == '-' ? '-' : '';
            result = '0';
          } else {
            expression = result + token;
          }
          isResultFinal = false;
          return;
        }

        if (expression.isEmpty) {
          if (token == '-') {
            expression = token;
          }
          isResultFinal = false;
          return;
        }

        if (endsWithOperator(expression)) {
          if (expression.length == 1 ||
              expression[expression.length - 2] == '(') {
            return;
          }
          final int opLen = expression.endsWith('mod') ? 3 : 1;
          expression =
              expression.substring(0, expression.length - opLen) + token;
          isResultFinal = false;
          return;
        }

        if (lastInput(expression) == '(' && token != '-') {
          return;
        }
      }

      if (token == '.' && !isResultFinal && hasDotInCurrentNumber()) {
        return;
      }

      if (isResultFinal) {
        if (isNumberOrDot(token)) {
          expression = token == '.' ? '0.' : token;
          result = formatResult(calculate(expression, isDegrees: isDegrees));
        }
        isResultFinal = false;
      } else {
        if (isNumberOrDot(token) &&
            expression.isNotEmpty &&
            (lastInput(expression) == ')' ||
                lastInput(expression) == piSymbol ||
                lastInput(expression) == 'e' ||
                lastInput(expression) == '!')) {
          expression += '$multiply${token == '.' ? '0.' : token}';
        } else if (token == '.' &&
            (expression.isEmpty ||
                endsWithOperator(expression) ||
                lastInput(expression) == '(')) {
          expression += '0.';
        } else {
          expression += token;
        }
      }

      final String? prepared = _prepareExpressionForEval(expression);
      if (prepared != null) {
        result = formatResult(calculate(prepared, isDegrees: isDegrees));
      }
    });
  }

  Widget _buildAnglePill({
    required String label,
    required bool isActive,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final Color bgColor = isActive
        ? (isDark ? const Color(0xFF2A1F52) : const Color(0xFFEDE9FE))
        : (isDark ? const Color(0xFF152441) : Colors.white);
    final Color borderColor = isActive
        ? (isDark ? const Color(0xFF7C3AED) : const Color(0xFF8B5CF6))
        : (isDark ? const Color(0xFF23375C) : const Color(0xFFDCE5F2));
    final Color textColor = isActive
        ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9))
        : (isDark ? const Color(0xFF8EA0BE) : const Color(0xFF64748B));

    return Material(
      color: bgColor,
      shape: StadiumBorder(
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCircleIconButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color bgColor,
    required Color borderColor,
    required Color iconColor,
    double size = 40,
    String? tooltip,
  }) {
    final Widget button = Material(
      color: bgColor,
      shape: CircleBorder(side: BorderSide(color: borderColor, width: 1)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: iconColor, size: 20),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip, child: button);
    }
    return button;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    // Palette matched to mockup (dark) + clean companion light theme
    final Color bgColor =
        isDark ? const Color(0xFF0B1426) : const Color(0xFFF3F6FB);
    final Color headerBtnBg =
        isDark ? const Color(0xFF152441) : Colors.white;
    final Color headerBtnBorder =
        isDark ? const Color(0xFF23375C) : const Color(0xFFDCE5F2);
    final Color primaryText =
        isDark ? Colors.white : const Color(0xFF0F172A);
    final Color mutedText =
        isDark ? const Color(0xFF8EA0BE) : const Color(0xFF64748B);

    final Color resultValueColor = result == 'Error'
        ? (isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48))
        : (isResultFinal ? primaryText : mutedText);

    final Color modePillBg =
        isDark ? const Color(0xFF16294A) : const Color(0xFFE0F2FE);
    final Color modePillBorder =
        isDark ? const Color(0xFF243E6B) : const Color(0xFFBAE6FD);
    final Color modePillText =
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0369A1);

    final Color numBtnBg =
        isDark ? const Color(0xFF12213C) : Colors.white;
    final Color numBtnBorder =
        isDark ? const Color(0xFF213459) : const Color(0xFFDCE5F2);

    final Color opBtnBg =
        isDark ? const Color(0xFF1A2D54) : const Color(0xFFE2EBF8);
    final Color opBtnBorder =
        isDark ? const Color(0xFF284274) : const Color(0xFFCAD8EE);
    final Color opBtnText =
        isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    const LinearGradient equalsGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color(0xFF2EE6D6),
        Color(0xFF38BDF8),
        Color(0xFFA78BFA),
      ],
    );

    final LinearGradient resultGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: isDark
          ? const [
              Color(0xFF2EE6D6),
              Color(0xFF38BDF8),
              Color(0xFFA78BFA),
            ]
          : const [
              Color(0xFF0D9488),
              Color(0xFF0284C7),
              Color(0xFF7C3AED),
            ],
    );

    final List<List<String>> basicKeypadRows = const [
      ['AC', backspace, '%', divide],
      ['7', '8', '9', multiply],
      ['4', '5', '6', minusSymbol],
      ['1', '2', '3', '+'],
      [parens, '0', '.', '='],
    ];

    final List<List<String>> sciTopRows = const [
      ['AC', backspace, piSymbol, 'e', 'mod'],
      ['sin', 'cos', 'tan', 'log', 'ln'],
      [asinSymbol, acosSymbol, atanSymbol, sqrtSymbol, powY],
      [pow2, pow3, '1/x', 'n!', '|x|'],
      [expX, '(', ')', '%', '00'],
    ];

    final List<List<String>> sciBottomRows = const [
      ['7', '8', '9', divide],
      ['4', '5', '6', multiply],
      ['1', '2', '3', minusSymbol],
      ['0', '.', '+', '='],
    ];

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: false,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.basicCalculatorRoute,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            children: [
              // TOP HEADER
              Row(
                children: [
                  _buildCircleIconButton(
                    icon: Icons.menu,
                    bgColor: headerBtnBg,
                    borderColor: headerBtnBorder,
                    iconColor: primaryText,
                    tooltip: 'Menu',
                    onTap: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      scaffoldKey.currentState?.openDrawer();
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'CalcVerse',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  _buildCircleIconButton(
                    icon: Icons.history,
                    bgColor: headerBtnBg,
                    borderColor: headerBtnBorder,
                    iconColor: primaryText,
                    tooltip: 'History',
                    onTap: openHistoryScreen,
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // MODE PILL ROW
              Row(
                children: [
                  Theme(
                    data: Theme.of(context).copyWith(
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                    ),
                    child: PopupMenuButton<String>(
                      tooltip: 'Switch mode',
                      position: PopupMenuPosition.under,
                      offset: const Offset(0, 6),
                      elevation: 12,
                      color: isDark ? const Color(0xFF101E38) : Colors.white,
                      surfaceTintColor: Colors.transparent,
                      menuPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      constraints: const BoxConstraints(minWidth: 220),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF23375C)
                              : const Color(0xFFDCE5F2),
                          width: 1,
                        ),
                      ),
                      onOpened: () => setState(() => isModeMenuOpen = true),
                      onCanceled: () => setState(() => isModeMenuOpen = false),
                      onSelected: (value) {
                        setState(() {
                          isModeMenuOpen = false;
                          isScientific = value == 'scientific';
                        });
                      },
                      itemBuilder: (context) {
                        final Color activeBg = isDark
                            ? const Color(0xFF182B4E)
                            : const Color(0xFFE0F2FE);
                        final Color activeColor = isDark
                            ? const Color(0xFF2DD4BF)
                            : const Color(0xFF0284C7);
                        return _modeItems.map((item) {
                          final String value = item['value'] as String;
                          final bool isCurrent =
                              isScientific ? value == 'scientific' : value == 'basic';
                          final Color itemColor =
                              isCurrent ? activeColor : primaryText;

                          return PopupMenuItem<String>(
                            value: value,
                            height: 46,
                            padding: EdgeInsets.zero,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? activeBg
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    item['icon'] as IconData,
                                    size: 18,
                                    color: itemColor,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      item['title'] as String,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isCurrent
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: itemColor,
                                      ),
                                    ),
                                  ),
                                  if (isCurrent)
                                    Icon(
                                      Icons.check,
                                      size: 17,
                                      color: activeColor,
                                    ),
                                ],
                              ),
                            ),
                          );
                        }).toList();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: ShapeDecoration(
                          color: modePillBg,
                          shape: StadiumBorder(
                            side: BorderSide(color: modePillBorder, width: 1),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isScientific
                                  ? Icons.functions
                                  : Icons.calculate_outlined,
                              size: 16,
                              color: modePillText,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isScientific ? 'Scientific' : 'Basic',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: modePillText,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              isModeMenuOpen
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 16,
                              color: modePillText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (isScientific) ...[
                    const Spacer(),
                    _buildAnglePill(
                      label: 'RAD',
                      isActive: !isDegrees,
                      isDark: isDark,
                      onTap: () {
                        if (!isDegrees) return;
                        setState(() {
                          isDegrees = false;
                          updateResultPreview();
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildAnglePill(
                      label: 'DEG',
                      isActive: isDegrees,
                      isDark: isDark,
                      onTap: () {
                        if (isDegrees) return;
                        setState(() {
                          isDegrees = true;
                          updateResultPreview();
                        });
                      },
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 14),

              // DISPLAY (bottom-right aligned expression + result)
              Expanded(
                flex: isScientific ? 3 : 5,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: isScientific ? 4 : 12,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 100),
                        style: TextStyle(
                          fontSize: isScientific
                              ? (isResultFinal ? 20 : 34)
                              : (isResultFinal ? 28 : 48),
                          fontWeight: isResultFinal
                              ? FontWeight.w400
                              : FontWeight.bold,
                          color: isResultFinal ? mutedText : primaryText,
                        ),
                        child: Text(
                          formatDisplayExpression(expression),
                          maxLines: isScientific ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                        ),
                      ),
                      SizedBox(height: isScientific ? 4 : 8),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 100),
                        style: TextStyle(
                          fontSize: isScientific
                              ? (isResultFinal ? 40 : 24)
                              : (isResultFinal ? 56 : 30),
                          fontWeight: isResultFinal
                              ? FontWeight.bold
                              : FontWeight.w400,
                          color: resultValueColor,
                        ),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: result == 'Error'
                                ? Text(
                                    formatWithCommas(result),
                                    maxLines: 1,
                                    textAlign: TextAlign.right,
                                  )
                                : ShaderMask(
                                    blendMode: BlendMode.srcIn,
                                    shaderCallback: (bounds) =>
                                        resultGradient.createShader(
                                      Rect.fromLTWH(
                                        0,
                                        0,
                                        bounds.width,
                                        bounds.height,
                                      ),
                                    ),
                                    child: Text(
                                      formatWithCommas(result),
                                      maxLines: 1,
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // KEYPAD GRID
              Expanded(
                flex: isScientific ? 8 : 6,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (!isScientific) {
                      const double gap = 10;
                      const int rowCount = 5;
                      final double rowHeight =
                          (constraints.maxHeight - gap * (rowCount - 1)) /
                              rowCount;
                      final double radius = rowHeight * 0.46;

                      return Column(
                        children: [
                          for (int r = 0; r < basicKeypadRows.length; r++) ...[
                            SizedBox(
                              height: rowHeight,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (int c = 0;
                                      c < basicKeypadRows[r].length;
                                      c++) ...[
                                    Expanded(
                                      child: _buildKeypadButton(
                                        label: basicKeypadRows[r][c],
                                        radius: radius,
                                        numBtnBg: numBtnBg,
                                        numBtnBorder: numBtnBorder,
                                        opBtnBg: opBtnBg,
                                        opBtnBorder: opBtnBorder,
                                        opBtnText: opBtnText,
                                        clearBtnBg: clearBtnBg,
                                        clearBtnBorder: clearBtnBorder,
                                        clearBtnText: clearBtnText,
                                        primaryText: primaryText,
                                        equalsGradient: equalsGradient,
                                      ),
                                    ),
                                    if (c < basicKeypadRows[r].length - 1)
                                      const SizedBox(width: gap),
                                  ],
                                ],
                              ),
                            ),
                            if (r < basicKeypadRows.length - 1)
                              const SizedBox(height: gap),
                          ],
                        ],
                      );
                    }

                    // SCIENTIFIC KEYPAD (5x5 functions + 4x4 numbers)
                    const double hGap = 7;
                    const double vGap = 6;
                    const double blockGap = 10;
                    final int totalRows =
                        sciTopRows.length + sciBottomRows.length;
                    final double rowHeight = (constraints.maxHeight -
                            vGap * (totalRows - 2) -
                            blockGap) /
                        totalRows;
                    final double radius = rowHeight * 0.46;

                    Widget buildSciRow(
                      List<String> row, {
                      required bool isFunctionBlock,
                    }) {
                      return SizedBox(
                        height: rowHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int c = 0; c < row.length; c++) ...[
                              Expanded(
                                child: _buildKeypadButton(
                                  label: row[c],
                                  radius: radius,
                                  isCompact: true,
                                  forceOpStyle: isFunctionBlock,
                                  numBtnBg: numBtnBg,
                                  numBtnBorder: numBtnBorder,
                                  opBtnBg: opBtnBg,
                                  opBtnBorder: opBtnBorder,
                                  opBtnText: opBtnText,
                                  clearBtnBg: clearBtnBg,
                                  clearBtnBorder: clearBtnBorder,
                                  clearBtnText: clearBtnText,
                                  primaryText: primaryText,
                                  equalsGradient: equalsGradient,
                                ),
                              ),
                              if (c < row.length - 1)
                                const SizedBox(width: hGap),
                            ],
                          ],
                        ),
                      );
                    }

                    return Column(
                      children: [
                        for (int r = 0; r < sciTopRows.length; r++) ...[
                          buildSciRow(sciTopRows[r], isFunctionBlock: true),
                          if (r < sciTopRows.length - 1)
                            const SizedBox(height: vGap),
                        ],
                        const SizedBox(height: blockGap),
                        for (int r = 0; r < sciBottomRows.length; r++) ...[
                          buildSciRow(sciBottomRows[r], isFunctionBlock: false),
                          if (r < sciBottomRows.length - 1)
                            const SizedBox(height: vGap),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadButton({
    required String label,
    required double radius,
    bool isCompact = false,
    bool forceOpStyle = false,
    required Color numBtnBg,
    required Color numBtnBorder,
    required Color opBtnBg,
    required Color opBtnBorder,
    required Color opBtnText,
    required Color clearBtnBg,
    required Color clearBtnBorder,
    required Color clearBtnText,
    required Color primaryText,
    required LinearGradient equalsGradient,
  }) {
    if (label == 'AC') {
      return CalcButton(
        text: 'AC',
        color: clearBtnBg,
        borderColor: clearBtnBorder,
        textColor: clearBtnText,
        fontSize: isCompact ? 14 : 21,
        borderRadius: radius,
        onTap: () => onButtonClick('AC'),
      );
    }

    if (label == backspace) {
      return CalcButton(
        icon: Icons.backspace_outlined,
        color: clearBtnBg,
        borderColor: clearBtnBorder,
        textColor: clearBtnText,
        iconSize: isCompact ? 18 : 22,
        borderRadius: radius,
        onTap: () => onButtonClick(backspace),
      );
    }

    if (label == '=') {
      return CalcButton(
        text: '=',
        gradient: equalsGradient,
        borderColor: Colors.transparent,
        textColor: const Color(0xFF0B1426),
        fontSize: isCompact ? 24 : 28,
        borderRadius: radius,
        onTap: () => onButtonClick('='),
      );
    }

    final bool isOp = forceOpStyle ||
        label == '%' ||
        label == divide ||
        label == multiply ||
        label == minusSymbol ||
        label == '+';

    if (isOp) {
      final double sciFontSize = label.length >= 4
          ? 13
          : label.length == 3
              ? 14
              : 16;
      return CalcButton(
        text: label,
        color: opBtnBg,
        borderColor: opBtnBorder,
        textColor: forceOpStyle ? primaryText : opBtnText,
        fontSize: isCompact ? (forceOpStyle ? sciFontSize : 20) : 24,
        borderRadius: radius,
        onTap: () => onButtonClick(label),
      );
    }

    return CalcButton(
      text: label,
      color: numBtnBg,
      borderColor: numBtnBorder,
      textColor: primaryText,
      fontSize: isCompact ? 19 : (label == parens ? 20 : 25),
      borderRadius: radius,
      onTap: () => onButtonClick(label),
    );
  }
}
