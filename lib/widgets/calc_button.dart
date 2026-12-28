import 'package:flutter/material.dart';

class CalcButton extends StatefulWidget {
  final String? text;
  final IconData? icon;
  final VoidCallback onTap;
  final Color? color;
  final Gradient? gradient;
  final Color borderColor;
  final Color textColor;
  final double fontSize;
  final double iconSize;
  final double borderRadius;

  const CalcButton({
    super.key,
    this.text,
    this.icon,
    required this.onTap,
    this.color,
    this.gradient,
    this.borderColor = Colors.transparent,
    this.textColor = Colors.white,
    this.fontSize = 24,
    this.iconSize = 24,
    this.borderRadius = 28,
  }) : assert(text != null || icon != null, 'Provide either text or icon.');

  @override
  State<CalcButton> createState() => _CalcButtonState();
}

class _CalcButtonState extends State<CalcButton> {
  bool isPressed = false;

  @override
  Widget build(BuildContext context) {
    final double scale = isPressed ? 0.94 : 1.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => isPressed = true),
      onTapUp: (_) {
        setState(() => isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        transformAlignment: Alignment.center,
        transform: Matrix4.diagonal3Values(scale, scale, 1.0),
        decoration: BoxDecoration(
          color: widget.gradient == null ? widget.color : null,
          gradient: widget.gradient,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: widget.borderColor,
            width: 1,
          ),
          boxShadow: isPressed
              ? const []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 90),
          opacity: isPressed ? 0.8 : 1.0,
          child: Center(
            child: widget.icon != null
                ? Icon(
                    widget.icon,
                    color: widget.textColor,
                    size: widget.iconSize,
                  )
                : Text(
                    widget.text!,
                    style: TextStyle(
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w600,
                      color: widget.textColor,
                      height: 1.0,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
