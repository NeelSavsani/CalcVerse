import 'dart:math';

import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';
import '../widgets/calculate_button.dart';

enum _HeightUnit {
  cm('cm'),
  ft('ft'),
  inch('inch');

  final String label;
  const _HeightUnit(this.label);
}

enum _WeightUnit {
  kg('kg'),
  lbs('lbs');

  final String label;
  const _WeightUnit(this.label);
}

class BmiScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const BmiScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<BmiScreen> createState() => _BmiScreenState();
}

class _BmiScreenState extends State<BmiScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  final TextEditingController heightController = TextEditingController();
  final TextEditingController weightController = TextEditingController();

  _HeightUnit heightUnit = _HeightUnit.cm;
  _WeightUnit weightUnit = _WeightUnit.kg;
  bool isHeightMenuOpen = false;
  bool isWeightMenuOpen = false;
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
    if (args is HistoryItem && args.mode == HistoryMode.bmi) {
      final Map<String, dynamic> inputs = args.inputs;
      heightController.text = inputs['height'] as String? ?? '';
      weightController.text = inputs['weight'] as String? ?? '';
      final String? hName = inputs['heightUnit'] as String?;
      final String? wName = inputs['weightUnit'] as String?;
      if (hName != null) {
        heightUnit = _HeightUnit.values.firstWhere(
          (u) => u.name == hName,
          orElse: () => _HeightUnit.cm,
        );
      }
      if (wName != null) {
        weightUnit = _WeightUnit.values.firstWhere(
          (u) => u.name == wName,
          orElse: () => _WeightUnit.kg,
        );
      }
      final double? hm = _heightInMeters();
      final double? wk = _weightInKg();
      _hasCalculated = hm != null && wk != null;
    }
  }

  @override
  void dispose() {
    heightController.dispose();
    weightController.dispose();
    super.dispose();
  }

  void _clearAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      heightController.clear();
      weightController.clear();
      heightUnit = _HeightUnit.cm;
      weightUnit = _WeightUnit.kg;
      _hasCalculated = false;
    });
  }

  void _calculateAndSave() {
    FocusManager.instance.primaryFocus?.unfocus();
    final double? heightM = _heightInMeters();
    final double? weightKg = _weightInKg();
    final bool valid =
        heightM != null && weightKg != null && (weightKg / (heightM * heightM)).isFinite;
    setState(() => _hasCalculated = valid);
    if (!valid) {
      return;
    }
    final double bmi = weightKg / (heightM * heightM);
    final String shortCat = bmi < 18.5
        ? 'Underweight'
        : bmi < 25
            ? 'Normal'
            : bmi < 30
                ? 'Overweight'
                : 'Obese';
    final String hRaw = heightController.text.trim();
    final String wRaw = weightController.text.trim();
    final String bmiStr = bmi.toStringAsFixed(1);
    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.bmi,
        expression: '$hRaw ${heightUnit.label} • $wRaw ${weightUnit.label}',
        displayExpression:
            '$hRaw ${heightUnit.label} • $wRaw ${weightUnit.label}',
        result: bmiStr,
        displayResult: '$bmiStr ($shortCat)',
        timestamp: DateTime.now(),
        inputs: {
          'height': hRaw,
          'weight': wRaw,
          'heightUnit': heightUnit.name,
          'weightUnit': weightUnit.name,
        },
      ),
    );
  }

  double? _heightInMeters() {
    final double? h = double.tryParse(heightController.text.trim());
    if (h == null || h <= 0 || !h.isFinite) {
      return null;
    }
    return switch (heightUnit) {
      _HeightUnit.cm => h / 100,
      _HeightUnit.ft => h * 0.3048,
      _HeightUnit.inch => h * 0.0254,
    };
  }

  double? _weightInKg() {
    final double? w = double.tryParse(weightController.text.trim());
    if (w == null || w <= 0 || !w.isFinite) {
      return null;
    }
    return switch (weightUnit) {
      _WeightUnit.kg => w,
      _WeightUnit.lbs => w * 0.453592,
    };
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

  Widget _buildUnitPopup<T>({
    required T value,
    required List<T> items,
    required String Function(T) labelOf,
    required bool isOpen,
    required VoidCallback onOpened,
    required VoidCallback onCanceled,
    required ValueChanged<T> onSelected,
    required Color cardColor,
    required Color borderColor,
    required Color pillBg,
    required Color pillBorder,
    required Color pillText,
    required Color primaryText,
  }) {
    return Theme(
      data: Theme.of(context).copyWith(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<T>(
        tooltip: 'Select unit',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        elevation: 12,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        menuPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        constraints: const BoxConstraints(minWidth: 120),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor, width: 1),
        ),
        onOpened: onOpened,
        onCanceled: onCanceled,
        onSelected: onSelected,
        itemBuilder: (context) {
          return items.map((item) {
            final bool isCurrent = item == value;
            final Color itemColor = isCurrent ? pillText : primaryText;
            return PopupMenuItem<T>(
              value: item,
              height: 42,
              padding: EdgeInsets.zero,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 2),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isCurrent ? pillBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        labelOf(item),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              isCurrent ? FontWeight.w600 : FontWeight.w500,
                          color: itemColor,
                        ),
                      ),
                    ),
                    if (isCurrent) Icon(Icons.check, size: 16, color: pillText),
                  ],
                ),
              ),
            );
          }).toList();
        },
        child: Container(
          width: 96,
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: pillBorder, width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                labelOf(value),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: pillText,
                ),
              ),
              Icon(
                isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                size: 18,
                color: pillText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegendRow({
    required Color dotColor,
    required String label,
    required String range,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: primaryText,
              ),
            ),
          ),
          Text(
            range,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: mutedText,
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
    final Color green =
        isDark ? const Color(0xFF22C55E) : const Color(0xFF16A34A);
    final Color mint =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final Color orange =
        isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
    final Color red =
        isDark ? const Color(0xFFEF4444) : const Color(0xFFDC2626);

    final Color pillBg =
        isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1);
    final Color pillBorder =
        isDark ? const Color(0xFF155E6B) : const Color(0xFF5EEAD4);
    final Color pillText =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final double? heightM = _hasCalculated ? _heightInMeters() : null;
    final double? weightKg = _hasCalculated ? _weightInKg() : null;
    final double? computedBmi =
        (heightM != null && weightKg != null)
            ? weightKg / (heightM * heightM)
            : null;
    final bool hasBmi = computedBmi != null && computedBmi.isFinite;

    String categoryLabel = '—';
    Color categoryColor = mint;
    if (hasBmi) {
      if (computedBmi < 18.5) {
        categoryLabel = 'Underweight';
        categoryColor = cyan;
      } else if (computedBmi < 25) {
        categoryLabel = 'Normal Weight';
        categoryColor = mint;
      } else if (computedBmi < 30) {
        categoryLabel = 'Overweight';
        categoryColor = orange;
      } else {
        categoryLabel = 'Obese';
        categoryColor = red;
      }
    }

    String healthyRangeText = '—';
    if (heightM != null) {
      final double minKg = 18.5 * heightM * heightM;
      final double maxKg = 24.9 * heightM * heightM;
      if (weightUnit == _WeightUnit.kg) {
        healthyRangeText =
            '${minKg.toStringAsFixed(1)} - ${maxKg.toStringAsFixed(1)} kg';
      } else {
        healthyRangeText =
            '${(minKg / 0.453592).toStringAsFixed(1)} - ${(maxKg / 0.453592).toStringAsFixed(1)} lbs';
      }
    }

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.bmiRoute,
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
                      'BMI Calculator',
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

              const SizedBox(height: 16),

              // INPUT CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Height',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: inputBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: TextField(
                              controller: heightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                              ),
                              decoration: InputDecoration(
                                hintText: heightUnit == _HeightUnit.cm
                                    ? 'e.g. 175'
                                    : heightUnit == _HeightUnit.ft
                                        ? 'e.g. 5.7'
                                        : 'e.g. 69',
                                hintStyle: TextStyle(
                                  color: mutedText,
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
                        ),
                        const SizedBox(width: 10),
                        _buildUnitPopup<_HeightUnit>(
                          value: heightUnit,
                          items: _HeightUnit.values,
                          labelOf: (u) => u.label,
                          isOpen: isHeightMenuOpen,
                          onOpened: () =>
                              setState(() => isHeightMenuOpen = true),
                          onCanceled: () =>
                              setState(() => isHeightMenuOpen = false),
                          onSelected: (unit) {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() {
                              isHeightMenuOpen = false;
                              heightUnit = unit;
                              _hasCalculated = false;
                            });
                          },
                          cardColor: cardColor,
                          borderColor: borderColor,
                          pillBg: pillBg,
                          pillBorder: pillBorder,
                          pillText: pillText,
                          primaryText: primaryText,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    Text(
                      'Weight',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: inputBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: TextField(
                              controller: weightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                              ),
                              decoration: InputDecoration(
                                hintText: weightUnit == _WeightUnit.kg
                                    ? 'e.g. 68'
                                    : 'e.g. 150',
                                hintStyle: TextStyle(
                                  color: mutedText,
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
                        ),
                        const SizedBox(width: 10),
                        _buildUnitPopup<_WeightUnit>(
                          value: weightUnit,
                          items: _WeightUnit.values,
                          labelOf: (u) => u.label,
                          isOpen: isWeightMenuOpen,
                          onOpened: () =>
                              setState(() => isWeightMenuOpen = true),
                          onCanceled: () =>
                              setState(() => isWeightMenuOpen = false),
                          onSelected: (unit) {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() {
                              isWeightMenuOpen = false;
                              weightUnit = unit;
                              _hasCalculated = false;
                            });
                          },
                          cardColor: cardColor,
                          borderColor: borderColor,
                          pillBg: pillBg,
                          pillBorder: pillBorder,
                          pillText: pillText,
                          primaryText: primaryText,
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    CalculateButton(onPressed: _calculateAndSave),

                    const SizedBox(height: 10),

                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: _clearAll,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: clearBtnBg,
                          foregroundColor: clearBtnText,
                          elevation: 3,
                          shadowColor: Colors.black.withValues(alpha: 0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: clearBtnBorder,
                              width: 1.5,
                            ),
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

              const SizedBox(height: 14),

              // YOUR BMI & HORIZONTAL SCALE CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your BMI',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: mutedText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hasBmi ? computedBmi.toStringAsFixed(1) : '—',
                                style: TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  color: cyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (hasBmi)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: ShapeDecoration(
                              color: categoryColor,
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              categoryLabel,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0B1426),
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    SizedBox(
                      height: 24,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _BmiScaleBarPainter(
                          bmi: hasBmi ? computedBmi : null,
                          underColor: cyan,
                          normalColor: green,
                          overColor: orange,
                          obeseColor: red,
                          markerRingColor: cyan,
                        ),
                      ),
                    ),

                    const SizedBox(height: 6),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final label in ['15', '18.5', '25', '30', '40'])
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: mutedText,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // HEALTHY RANGE CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Healthy Range',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              healthyRangeText,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: mint,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildLegendRow(
                      dotColor: cyan,
                      label: 'Underweight',
                      range: '< 18.5',
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                    _buildLegendRow(
                      dotColor: green,
                      label: 'Normal Weight',
                      range: '18.5 - 24.9',
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                    _buildLegendRow(
                      dotColor: orange,
                      label: 'Overweight',
                      range: '25.0 - 29.9',
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                    _buildLegendRow(
                      dotColor: red,
                      label: 'Obese',
                      range: '≥ 30.0',
                      primaryText: primaryText,
                      mutedText: mutedText,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BmiScaleBarPainter extends CustomPainter {
  final double? bmi;
  final Color underColor;
  final Color normalColor;
  final Color overColor;
  final Color obeseColor;
  final Color markerRingColor;

  _BmiScaleBarPainter({
    required this.bmi,
    required this.underColor,
    required this.normalColor,
    required this.overColor,
    required this.obeseColor,
    required this.markerRingColor,
  });

  // Piecewise linear mapping to match the 4 equal-width segments:
  // [15, 18.5] -> [0.00, 0.25]
  // [18.5, 25] -> [0.25, 0.50]
  // [25, 30]   -> [0.50, 0.75]
  // [30, 40]   -> [0.75, 1.00]
  double _bmiToFraction(double value) {
    final double clamped = value.clamp(15.0, 40.0);
    if (clamped <= 18.5) {
      return ((clamped - 15.0) / 3.5) * 0.25;
    } else if (clamped <= 25.0) {
      return 0.25 + ((clamped - 18.5) / 6.5) * 0.25;
    } else if (clamped <= 30.0) {
      return 0.50 + ((clamped - 25.0) / 5.0) * 0.25;
    } else {
      return 0.75 + ((clamped - 30.0) / 10.0) * 0.25;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    const double barHeight = 10;
    final double barTop = (size.height - barHeight) / 2;
    final RRect fullBar = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, barTop, size.width, barHeight),
      const Radius.circular(barHeight / 2),
    );

    canvas.save();
    canvas.clipRRect(fullBar);

    final double segW = size.width / 4;
    canvas.drawRect(
      Rect.fromLTWH(0, barTop, segW, barHeight),
      Paint()..color = underColor,
    );
    canvas.drawRect(
      Rect.fromLTWH(segW, barTop, segW, barHeight),
      Paint()..color = normalColor,
    );
    canvas.drawRect(
      Rect.fromLTWH(segW * 2, barTop, segW, barHeight),
      Paint()..color = overColor,
    );
    canvas.drawRect(
      Rect.fromLTWH(segW * 3, barTop, segW, barHeight),
      Paint()..color = obeseColor,
    );

    canvas.restore();

    if (bmi != null) {
      final double fraction = _bmiToFraction(bmi!);
      final double x = min(
        size.width - 7,
        max(7, fraction * size.width),
      );
      final Offset center = Offset(x, size.height / 2);

      canvas.drawCircle(
        center,
        8,
        Paint()..color = markerRingColor,
      );
      canvas.drawCircle(
        center,
        5,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BmiScaleBarPainter oldDelegate) {
    return oldDelegate.bmi != bmi ||
        oldDelegate.underColor != underColor ||
        oldDelegate.normalColor != normalColor ||
        oldDelegate.overColor != overColor ||
        oldDelegate.obeseColor != obeseColor ||
        oldDelegate.markerRingColor != markerRingColor;
  }
}
