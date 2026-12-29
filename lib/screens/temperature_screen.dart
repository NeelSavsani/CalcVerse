import 'package:flutter/material.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';
import '../widgets/calculate_button.dart';

class TemperatureScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const TemperatureScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<TemperatureScreen> createState() => _TemperatureScreenState();
}

class _TemperatureScreenState extends State<TemperatureScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  final TextEditingController celsiusController = TextEditingController();
  final TextEditingController fahrenheitController = TextEditingController();
  final TextEditingController kelvinController = TextEditingController();

  String _lastEdited = 'c';
  bool _didRestoreHistory = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didRestoreHistory) {
      return;
    }
    _didRestoreHistory = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is HistoryItem && args.mode == HistoryMode.temperature) {
      final Map<String, dynamic> inputs = args.inputs;
      celsiusController.text = inputs['c'] as String? ?? '';
      fahrenheitController.text = inputs['f'] as String? ?? '';
      kelvinController.text = inputs['k'] as String? ?? '';
      _lastEdited = inputs['lastEdited'] as String? ?? 'c';
    }
  }

  @override
  void dispose() {
    celsiusController.dispose();
    fahrenheitController.dispose();
    kelvinController.dispose();
    super.dispose();
  }

  String _formatValue(double value) {
    if (!value.isFinite) {
      return '';
    }
    if (value.abs() < 1e-12) {
      return '0';
    }
    final String fixed = value.toStringAsFixed(4);
    if (fixed.contains('e') || fixed.contains('E')) {
      return fixed;
    }
    return fixed
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  void _clearAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    celsiusController.clear();
    fahrenheitController.clear();
    kelvinController.clear();
    _lastEdited = 'c';
    setState(() {});
  }

  void _onCelsiusChanged(String text) {
    _lastEdited = 'c';
  }

  void _onFahrenheitChanged(String text) {
    _lastEdited = 'f';
  }

  void _onKelvinChanged(String text) {
    _lastEdited = 'k';
  }

  void _calculateAndSave() {
    FocusManager.instance.primaryFocus?.unfocus();
    String source = _lastEdited;
    String rawFor(String key) => switch (key) {
          'f' => fahrenheitController.text.trim(),
          'k' => kelvinController.text.trim(),
          _ => celsiusController.text.trim(),
        };

    if (rawFor(source).isEmpty) {
      for (final candidate in ['c', 'f', 'k']) {
        if (rawFor(candidate).isNotEmpty) {
          source = candidate;
          break;
        }
      }
    }

    final double? val = double.tryParse(rawFor(source));
    if (val == null || !val.isFinite) {
      return;
    }

    final double c = switch (source) {
      'f' => (val - 32) * 5 / 9,
      'k' => val - 273.15,
      _ => val,
    };
    final double f = (c * 9 / 5) + 32;
    final double k = c + 273.15;

    final String cText = source == 'c' ? rawFor('c') : _formatValue(c);
    final String fText = source == 'f' ? rawFor('f') : _formatValue(f);
    final String kText = source == 'k' ? rawFor('k') : _formatValue(k);

    setState(() {
      _lastEdited = source;
      celsiusController.text = cText;
      fahrenheitController.text = fText;
      kelvinController.text = kText;
    });

    final String expr = switch (source) {
      'f' => '$fText °F',
      'k' => '$kText K',
      _ => '$cText °C',
    };
    final String res = switch (source) {
      'f' => '$cText °C • $kText K',
      'k' => '$cText °C • $fText °F',
      _ => '$fText °F • $kText K',
    };

    HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.temperature,
        expression: expr,
        displayExpression: expr,
        result: res,
        displayResult: res,
        timestamp: DateTime.now(),
        inputs: {
          'c': cText,
          'f': fText,
          'k': kText,
          'lastEdited': source,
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

  Widget _buildUnitCard({
    required String name,
    required String symbol,
    required Color symbolColor,
    required TextEditingController controller,
    required String hint,
    required ValueChanged<String> onChanged,
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
  }) {
    return _buildCard(
      color: cardColor,
      borderColor: borderColor,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: mutedText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                symbol,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: symbolColor,
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: inputBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: controller,
                textAlign: TextAlign.right,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
                decoration: InputDecoration(
                  hintText: hint,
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
                onChanged: onChanged,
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

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.temperatureRoute,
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
                      'Temperature',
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

              _buildUnitCard(
                name: 'Celsius',
                symbol: '°C',
                symbolColor: cyan,
                controller: celsiusController,
                hint: '25',
                onChanged: _onCelsiusChanged,
                cardColor: cardColor,
                borderColor: borderColor,
                inputBg: inputBg,
                primaryText: primaryText,
                mutedText: mutedText,
              ),

              const SizedBox(height: 14),

              _buildUnitCard(
                name: 'Fahrenheit',
                symbol: '°F',
                symbolColor: mint,
                controller: fahrenheitController,
                hint: '77',
                onChanged: _onFahrenheitChanged,
                cardColor: cardColor,
                borderColor: borderColor,
                inputBg: inputBg,
                primaryText: primaryText,
                mutedText: mutedText,
              ),

              const SizedBox(height: 14),

              _buildUnitCard(
                name: 'Kelvin',
                symbol: 'K',
                symbolColor: violet,
                controller: kelvinController,
                hint: '298.15',
                onChanged: _onKelvinChanged,
                cardColor: cardColor,
                borderColor: borderColor,
                inputBg: inputBg,
                primaryText: primaryText,
                mutedText: mutedText,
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

              const SizedBox(height: 14),

              // FORMULAS CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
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
                    const SizedBox(height: 8),
                    Text(
                      '°F = (°C × 9/5) + 32',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'K = °C + 273.15',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: primaryText,
                      ),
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
