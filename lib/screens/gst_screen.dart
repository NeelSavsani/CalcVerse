import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';
import '../widgets/calculate_button.dart';

class GstScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const GstScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<GstScreen> createState() => _GstScreenState();
}

class _GstScreenState extends State<GstScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController amountController = TextEditingController();

  static const List<double> _rates = [0, 5, 12, 18, 28];

  bool isAddMode = true;
  double selectedRate = 18;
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
    if (args is HistoryItem && args.mode == HistoryMode.gst) {
      final Map<String, dynamic> inputs = args.inputs;
      amountController.text = inputs['amount'] as String? ?? '';
      isAddMode = (inputs['isAddMode'] as bool?) ?? true;
      selectedRate = (inputs['rate'] as num?)?.toDouble() ?? 18;
      final double? amt = double.tryParse(amountController.text.trim());
      _hasCalculated = amt != null && amt > 0 && amt.isFinite;
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  void _clearAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      amountController.clear();
      isAddMode = true;
      selectedRate = 18;
      _hasCalculated = false;
    });
  }

  void _calculateAndSave() {
    FocusManager.instance.primaryFocus?.unfocus();
    final double? amount = double.tryParse(amountController.text.trim());
    final bool valid = amount != null && amount > 0 && amount.isFinite;
    setState(() => _hasCalculated = valid);
    if (!valid) {
      return;
    }
    final double finalAmt = isAddMode
        ? amount + (amount * selectedRate / 100)
        : amount;
    final double originalAmt = isAddMode
        ? amount
        : (amount * 100) / (100 + selectedRate);
    final double gstAmt = finalAmt - originalAmt;
    final String modeText = isAddMode ? 'Add GST' : 'Remove GST';
    final String rateText = _formatRate(selectedRate);
    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.gst,
        expression: '$modeText • ${_formatInr(amount)} @ $rateText',
        displayExpression: '$modeText • ${_formatInr(amount)} @ $rateText',
        result: _formatInr(finalAmt),
        displayResult:
            '${_formatInr(finalAmt)} (GST ${_formatInr(gstAmt)})',
        timestamp: DateTime.now(),
        inputs: {
          'amount': amountController.text.trim(),
          'isAddMode': isAddMode,
          'rate': selectedRate,
        },
      ),
    );
  }

  String _formatRate(double rate) {
    if (rate == rate.truncateToDouble()) {
      return '${rate.toInt()}%';
    }
    return '${rate.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '')}%';
  }

  String _formatInr(double value) {
    if (!value.isFinite) {
      return '—';
    }
    final double safe = value < 0 ? 0 : value;
    final String fixed = safe.toStringAsFixed(2);
    final List<String> parts = fixed.split('.');
    final String intDigits = parts[0];
    final String decimals = parts[1];

    if (intDigits.length <= 3) {
      return '₹$intDigits.$decimals';
    }
    final String lastThree = intDigits.substring(intDigits.length - 3);
    final String rest = intDigits.substring(0, intDigits.length - 3);
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      final int remaining = rest.length - i;
      buffer.write(rest[i]);
      if (remaining > 1 && remaining % 2 == 1) {
        buffer.write(',');
      }
    }
    return '₹$buffer,$lastThree.$decimals';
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

  Widget _buildModeTab({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    required bool isDark,
    required Color mutedText,
  }) {
    final Color activeBg =
        isDark ? const Color(0xFF172B4E) : const Color(0xFFE0F2FE);
    final Color activeText =
        isDark ? const Color(0xFF22D3EE) : const Color(0xFF0284C7);

    return Expanded(
      child: Material(
        color: isActive ? activeBg : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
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

  Widget _buildSummaryRow({
    required String label,
    required String value,
    required Color labelColor,
    required Color valueColor,
    double labelSize = 13.5,
    double valueSize = 16,
    FontWeight labelWeight = FontWeight.w500,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: labelSize,
              fontWeight: labelWeight,
              color: labelColor,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: valueSize,
                  fontWeight: FontWeight.bold,
                  color: valueColor,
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

    final Color activeRateBg =
        isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1);
    final Color activeRateBorder =
        isDark ? const Color(0xFF155E6B) : const Color(0xFF5EEAD4);
    final Color activeRateText =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final double? amount =
        _hasCalculated ? double.tryParse(amountController.text.trim()) : null;
    final bool hasValidAmount = amount != null && amount > 0 && amount.isFinite;

    double originalAmt = 0;
    double gstAmt = 0;
    double finalAmt = 0;

    if (hasValidAmount) {
      if (isAddMode) {
        originalAmt = amount;
        gstAmt = amount * selectedRate / 100;
        finalAmt = amount + gstAmt;
      } else {
        finalAmt = amount;
        originalAmt = (amount * 100) / (100 + selectedRate);
        gstAmt = finalAmt - originalAmt;
      }
    }

    final double halfRate = selectedRate / 2;

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.gstRoute,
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
                      'GST Calculator',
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
                      'Amount (₹)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: inputBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: TextField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: primaryText,
                        ),
                        decoration: InputDecoration(
                          hintText: 'e.g. 10000',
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

                    const SizedBox(height: 14),

                    // ADD / REMOVE GST TOGGLE
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: inputBg.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: borderColor, width: 1),
                      ),
                      child: Row(
                        children: [
                          _buildModeTab(
                            label: 'Add GST (+)',
                            isActive: isAddMode,
                            isDark: isDark,
                            mutedText: mutedText,
                            onTap: () {
                              if (!isAddMode) {
                                setState(() {
                                  isAddMode = true;
                                  _hasCalculated = false;
                                });
                              }
                            },
                          ),
                          _buildModeTab(
                            label: 'Remove GST (−)',
                            isActive: !isAddMode,
                            isDark: isDark,
                            mutedText: mutedText,
                            onTap: () {
                              if (isAddMode) {
                                setState(() {
                                  isAddMode = false;
                                  _hasCalculated = false;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // GST RATE PILLS
                    Text(
                      'GST Rate (%)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (int i = 0; i < _rates.length; i++) ...[
                          Expanded(
                            child: Material(
                              color: selectedRate == _rates[i]
                                  ? activeRateBg
                                  : inputBg,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: selectedRate == _rates[i]
                                      ? activeRateBorder
                                      : borderColor,
                                  width: 1,
                                ),
                              ),
                              child: InkWell(
                                customBorder: const StadiumBorder(),
                                onTap: () => setState(() {
                                  selectedRate = _rates[i];
                                  _hasCalculated = false;
                                }),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Text(
                                    _formatRate(_rates[i]),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: selectedRate == _rates[i]
                                          ? activeRateText
                                          : primaryText,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (i < _rates.length - 1) const SizedBox(width: 8),
                        ],
                      ],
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

              // BREAKDOWN RESULT CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 18,
                ),
                child: Column(
                  children: [
                    _buildSummaryRow(
                      label: 'Original Amount',
                      value: hasValidAmount ? _formatInr(originalAmt) : '—',
                      labelColor: mutedText,
                      valueColor: primaryText,
                      valueSize: 18,
                    ),
                    _buildSummaryRow(
                      label: 'Total GST',
                      value: hasValidAmount ? _formatInr(gstAmt) : '—',
                      labelColor: mutedText,
                      valueColor: violet,
                      valueSize: 18,
                    ),
                    const SizedBox(height: 4),
                    _buildSummaryRow(
                      label: 'CGST (${_formatRate(halfRate)})',
                      value: hasValidAmount ? _formatInr(gstAmt / 2) : '—',
                      labelColor: mutedText,
                      valueColor: mint,
                      labelSize: 13,
                      valueSize: 15,
                    ),
                    _buildSummaryRow(
                      label: 'SGST (${_formatRate(halfRate)})',
                      value: hasValidAmount ? _formatInr(gstAmt / 2) : '—',
                      labelColor: mutedText,
                      valueColor: mint,
                      labelSize: 13,
                      valueSize: 15,
                    ),
                    _buildSummaryRow(
                      label: 'IGST (${_formatRate(selectedRate)})',
                      value: hasValidAmount ? _formatInr(gstAmt) : '—',
                      labelColor: mutedText,
                      valueColor: mint,
                      labelSize: 13,
                      valueSize: 15,
                    ),
                    const SizedBox(height: 10),
                    Divider(height: 1, thickness: 1, color: borderColor),
                    const SizedBox(height: 12),
                    _buildSummaryRow(
                      label: 'Final Amount',
                      value: hasValidAmount ? _formatInr(finalAmt) : '—',
                      labelColor: primaryText,
                      valueColor: cyan,
                      labelSize: 15,
                      valueSize: 28,
                      labelWeight: FontWeight.bold,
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
