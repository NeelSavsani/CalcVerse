import 'dart:math';

import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';
import '../widgets/calculate_button.dart';

enum _TenurePeriod {
  year('Year'),
  months('Months');

  final String label;
  const _TenurePeriod(this.label);
}

class _AmortizationRow {
  final int year;
  final double principalPaid;
  final double interestPaid;
  final double balance;

  const _AmortizationRow({
    required this.year,
    required this.principalPaid,
    required this.interestPaid,
    required this.balance,
  });
}

class EmiScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const EmiScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<EmiScreen> createState() => _EmiScreenState();
}

class _EmiScreenState extends State<EmiScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  final TextEditingController principalController = TextEditingController();
  final TextEditingController rateController = TextEditingController();
  final TextEditingController tenureController = TextEditingController();

  _TenurePeriod selectedPeriod = _TenurePeriod.year;
  bool isPeriodMenuOpen = false;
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
    if (args is HistoryItem && args.mode == HistoryMode.emi) {
      final Map<String, dynamic> inputs = args.inputs;
      principalController.text = inputs['principal'] as String? ?? '';
      rateController.text = inputs['rate'] as String? ?? '';
      tenureController.text = inputs['tenure'] as String? ?? '';
      final String? periodName = inputs['period'] as String?;
      if (periodName != null) {
        selectedPeriod = _TenurePeriod.values.firstWhere(
          (p) => p.name == periodName,
          orElse: () => _TenurePeriod.year,
        );
      }
      _hasCalculated = _calculateEmiData() != null;
    }
  }

  @override
  void dispose() {
    principalController.dispose();
    rateController.dispose();
    tenureController.dispose();
    super.dispose();
  }

  void _clearAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      principalController.clear();
      rateController.clear();
      tenureController.clear();
      selectedPeriod = _TenurePeriod.year;
      _hasCalculated = false;
    });
  }

  void _calculateAndSave() {
    FocusManager.instance.primaryFocus?.unfocus();
    final data = _calculateEmiData();
    setState(() => _hasCalculated = data != null);
    if (data == null) {
      return;
    }
    final String principalRaw = principalController.text.trim();
    final String rateRaw = rateController.text.trim();
    final String tenureRaw = tenureController.text.trim();
    final String unitShort =
        selectedPeriod == _TenurePeriod.year ? 'Yr' : 'Mo';
    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.emi,
        expression:
            '${_formatInr(data.principal)} • $rateRaw% • $tenureRaw $unitShort',
        displayExpression:
            '${_formatInr(data.principal)} • $rateRaw% • $tenureRaw $unitShort',
        result: _formatInr(data.emi),
        displayResult: '${_formatInr(data.emi)} / mo',
        timestamp: DateTime.now(),
        inputs: {
          'principal': principalRaw,
          'rate': rateRaw,
          'tenure': tenureRaw,
          'period': selectedPeriod.name,
        },
      ),
    );
  }

  String _formatInr(double value) {
    if (!value.isFinite) {
      return '—';
    }
    final int rounded = max(0, value.round());
    final String digits = rounded.toString();
    if (digits.length <= 3) {
      return '₹$digits';
    }
    final String lastThree = digits.substring(digits.length - 3);
    final String rest = digits.substring(0, digits.length - 3);
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      final int remaining = rest.length - i;
      buffer.write(rest[i]);
      if (remaining > 1 && remaining % 2 == 1) {
        buffer.write(',');
      }
    }
    return '₹$buffer,$lastThree';
  }

  ({
    double emi,
    double principal,
    double interest,
    double total,
    List<_AmortizationRow> schedule,
  })? _calculateEmiData() {
    final double? principal = double.tryParse(principalController.text.trim());
    final double? annualRate = double.tryParse(rateController.text.trim());
    final double? rawTenure = double.tryParse(tenureController.text.trim());

    if (principal == null ||
        annualRate == null ||
        rawTenure == null ||
        principal <= 0 ||
        annualRate < 0 ||
        rawTenure <= 0) {
      return null;
    }

    final int totalMonths = selectedPeriod == _TenurePeriod.year
        ? (rawTenure * 12).round()
        : rawTenure.round();

    if (totalMonths <= 0 || totalMonths > 1200) {
      return null;
    }

    final double monthlyRate = annualRate / 12 / 100;
    double emi;
    if (monthlyRate == 0) {
      emi = principal / totalMonths;
    } else {
      final double compound = pow(1 + monthlyRate, totalMonths).toDouble();
      if (!compound.isFinite || compound <= 1) {
        return null;
      }
      emi = principal * monthlyRate * compound / (compound - 1);
    }

    final double total = emi * totalMonths;
    final double totalInterest = max(0, total - principal);
    if (!emi.isFinite || !total.isFinite || !totalInterest.isFinite) {
      return null;
    }

    // Build yearly amortization schedule
    final List<_AmortizationRow> schedule = [];
    double balance = principal;
    double yearPrincipal = 0;
    double yearInterest = 0;
    int yearIndex = 1;

    for (int m = 1; m <= totalMonths; m++) {
      final double monthInterest = balance * monthlyRate;
      double monthPrincipal = emi - monthInterest;
      if (m == totalMonths || monthPrincipal > balance) {
        monthPrincipal = balance;
      }
      balance = max(0, balance - monthPrincipal);
      yearPrincipal += monthPrincipal;
      yearInterest += monthInterest;

      if (m % 12 == 0 || m == totalMonths) {
        schedule.add(
          _AmortizationRow(
            year: yearIndex,
            principalPaid: yearPrincipal,
            interestPaid: yearInterest,
            balance: balance < 1 ? 0 : balance,
          ),
        );
        yearPrincipal = 0;
        yearInterest = 0;
        yearIndex++;
      }
    }

    return (
      emi: emi,
      principal: principal,
      interest: totalInterest,
      total: total,
      schedule: schedule,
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
    double fontSize = 18,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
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
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: hintColor,
                fontWeight: FontWeight.w500,
                fontSize: fontSize - 2,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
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

  Widget _buildBreakdownRow({
    required String label,
    required String value,
    required Color labelColor,
    required Color valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: labelColor,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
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

    final Color periodBg =
        isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1);
    final Color periodBorder =
        isDark ? const Color(0xFF155E6B) : const Color(0xFF5EEAD4);
    final Color periodText =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final data = _hasCalculated ? _calculateEmiData() : null;
    final double principalShare =
        data != null && data.total > 0 ? data.principal / data.total : 0;

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.emiRoute,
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
                      'EMI Calculator',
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
                    _buildInputField(
                      label: 'Loan Amount (₹)',
                      controller: principalController,
                      hint: 'e.g. 500000',
                      fillColor: inputBg,
                      textColor: primaryText,
                      hintColor: mutedText,
                      fontSize: 20,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          flex: 4,
                          child: _buildInputField(
                            label: 'Interest (%)',
                            controller: rateController,
                            hint: '8.5',
                            fillColor: inputBg,
                            textColor: primaryText,
                            hintColor: mutedText,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: _buildInputField(
                            label: 'Tenure',
                            controller: tenureController,
                            hint: selectedPeriod == _TenurePeriod.year
                                ? '5'
                                : '60',
                            fillColor: inputBg,
                            textColor: primaryText,
                            hintColor: mutedText,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Period',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: mutedText,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Theme(
                                data: Theme.of(context).copyWith(
                                  splashColor: Colors.transparent,
                                  highlightColor: Colors.transparent,
                                ),
                                child: PopupMenuButton<_TenurePeriod>(
                                  tooltip: 'Select period',
                                  position: PopupMenuPosition.under,
                                  offset: const Offset(0, 6),
                                  elevation: 12,
                                  color: cardColor,
                                  surfaceTintColor: Colors.transparent,
                                  menuPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 8,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 140,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    side: BorderSide(
                                      color: borderColor,
                                      width: 1,
                                    ),
                                  ),
                                  onOpened: () =>
                                      setState(() => isPeriodMenuOpen = true),
                                  onCanceled: () =>
                                      setState(() => isPeriodMenuOpen = false),
                                  onSelected: (period) {
                                    FocusManager.instance.primaryFocus
                                        ?.unfocus();
                                    setState(() {
                                      isPeriodMenuOpen = false;
                                      selectedPeriod = period;
                                      _hasCalculated = false;
                                    });
                                  },
                                  itemBuilder: (context) {
                                    return _TenurePeriod.values.map((period) {
                                      final bool isCurrent =
                                          period == selectedPeriod;
                                      final Color itemColor = isCurrent
                                          ? periodText
                                          : primaryText;
                                      return PopupMenuItem<_TenurePeriod>(
                                        value: period,
                                        height: 44,
                                        padding: EdgeInsets.zero,
                                        child: Container(
                                          margin: const EdgeInsets.symmetric(
                                            vertical: 2,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 9,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isCurrent
                                                ? periodBg
                                                : Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  period.label,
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
                                                  color: periodText,
                                                ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList();
                                  },
                                  child: Container(
                                    height: 54,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: periodBg,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: periodBorder,
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            selectedPeriod.label,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: periodText,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          isPeriodMenuOpen
                                              ? Icons.keyboard_arrow_up
                                              : Icons.keyboard_arrow_down,
                                          size: 18,
                                          color: periodText,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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

              // SUMMARY & DONUT CHART CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Monthly EMI',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: mutedText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              data != null ? _formatInr(data.emi) : '—',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: cyan,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildBreakdownRow(
                            label: 'Principal',
                            value: data != null
                                ? _formatInr(data.principal)
                                : '—',
                            labelColor: mutedText,
                            valueColor: primaryText,
                          ),
                          _buildBreakdownRow(
                            label: 'Interest',
                            value:
                                data != null ? _formatInr(data.interest) : '—',
                            labelColor: mutedText,
                            valueColor: violet,
                          ),
                          Divider(height: 14, thickness: 1, color: borderColor),
                          _buildBreakdownRow(
                            label: 'Total',
                            value: data != null ? _formatInr(data.total) : '—',
                            labelColor: mutedText,
                            valueColor: mint,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    SizedBox(
                      width: 106,
                      height: 106,
                      child: CustomPaint(
                        painter: _EmiDonutPainter(
                          principalShare: principalShare,
                          hasData: data != null,
                          principalColor: cyan,
                          interestColor: violet,
                          trackColor: inputBg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (data != null && data.schedule.isNotEmpty) ...[
                const SizedBox(height: 14),

                // YEARLY AMORTIZATION CARD
                _buildCard(
                  color: cardColor,
                  borderColor: borderColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Yearly Amortization',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              'Year',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: mutedText,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              'Principal',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: mutedText,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              'Interest',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: mutedText,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              'Balance',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: mutedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Divider(height: 1, thickness: 1, color: borderColor),
                      for (int i = 0; i < data.schedule.length; i++) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'Yr ${data.schedule[i].year}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: primaryText,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    _formatInr(data.schedule[i].principalPaid),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: cyan,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                flex: 3,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    _formatInr(data.schedule[i].interestPaid),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: violet,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                flex: 3,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    _formatInr(data.schedule[i].balance),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: primaryText,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (i < data.schedule.length - 1)
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: borderColor.withValues(alpha: 0.6),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmiDonutPainter extends CustomPainter {
  final double principalShare;
  final bool hasData;
  final Color principalColor;
  final Color interestColor;
  final Color trackColor;

  _EmiDonutPainter({
    required this.principalShare,
    required this.hasData,
    required this.principalColor,
    required this.interestColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double strokeWidth = 15;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (min(size.width, size.height) - strokeWidth) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    if (!hasData) {
      paint.color = trackColor;
      canvas.drawCircle(center, radius, paint);
      return;
    }

    final double clampedShare = principalShare.clamp(0.0, 1.0);
    final double principalSweep = clampedShare * 2 * pi;
    final double interestSweep = (1.0 - clampedShare) * 2 * pi;

    paint.color = principalColor;
    canvas.drawArc(rect, -pi / 2, principalSweep, false, paint);

    if (interestSweep > 0) {
      paint.color = interestColor;
      canvas.drawArc(
        rect,
        -pi / 2 + principalSweep,
        interestSweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EmiDonutPainter oldDelegate) {
    return oldDelegate.principalShare != principalShare ||
        oldDelegate.hasData != hasData ||
        oldDelegate.principalColor != principalColor ||
        oldDelegate.interestColor != interestColor ||
        oldDelegate.trackColor != trackColor;
  }
}
