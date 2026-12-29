import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';
import '../widgets/calculate_button.dart';

class AgeScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const AgeScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<AgeScreen> createState() => _AgeScreenState();
}

class _AgeScreenState extends State<AgeScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  DateTime? dob;
  DateTime asOfDate = _dateOnly(DateTime.now());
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
    if (args is HistoryItem && args.mode == HistoryMode.age) {
      final Map<String, dynamic> inputs = args.inputs;
      final String? dobStr = inputs['dob'] as String?;
      final String? asOfStr = inputs['asOfDate'] as String?;
      if (dobStr != null) {
        final DateTime? parsed = DateTime.tryParse(dobStr);
        if (parsed != null) dob = _dateOnly(parsed);
      }
      if (asOfStr != null) {
        final DateTime? parsed = DateTime.tryParse(asOfStr);
        if (parsed != null) asOfDate = _dateOnly(parsed);
      }
      _hasCalculated = _computeAge() != null;
    }
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  String _formatDate(DateTime d) {
    final String day = d.day.toString().padLeft(2, '0');
    final String month = d.month.toString().padLeft(2, '0');
    return '$day-$month-${d.year}';
  }

  String _formatCommas(int value) {
    final String digits = value.toString();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final int remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  Future<void> _pickDate(bool isDob) async {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final DateTime initial = isDob ? (dob ?? DateTime(2000, 1, 1)) : asOfDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      builder: (dialogContext, child) {
        return Theme(
          data: Theme.of(dialogContext).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: Color(0xFF22D3EE),
                    onPrimary: Color(0xFF0B1426),
                    surface: Color(0xFF101E38),
                    onSurface: Colors.white,
                  )
                : const ColorScheme.light(
                    primary: Color(0xFF0284C7),
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: Color(0xFF0F172A),
                  ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        if (isDob) {
          dob = _dateOnly(picked);
        } else {
          asOfDate = _dateOnly(picked);
        }
        _hasCalculated = false;
      });
    }
  }

  void _clearAll() {
    setState(() {
      dob = null;
      asOfDate = _dateOnly(DateTime.now());
      _hasCalculated = false;
    });
  }

  void _calculateAndSave() {
    setState(() => _hasCalculated = true);
    final data = _computeAge();
    if (data == null || dob == null) {
      return;
    }
    final String dobText = _formatDate(dob!);
    final String asOfText = _formatDate(asOfDate);
    final String ageText =
        '${data.years}y ${data.months}m ${data.days}d';
    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.age,
        expression: 'DOB $dobText • As of $asOfText',
        displayExpression: 'DOB $dobText • As of $asOfText',
        result: ageText,
        displayResult:
            '${data.years} Years, ${data.months} Months, ${data.days} Days',
        timestamp: DateTime.now(),
        inputs: {
          'dob': dob!.toIso8601String(),
          'asOfDate': asOfDate.toIso8601String(),
        },
      ),
    );
  }

  ({
    int years,
    int months,
    int days,
    int totalMonths,
    int totalWeeks,
    int totalDays,
    int totalHours,
    DateTime nextBirthday,
    int nextMonths,
    int nextDays,
  })? _computeAge() {
    if (dob == null) {
      return null;
    }
    final DateTime birth = _dateOnly(dob!);
    final DateTime target = _dateOnly(asOfDate);

    if (target.isBefore(birth)) {
      return null;
    }

    int years = target.year - birth.year;
    int months = target.month - birth.month;
    int days = target.day - birth.day;

    if (days < 0) {
      months--;
      days += DateTime(target.year, target.month, 0).day;
    }
    if (months < 0) {
      years--;
      months += 12;
    }

    final int totalDays = target.difference(birth).inDays;
    final int totalWeeks = totalDays ~/ 7;
    final int totalMonths = years * 12 + months;
    final int totalHours = totalDays * 24;

    DateTime nextBirthday = DateTime(target.year, birth.month, birth.day);
    if (nextBirthday.isBefore(target)) {
      nextBirthday = DateTime(target.year + 1, birth.month, birth.day);
    }

    int nextMonths = (nextBirthday.year - target.year) * 12 +
        (nextBirthday.month - target.month);
    int nextDays = nextBirthday.day - target.day;
    if (nextDays < 0) {
      nextMonths--;
      final DateTime prevMonthEnd =
          DateTime(nextBirthday.year, nextBirthday.month, 0);
      nextDays += prevMonthEnd.day;
    }

    return (
      years: years,
      months: months,
      days: days,
      totalMonths: totalMonths,
      totalWeeks: totalWeeks,
      totalDays: totalDays,
      totalHours: totalHours,
      nextBirthday: nextBirthday,
      nextMonths: nextMonths,
      nextDays: nextDays,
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

  Widget _buildDateBox({
    required String label,
    required String value,
    required bool isPlaceholder,
    required VoidCallback onTap,
    required Color fillColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: fillColor,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isPlaceholder ? mutedText : primaryText,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: mutedText,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgeTile({
    required String value,
    required String unit,
    required Color valueColor,
    required Color bgColor,
    required Color mutedText,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: valueColor,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              unit,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryTile({
    required String label,
    required String value,
    required Color bgColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: mutedText,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
            ),
          ],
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
    final Color mint =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final Color violet =
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
    final Color iconBadgeBg =
        isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1);
    final Color iconBadgeColor =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final bool isInvalidRange =
        _hasCalculated && dob != null && asOfDate.isBefore(dob!);
    final data = _hasCalculated ? _computeAge() : null;

    final String nextBdaySubtitle = data != null
        ? '${_weekdays[data.nextBirthday.weekday - 1]}, '
            '${_shortMonths[data.nextBirthday.month - 1]} '
            '${data.nextBirthday.day}'
        : 'Select Date of Birth';

    final String nextBdayCountdown = data == null
        ? '—'
        : (data.nextMonths == 0 && data.nextDays == 0)
            ? 'Today!'
            : '${data.nextMonths}m ${data.nextDays}d';

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: false,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.ageRoute,
      ),
      bottomNavigationBar: const BottomBannerAd(),
      body: SafeArea(
        child: SingleChildScrollView(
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
                      'Age Calculator',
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

              // DATE PICKER CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _buildDateBox(
                          label: 'Date of Birth',
                          value: dob != null ? _formatDate(dob!) : 'Select',
                          isPlaceholder: dob == null,
                          onTap: () => _pickDate(true),
                          fillColor: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
                        ),
                        const SizedBox(width: 12),
                        _buildDateBox(
                          label: 'As of Date',
                          value: _formatDate(asOfDate),
                          isPlaceholder: false,
                          onTap: () => _pickDate(false),
                          fillColor: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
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

              if (isInvalidRange) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'As of Date cannot be before Date of Birth.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: clearBtnText,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // EXACT AGE CARD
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
                          'EXACT AGE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                            color: mutedText,
                          ),
                        ),
                        Text(
                          'Chronological',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: mint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildAgeTile(
                          value: data != null ? '${data.years}' : '—',
                          unit: 'Years',
                          valueColor: cyan,
                          bgColor: inputBg,
                          mutedText: mutedText,
                        ),
                        const SizedBox(width: 10),
                        _buildAgeTile(
                          value: data != null ? '${data.months}' : '—',
                          unit: 'Months',
                          valueColor: primaryText,
                          bgColor: inputBg,
                          mutedText: mutedText,
                        ),
                        const SizedBox(width: 10),
                        _buildAgeTile(
                          value: data != null ? '${data.days}' : '—',
                          unit: 'Days',
                          valueColor: primaryText,
                          bgColor: inputBg,
                          mutedText: mutedText,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // NEXT BIRTHDAY CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: iconBadgeBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.celebration_outlined,
                        color: iconBadgeColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Next Birthday',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            nextBdaySubtitle,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      nextBdayCountdown,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: violet,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // TIME LIVED SUMMARY CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Time Lived Summary',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildSummaryTile(
                          label: 'Total Months',
                          value: data != null
                              ? _formatCommas(data.totalMonths)
                              : '—',
                          bgColor: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
                        ),
                        const SizedBox(width: 10),
                        _buildSummaryTile(
                          label: 'Total Weeks',
                          value: data != null
                              ? _formatCommas(data.totalWeeks)
                              : '—',
                          bgColor: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildSummaryTile(
                          label: 'Total Days',
                          value: data != null
                              ? _formatCommas(data.totalDays)
                              : '—',
                          bgColor: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
                        ),
                        const SizedBox(width: 10),
                        _buildSummaryTile(
                          label: 'Total Hours',
                          value: data != null
                              ? _formatCommas(data.totalHours)
                              : '—',
                          bgColor: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
                        ),
                      ],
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
