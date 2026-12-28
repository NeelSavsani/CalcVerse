import 'dart:math';

import 'package:flutter/material.dart';

import '../widgets/app_drawer.dart';

class TrigoScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const TrigoScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<TrigoScreen> createState() => _TrigoScreenState();
}

class _TrigoScreenState extends State<TrigoScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  final TextEditingController angleController = TextEditingController();
  final TextEditingController oppController = TextEditingController();
  final TextEditingController adjController = TextEditingController();
  final TextEditingController degController = TextEditingController();
  final TextEditingController radController = TextEditingController();

  int selectedTab = 0; // 0: Functions, 1: Triangle, 2: Deg <-> Rad
  bool isDegrees = true;
  bool _isUpdatingConverter = false;

  @override
  void dispose() {
    angleController.dispose();
    oppController.dispose();
    adjController.dispose();
    degController.dispose();
    radController.dispose();
    super.dispose();
  }

  String _formatFixed(double value, int decimals) {
    if (value.isNaN || value.isInfinite) {
      return 'Undefined';
    }
    final double normalized = value.abs() < 1e-12 ? 0.0 : value;
    return normalized.toStringAsFixed(decimals);
  }

  void _onDegChanged(String text) {
    if (_isUpdatingConverter) {
      return;
    }
    _isUpdatingConverter = true;
    final double? deg = double.tryParse(text.trim());
    if (deg == null) {
      radController.text = '';
    } else {
      final double rad = deg * pi / 180;
      radController.text = _formatFixed(rad, 4);
    }
    _isUpdatingConverter = false;
    setState(() {});
  }

  void _onRadChanged(String text) {
    if (_isUpdatingConverter) {
      return;
    }
    _isUpdatingConverter = true;
    final double? rad = double.tryParse(text.trim());
    if (rad == null) {
      degController.text = '';
    } else {
      final double deg = rad * 180 / pi;
      degController.text = _formatFixed(deg, 4);
    }
    _isUpdatingConverter = false;
    setState(() {});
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
    required TextEditingController controller,
    required String hint,
    required Color fillColor,
    required Color textColor,
    required Color hintColor,
    ValueChanged<String>? onChanged,
    double fontSize = 20,
    bool bold = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          color: textColor,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: hintColor,
            fontWeight: FontWeight.w500,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        onChanged: onChanged ?? (_) => setState(() {}),
      ),
    );
  }

  Widget _buildSegmentTab({
    required String label,
    required int index,
    required bool isDark,
    required Color mutedText,
  }) {
    final bool isActive = selectedTab == index;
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
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => selectedTab = index);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? activeText : mutedText,
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _sinh(double x) => (exp(x) - exp(-x)) / 2;
  double _cosh(double x) => (exp(x) + exp(-x)) / 2;
  double _tanh(double x) {
    if (x > 20) return 1.0;
    if (x < -20) return -1.0;
    return _sinh(x) / _cosh(x);
  }

  Widget _buildFunctionsTab({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
    required Color cyan,
    required Color mint,
    required Color violet,
  }) {
    final double? inputValue = double.tryParse(angleController.text.trim());

    String sinText = '—';
    String cosText = '—';
    String tanText = '—';
    String sinhText = '—';
    String coshText = '—';
    String tanhText = '—';
    String asinText = '—';
    String acosText = '—';
    String atanText = '—';

    if (inputValue != null) {
      final double rad = isDegrees ? inputValue * pi / 180 : inputValue;
      final double sinVal = sin(rad);
      final double cosVal = cos(rad);

      sinText = _formatFixed(sinVal, 4);
      cosText = _formatFixed(cosVal, 4);
      tanText = cosVal.abs() < 1e-12
          ? 'Undefined'
          : _formatFixed(sinVal / cosVal, 4);

      sinhText = _formatFixed(_sinh(rad), 4);
      coshText = _formatFixed(_cosh(rad), 4);
      tanhText = _formatFixed(_tanh(rad), 4);

      final double factor = isDegrees ? 180 / pi : 1.0;
      final String suffix = isDegrees ? '°' : '';

      if (inputValue < -1 || inputValue > 1) {
        asinText = 'Domain';
        acosText = 'Domain';
      } else {
        asinText = '${_formatFixed(asin(inputValue) * factor, 2)}$suffix';
        acosText = '${_formatFixed(acos(inputValue) * factor, 2)}$suffix';
      }
      atanText = '${_formatFixed(atan(inputValue) * factor, 2)}$suffix';
    }

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    const LinearGradient equalsGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Color(0xFF2EE6D6),
        Color(0xFF38BDF8),
        Color(0xFFA78BFA),
      ],
    );

    Widget buildResultTile(String label, String value, Color valueColor) {
      return Expanded(
        child: _buildCard(
          color: cardColor,
          borderColor: borderColor,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 18,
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

    return Column(
      children: [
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
                    'Angle / Value',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: mutedText,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => isDegrees = !isDegrees),
                    child: Text(
                      isDegrees ? 'DEG' : 'RAD',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: cyan,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildInputField(
                      controller: angleController,
                      hint: isDegrees ? 'e.g. 30' : 'e.g. 0.5236',
                      fillColor: inputBg,
                      textColor: primaryText,
                      hintColor: mutedText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: clearBtnBg,
                    shape: CircleBorder(
                      side: BorderSide(color: clearBtnBorder, width: 1),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        setState(() => angleController.clear());
                      },
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Text(
                            'AC',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: clearBtnText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    child: Ink(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        gradient: equalsGradient,
                        shape: BoxShape.circle,
                      ),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() {});
                        },
                        child: const Center(
                          child: Text(
                            '=',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0B1426),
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
        const SizedBox(height: 12),
        Row(
          children: [
            buildResultTile('sin(θ)', sinText, cyan),
            const SizedBox(width: 10),
            buildResultTile('cos(θ)', cosText, mint),
            const SizedBox(width: 10),
            buildResultTile('tan(θ)', tanText, violet),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            buildResultTile('sinh(x)', sinhText, cyan),
            const SizedBox(width: 10),
            buildResultTile('cosh(x)', coshText, mint),
            const SizedBox(width: 10),
            buildResultTile('tanh(x)', tanhText, violet),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            buildResultTile('sin⁻¹(x)', asinText, primaryText),
            const SizedBox(width: 10),
            buildResultTile('cos⁻¹(x)', acosText, primaryText),
            const SizedBox(width: 10),
            buildResultTile('tan⁻¹(x)', atanText, primaryText),
          ],
        ),
      ],
    );
  }

  Widget _buildTriangleTab({
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
    required Color cyan,
    required Color mint,
  }) {
    final double? opp = double.tryParse(oppController.text.trim());
    final double? adj = double.tryParse(adjController.text.trim());

    String hypText = '—';
    String angleText = '—';

    if (opp != null && adj != null && opp > 0 && adj > 0) {
      final double hyp = sqrt(opp * opp + adj * adj);
      final double angleRad = atan2(opp, adj);
      hypText = _formatFixed(hyp, 2);
      angleText = isDegrees
          ? '${_formatFixed(angleRad * 180 / pi, 2)}°'
          : '${_formatFixed(angleRad, 4)} rad';
    }

    return Column(
      children: [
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
                      'Opposite (a)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildInputField(
                      controller: oppController,
                      hint: '3',
                      fillColor: inputBg,
                      textColor: primaryText,
                      hintColor: mutedText,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Adjacent (b)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildInputField(
                      controller: adjController,
                      hint: '4',
                      fillColor: inputBg,
                      textColor: primaryText,
                      hintColor: mutedText,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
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
                      'Hypotenuse (c)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        hypText,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: cyan,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Angle θ',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        angleText,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: mint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConverterTab({
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
    required Color cyan,
  }) {
    return _buildCard(
      color: cardColor,
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Degrees (°)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 8),
          _buildInputField(
            controller: degController,
            hint: 'e.g. 180',
            fillColor: inputBg,
            textColor: primaryText,
            hintColor: mutedText,
            onChanged: _onDegChanged,
          ),
          const SizedBox(height: 16),
          Text(
            'Radians (rad)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: mutedText,
            ),
          ),
          const SizedBox(height: 8),
          _buildInputField(
            controller: radController,
            hint: 'e.g. 3.1416',
            fillColor: inputBg,
            textColor: cyan,
            hintColor: mutedText,
            onChanged: _onRadChanged,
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

    final Color degBadgeBg = isDegrees
        ? (isDark ? const Color(0xFF0C3B47) : const Color(0xFFCCFBF1))
        : (isDark ? const Color(0xFF2A1F52) : const Color(0xFFEDE9FE));
    final Color degBadgeText = isDegrees
        ? (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E))
        : (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9));

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.trigonometryRoute,
      ),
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
                      'Trigonometry',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                  ),
                  Material(
                    color: degBadgeBg,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => setState(() => isDegrees = !isDegrees),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        child: Text(
                          isDegrees ? 'DEG' : 'RAD',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: degBadgeText,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildCircleIconButton(
                    icon: isDark
                        ? Icons.wb_sunny_outlined
                        : Icons.dark_mode_outlined,
                    bgColor: headerBtnBg,
                    borderColor: borderColor,
                    iconColor: primaryText,
                    tooltip: 'Toggle theme',
                    onTap: widget.toggleTheme,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // SEGMENTED TABS
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: Row(
                  children: [
                    _buildSegmentTab(
                      label: 'Functions',
                      index: 0,
                      isDark: isDark,
                      mutedText: mutedText,
                    ),
                    _buildSegmentTab(
                      label: 'Triangle',
                      index: 1,
                      isDark: isDark,
                      mutedText: mutedText,
                    ),
                    _buildSegmentTab(
                      label: 'Deg ↔ Rad',
                      index: 2,
                      isDark: isDark,
                      mutedText: mutedText,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ACTIVE TAB CONTENT
              if (selectedTab == 0)
                _buildFunctionsTab(
                  isDark: isDark,
                  cardColor: cardColor,
                  borderColor: borderColor,
                  inputBg: inputBg,
                  primaryText: primaryText,
                  mutedText: mutedText,
                  cyan: cyan,
                  mint: mint,
                  violet: violet,
                )
              else if (selectedTab == 1)
                _buildTriangleTab(
                  cardColor: cardColor,
                  borderColor: borderColor,
                  inputBg: inputBg,
                  primaryText: primaryText,
                  mutedText: mutedText,
                  cyan: cyan,
                  mint: mint,
                )
              else
                _buildConverterTab(
                  cardColor: cardColor,
                  borderColor: borderColor,
                  inputBg: inputBg,
                  primaryText: primaryText,
                  mutedText: mutedText,
                  cyan: cyan,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
