import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../utils/currency_data.dart';
import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';

typedef CurrencyRatesFetcher = Future<Map<String, double>?> Function();

class CurrencyScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  @visibleForTesting
  final ConnectivityChecker? connectivityChecker;

  @visibleForTesting
  final CurrencyRatesFetcher? liveRatesFetcher;

  const CurrencyScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
    this.connectivityChecker,
    this.liveRatesFetcher,
  });

  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController amountController = TextEditingController();

  String fromCode = 'USD';
  String toCode = 'EUR';
  bool _isFromMenuOpen = false;
  bool _isToMenuOpen = false;
  bool _hasConverted = false;
  bool _didRestoreHistory = false;

  Map<String, double> _usdRates = defaultUsdRates();
  DateTime? _lastUpdated;
  bool _hasShownOfflineAlert = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRatesWithConnectivity();
  }

  bool _isOnline(List<ConnectivityResult> results) {
    return results.isNotEmpty &&
        results.any((r) => r != ConnectivityResult.none);
  }

  Future<void> _loadRatesWithConnectivity() async {
    final cached = await loadCachedUsdRates();
    if (!mounted) {
      return;
    }
    setState(() {
      _usdRates = cached.rates;
      _lastUpdated = cached.lastUpdated;
    });

    bool online = false;
    try {
      final List<ConnectivityResult> results =
          widget.connectivityChecker != null
              ? await widget.connectivityChecker!()
              : await Connectivity().checkConnectivity();
      online = _isOnline(results);
    } catch (_) {
      online = false;
    }

    if (!mounted) {
      return;
    }

    if (!online) {
      _showOfflineAlert();
      return;
    }

    final Map<String, double>? live = widget.liveRatesFetcher != null
        ? await widget.liveRatesFetcher!()
        : await fetchLiveUsdRates();

    if (!mounted) {
      return;
    }

    if (live != null) {
      final DateTime now = DateTime.now();
      await saveCachedUsdRates(live, now);
      if (!mounted) {
        return;
      }
      setState(() {
        _usdRates = live;
        _lastUpdated = now;
      });
    } else {
      _showOfflineAlert();
    }
  }

  void _showOfflineAlert() {
    if (_hasShownOfflineAlert || !mounted) {
      return;
    }
    _hasShownOfflineAlert = true;

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardColor =
        isDark ? const Color(0xFF101E38) : Colors.white;
    final Color borderColor =
        isDark ? const Color(0xFF1E3156) : const Color(0xFFDCE5F2);
    final Color primaryText =
        isDark ? Colors.white : const Color(0xFF0F172A);
    final Color mutedText =
        isDark ? const Color(0xFF8EA0BE) : const Color(0xFF64748B);
    final Color cyan =
        isDark ? const Color(0xFF22D3EE) : const Color(0xFF0284C7);

    final String message = _lastUpdated != null
        ? 'Internet is not available. Rates are from ${formatLastUpdatedDate(_lastUpdated!)}.'
        : 'Internet is not available. Showing last saved default rates.';

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: borderColor, width: 1),
          ),
          title: Text(
            'No Internet Connection',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: primaryText,
            ),
          ),
          content: Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: mutedText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'OK',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: cyan,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didRestoreHistory) {
      return;
    }
    _didRestoreHistory = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is HistoryItem && args.mode == HistoryMode.currency) {
      final Map<String, dynamic> inputs = args.inputs;
      amountController.text = inputs['amount'] as String? ?? '';
      fromCode = inputs['from'] as String? ?? 'USD';
      toCode = inputs['to'] as String? ?? 'EUR';
      final double? val = double.tryParse(amountController.text.trim());
      _hasConverted = val != null && val >= 0 && val.isFinite;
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
      _hasConverted = false;
      _errorMessage = null;
    });
  }

  void _swapCurrencies() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      final String temp = fromCode;
      fromCode = toCode;
      toCode = temp;
      _hasConverted = false;
      _errorMessage = null;
    });
  }

  void _convertAndSave() {
    FocusManager.instance.primaryFocus?.unfocus();
    final String raw = amountController.text.trim();
    final double? amount = double.tryParse(raw);
    if (amount == null || amount < 0 || !amount.isFinite) {
      setState(() {
        _hasConverted = false;
        _errorMessage = 'Please enter a valid non-negative amount.';
      });
      return;
    }

    setState(() {
      _hasConverted = true;
      _errorMessage = null;
    });

    final CurrencyInfo fromInfo = currencyByCode(fromCode);
    final CurrencyInfo toInfo = currencyByCode(toCode);
    final double converted = convertCurrencyAmount(
      amount: amount,
      fromCode: fromCode,
      toCode: toCode,
      usdRates: _usdRates,
    );
    final String formattedFrom = formatCurrencyAmount(amount, fromInfo);
    final String formattedTo = formatCurrencyAmount(converted, toInfo);

    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.currency,
        expression: '$raw $fromCode → $toCode',
        displayExpression: '$formattedFrom $fromCode → $toCode',
        result: formattedTo,
        displayResult: '$formattedTo $toCode',
        timestamp: DateTime.now(),
        inputs: {
          'amount': raw,
          'from': fromCode,
          'to': toCode,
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

  Widget _buildCurrencyDropdown({
    required String selectedCode,
    required bool isOpen,
    required VoidCallback onOpened,
    required VoidCallback onCanceled,
    required ValueChanged<String> onSelected,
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
      child: PopupMenuButton<String>(
        tooltip: 'Select currency',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        elevation: 12,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        menuPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        constraints: const BoxConstraints(minWidth: 230, maxHeight: 340),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor, width: 1),
        ),
        onOpened: onOpened,
        onCanceled: onCanceled,
        onSelected: onSelected,
        itemBuilder: (context) {
          return kCurrencies.map((c) {
            final bool isCurrent = c.code == selectedCode;
            return PopupMenuItem<String>(
              value: c.code,
              height: 44,
              padding: EdgeInsets.zero,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 2),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isCurrent ? activeBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        c.code,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: isCurrent ? accent : primaryText,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        c.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isCurrent ? FontWeight.w600 : FontWeight.w400,
                          color: isCurrent ? accent : mutedText,
                        ),
                      ),
                    ),
                    if (isCurrent) Icon(Icons.check, size: 16, color: accent),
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
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isOpen ? accent : borderColor.withValues(alpha: 0.7),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                selectedCode,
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
    final Color tealBorder =
        isDark ? const Color(0xFF1F6E7A) : const Color(0xFF7DD3FC);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    const LinearGradient calcGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xFF2EE6D6), Color(0xFF38BDF8), Color(0xFFA78BFA)],
    );

    final CurrencyInfo fromInfo = currencyByCode(fromCode);
    final CurrencyInfo toInfo = currencyByCode(toCode);
    final double unitRate = exchangeRateBetween(
      fromCode: fromCode,
      toCode: toCode,
      usdRates: _usdRates,
    );

    final double? amount =
        _hasConverted ? double.tryParse(amountController.text.trim()) : null;
    final bool hasValidAmount = amount != null && amount >= 0 && amount.isFinite;
    final String convertedText = hasValidAmount
        ? formatCurrencyAmount(
            convertCurrencyAmount(
              amount: amount,
              fromCode: fromCode,
              toCode: toCode,
              usdRates: _usdRates,
            ),
            toInfo,
          )
        : '—';

    final List<String> popularTargets = kPopularCurrencyCodes
        .where((code) => code != fromCode)
        .take(5)
        .toList();

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.currencyRoute,
      ),
      bottomNavigationBar: const BottomBannerAd(),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // HEADER (no description, menu left, history right)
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
                      'Currency Converter',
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

              // CONVERTER CARD
              _buildCard(
                color: cardColor,
                borderColor: tealBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'From',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: mutedText,
                          ),
                        ),
                        Text(
                          fromInfo.name,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: mutedText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildCurrencyDropdown(
                          selectedCode: fromCode,
                          isOpen: _isFromMenuOpen,
                          onOpened: () =>
                              setState(() => _isFromMenuOpen = true),
                          onCanceled: () =>
                              setState(() => _isFromMenuOpen = false),
                          onSelected: (code) {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() {
                              _isFromMenuOpen = false;
                              fromCode = code;
                              _hasConverted = false;
                              _errorMessage = null;
                            });
                          },
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          pillBg: inputBg,
                          primaryText: primaryText,
                          mutedText: mutedText,
                          accent: cyan,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: inputBg,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: TextField(
                              controller: amountController,
                              textAlign: TextAlign.right,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                              ),
                              decoration: InputDecoration(
                                hintText: '100',
                                hintStyle: TextStyle(
                                  color: mutedText.withValues(alpha: 0.6),
                                  fontWeight: FontWeight.w500,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              onChanged: (_) {
                                if (_hasConverted || _errorMessage != null) {
                                  setState(() {
                                    _hasConverted = false;
                                    _errorMessage = null;
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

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
                          onTap: _swapCurrencies,
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.swap_vert_rounded,
                              color: cyan,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'To',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: mutedText,
                          ),
                        ),
                        Text(
                          toInfo.name,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: mutedText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                      decoration: BoxDecoration(
                        color: inputBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          _buildCurrencyDropdown(
                            selectedCode: toCode,
                            isOpen: _isToMenuOpen,
                            onOpened: () =>
                                setState(() => _isToMenuOpen = true),
                            onCanceled: () =>
                                setState(() => _isToMenuOpen = false),
                            onSelected: (code) {
                              FocusManager.instance.primaryFocus?.unfocus();
                              setState(() {
                                _isToMenuOpen = false;
                                toCode = code;
                                _hasConverted = false;
                                _errorMessage = null;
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
                            accent: cyan,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                convertedText,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: cyan,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // RATE ROW
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: inputBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Rate',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: mutedText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '1 $fromCode = ${unitRate.toStringAsFixed(4)} $toCode',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ACTION ROW
                    Row(
                      children: [
                        SizedBox(
                          width: 56,
                          height: 46,
                          child: ElevatedButton(
                            onPressed: _clearAll,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: clearBtnBg,
                              foregroundColor: clearBtnText,
                              elevation: 2,
                              padding: EdgeInsets.zero,
                              shadowColor: Colors.black.withValues(alpha: 0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(23),
                                side: BorderSide(
                                  color: clearBtnBorder,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: const Text(
                              'AC',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(23),
                              child: Ink(
                                decoration: BoxDecoration(
                                  gradient: calcGradient,
                                  borderRadius: BorderRadius.circular(23),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(23),
                                  onTap: _convertAndSave,
                                  child: const Center(
                                    child: Text(
                                      'Convert',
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
                      ],
                    ),
                  ],
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: clearBtnText,
                    ),
                  ),
                ),
              ],

              if (hasValidAmount) ...[
                const SizedBox(height: 14),
                // POPULAR RATES CARD (no Base label)
                _buildCard(
                  color: cardColor,
                  borderColor: borderColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Popular Rates',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (int i = 0; i < popularTargets.length; i++) ...[
                        Builder(
                          builder: (context) {
                            final CurrencyInfo target =
                                currencyByCode(popularTargets[i]);
                            final double convertedVal = convertCurrencyAmount(
                              amount: amount,
                              fromCode: fromCode,
                              toCode: target.code,
                              usdRates: _usdRates,
                            );
                            final double rateVal = exchangeRateBetween(
                              fromCode: fromCode,
                              toCode: target.code,
                              usdRates: _usdRates,
                            );
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: inputBg,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    target.code,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                      color: primaryText,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      target.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: mutedText,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        formatCurrencyAmount(
                                          convertedVal,
                                          target,
                                        ),
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.bold,
                                          color: cyan,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '1 $fromCode = ${rateVal.toStringAsFixed(4)}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: mutedText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        if (i < popularTargets.length - 1)
                          const SizedBox(height: 8),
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
