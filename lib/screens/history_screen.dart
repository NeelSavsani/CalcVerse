import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/bottom_banner_ad.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryStore _store = HistoryStore.instance;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
    _store.load();
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  String _formatRelativeTime(DateTime timestamp) {
    final DateTime now = DateTime.now();
    final Duration diff = now.difference(timestamp);

    if (diff.inSeconds < 60) {
      return 'Just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      final DateTime today = DateTime(now.year, now.month, now.day);
      final DateTime itemDay =
          DateTime(timestamp.year, timestamp.month, timestamp.day);
      if (itemDay.isBefore(today)) {
        return 'Yesterday';
      }
      return '${diff.inHours}h ago';
    }
    if (diff.inDays == 1) {
      return 'Yesterday';
    }
    final String day = timestamp.day.toString().padLeft(2, '0');
    final String month = timestamp.month.toString().padLeft(2, '0');
    return '$day/$month/${timestamp.year}';
  }

  ({Color bg, Color text, Color resultColor}) _badgeColors(
    HistoryMode mode,
    bool isDark,
  ) {
    return switch (mode) {
      HistoryMode.basic ||
      HistoryMode.emi ||
      HistoryMode.data ||
      HistoryMode.temperature ||
      HistoryMode.currency =>
        (
          bg: isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1),
          text: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
          resultColor:
              isDark ? const Color(0xFF22D3EE) : const Color(0xFF0284C7),
        ),
      HistoryMode.scientific ||
      HistoryMode.equation ||
      HistoryMode.gst ||
      HistoryMode.unit ||
      HistoryMode.base =>
        (
          bg: isDark ? const Color(0xFF2A1F52) : const Color(0xFFEDE9FE),
          text: isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9),
          resultColor:
              isDark ? const Color(0xFF22D3EE) : const Color(0xFF0284C7),
        ),
      HistoryMode.trigonometry ||
      HistoryMode.geometry ||
      HistoryMode.matrix ||
      HistoryMode.polar ||
      HistoryMode.age ||
      HistoryMode.bmi =>
        (
          bg: isDark ? const Color(0xFF152C56) : const Color(0xFFDBEAFE),
          text: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
          resultColor:
              isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
        ),
    };
  }

  void _openItem(HistoryItem item) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      item.mode.route,
      (route) => false,
      arguments: item,
    );
  }

  Future<void> _showClearConfirmation({
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
    required Color clearBg,
    required Color clearBorder,
    required Color clearText,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: borderColor, width: 1),
          ),
          title: Text(
            'Clear All History?',
            style: TextStyle(
              color: primaryText,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to delete all saved calculations?',
            style: TextStyle(
              color: mutedText,
              fontSize: 14.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              style: TextButton.styleFrom(
                foregroundColor: primaryText,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
              ),
              child: const Text(
                'No',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: clearBg,
                foregroundColor: clearText,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: clearBorder, width: 1),
                ),
              ),
              child: const Text(
                'Yes',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _store.clear();
    }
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
    final Color headerBtnBg =
        isDark ? const Color(0xFF152441) : Colors.white;
    final Color primaryText =
        isDark ? Colors.white : const Color(0xFF0F172A);
    final Color mutedText =
        isDark ? const Color(0xFF8EA0BE) : const Color(0xFF64748B);
    final Color exprColor =
        isDark ? const Color(0xFFC5D4EC) : const Color(0xFF475569);

    final Color openBtnBg =
        isDark ? const Color(0xFF162A4C) : const Color(0xFFE0F2FE);
    final Color openBtnBorder =
        isDark ? const Color(0xFF27416D) : const Color(0xFFBAE6FD);
    final Color openBtnText =
        isDark ? Colors.white : const Color(0xFF0369A1);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final List<HistoryItem> items = _store.items;
    final int count = items.length;

    return Scaffold(
      backgroundColor: bgColor,
      bottomNavigationBar: const BottomBannerAd(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // HEADER
              Row(
                children: [
                  Material(
                    color: headerBtnBg,
                    shape: CircleBorder(
                      side: BorderSide(color: borderColor, width: 1),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.pop(context),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: primaryText,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            'History',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$count saved',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (count > 0)
                    Material(
                      color: clearBtnBg,
                      shape: StadiumBorder(
                        side: BorderSide(color: clearBtnBorder, width: 1),
                      ),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => _showClearConfirmation(
                          cardColor: cardColor,
                          borderColor: borderColor,
                          primaryText: primaryText,
                          mutedText: mutedText,
                          clearBg: clearBtnBg,
                          clearBorder: clearBtnBorder,
                          clearText: clearBtnText,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.delete_sweep_outlined,
                                size: 16,
                                color: clearBtnText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Clear All',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: clearBtnText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 16),

              // LIST OR EMPTY STATE
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: count == 0
                      ? Center(
                          key: const ValueKey('empty'),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 68,
                                color: mutedText.withValues(alpha: 0.55),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'No History Yet',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: mutedText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tap Calculate or = to save calculations here.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: mutedText.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          key: const ValueKey('list'),
                          padding: const EdgeInsets.only(bottom: 20),
                          itemCount: count,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            // Latest entry first
                            final int originalIndex = count - 1 - index;
                            final HistoryItem item = items[originalIndex];
                            final badge = _badgeColors(item.mode, isDark);

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(20),
                                border:
                                    Border.all(color: borderColor, width: 1),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 4,
                                        ),
                                        decoration: ShapeDecoration(
                                          color: badge.bg,
                                          shape: const StadiumBorder(),
                                        ),
                                        child: Text(
                                          item.mode.label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: badge.text,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        _formatRelativeTime(item.timestamp),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: mutedText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    item.displayExpression,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w500,
                                      color: exprColor,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      item.mode == HistoryMode.basic ||
                                              item.mode ==
                                                  HistoryMode.scientific
                                          ? '= ${item.displayResult}'
                                          : item.displayResult,
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: badge.resultColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Material(
                                        color: openBtnBg,
                                        shape: StadiumBorder(
                                          side: BorderSide(
                                            color: openBtnBorder,
                                            width: 1,
                                          ),
                                        ),
                                        child: InkWell(
                                          customBorder: const StadiumBorder(),
                                          onTap: () => _openItem(item),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 7,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.open_in_new_rounded,
                                                  size: 15,
                                                  color: openBtnText,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  'Open',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: openBtnText,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Material(
                                        color: clearBtnBg,
                                        shape: StadiumBorder(
                                          side: BorderSide(
                                            color: clearBtnBorder,
                                            width: 1,
                                          ),
                                        ),
                                        child: InkWell(
                                          customBorder: const StadiumBorder(),
                                          onTap: () =>
                                              _store.deleteAt(originalIndex),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 7,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 15,
                                                  color: clearBtnText,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  'Delete',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: clearBtnText,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
