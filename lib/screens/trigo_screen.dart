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
  final TextEditingController hypController = TextEditingController();
  final TextEditingController triAngleController = TextEditingController();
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
    hypController.dispose();
    triAngleController.dispose();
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

  Widget _buildAnglePill({
    required String label,
    required bool isActive,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final Color bgColor = isActive
        ? (isDark ? const Color(0xFF2A1F52) : const Color(0xFFEDE9FE))
        : (isDark ? const Color(0xFF152441) : Colors.white);
    final Color borderColor = isActive
        ? (isDark ? const Color(0xFF7C3AED) : const Color(0xFF8B5CF6))
        : (isDark ? const Color(0xFF23375C) : const Color(0xFFDCE5F2));
    final Color textColor = isActive
        ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9))
        : (isDark ? const Color(0xFF8EA0BE) : const Color(0xFF64748B));

    return Material(
      color: bgColor,
      shape: StadiumBorder(
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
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

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required Color fillColor,
    required Color textColor,
    required Color hintColor,
    ValueChanged<String>? onChanged,
    double fontSize = 20,
    bool bold = true,
    bool enabled = true,
  }) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: enabled ? 1.0 : 0.45,
      child: Container(
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: enabled
                ? Colors.transparent
                : hintColor.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: TextField(
          controller: controller,
          enabled: enabled,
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
      ),
    );
  }

  Widget _buildSegmentTab({
    required String label,
    required int index,
    required bool isDark,
    required Color mutedText,
    bool isDegRadSwap = false,
  }) {
    final bool isActive = selectedTab == index;
    final Color activeBg =
        isDark ? const Color(0xFF172B4E) : const Color(0xFFE0F2FE);
    final Color activeText =
        isDark ? const Color(0xFF22D3EE) : const Color(0xFF0284C7);
    final Color contentColor = isActive ? activeText : mutedText;
    final TextStyle textStyle = TextStyle(
      fontSize: 13,
      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
      color: contentColor,
    );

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
            child: isDegRadSwap
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Deg', style: textStyle),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Icon(
                            Icons.swap_horiz_rounded,
                            size: 16,
                            color: contentColor,
                          ),
                        ),
                        Text('Rad', style: textStyle),
                      ],
                    ),
                  )
                : Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle,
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
                children: [
                  Text(
                    'Angle / Value',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: mutedText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildAnglePill(
                        label: 'RAD',
                        isActive: !isDegrees,
                        isDark: isDark,
                        onTap: () {
                          if (!isDegrees) return;
                          setState(() => isDegrees = false);
                        },
                      ),
                      const SizedBox(width: 6),
                      _buildAnglePill(
                        label: 'DEG',
                        isActive: isDegrees,
                        isDark: isDark,
                        onTap: () {
                          if (isDegrees) return;
                          setState(() => isDegrees = true);
                        },
                      ),
                    ],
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
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        setState(() => angleController.clear());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: clearBtnBg,
                        foregroundColor: clearBtnText,
                        elevation: 3,
                        shadowColor: Colors.black.withValues(alpha: 0.35),
                        padding: EdgeInsets.zero,
                        shape: CircleBorder(
                          side: BorderSide(color: clearBtnBorder, width: 1.5),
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
      ],
    );
  }

  Widget _buildTriangleTab({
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
    final String oppRaw = oppController.text.trim();
    final String adjRaw = adjController.text.trim();
    final String hypRaw = hypController.text.trim();
    final String angRaw = triAngleController.text.trim();

    final double? oppIn = oppRaw.isEmpty ? null : double.tryParse(oppRaw);
    final double? adjIn = adjRaw.isEmpty ? null : double.tryParse(adjRaw);
    final double? hypIn = hypRaw.isEmpty ? null : double.tryParse(hypRaw);
    final double? angIn = angRaw.isEmpty ? null : double.tryParse(angRaw);

    final int filledCount = [
      oppRaw.isNotEmpty,
      adjRaw.isNotEmpty,
      hypRaw.isNotEmpty,
      angRaw.isNotEmpty,
    ].where((filled) => filled).length;

    double? a;
    double? b;
    double? c;
    double? thetaRad;
    String? message;
    bool isError = false;

    final double maxAngle = isDegrees ? 90.0 : pi / 2;

    if (filledCount < 2) {
      message = 'Enter any 2 values to solve the other 2.';
    } else if (filledCount > 2) {
      message = 'Please enter only 2 values (tap AC to clear).';
      isError = true;
    } else if ((oppRaw.isNotEmpty && oppIn == null) ||
        (adjRaw.isNotEmpty && adjIn == null) ||
        (hypRaw.isNotEmpty && hypIn == null) ||
        (angRaw.isNotEmpty && angIn == null)) {
      message = 'Please enter valid numbers.';
      isError = true;
    } else if ((oppIn != null && oppIn <= 0) ||
        (adjIn != null && adjIn <= 0) ||
        (hypIn != null && hypIn <= 0)) {
      message = 'Side lengths must be greater than 0.';
      isError = true;
    } else if (angIn != null && (angIn <= 0 || angIn >= maxAngle)) {
      message = isDegrees
          ? 'Angle θ must be between 0° and 90°.'
          : 'Angle θ must be between 0 and π/2 rad.';
      isError = true;
    } else if (oppIn != null && adjIn != null) {
      a = oppIn;
      b = adjIn;
      c = sqrt(a * a + b * b);
      thetaRad = atan2(a, b);
    } else if (oppIn != null && hypIn != null) {
      if (hypIn <= oppIn) {
        message = 'Hypotenuse (c) must be greater than Opposite (a).';
        isError = true;
      } else {
        a = oppIn;
        c = hypIn;
        b = sqrt(c * c - a * a);
        thetaRad = asin(a / c);
      }
    } else if (adjIn != null && hypIn != null) {
      if (hypIn <= adjIn) {
        message = 'Hypotenuse (c) must be greater than Adjacent (b).';
        isError = true;
      } else {
        b = adjIn;
        c = hypIn;
        a = sqrt(c * c - b * b);
        thetaRad = acos(b / c);
      }
    } else if (oppIn != null && angIn != null) {
      a = oppIn;
      thetaRad = isDegrees ? angIn * pi / 180 : angIn;
      b = a / tan(thetaRad);
      c = a / sin(thetaRad);
    } else if (adjIn != null && angIn != null) {
      b = adjIn;
      thetaRad = isDegrees ? angIn * pi / 180 : angIn;
      a = b * tan(thetaRad);
      c = b / cos(thetaRad);
    } else if (hypIn != null && angIn != null) {
      c = hypIn;
      thetaRad = isDegrees ? angIn * pi / 180 : angIn;
      a = c * sin(thetaRad);
      b = c * cos(thetaRad);
    }

    final String aText = a != null ? _formatFixed(a, 2) : '—';
    final String bText = b != null ? _formatFixed(b, 2) : '—';
    final String cText = c != null ? _formatFixed(c, 2) : '—';
    final String thetaText = thetaRad != null
        ? (isDegrees
            ? '${_formatFixed(thetaRad * 180 / pi, 2)}°'
            : '${_formatFixed(thetaRad, 4)} rad')
        : '—';

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final bool lockEmptyFields = filledCount >= 2;

    Widget buildField(
      String label,
      TextEditingController controller,
      String hint,
    ) {
      final bool isEnabled =
          controller.text.trim().isNotEmpty || !lockEmptyFields;
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isEnabled ? mutedText : mutedText.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 8),
            _buildInputField(
              controller: controller,
              hint: isEnabled ? hint : '',
              fillColor: inputBg,
              textColor: primaryText,
              hintColor: mutedText,
              enabled: isEnabled,
            ),
          ],
        ),
      );
    }

    Widget buildResultItem(String label, String value, Color valueColor) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: mutedText,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: valueColor,
                ),
              ),
            ),
          ],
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
                children: [
                  Text(
                    'Any 2 values',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: mutedText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _buildAnglePill(
                    label: 'RAD',
                    isActive: !isDegrees,
                    isDark: isDark,
                    onTap: () {
                      if (!isDegrees) return;
                      setState(() => isDegrees = false);
                    },
                  ),
                  const SizedBox(width: 6),
                  _buildAnglePill(
                    label: 'DEG',
                    isActive: isDegrees,
                    isDark: isDark,
                    onTap: () {
                      if (isDegrees) return;
                      setState(() => isDegrees = true);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  buildField('Opposite (a)', oppController, '3'),
                  const SizedBox(width: 12),
                  buildField('Adjacent (b)', adjController, '4'),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  buildField('Hypotenuse (c)', hypController, '5'),
                  const SizedBox(width: 12),
                  buildField(
                    isDegrees ? 'Angle θ (°)' : 'Angle θ (rad)',
                    triAngleController,
                    isDegrees ? '36.87' : '0.6435',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() {
                      oppController.clear();
                      adjController.clear();
                      hypController.clear();
                      triAngleController.clear();
                    });
                  },
                  label: const Text(
                    'AC',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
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
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildCard(
          color: cardColor,
          borderColor: borderColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message != null) ...[
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isError ? clearBtnText : mutedText,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  buildResultItem('Opposite (a)', aText, cyan),
                  const SizedBox(width: 12),
                  buildResultItem('Adjacent (b)', bText, mint),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  buildResultItem('Hypotenuse (c)', cText, violet),
                  const SizedBox(width: 12),
                  buildResultItem('Angle θ', thetaText, primaryText),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildCard(
          color: cardColor,
          borderColor: borderColor,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              SizedBox(
                width: 136,
                height: 86,
                child: CustomPaint(
                  painter: _RightTrianglePainter(
                    lineColor: cyan,
                    accentColor: mint,
                    hypLabelColor: violet,
                    labelColor: mutedText,
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Formula',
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
                        'sin(θ) = a / c',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: primaryText,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'a² + b² = c²',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: mutedText,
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
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color inputBg,
    required Color primaryText,
    required Color mutedText,
    required Color cyan,
  }) {
    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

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
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                setState(() {
                  degController.clear();
                  radController.clear();
                });
              },
              label: const Text(
                'AC',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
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
                      label: 'Deg Rad',
                      index: 2,
                      isDark: isDark,
                      mutedText: mutedText,
                      isDegRadSwap: true,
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
              else
                _buildConverterTab(
                  isDark: isDark,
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

class _RightTrianglePainter extends CustomPainter {
  final Color lineColor;
  final Color accentColor;
  final Color hypLabelColor;
  final Color labelColor;

  _RightTrianglePainter({
    required this.lineColor,
    required this.accentColor,
    required this.hypLabelColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset topLeft = Offset(18, 10);
    final Offset bottomLeft = Offset(18, size.height - 20);
    final Offset bottomRight = Offset(size.width - 10, size.height - 20);

    final Path path = Path()
      ..moveTo(topLeft.dx, topLeft.dy)
      ..lineTo(bottomLeft.dx, bottomLeft.dy)
      ..lineTo(bottomRight.dx, bottomRight.dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()..color = lineColor.withValues(alpha: 0.08),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );

    // Right-angle square marker
    const double sq = 12;
    final Path rightAngle = Path()
      ..moveTo(bottomLeft.dx, bottomLeft.dy - sq)
      ..lineTo(bottomLeft.dx + sq, bottomLeft.dy - sq)
      ..lineTo(bottomLeft.dx + sq, bottomLeft.dy);

    canvas.drawPath(
      rightAngle,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    void drawLabel(String text, Offset pos, Color color, {bool bold = false}) {
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
    }

    drawLabel(
      'a',
      Offset(topLeft.dx - 11, (topLeft.dy + bottomLeft.dy) / 2),
      labelColor,
    );
    drawLabel(
      'b',
      Offset((bottomLeft.dx + bottomRight.dx) / 2, bottomLeft.dy + 12),
      labelColor,
    );
    drawLabel(
      'c',
      Offset((topLeft.dx + bottomRight.dx) / 2 + 6,
          (topLeft.dy + bottomRight.dy) / 2 - 11),
      hypLabelColor,
      bold: true,
    );
    drawLabel(
      'θ',
      Offset(bottomRight.dx - 24, bottomRight.dy - 9),
      accentColor,
      bold: true,
    );
  }

  @override
  bool shouldRepaint(covariant _RightTrianglePainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.hypLabelColor != hypLabelColor ||
        oldDelegate.labelColor != labelColor;
  }
}
