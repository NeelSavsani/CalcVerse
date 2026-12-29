import 'dart:math';

import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';
import '../widgets/calculate_button.dart';

enum _GeoShape {
  circle('Circle'),
  rectangle('Rectangle'),
  triangle('Triangle'),
  cube('Cube'),
  cylinder('Cylinder'),
  sphere('Sphere'),
  cone('Cone');

  final String label;
  const _GeoShape(this.label);
}

class _ResultEntry {
  final String label;
  final String value;
  final Color color;

  const _ResultEntry({
    required this.label,
    required this.value,
    required this.color,
  });
}

class GeoScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const GeoScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<GeoScreen> createState() => _GeoScreenState();
}

class _GeoScreenState extends State<GeoScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  _GeoShape selectedShape = _GeoShape.circle;
  bool isShapeMenuOpen = false;
  bool _hasCalculated = false;
  bool _didRestoreHistory = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didRestoreHistory) {
      return;
    }
    _didRestoreHistory = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is HistoryItem && args.mode == HistoryMode.geometry) {
      final Map<String, dynamic> inputs = args.inputs;
      final String? shapeName = inputs['shape'] as String?;
      if (shapeName != null) {
        selectedShape = _GeoShape.values.firstWhere(
          (s) => s.name == shapeName,
          orElse: () => _GeoShape.circle,
        );
      }
      final Map<String, dynamic> vals = inputs['values'] is Map
          ? Map<String, dynamic>.from(inputs['values'] as Map)
          : const {};
      switch (selectedShape) {
        case _GeoShape.circle:
          circleRadius.text = vals['r'] as String? ?? '';
          break;
        case _GeoShape.rectangle:
          rectLength.text = vals['l'] as String? ?? '';
          rectWidth.text = vals['w'] as String? ?? '';
          break;
        case _GeoShape.triangle:
          triA.text = vals['a'] as String? ?? '';
          triB.text = vals['b'] as String? ?? '';
          triC.text = vals['c'] as String? ?? '';
          break;
        case _GeoShape.cube:
          cubeSide.text = vals['s'] as String? ?? '';
          break;
        case _GeoShape.cylinder:
          cylRadius.text = vals['r'] as String? ?? '';
          cylHeight.text = vals['h'] as String? ?? '';
          break;
        case _GeoShape.sphere:
          sphereRadius.text = vals['r'] as String? ?? '';
          break;
        case _GeoShape.cone:
          coneHeight.text = vals['h'] as String? ?? '';
          coneRadius.text = vals['r'] as String? ?? '';
          break;
      }
      _hasCalculated = true;
    }
  }

  // Controllers
  final TextEditingController circleRadius = TextEditingController();
  final TextEditingController rectLength = TextEditingController();
  final TextEditingController rectWidth = TextEditingController();
  final TextEditingController triA = TextEditingController();
  final TextEditingController triB = TextEditingController();
  final TextEditingController triC = TextEditingController();
  final TextEditingController cubeSide = TextEditingController();
  final TextEditingController cylRadius = TextEditingController();
  final TextEditingController cylHeight = TextEditingController();
  final TextEditingController sphereRadius = TextEditingController();
  final TextEditingController coneHeight = TextEditingController();
  final TextEditingController coneRadius = TextEditingController();

  @override
  void dispose() {
    for (final controller in [
      circleRadius,
      rectLength,
      rectWidth,
      triA,
      triB,
      triC,
      cubeSide,
      cylRadius,
      cylHeight,
      sphereRadius,
      coneHeight,
      coneRadius,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _parsePositive(TextEditingController c) {
    final String raw = c.text.trim();
    if (raw.isEmpty) {
      return null;
    }
    final double? val = double.tryParse(raw);
    if (val == null || val <= 0 || !val.isFinite) {
      return null;
    }
    return val;
  }

  String _fmt(double n) {
    if (n.isNaN || n.isInfinite) {
      return '—';
    }
    final String fixed = n.toStringAsFixed(2);
    if (fixed.contains('e') || fixed.contains('E')) {
      return fixed;
    }
    return fixed;
  }

  void _clearCurrent() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _hasCalculated = false;
      switch (selectedShape) {
        case _GeoShape.circle:
          circleRadius.clear();
          break;
        case _GeoShape.rectangle:
          rectLength.clear();
          rectWidth.clear();
          break;
        case _GeoShape.triangle:
          triA.clear();
          triB.clear();
          triC.clear();
          break;
        case _GeoShape.cube:
          cubeSide.clear();
          break;
        case _GeoShape.cylinder:
          cylRadius.clear();
          cylHeight.clear();
          break;
        case _GeoShape.sphere:
          sphereRadius.clear();
          break;
        case _GeoShape.cone:
          coneHeight.clear();
          coneRadius.clear();
          break;
      }
    });
  }

  (String primary, String secondary) _shapeFormulas(_GeoShape shape) {
    switch (shape) {
      case _GeoShape.circle:
        return ('A = πr²', 'P = 2πr   •   d = 2r');
      case _GeoShape.rectangle:
        return ('A = l × w', 'P = 2(l + w)   •   d = √(l² + w²)');
      case _GeoShape.triangle:
        return ('A = √(s(s−a)(s−b)(s−c))', 'P = a + b + c');
      case _GeoShape.cube:
        return ('V = s³', 'SA = 6s²');
      case _GeoShape.cylinder:
        return ('V = πr²h', 'CSA = 2πrh   •   TSA = 2πr(r + h)');
      case _GeoShape.sphere:
        return ('V = (4/3)πr³', 'SA = 4πr²');
      case _GeoShape.cone:
        return ('V = (1/3)πr²h', 'l = √(r² + h²)   •   TSA = πr(r + l)');
    }
  }

  (List<_ResultEntry>, String?) _computeResults({
    required Color cyan,
    required Color mint,
    required Color violet,
  }) {
    switch (selectedShape) {
      case _GeoShape.circle:
        final double? r = _parsePositive(circleRadius);
        return (
          [
            _ResultEntry(
              label: 'Area',
              value: r != null ? _fmt(pi * r * r) : '—',
              color: cyan,
            ),
            _ResultEntry(
              label: 'Perimeter',
              value: r != null ? _fmt(2 * pi * r) : '—',
              color: mint,
            ),
            _ResultEntry(
              label: 'Diameter',
              value: r != null ? _fmt(2 * r) : '—',
              color: violet,
            ),
          ],
          null,
        );

      case _GeoShape.rectangle:
        final double? l = _parsePositive(rectLength);
        final double? w = _parsePositive(rectWidth);
        final bool valid = l != null && w != null;
        return (
          [
            _ResultEntry(
              label: 'Area',
              value: valid ? _fmt(l * w) : '—',
              color: cyan,
            ),
            _ResultEntry(
              label: 'Perimeter',
              value: valid ? _fmt(2 * (l + w)) : '—',
              color: mint,
            ),
            _ResultEntry(
              label: 'Diagonal',
              value: valid ? _fmt(sqrt(l * l + w * w)) : '—',
              color: violet,
            ),
          ],
          null,
        );

      case _GeoShape.triangle:
        final double? a = _parsePositive(triA);
        final double? b = _parsePositive(triB);
        final double? c = _parsePositive(triC);
        if (a == null || b == null || c == null) {
          return (
            [
              _ResultEntry(label: 'Area', value: '—', color: cyan),
              _ResultEntry(label: 'Perimeter', value: '—', color: mint),
            ],
            null,
          );
        }
        if (a + b <= c || a + c <= b || b + c <= a) {
          return (
            [
              _ResultEntry(label: 'Area', value: '—', color: cyan),
              _ResultEntry(label: 'Perimeter', value: '—', color: mint),
            ],
            'Invalid triangle: sum of any 2 sides must exceed the 3rd.',
          );
        }
        final double s = (a + b + c) / 2;
        final double area = sqrt(s * (s - a) * (s - b) * (s - c));
        return (
          [
            _ResultEntry(label: 'Area', value: _fmt(area), color: cyan),
            _ResultEntry(label: 'Perimeter', value: _fmt(a + b + c), color: mint),
          ],
          null,
        );

      case _GeoShape.cube:
        final double? s = _parsePositive(cubeSide);
        return (
          [
            _ResultEntry(
              label: 'Volume',
              value: s != null ? _fmt(pow(s, 3).toDouble()) : '—',
              color: cyan,
            ),
            _ResultEntry(
              label: 'Surface Area',
              value: s != null ? _fmt(6 * s * s) : '—',
              color: mint,
            ),
          ],
          null,
        );

      case _GeoShape.cylinder:
        final double? r = _parsePositive(cylRadius);
        final double? h = _parsePositive(cylHeight);
        final bool valid = r != null && h != null;
        return (
          [
            _ResultEntry(
              label: 'Volume',
              value: valid ? _fmt(pi * r * r * h) : '—',
              color: cyan,
            ),
            _ResultEntry(
              label: 'Curved SA',
              value: valid ? _fmt(2 * pi * r * h) : '—',
              color: mint,
            ),
            _ResultEntry(
              label: 'Total SA',
              value: valid ? _fmt(2 * pi * r * (r + h)) : '—',
              color: violet,
            ),
          ],
          null,
        );

      case _GeoShape.sphere:
        final double? r = _parsePositive(sphereRadius);
        return (
          [
            _ResultEntry(
              label: 'Volume',
              value: r != null ? _fmt((4 / 3) * pi * pow(r, 3)) : '—',
              color: cyan,
            ),
            _ResultEntry(
              label: 'Surface Area',
              value: r != null ? _fmt(4 * pi * r * r) : '—',
              color: mint,
            ),
          ],
          null,
        );

      case _GeoShape.cone:
        final double? h = _parsePositive(coneHeight);
        final double? r = _parsePositive(coneRadius);
        final bool valid = h != null && r != null;
        final double? l = valid ? sqrt(r * r + h * h) : null;
        return (
          [
            _ResultEntry(
              label: 'Volume',
              value: valid ? _fmt((1 / 3) * pi * r * r * h) : '—',
              color: cyan,
            ),
            _ResultEntry(
              label: 'Slant Height',
              value: l != null ? _fmt(l) : '—',
              color: mint,
            ),
            _ResultEntry(
              label: 'Total SA',
              value: (valid && l != null) ? _fmt(pi * r * (r + l)) : '—',
              color: violet,
            ),
          ],
          null,
        );
    }
  }

  void _calculateAndSave({
    required Color cyan,
    required Color mint,
    required Color violet,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _hasCalculated = true);
    final (results, errorMessage) = _computeResults(
      cyan: cyan,
      mint: mint,
      violet: violet,
    );
    if (errorMessage != null || results.any((r) => r.value == '—')) {
      return;
    }
    final Map<String, String> values;
    final String summaryInput;
    switch (selectedShape) {
      case _GeoShape.circle:
        final String r = circleRadius.text.trim();
        values = {'r': r};
        summaryInput = 'Circle • r=$r';
        break;
      case _GeoShape.rectangle:
        final String l = rectLength.text.trim();
        final String w = rectWidth.text.trim();
        values = {'l': l, 'w': w};
        summaryInput = 'Rectangle • l=$l, w=$w';
        break;
      case _GeoShape.triangle:
        final String a = triA.text.trim();
        final String b = triB.text.trim();
        final String c = triC.text.trim();
        values = {'a': a, 'b': b, 'c': c};
        summaryInput = 'Triangle • a=$a, b=$b, c=$c';
        break;
      case _GeoShape.cube:
        final String s = cubeSide.text.trim();
        values = {'s': s};
        summaryInput = 'Cube • s=$s';
        break;
      case _GeoShape.cylinder:
        final String r = cylRadius.text.trim();
        final String h = cylHeight.text.trim();
        values = {'r': r, 'h': h};
        summaryInput = 'Cylinder • r=$r, h=$h';
        break;
      case _GeoShape.sphere:
        final String r = sphereRadius.text.trim();
        values = {'r': r};
        summaryInput = 'Sphere • r=$r';
        break;
      case _GeoShape.cone:
        final String h = coneHeight.text.trim();
        final String r = coneRadius.text.trim();
        values = {'h': h, 'r': r};
        summaryInput = 'Cone • h=$h, r=$r';
        break;
    }
    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.geometry,
        expression: summaryInput,
        displayExpression: summaryInput,
        result: results.first.value,
        displayResult: results.map((r) => '${r.label}: ${r.value}').join(' • '),
        timestamp: DateTime.now(),
        inputs: {
          'shape': selectedShape.name,
          'values': values,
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

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required Color fillColor,
    required Color textColor,
    required Color hintColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: hintColor,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: hintColor,
                fontWeight: FontWeight.w500,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
            onChanged: (_) {
              if (_hasCalculated) {
                setState(() => _hasCalculated = false);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInputsForShape({
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
  }) {
    switch (selectedShape) {
      case _GeoShape.circle:
        return _buildInputField(
          label: 'Radius (r)',
          controller: circleRadius,
          hint: 'e.g. 5',
          fillColor: inputBg,
          textColor: primaryText,
          hintColor: mutedText,
        );

      case _GeoShape.rectangle:
        return Row(
          children: [
            Expanded(
              child: _buildInputField(
                label: 'Length (l)',
                controller: rectLength,
                hint: 'e.g. 8',
                fillColor: inputBg,
                textColor: primaryText,
                hintColor: mutedText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInputField(
                label: 'Width (w)',
                controller: rectWidth,
                hint: 'e.g. 4',
                fillColor: inputBg,
                textColor: primaryText,
                hintColor: mutedText,
              ),
            ),
          ],
        );

      case _GeoShape.triangle:
        return Row(
          children: [
            Expanded(
              child: _buildInputField(
                label: 'Side a',
                controller: triA,
                hint: '3',
                fillColor: inputBg,
                textColor: primaryText,
                hintColor: mutedText,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildInputField(
                label: 'Side b',
                controller: triB,
                hint: '4',
                fillColor: inputBg,
                textColor: primaryText,
                hintColor: mutedText,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildInputField(
                label: 'Side c',
                controller: triC,
                hint: '5',
                fillColor: inputBg,
                textColor: primaryText,
                hintColor: mutedText,
              ),
            ),
          ],
        );

      case _GeoShape.cube:
        return _buildInputField(
          label: 'Side (s)',
          controller: cubeSide,
          hint: 'e.g. 5',
          fillColor: inputBg,
          textColor: primaryText,
          hintColor: mutedText,
        );

      case _GeoShape.cylinder:
        return Row(
          children: [
            Expanded(
              child: _buildInputField(
                label: 'Radius (r)',
                controller: cylRadius,
                hint: 'e.g. 3',
                fillColor: inputBg,
                textColor: primaryText,
                hintColor: mutedText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInputField(
                label: 'Height (h)',
                controller: cylHeight,
                hint: 'e.g. 7',
                fillColor: inputBg,
                textColor: primaryText,
                hintColor: mutedText,
              ),
            ),
          ],
        );

      case _GeoShape.sphere:
        return _buildInputField(
          label: 'Radius (r)',
          controller: sphereRadius,
          hint: 'e.g. 5',
          fillColor: inputBg,
          textColor: primaryText,
          hintColor: mutedText,
        );

      case _GeoShape.cone:
        return Row(
          children: [
            Expanded(
              child: _buildInputField(
                label: 'Height (h)',
                controller: coneHeight,
                hint: 'e.g. 7',
                fillColor: inputBg,
                textColor: primaryText,
                hintColor: mutedText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInputField(
                label: 'Radius (r)',
                controller: coneRadius,
                hint: 'e.g. 3',
                fillColor: inputBg,
                textColor: primaryText,
                hintColor: mutedText,
              ),
            ),
          ],
        );
    }
  }

  Widget _buildResultCard({
    required _ResultEntry entry,
    required Color cardColor,
    required Color borderColor,
    required Color mutedText,
  }) {
    return _buildCard(
      color: cardColor,
      borderColor: borderColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              entry.value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: entry.color,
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

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final (primaryFormula, secondaryFormula) = _shapeFormulas(selectedShape);
    final (rawResults, rawErrorMessage) = _computeResults(
      cyan: cyan,
      mint: mint,
      violet: violet,
    );
    final List<_ResultEntry> results = _hasCalculated
        ? rawResults
        : rawResults
            .map(
              (r) => _ResultEntry(label: r.label, value: '—', color: r.color),
            )
            .toList();
    final String? errorMessage = _hasCalculated ? rawErrorMessage : null;

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.geometryRoute,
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
                      'Geometry',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                  ),
                  Theme(
                    data: Theme.of(context).copyWith(
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                    ),
                    child: PopupMenuButton<_GeoShape>(
                      tooltip: 'Select shape',
                      position: PopupMenuPosition.under,
                      offset: const Offset(0, 6),
                      elevation: 12,
                      color: cardColor,
                      surfaceTintColor: Colors.transparent,
                      menuPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      constraints: const BoxConstraints(minWidth: 190),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: borderColor, width: 1),
                      ),
                      onOpened: () => setState(() => isShapeMenuOpen = true),
                      onCanceled: () => setState(() => isShapeMenuOpen = false),
                      onSelected: (shape) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        setState(() {
                          isShapeMenuOpen = false;
                          selectedShape = shape;
                          _hasCalculated = false;
                        });
                      },
                      itemBuilder: (context) {
                        final Color activeBg = isDark
                            ? const Color(0xFF182B4E)
                            : const Color(0xFFE0F2FE);
                        final Color activeColor = isDark
                            ? const Color(0xFF2DD4BF)
                            : const Color(0xFF0284C7);
                        return _GeoShape.values.map((shape) {
                          final bool isCurrent = shape == selectedShape;
                          final Color itemColor =
                              isCurrent ? activeColor : primaryText;

                          return PopupMenuItem<_GeoShape>(
                            value: shape,
                            height: 44,
                            padding: EdgeInsets.zero,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    isCurrent ? activeBg : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      shape.label,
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
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: ShapeDecoration(
                          color: headerBtnBg,
                          shape: StadiumBorder(
                            side: BorderSide(color: borderColor, width: 1),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              selectedShape.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: primaryText,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              isShapeMenuOpen
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 16,
                              color: mutedText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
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

              const SizedBox(height: 16),

              // DIAGRAM & FORMULAS CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                child: Row(
                  children: [
                    SizedBox(
                      width: 112,
                      height: 92,
                      child: CustomPaint(
                        painter: _GeoShapePainter(
                          shape: selectedShape,
                          lineColor: cyan,
                          accentColor: mint,
                          secondaryColor: violet,
                          labelColor: mutedText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Formulas',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: mutedText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              primaryFormula,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            secondaryFormula,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // INPUTS CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildInputsForShape(
                      inputBg: inputBg,
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                    const SizedBox(height: 14),
                    CalculateButton(
                      onPressed: () => _calculateAndSave(
                        cyan: cyan,
                        mint: mint,
                        violet: violet,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: _clearCurrent,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: clearBtnBg,
                          foregroundColor: clearBtnText,
                          elevation: 3,
                          shadowColor: Colors.black.withValues(alpha: 0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: clearBtnBorder, width: 1.5),
                          ),
                        ),
                        child: const Text(
                          'AC',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (errorMessage != null) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    errorMessage,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: clearBtnText,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // RESULTS
              Row(
                children: [
                  Expanded(
                    child: _buildResultCard(
                      entry: results[0],
                      cardColor: cardColor,
                      borderColor: borderColor,
                      mutedText: mutedText,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildResultCard(
                      entry: results[1],
                      cardColor: cardColor,
                      borderColor: borderColor,
                      mutedText: mutedText,
                    ),
                  ),
                ],
              ),
              if (results.length > 2) ...[
                const SizedBox(height: 12),
                _buildResultCard(
                  entry: results[2],
                  cardColor: cardColor,
                  borderColor: borderColor,
                  mutedText: mutedText,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GeoShapePainter extends CustomPainter {
  final _GeoShape shape;
  final Color lineColor;
  final Color accentColor;
  final Color secondaryColor;
  final Color labelColor;

  _GeoShapePainter({
    required this.shape,
    required this.lineColor,
    required this.accentColor,
    required this.secondaryColor,
    required this.labelColor,
  });

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const double dash = 4;
    const double gap = 3;
    final double dist = (p2 - p1).distance;
    if (dist == 0) return;
    final Offset dir = (p2 - p1) / dist;
    double curr = 0;
    while (curr < dist) {
      final double end = min(curr + dash, dist);
      canvas.drawLine(p1 + dir * curr, p1 + dir * end, paint);
      curr += dash + gap;
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    Color color, {
    bool bold = true,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;

    final Paint fill = Paint()
      ..color = lineColor.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final Paint dashed = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final double cx = size.width / 2;
    final double cy = size.height / 2;

    switch (shape) {
      case _GeoShape.circle:
        final double r = min(size.width, size.height) * 0.39;
        canvas.drawCircle(Offset(cx, cy), r, fill);
        canvas.drawCircle(Offset(cx, cy), r, stroke);
        _drawDashedLine(canvas, Offset(cx, cy), Offset(cx + r, cy), dashed);
        canvas.drawCircle(Offset(cx, cy), 2.5, Paint()..color = accentColor);
        _drawLabel(canvas, 'r', Offset(cx + r * 0.5, cy - 10), accentColor);
        break;

      case _GeoShape.rectangle:
        final Rect rect = Rect.fromCenter(
          center: Offset(cx, cy - 2),
          width: size.width * 0.78,
          height: size.height * 0.56,
        );
        canvas.drawRect(rect, fill);
        canvas.drawRect(rect, stroke);
        _drawDashedLine(canvas, rect.bottomLeft, rect.topRight, dashed);
        _drawLabel(canvas, 'l', Offset(cx, rect.bottom + 11), labelColor);
        _drawLabel(
          canvas,
          'w',
          Offset(rect.right + 10, cy - 2),
          secondaryColor,
        );
        break;

      case _GeoShape.triangle:
        final Offset top = Offset(cx, 12);
        final Offset bl = Offset(14, size.height - 18);
        final Offset br = Offset(size.width - 14, size.height - 18);
        final Path path = Path()
          ..moveTo(top.dx, top.dy)
          ..lineTo(bl.dx, bl.dy)
          ..lineTo(br.dx, br.dy)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, stroke);
        _drawLabel(canvas, 'a', Offset((top.dx + bl.dx) / 2 - 10, cy), labelColor);
        _drawLabel(canvas, 'b', Offset(cx, bl.dy + 11), accentColor);
        _drawLabel(
          canvas,
          'c',
          Offset((top.dx + br.dx) / 2 + 10, cy),
          secondaryColor,
        );
        break;

      case _GeoShape.cube:
        const double d = 14;
        final Rect front = Rect.fromLTWH(20, 26, 48, 48);
        final Rect back = front.shift(const Offset(d, -d));
        final Path cubeFill = Path()
          ..moveTo(front.left, front.top)
          ..lineTo(back.left, back.top)
          ..lineTo(back.right, back.top)
          ..lineTo(back.right, back.bottom)
          ..lineTo(front.right, front.bottom)
          ..lineTo(front.left, front.bottom)
          ..close();
        canvas.drawPath(cubeFill, fill);
        canvas.drawRect(front, stroke);
        canvas.drawLine(front.topLeft, back.topLeft, stroke);
        canvas.drawLine(front.topRight, back.topRight, stroke);
        canvas.drawLine(front.bottomRight, back.bottomRight, stroke);
        canvas.drawLine(back.topLeft, back.topRight, stroke);
        canvas.drawLine(back.topRight, back.bottomRight, stroke);
        _drawDashedLine(canvas, front.bottomLeft, back.bottomLeft, dashed);
        _drawDashedLine(canvas, back.topLeft, back.bottomLeft, dashed);
        _drawDashedLine(canvas, back.bottomLeft, back.bottomRight, dashed);
        _drawLabel(canvas, 's', Offset(front.center.dx, front.bottom + 11), accentColor);
        break;

      case _GeoShape.cylinder:
        final Rect topOval = Rect.fromCenter(
          center: Offset(cx, 20),
          width: 64,
          height: 20,
        );
        final Rect botOval = Rect.fromCenter(
          center: Offset(cx, size.height - 18),
          width: 64,
          height: 20,
        );
        final Path body = Path()
          ..moveTo(topOval.left, topOval.center.dy)
          ..lineTo(botOval.left, botOval.center.dy)
          ..arcTo(botOval, pi, -pi, false)
          ..lineTo(topOval.right, topOval.center.dy)
          ..arcTo(topOval, 0, -pi, false)
          ..close();
        canvas.drawPath(body, fill);
        canvas.drawOval(topOval, stroke);
        canvas.drawArc(botOval, 0, pi, false, stroke);
        canvas.drawArc(
          botOval,
          pi,
          pi,
          false,
          dashed..color = lineColor.withValues(alpha: 0.45),
        );
        canvas.drawLine(
          Offset(topOval.left, topOval.center.dy),
          Offset(botOval.left, botOval.center.dy),
          stroke,
        );
        canvas.drawLine(
          Offset(topOval.right, topOval.center.dy),
          Offset(botOval.right, botOval.center.dy),
          stroke,
        );
        dashed.color = accentColor;
        _drawDashedLine(
          canvas,
          topOval.center,
          Offset(topOval.right, topOval.center.dy),
          dashed,
        );
        _drawLabel(
          canvas,
          'r',
          Offset(topOval.center.dx + 15, topOval.center.dy - 8),
          accentColor,
        );
        _drawLabel(
          canvas,
          'h',
          Offset(topOval.right + 11, cy),
          secondaryColor,
        );
        break;

      case _GeoShape.sphere:
        final double r = min(size.width, size.height) * 0.40;
        canvas.drawCircle(Offset(cx, cy), r, fill);
        canvas.drawCircle(Offset(cx, cy), r, stroke);
        final Rect equator = Rect.fromCenter(
          center: Offset(cx, cy),
          width: r * 2,
          height: r * 0.56,
        );
        canvas.drawArc(equator, 0, pi, false, stroke);
        canvas.drawArc(
          equator,
          pi,
          pi,
          false,
          Paint()
            ..color = lineColor.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        _drawDashedLine(canvas, Offset(cx, cy), Offset(cx + r, cy), dashed);
        _drawLabel(canvas, 'r', Offset(cx + r * 0.5, cy - 10), accentColor);
        break;

      case _GeoShape.cone:
        final Offset apex = Offset(cx, 10);
        final Rect baseOval = Rect.fromCenter(
          center: Offset(cx, size.height - 20),
          width: 68,
          height: 20,
        );
        final Path coneFill = Path()
          ..moveTo(apex.dx, apex.dy)
          ..lineTo(baseOval.left, baseOval.center.dy)
          ..arcTo(baseOval, pi, -pi, false)
          ..close();
        canvas.drawPath(coneFill, fill);
        canvas.drawLine(apex, Offset(baseOval.left, baseOval.center.dy), stroke);
        canvas.drawLine(apex, Offset(baseOval.right, baseOval.center.dy), stroke);
        canvas.drawArc(baseOval, 0, pi, false, stroke);
        canvas.drawArc(
          baseOval,
          pi,
          pi,
          false,
          Paint()
            ..color = lineColor.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        _drawDashedLine(canvas, apex, baseOval.center, dashed);
        _drawDashedLine(
          canvas,
          baseOval.center,
          Offset(baseOval.right, baseOval.center.dy),
          dashed,
        );
        _drawLabel(canvas, 'h', Offset(cx - 10, cy + 2), secondaryColor);
        _drawLabel(
          canvas,
          'r',
          Offset(cx + 16, baseOval.center.dy - 8),
          accentColor,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _GeoShapePainter oldDelegate) {
    return oldDelegate.shape != shape ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.labelColor != labelColor;
  }
}
