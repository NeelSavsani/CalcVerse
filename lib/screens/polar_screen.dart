import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/history_item.dart';
import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';

class PolarScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const PolarScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<PolarScreen> createState() => _PolarScreenState();
}

class _PolarScreenState extends State<PolarScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController firstController = TextEditingController();
  final TextEditingController secondController = TextEditingController();

  bool isRecToPolar = true;
  bool isDegrees = true;
  bool _didRestoreHistory = false;

  // Calculated state
  double? _x;
  double? _y;
  double? _r;
  double? _thetaRad;
  String? _errorMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didRestoreHistory) {
      return;
    }
    _didRestoreHistory = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is HistoryItem && args.mode == HistoryMode.polar) {
      final Map<String, dynamic> inputs = args.inputs;
      isRecToPolar = (inputs['recToPolar'] as bool?) ?? true;
      isDegrees = (inputs['isDegrees'] as bool?) ?? args.isDegrees;
      firstController.text = inputs['first'] as String? ?? '';
      secondController.text = inputs['second'] as String? ?? '';
      _executeCalculation(saveToHistory: false);
    }
  }

  @override
  void dispose() {
    firstController.dispose();
    secondController.dispose();
    super.dispose();
  }

  String _fmt(double value, {int decimals = 4}) {
    if (!value.isFinite) {
      return 'Undefined';
    }
    final double cleaned = value.abs() < 1e-9 ? 0.0 : value;
    if (cleaned == 0) {
      return '0';
    }
    if ((cleaned - cleaned.roundToDouble()).abs() < 1e-8 &&
        cleaned.abs() < 1e12) {
      return cleaned.round().toString();
    }
    return cleaned
        .toStringAsFixed(decimals)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  String _quadrantLabel(double x, double y) {
    final double cx = x.abs() < 1e-9 ? 0.0 : x;
    final double cy = y.abs() < 1e-9 ? 0.0 : y;
    if (cx == 0 && cy == 0) return 'Origin';
    if (cy == 0) return cx > 0 ? '+X Axis' : '−X Axis';
    if (cx == 0) return cy > 0 ? '+Y Axis' : '−Y Axis';
    if (cx > 0 && cy > 0) return 'Quadrant I';
    if (cx < 0 && cy > 0) return 'Quadrant II';
    if (cx < 0 && cy < 0) return 'Quadrant III';
    return 'Quadrant IV';
  }

  String _formatComplex(double x, double y) {
    final double cx = x.abs() < 1e-9 ? 0.0 : x;
    final double cy = y.abs() < 1e-9 ? 0.0 : y;
    if (cy == 0) return _fmt(cx);
    if (cx == 0) {
      return cy < 0 ? '-${_fmt(cy.abs())}i' : '${_fmt(cy)}i';
    }
    final String sign = cy < 0 ? ' − ' : ' + ';
    return '${_fmt(cx)}$sign${_fmt(cy.abs())}i';
  }

  String _formatAngle(double rad) {
    return isDegrees ? '${_fmt(rad * 180 / pi)}°' : '${_fmt(rad)} rad';
  }

  void _clearResult() {
    _x = null;
    _y = null;
    _r = null;
    _thetaRad = null;
    _errorMessage = null;
  }

  void _clearAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      firstController.clear();
      secondController.clear();
      _clearResult();
    });
  }

  void _executeCalculation({bool saveToHistory = true}) {
    final String raw1 = firstController.text.trim();
    final String raw2 = secondController.text.trim();
    final double? v1 = double.tryParse(raw1);
    final double? v2 = double.tryParse(raw2);

    if (v1 == null || v2 == null || !v1.isFinite || !v2.isFinite) {
      _clearResult();
      _errorMessage = 'Please enter valid numbers in both fields.';
      return;
    }

    if (isRecToPolar) {
      _x = v1;
      _y = v2;
      _r = sqrt(v1 * v1 + v2 * v2);
      _thetaRad = atan2(v2, v1);
      _errorMessage = null;
    } else {
      if (v1 < 0) {
        _clearResult();
        _errorMessage = 'Radius (r) must be 0 or greater.';
        return;
      }
      final double rad = isDegrees ? v2 * pi / 180 : v2;
      _r = v1;
      _thetaRad = rad;
      _x = v1 * cos(rad);
      _y = v1 * sin(rad);
      _errorMessage = null;
    }

    if (saveToHistory) {
      final String angleStr = _formatAngle(_thetaRad!);
      final String expr = isRecToPolar
          ? 'Rec → Polar • ($raw1, $raw2)'
          : 'Polar → Rec • ($raw1 ∠ $raw2${isDegrees ? '°' : ' rad'})';
      final String res = isRecToPolar
          ? '${_fmt(_r!)} ∠ $angleStr'
          : _formatComplex(_x!, _y!);

      HistoryStore.instance.add(
        HistoryItem(
          mode: HistoryMode.polar,
          expression: expr,
          displayExpression: expr,
          result: res,
          displayResult: res,
          isDegrees: isDegrees,
          timestamp: DateTime.now(),
          inputs: {
            'recToPolar': isRecToPolar,
            'isDegrees': isDegrees,
            'first': raw1,
            'second': raw2,
          },
        ),
      );
    }
  }

  void _onCalculatePressed() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _executeCalculation(saveToHistory: true);
    });
  }

  Future<void> _copyResult(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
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
          content: Text('Copied $text'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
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

  Widget _buildModeTab({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    required bool isDark,
    required Color primaryText,
    required Color mutedText,
    required Color tealBorder,
    required Color tealBg,
    required Color tealText,
    required Color inputBg,
  }) {
    return Expanded(
      child: Material(
        color: isActive ? tealBg : inputBg,
        shape: StadiumBorder(
          side: BorderSide(
            color: isActive ? tealBorder : Colors.transparent,
            width: 1.2,
          ),
        ),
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
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive ? tealText : primaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required Color fillColor,
    required Color textColor,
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
          Container(
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(
                  color: mutedText.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
              ),
              onChanged: (_) {
                if (_x != null || _errorMessage != null) {
                  setState(_clearResult);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultTile({
    required String label,
    required String value,
    required Color bgColor,
    required Color mutedText,
    required Color valueColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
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
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: valueColor,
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

    final Color tealBg =
        isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1);
    final Color tealBorder =
        isDark ? const Color(0xFF22D3EE) : const Color(0xFF0D9488);
    final Color tealText =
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

    final bool hasResult =
        _x != null && _y != null && _r != null && _thetaRad != null;

    final String summaryText = hasResult
        ? (isRecToPolar
            ? '${_fmt(_r!)} ∠ ${_formatAngle(_thetaRad!)}'
            : _formatComplex(_x!, _y!))
        : '';

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.polarRoute,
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
                      'Rec to Polar',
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

              // MODE & ANGLE UNIT CARD
              _buildCard(
                color: cardColor,
                borderColor: borderColor,
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _buildModeTab(
                          label: 'Rec → Polar',
                          isActive: isRecToPolar,
                          isDark: isDark,
                          primaryText: primaryText,
                          mutedText: mutedText,
                          tealBorder: tealBorder,
                          tealBg: tealBg,
                          tealText: tealText,
                          inputBg: inputBg,
                          onTap: () {
                            if (isRecToPolar) return;
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() {
                              isRecToPolar = true;
                              _clearResult();
                            });
                          },
                        ),
                        const SizedBox(width: 10),
                        _buildModeTab(
                          label: 'Polar → Rec',
                          isActive: !isRecToPolar,
                          isDark: isDark,
                          primaryText: primaryText,
                          mutedText: mutedText,
                          tealBorder: tealBorder,
                          tealBg: tealBg,
                          tealText: tealText,
                          inputBg: inputBg,
                          onTap: () {
                            if (!isRecToPolar) return;
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() {
                              isRecToPolar = false;
                              _clearResult();
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          'Angle Unit',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: mutedText,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: inputBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Material(
                                color: isDegrees ? tealBg : Colors.transparent,
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: isDegrees
                                        ? tealBorder
                                        : Colors.transparent,
                                    width: 1,
                                  ),
                                ),
                                child: InkWell(
                                  customBorder: const StadiumBorder(),
                                  onTap: () {
                                    if (isDegrees) return;
                                    setState(() {
                                      isDegrees = true;
                                      if (!isRecToPolar) _clearResult();
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    child: Text(
                                      'DEG (°)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isDegrees ? tealText : mutedText,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Material(
                                color: !isDegrees ? tealBg : Colors.transparent,
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: !isDegrees
                                        ? tealBorder
                                        : Colors.transparent,
                                    width: 1,
                                  ),
                                ),
                                child: InkWell(
                                  customBorder: const StadiumBorder(),
                                  onTap: () {
                                    if (!isDegrees) return;
                                    setState(() {
                                      isDegrees = false;
                                      if (!isRecToPolar) _clearResult();
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    child: Text(
                                      'RAD',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            !isDegrees ? tealText : mutedText,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // INPUT COORDINATES CARD (no (x, y) badge)
              _buildCard(
                color: cardColor,
                borderColor: tealText.withValues(alpha: 0.45),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isRecToPolar
                          ? 'Rectangular Coordinates'
                          : 'Polar Coordinates',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _buildInputField(
                          label: isRecToPolar ? 'x (Real)' : 'Radius (r)',
                          controller: firstController,
                          hint: isRecToPolar ? '3' : '5',
                          fillColor: inputBg,
                          textColor: primaryText,
                          mutedText: mutedText,
                        ),
                        const SizedBox(width: 12),
                        _buildInputField(
                          label: isRecToPolar
                              ? 'y (Imaginary)'
                              : isDegrees
                                  ? 'Angle (θ°)'
                                  : 'Angle (θ rad)',
                          controller: secondController,
                          hint: isRecToPolar
                              ? '4'
                              : isDegrees
                                  ? '53.13'
                                  : '0.9273',
                          fillColor: inputBg,
                          textColor: primaryText,
                          mutedText: mutedText,
                        ),
                      ],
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

              if (hasResult) ...[
                const SizedBox(height: 14),

                // RESULT CARD
                _buildCard(
                  color: cardColor,
                  borderColor: borderColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isRecToPolar
                                  ? 'Polar Coordinates'
                                  : 'Rectangular Coordinates',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: inputBg,
                            shape: StadiumBorder(
                              side: BorderSide(color: borderColor, width: 1),
                            ),
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: () => _copyResult(summaryText),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.content_copy_rounded,
                                      size: 14,
                                      color: primaryText,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Copy',
                                      style: TextStyle(
                                        fontSize: 12,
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
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _buildResultTile(
                            label: isRecToPolar ? 'Radius (r)' : 'x (Real)',
                            value: isRecToPolar ? _fmt(_r!) : _fmt(_x!),
                            bgColor: inputBg,
                            mutedText: mutedText,
                            valueColor: cyan,
                          ),
                          const SizedBox(width: 12),
                          _buildResultTile(
                            label: isRecToPolar
                                ? 'Angle (θ)'
                                : 'y (Imaginary)',
                            value: isRecToPolar
                                ? _formatAngle(_thetaRad!)
                                : _fmt(_y!),
                            bgColor: inputBg,
                            mutedText: mutedText,
                            valueColor: mint,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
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
                              _quadrantLabel(_x!, _y!),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: mutedText,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                summaryText,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: primaryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // COORDINATE PLANE CARD
                _buildCard(
                  color: cardColor,
                  borderColor: borderColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Coordinate Plane',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: primaryText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '(${_fmt(_x!, decimals: 2)}, ${_fmt(_y!, decimals: 2)})',
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: mutedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 190,
                        decoration: BoxDecoration(
                          color: inputBg.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: CustomPaint(
                          painter: _CoordinatePlanePainter(
                            x: _x!,
                            y: _y!,
                            axisColor: mutedText.withValues(alpha: 0.3),
                            labelColor: mutedText,
                            vectorColor: cyan,
                            angleColor: violet,
                          ),
                        ),
                      ),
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

class _CoordinatePlanePainter extends CustomPainter {
  final double x;
  final double y;
  final Color axisColor;
  final Color labelColor;
  final Color vectorColor;
  final Color angleColor;

  _CoordinatePlanePainter({
    required this.x,
    required this.y,
    required this.axisColor,
    required this.labelColor,
    required this.vectorColor,
    required this.angleColor,
  });

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const double dash = 4;
    const double gap = 3;
    final double dist = (p2 - p1).distance;
    if (dist == 0) return;
    final Offset dir = (p2 - p1) / dist;
    double curr = 0;
    while (curr < dist) {
      final double end = min(curr + dash, dist);
      canvas.drawLine(p1 + dir * curr, p1 + dir * end, paint);
      curr += dash + gap;
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, Color color) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = min(size.width, size.height) * 0.34;

    final Paint axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.2;

    // Reference circle
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = axisColor.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // X and Y axes
    canvas.drawLine(
      Offset(center.dx - radius - 22, center.dy),
      Offset(center.dx + radius + 22, center.dy),
      axisPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius - 18),
      Offset(center.dx, center.dy + radius + 18),
      axisPaint,
    );

    _drawLabel(
      canvas,
      'x',
      Offset(center.dx + radius + 30, center.dy),
      labelColor,
    );
    _drawLabel(
      canvas,
      'y',
      Offset(center.dx, center.dy - radius - 24),
      labelColor,
    );

    final double mag = sqrt(x * x + y * y);
    if (mag < 1e-9) {
      canvas.drawCircle(center, 5, Paint()..color = vectorColor);
      return;
    }

    final double nx = x / mag;
    final double ny = y / mag;
    final Offset point = Offset(
      center.dx + nx * radius,
      center.dy - ny * radius,
    );

    // Projection dashed lines
    final Paint dashPaint = Paint()
      ..color = vectorColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.3;
    _drawDashedLine(canvas, point, Offset(point.dx, center.dy), dashPaint);
    _drawDashedLine(canvas, point, Offset(center.dx, point.dy), dashPaint);

    // Angle arc
    double theta = atan2(y, x);
    if (theta < 0) theta += 2 * pi;
    final Rect arcRect = Rect.fromCircle(center: center, radius: 22);
    canvas.drawArc(
      arcRect,
      0,
      -theta,
      false,
      Paint()
        ..color = angleColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Vector line + endpoint dot
    canvas.drawLine(
      center,
      point,
      Paint()
        ..color = vectorColor
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      point,
      7,
      Paint()..color = vectorColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(point, 4.5, Paint()..color = vectorColor);
  }

  @override
  bool shouldRepaint(covariant _CoordinatePlanePainter oldDelegate) {
    return oldDelegate.x != x ||
        oldDelegate.y != y ||
        oldDelegate.axisColor != axisColor ||
        oldDelegate.vectorColor != vectorColor ||
        oldDelegate.angleColor != angleColor;
  }
}
