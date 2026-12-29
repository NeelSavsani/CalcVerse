import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';
import '../widgets/calculate_button.dart';

class _UnitItem {
  final String symbol;
  final String name;
  final double toBase;

  const _UnitItem(this.symbol, this.name, this.toBase);
}

enum _UnitCategory {
  length('Length'),
  weight('Weight'),
  area('Area'),
  volume('Volume'),
  speed('Speed'),
  time('Time');

  final String label;
  const _UnitCategory(this.label);
}

class UniScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const UniScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<UniScreen> createState() => _UniScreenState();
}

class _UniScreenState extends State<UniScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController valueController = TextEditingController();

  _UnitCategory selectedCategory = _UnitCategory.length;
  int fromIndex = 0; // km
  int toIndex = 4; // mi
  bool isFromMenuOpen = false;
  bool isToMenuOpen = false;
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
    if (args is HistoryItem && args.mode == HistoryMode.unit) {
      final Map<String, dynamic> inputs = args.inputs;
      final String? catName = inputs['category'] as String?;
      if (catName != null) {
        selectedCategory = _UnitCategory.values.firstWhere(
          (c) => c.name == catName,
          orElse: () => _UnitCategory.length,
        );
      }
      final List<_UnitItem> units = _unitData[selectedCategory]!;
      final int fIdx = (inputs['fromIndex'] as num?)?.toInt() ?? 0;
      final int tIdx = (inputs['toIndex'] as num?)?.toInt() ?? 1;
      fromIndex = fIdx.clamp(0, units.length - 1);
      toIndex = tIdx.clamp(0, units.length - 1);
      valueController.text = inputs['value'] as String? ?? '';
      final double? val = double.tryParse(valueController.text.trim());
      _hasCalculated = val != null && val.isFinite;
    }
  }

  static const Map<_UnitCategory, List<_UnitItem>> _unitData = {
    _UnitCategory.length: [
      _UnitItem('km', 'Kilometer', 1000.0),
      _UnitItem('m', 'Meter', 1.0),
      _UnitItem('cm', 'Centimeter', 0.01),
      _UnitItem('mm', 'Millimeter', 0.001),
      _UnitItem('mi', 'Mile', 1609.344),
      _UnitItem('yd', 'Yard', 0.9144),
      _UnitItem('ft', 'Foot', 0.3048),
      _UnitItem('in', 'Inch', 0.0254),
    ],
    _UnitCategory.weight: [
      _UnitItem('kg', 'Kilogram', 1.0),
      _UnitItem('g', 'Gram', 0.001),
      _UnitItem('mg', 'Milligram', 0.000001),
      _UnitItem('t', 'Tonne', 1000.0),
      _UnitItem('oz', 'Ounce', 0.0283495),
      _UnitItem('lb', 'Pound', 0.453592),
    ],
    _UnitCategory.area: [
      _UnitItem('m²', 'Square Meter', 1.0),
      _UnitItem('km²', 'Square Kilometer', 1000000.0),
      _UnitItem('cm²', 'Square Centimeter', 0.0001),
      _UnitItem('mm²', 'Square Millimeter', 0.000001),
      _UnitItem('in²', 'Square Inch', 0.00064516),
      _UnitItem('ft²', 'Square Foot', 0.092903),
      _UnitItem('acre', 'Acre', 4046.86),
      _UnitItem('ha', 'Hectare', 10000.0),
    ],
    _UnitCategory.volume: [
      _UnitItem('L', 'Liter', 1.0),
      _UnitItem('mL', 'Milliliter', 0.001),
      _UnitItem('m³', 'Cubic Meter', 1000.0),
      _UnitItem('cm³', 'Cubic Centimeter', 0.001),
      _UnitItem('fl oz', 'Fluid Ounce', 0.0295735),
      _UnitItem('cup', 'Cup', 0.236588),
      _UnitItem('pt', 'Pint', 0.473176),
      _UnitItem('gal', 'Gallon', 3.78541),
    ],
    _UnitCategory.speed: [
      _UnitItem('km/h', 'Kilometers/Hour', 1 / 3.6),
      _UnitItem('m/s', 'Meters/Second', 1.0),
      _UnitItem('mph', 'Miles/Hour', 0.44704),
      _UnitItem('kn', 'Knot', 0.514444),
      _UnitItem('ft/s', 'Feet/Second', 0.3048),
    ],
    _UnitCategory.time: [
      _UnitItem('hr', 'Hour', 3600.0),
      _UnitItem('min', 'Minute', 60.0),
      _UnitItem('s', 'Second', 1.0),
      _UnitItem('ms', 'Millisecond', 0.001),
      _UnitItem('day', 'Day', 86400.0),
      _UnitItem('wk', 'Week', 604800.0),
      _UnitItem('mo', 'Month', 2629746.0),
      _UnitItem('yr', 'Year', 31556952.0),
    ],
  };

  @override
  void dispose() {
    valueController.dispose();
    super.dispose();
  }

  void _selectCategory(_UnitCategory category) {
    if (category == selectedCategory) {
      return;
    }
    setState(() {
      selectedCategory = category;
      fromIndex = 0;
      toIndex = switch (category) {
        _UnitCategory.length => 4, // mi
        _UnitCategory.weight => 5, // lb
        _UnitCategory.area => 5, // ft²
        _UnitCategory.volume => 7, // gal
        _UnitCategory.speed => 1, // m/s
        _UnitCategory.time => 1, // min
      };
      _hasCalculated = false;
    });
  }

  void _clearAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      valueController.clear();
      _hasCalculated = false;
    });
  }

  void _swapUnits() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      final int temp = fromIndex;
      fromIndex = toIndex;
      toIndex = temp;
      _hasCalculated = false;
    });
  }

  void _calculateAndSave() {
    FocusManager.instance.primaryFocus?.unfocus();
    final String raw = valueController.text.trim();
    final double? inputVal = double.tryParse(raw);
    final bool valid = inputVal != null && inputVal.isFinite;
    setState(() => _hasCalculated = valid);
    if (!valid) {
      return;
    }
    final List<_UnitItem> units = _unitData[selectedCategory]!;
    final _UnitItem from = units[fromIndex];
    final _UnitItem to = units[toIndex];
    final String converted =
        _formatValue((inputVal * from.toBase) / to.toBase);
    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.unit,
        expression: '${selectedCategory.label} • $raw ${from.symbol} → ${to.symbol}',
        displayExpression:
            '${selectedCategory.label} • $raw ${from.symbol} → ${to.symbol}',
        result: converted,
        displayResult: '$converted ${to.symbol}',
        timestamp: DateTime.now(),
        inputs: {
          'value': raw,
          'category': selectedCategory.name,
          'fromIndex': fromIndex,
          'toIndex': toIndex,
        },
      ),
    );
  }

  String _addCommas(String intPart) {
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      final int remaining = intPart.length - i;
      buffer.write(intPart[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  String _formatValue(double value) {
    if (!value.isFinite) {
      return '—';
    }
    if (value == 0) {
      return '0';
    }

    final double abs = value.abs();
    if (abs >= 1e15 || abs < 1e-6) {
      return value.toStringAsExponential(4);
    }

    final int decimals = abs >= 10000 ? 4 : (abs >= 100 ? 4 : 4);
    final String fixed = value.toStringAsFixed(decimals);
    if (fixed.contains('e') || fixed.contains('E')) {
      return fixed;
    }
    final String trimmed = fixed
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
    final List<String> parts = trimmed.split('.');
    final bool isNeg = parts[0].startsWith('-');
    final String intDigits = isNeg ? parts[0].substring(1) : parts[0];
    final String formattedInt = '${isNeg ? '-' : ''}${_addCommas(intDigits)}';
    if (parts.length > 1) {
      return '$formattedInt.${parts[1]}';
    }
    return formattedInt;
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

  Widget _buildCategoryPill({
    required _UnitCategory category,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
    required Color cyan,
  }) {
    final bool isActive = category == selectedCategory;
    final Color bg = isActive
        ? (isDark ? const Color(0xFF0E2D45) : const Color(0xFFE0F2FE))
        : cardColor;
    final Color border = isActive ? cyan : borderColor;
    final Color textColor = isActive ? cyan : mutedText;

    return Expanded(
      child: Material(
        color: bg,
        shape: StadiumBorder(side: BorderSide(color: border, width: 1)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _selectCategory(category),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              category.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnitSelector({
    required List<_UnitItem> units,
    required int selectedIndex,
    required bool isOpen,
    required VoidCallback onOpened,
    required VoidCallback onCanceled,
    required ValueChanged<int> onSelected,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color pillBg,
    required Color primaryText,
    required Color accent,
  }) {
    final Color activeBg =
        isDark ? const Color(0xFF182B4E) : const Color(0xFFE0F2FE);

    return Theme(
      data: Theme.of(context).copyWith(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<int>(
        tooltip: 'Select unit',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        elevation: 12,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        menuPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        constraints: const BoxConstraints(minWidth: 190),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor, width: 1),
        ),
        onOpened: onOpened,
        onCanceled: onCanceled,
        onSelected: onSelected,
        itemBuilder: (context) {
          return List.generate(units.length, (index) {
            final _UnitItem item = units[index];
            final bool isCurrent = index == selectedIndex;
            final Color itemColor = isCurrent ? accent : primaryText;

            return PopupMenuItem<int>(
              value: index,
              height: 44,
              padding: EdgeInsets.zero,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 2),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isCurrent ? activeBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        item.symbol,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: itemColor,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isCurrent ? FontWeight.w600 : FontWeight.w400,
                          color: itemColor,
                        ),
                      ),
                    ),
                    if (isCurrent) Icon(Icons.check, size: 16, color: accent),
                  ],
                ),
              ),
            );
          });
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 54),
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isOpen ? accent : borderColor,
              width: 1,
            ),
          ),
          child: Center(
            child: Text(
              units[selectedIndex].symbol,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: primaryText,
              ),
            ),
          ),
        ),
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

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final List<_UnitItem> units = _unitData[selectedCategory]!;
    final double? inputVal =
        _hasCalculated ? double.tryParse(valueController.text.trim()) : null;
    final bool hasValidInput = inputVal != null && inputVal.isFinite;
    final double baseValue =
        hasValidInput ? inputVal * units[fromIndex].toBase : 0;
    final String convertedText =
        hasValidInput ? _formatValue(baseValue / units[toIndex].toBase) : '—';

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.unitRoute,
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
                      'Unit Converter',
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

              // CATEGORY PILL GRID (2 rows x 3 cols)
              Row(
                children: [
                  _buildCategoryPill(
                    category: _UnitCategory.length,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    cyan: cyan,
                  ),
                  const SizedBox(width: 8),
                  _buildCategoryPill(
                    category: _UnitCategory.weight,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    cyan: cyan,
                  ),
                  const SizedBox(width: 8),
                  _buildCategoryPill(
                    category: _UnitCategory.area,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    cyan: cyan,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildCategoryPill(
                    category: _UnitCategory.volume,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    cyan: cyan,
                  ),
                  const SizedBox(width: 8),
                  _buildCategoryPill(
                    category: _UnitCategory.speed,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    cyan: cyan,
                  ),
                  const SizedBox(width: 8),
                  _buildCategoryPill(
                    category: _UnitCategory.time,
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    cyan: cyan,
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // CONVERTER CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'From',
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
                              controller: valueController,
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
                                hintText: 'e.g. 10',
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
                        _buildUnitSelector(
                          units: units,
                          selectedIndex: fromIndex,
                          isOpen: isFromMenuOpen,
                          onOpened: () =>
                              setState(() => isFromMenuOpen = true),
                          onCanceled: () =>
                              setState(() => isFromMenuOpen = false),
                          onSelected: (idx) {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() {
                              isFromMenuOpen = false;
                              fromIndex = idx;
                              _hasCalculated = false;
                            });
                          },
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          pillBg: inputBg,
                          primaryText: primaryText,
                          accent: cyan,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // SWAP BUTTON
                    Center(
                      child: Material(
                        color: isDark
                            ? const Color(0xFF132C4A)
                            : const Color(0xFFE0F2FE),
                        shape: CircleBorder(
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF1F4E6E)
                                : const Color(0xFF7DD3FC),
                            width: 1,
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _swapUnits,
                          child: SizedBox(
                            width: 42,
                            height: 42,
                            child: Icon(
                              Icons.swap_vert_rounded,
                              color: cyan,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'To',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                      decoration: BoxDecoration(
                        color: inputBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                convertedText,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: cyan,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _buildUnitSelector(
                            units: units,
                            selectedIndex: toIndex,
                            isOpen: isToMenuOpen,
                            onOpened: () =>
                                setState(() => isToMenuOpen = true),
                            onCanceled: () =>
                                setState(() => isToMenuOpen = false),
                            onSelected: (idx) {
                              FocusManager.instance.primaryFocus?.unfocus();
                              setState(() {
                                isToMenuOpen = false;
                                toIndex = idx;
                                _hasCalculated = false;
                              });
                            },
                            isDark: isDark,
                            cardColor: cardColor,
                            borderColor: borderColor,
                            pillBg: isDark
                                ? const Color(0xFF0E1B33)
                                : Colors.white,
                            primaryText: primaryText,
                            accent: cyan,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    CalculateButton(onPressed: _calculateAndSave),

                    const SizedBox(height: 10),

                    SizedBox(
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

              // QUICK EQUIVALENTS CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Equivalents',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (int i = 0; i < units.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 56,
                              child: Text(
                                units[i].symbol,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: mutedText,
                                ),
                              ),
                            ),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  hasValidInput
                                      ? _formatValue(
                                          baseValue / units[i].toBase,
                                        )
                                      : '—',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: primaryText,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i < units.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: borderColor.withValues(alpha: 0.65),
                        ),
                    ],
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
