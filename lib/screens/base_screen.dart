import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/base_converter.dart';
import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';

class BaseScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const BaseScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<BaseScreen> createState() => _BaseScreenState();
}

class _BaseScreenState extends State<BaseScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController inputController = TextEditingController();

  NumberSystem selectedSystem = NumberSystem.decimal;
  bool _isMenuOpen = false;
  bool _didRestoreHistory = false;

  BaseConversionResult? _result;
  String? _errorMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didRestoreHistory) {
      return;
    }
    _didRestoreHistory = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is HistoryItem && args.mode == HistoryMode.base) {
      final Map<String, dynamic> inputs = args.inputs;
      selectedSystem = NumberSystem.fromName(inputs['system'] as String?);
      inputController.text = inputs['value'] as String? ?? '';
      _executeConversion(saveToHistory: false);
    }
  }

  @override
  void dispose() {
    inputController.dispose();
    super.dispose();
  }

  String _hintForSystem(NumberSystem system) {
    return switch (system) {
      NumberSystem.decimal => 'e.g. 45',
      NumberSystem.binary => 'e.g. 101101',
      NumberSystem.octal => 'e.g. 55',
      NumberSystem.hex => 'e.g. 2D',
      NumberSystem.bcd => 'e.g. 0100 0101',
      NumberSystem.excess3 => 'e.g. 0111 1000',
      NumberSystem.gray => 'e.g. 111011',
    };
  }

  TextInputType _keyboardForSystem(NumberSystem system) {
    return system == NumberSystem.hex
        ? TextInputType.text
        : TextInputType.number;
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final ClipboardData? data = await Clipboard.getData('text/plain');
      final String? text = data?.text?.trim();
      if (text == null || text.isEmpty || !mounted) {
        return;
      }
      setState(() {
        inputController.text = text;
        _result = null;
        _errorMessage = null;
      });
    } catch (_) {
      // Ignore clipboard failures.
    }
  }

  Future<void> _copyValue(String label, String value) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
    } catch (_) {
      return;
    }
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied $label'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _clearAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      inputController.clear();
      _result = null;
      _errorMessage = null;
    });
  }

  void _executeConversion({bool saveToHistory = true}) {
    final String raw = inputController.text.trim();
    final BaseConversionResult conversion = convertBase(selectedSystem, raw);

    if (!conversion.isValid) {
      _result = null;
      _errorMessage = conversion.error;
      return;
    }

    _errorMessage = null;
    _result = conversion;

    if (saveToHistory) {
      final NumberSystem primaryTarget = selectedSystem == NumberSystem.decimal
          ? NumberSystem.binary
          : NumberSystem.decimal;
      final String targetVal = conversion.values[primaryTarget] ?? '';
      final String hexVal = conversion.values[NumberSystem.hex] ?? '';

      HistoryStore.instance.add(
        HistoryItem(
          mode: HistoryMode.base,
          expression: '${selectedSystem.shortTitle}: $raw',
          displayExpression: '${selectedSystem.shortTitle} • $raw',
          result: targetVal,
          displayResult: selectedSystem == NumberSystem.hex
              ? 'DEC $targetVal • BIN ${conversion.values[NumberSystem.binary]}'
              : '${primaryTarget.shortTitle.split(' ').first} $targetVal • HEX $hexVal',
          timestamp: DateTime.now(),
          inputs: {
            'system': selectedSystem.name,
            'value': raw,
          },
        ),
      );
    }
  }

  void _onCalculatePressed() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _executeConversion(saveToHistory: true);
    });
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
    final Color tealBadgeBg =
        isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1);
    final Color tealBadgeText =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);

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

    final List<NumberSystem> outputSystems = NumberSystem.values
        .where((s) => s != selectedSystem)
        .toList();

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.baseRoute,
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Base Converter',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: primaryText,
                          ),
                        ),
                      ],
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

              // INPUT NUMBER SYSTEM CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Input Number System',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Theme(
                      data: Theme.of(context).copyWith(
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                      ),
                      child: PopupMenuButton<NumberSystem>(
                        tooltip: 'Select number system',
                        position: PopupMenuPosition.under,
                        offset: const Offset(0, 6),
                        elevation: 12,
                        color: cardColor,
                        surfaceTintColor: Colors.transparent,
                        menuPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        constraints: const BoxConstraints(minWidth: 280),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(color: borderColor, width: 1),
                        ),
                        onOpened: () => setState(() => _isMenuOpen = true),
                        onCanceled: () => setState(() => _isMenuOpen = false),
                        onSelected: (system) {
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() {
                            _isMenuOpen = false;
                            selectedSystem = system;
                            _result = null;
                            _errorMessage = null;
                          });
                        },
                        itemBuilder: (context) {
                          final Color activeBg = isDark
                              ? const Color(0xFF182B4E)
                              : const Color(0xFFE0F2FE);
                          return NumberSystem.values.map((system) {
                            final bool isCurrent = system == selectedSystem;
                            return PopupMenuItem<NumberSystem>(
                              value: system,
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
                                        system.dropdownLabel,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: isCurrent
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          color: isCurrent ? cyan : primaryText,
                                        ),
                                      ),
                                    ),
                                    if (isCurrent)
                                      Icon(Icons.check, size: 17, color: cyan),
                                  ],
                                ),
                              ),
                            );
                          }).toList();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: inputBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: borderColor.withValues(alpha: 0.7),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selectedSystem.dropdownLabel,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: primaryText,
                                  ),
                                ),
                              ),
                              Icon(
                                _isMenuOpen
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                size: 20,
                                color: mutedText,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // INPUT VALUE CARD
              _buildCard(
                color: cardColor,
                borderColor: tealBadgeText.withValues(alpha: 0.45),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedSystem.shortTitle,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: ShapeDecoration(
                            color: tealBadgeBg,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            selectedSystem.badgeLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tealBadgeText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                      decoration: BoxDecoration(
                        color: inputBg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: inputController,
                              keyboardType: _keyboardForSystem(selectedSystem),
                              textCapitalization: TextCapitalization.characters,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                              ),
                              decoration: InputDecoration(
                                hintText: _hintForSystem(selectedSystem),
                                hintStyle: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w500,
                                  color: mutedText.withValues(alpha: 0.65),
                                ),
                                border: InputBorder.none,
                              ),
                              onChanged: (_) {
                                if (_result != null || _errorMessage != null) {
                                  setState(() {
                                    _result = null;
                                    _errorMessage = null;
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: cardColor,
                            shape: StadiumBorder(
                              side: BorderSide(color: borderColor, width: 1),
                            ),
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: _pasteFromClipboard,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.content_paste_rounded,
                                      size: 15,
                                      color: primaryText,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Paste',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: primaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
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
                                  onTap: _onCalculatePressed,
                                  child: const Center(
                                    child: Text(
                                      'Calculate',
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

              if (_result != null) ...[
                const SizedBox(height: 18),
                Text(
                  'Conversion Results',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 10),
                for (int i = 0; i < outputSystems.length; i++) ...[
                  Builder(
                    builder: (context) {
                      final NumberSystem sys = outputSystems[i];
                      final String val = _result!.values[sys] ?? '—';
                      return _buildCard(
                        color: cardColor,
                        borderColor: borderColor,
                        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          sys.shortTitle,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: primaryText,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          sys.subtitle,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: mutedText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  SelectableText(
                                    val,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: cyan,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Material(
                              color: inputBg,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _copyValue(sys.shortTitle, val),
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    Icons.content_copy_rounded,
                                    size: 18,
                                    color: primaryText,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  if (i < outputSystems.length - 1) const SizedBox(height: 10),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
