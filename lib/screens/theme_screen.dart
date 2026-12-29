import 'package:flutter/material.dart';

import '../widgets/bottom_banner_ad.dart';

class ThemeScreen extends StatefulWidget {
  final ThemeMode initialMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  const ThemeScreen({
    super.key,
    required this.initialMode,
    required this.onThemeModeChanged,
  });

  @override
  State<ThemeScreen> createState() => _ThemeScreenState();
}

class _ThemeScreenState extends State<ThemeScreen> {
  late ThemeMode selectedMode;

  @override
  void initState() {
    super.initState();
    selectedMode = widget.initialMode;
  }

  void _selectMode(ThemeMode mode) {
    setState(() {
      selectedMode = mode;
    });
    widget.onThemeModeChanged(mode);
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
    final Color activeBg =
        isDark ? const Color(0xFF132645) : const Color(0xFFE0F2FE);
    final Color activeColor =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0284C7);

    final List<({
      ThemeMode mode,
      String title,
      String subtitle,
      IconData icon,
    })> options = const [
      (
        mode: ThemeMode.system,
        title: 'System default',
        subtitle: 'Match your device theme setting',
        icon: Icons.brightness_auto_outlined,
      ),
      (
        mode: ThemeMode.dark,
        title: 'Dark',
        subtitle: 'Deep navy dark appearance',
        icon: Icons.dark_mode_outlined,
      ),
      (
        mode: ThemeMode.light,
        title: 'Light',
        subtitle: 'Clean bright appearance',
        icon: Icons.wb_sunny_outlined,
      ),
    ];

    return Scaffold(
      backgroundColor: bgColor,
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
                    child: Text(
                      'Theme',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryText,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (int i = 0; i < options.length; i++) ...[
                      Material(
                        color: selectedMode == options[i].mode
                            ? activeBg
                            : Colors.transparent,
                        child: InkWell(
                          onTap: () => _selectMode(options[i].mode),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: selectedMode == options[i].mode
                                        ? activeColor.withValues(alpha: 0.16)
                                        : (isDark
                                            ? const Color(0xFF162646)
                                            : const Color(0xFFF1F5F9)),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    options[i].icon,
                                    size: 19,
                                    color: selectedMode == options[i].mode
                                        ? activeColor
                                        : mutedText,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        options[i].title,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                          color: selectedMode == options[i].mode
                                              ? activeColor
                                              : primaryText,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        options[i].subtitle,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: mutedText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (selectedMode == options[i].mode)
                                  Icon(
                                    Icons.check_rounded,
                                    size: 20,
                                    color: activeColor,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (i < options.length - 1)
                        Padding(
                          padding: const EdgeInsets.only(left: 68, right: 16),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: borderColor.withValues(alpha: 0.65),
                          ),
                        ),
                    ],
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
