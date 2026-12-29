import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';
import '../widgets/calculate_button.dart';

enum _DataUnit {
  bit('bit', 1.0),
  byte('B', 8.0),
  kb('KB', 8.0 * 1024),
  mb('MB', 8.0 * 1024 * 1024),
  gb('GB', 8.0 * 1024 * 1024 * 1024),
  tb('TB', 8.0 * 1024 * 1024 * 1024 * 1024),
  pb('PB', 8.0 * 1024 * 1024 * 1024 * 1024 * 1024);

  final String symbol;
  final double bits;
  const _DataUnit(this.symbol, this.bits);
}

class DataScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const DataScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController valueController = TextEditingController();

  _DataUnit fromUnit = _DataUnit.gb;
  _DataUnit toUnit = _DataUnit.mb;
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
    if (args is HistoryItem && args.mode == HistoryMode.data) {
      final Map<String, dynamic> inputs = args.inputs;
      valueController.text = inputs['value'] as String? ?? '';
      final String? fromName = inputs['from'] as String?;
      final String? toName = inputs['to'] as String?;
      if (fromName != null) {
        fromUnit = _DataUnit.values.firstWhere(
          (u) => u.name == fromName,
          orElse: () => _DataUnit.gb,
        );
      }
      if (toName != null) {
        toUnit = _DataUnit.values.firstWhere(
          (u) => u.name == toName,
          orElse: () => _DataUnit.mb,
        );
      }
      final double? val = double.tryParse(valueController.text.trim());
      _hasCalculated = val != null && val >= 0 && val.isFinite;
    }
  }

  @override
  void dispose() {
    valueController.dispose();
    super.dispose();
  }

  void _clearAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      valueController.clear();
      fromUnit = _DataUnit.gb;
      toUnit = _DataUnit.mb;
      _hasCalculated = false;
    });
  }

  void _swapUnits() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      final _DataUnit temp = fromUnit;
      fromUnit = toUnit;
      toUnit = temp;
      _hasCalculated = false;
    });
  }

  void _calculateAndSave() {
    FocusManager.instance.primaryFocus?.unfocus();
    final String raw = valueController.text.trim();
    final double? inputVal = double.tryParse(raw);
    final bool valid = inputVal != null && inputVal >= 0 && inputVal.isFinite;
    setState(() => _hasCalculated = valid);
    if (!valid) {
      return;
    }
    final double converted = (inputVal * fromUnit.bits) / toUnit.bits;
    final String convertedText = _formatValue(converted);
    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.data,
        expression: '$raw ${fromUnit.symbol} → ${toUnit.symbol}',
        displayExpression: '$raw ${fromUnit.symbol} → ${toUnit.symbol}',
        result: convertedText,
        displayResult: '$convertedText ${toUnit.symbol}',
        timestamp: DateTime.now(),
        inputs: {
          'value': raw,
          'from': fromUnit.name,
          'to': toUnit.name,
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
    if (abs >= 1e15 || abs < 1e-9) {
      return value.toStringAsExponential(4);
    }

    if (abs >= 1) {
      final String fixed = value.toStringAsFixed(6);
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

    // Small decimal values (e.g. 0.003906, 0.000003815)
    final int decimals = abs < 1e-4 ? 9 : 6;
    final String fixed = value.toStringAsFixed(decimals);
    if (fixed.contains('e') || fixed.contains('E')) {
      return fixed;
    }
    return fixed
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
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

  Widget _buildUnitDropdown({
    required _DataUnit value,
    required bool isOpen,
    required VoidCallback onOpened,
    required VoidCallback onCanceled,
    required ValueChanged<_DataUnit> onSelected,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color pillBg,
    required Color primaryText,
    required Color mutedText,
    required Color accent,
  }) {
    final Color activeBg =
        isDark ? const Color(0xFF182B4E) : const Color(0xFFE0F2FE);

    return Theme(
      data: Theme.of(context).copyWith(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<_DataUnit>(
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
          return _DataUnit.values.map((unit) {
            final bool isCurrent = unit == value;
            final Color itemColor = isCurrent ? accent : primaryText;
            return PopupMenuItem<_DataUnit>(
              value: unit,
              height: 42,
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
                    Expanded(
                      child: Text(
                        unit.symbol,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              isCurrent ? FontWeight.w600 : FontWeight.w500,
                          color: itemColor,
                        ),
                      ),
                    ),
                    if (isCurrent)
                      Icon(Icons.check, size: 16, color: accent),
                  ],
                ),
              ),
            );
          }).toList();
        },
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value.symbol,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                size: 18,
                color: mutedText,
              ),
            ],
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
    final Color accent =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0284C7);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final double? inputVal =
        _hasCalculated ? double.tryParse(valueController.text.trim()) : null;
    final bool hasValidInput =
        inputVal != null && inputVal >= 0 && inputVal.isFinite;
    final double totalBits = hasValidInput ? inputVal * fromUnit.bits : 0;
    final String convertedText =
        hasValidInput ? _formatValue(totalBits / toUnit.bits) : '—';

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.dataRoute,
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
                      'Data Converter',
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

              // FROM / TO CONVERTER CARD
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
                                hintText: 'e.g. 4',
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
                        _buildUnitDropdown(
                          value: fromUnit,
                          isOpen: isFromMenuOpen,
                          onOpened: () =>
                              setState(() => isFromMenuOpen = true),
                          onCanceled: () =>
                              setState(() => isFromMenuOpen = false),
                          onSelected: (unit) {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() {
                              isFromMenuOpen = false;
                              fromUnit = unit;
                              _hasCalculated = false;
                            });
                          },
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          pillBg: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
                          accent: accent,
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
                          _buildUnitDropdown(
                            value: toUnit,
                            isOpen: isToMenuOpen,
                            onOpened: () =>
                                setState(() => isToMenuOpen = true),
                            onCanceled: () =>
                                setState(() => isToMenuOpen = false),
                            onSelected: (unit) {
                              FocusManager.instance.primaryFocus?.unfocus();
                              setState(() {
                                isToMenuOpen = false;
                                toUnit = unit;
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
                            mutedText: mutedText,
                            accent: accent,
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

              // ALL EQUIVALENT UNITS CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'All Equivalent Units',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (int i = 0; i < _DataUnit.values.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 48,
                              child: Text(
                                _DataUnit.values[i].symbol,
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
                                          totalBits / _DataUnit.values[i].bits,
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
                      if (i < _DataUnit.values.length - 1)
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
