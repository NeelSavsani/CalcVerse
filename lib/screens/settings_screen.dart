import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/history_store.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_banner_ad.dart';
import 'more_apps_screen.dart';
import 'theme_screen.dart';

class SettingsScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  String _appVersion = '—';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      if (!mounted) {
        return;
      }
      setState(() {
        _appVersion = info.buildNumber.isNotEmpty
            ? '${info.version} (${info.buildNumber})'
            : info.version;
      });
    } catch (_) {
      // Keep placeholder if platform package info is unavailable until rebuild.
    }
  }

  Future<void> _confirmClearHistory({
    required Color cardColor,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
    required Color clearBg,
    required Color clearBorder,
    required Color clearText,
  }) async {
    await HistoryStore.instance.load();
    if (!mounted) {
      return;
    }

    if (HistoryStore.instance.items.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('History is already empty'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    final bool? confirmed = await showDialog<bool>(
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
            'Clear History?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: primaryText,
            ),
          ),
          content: Text(
            'Do you want to delete all saved calculations?',
            style: TextStyle(
              fontSize: 14,
              color: mutedText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'No',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: mutedText,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: clearBg,
                foregroundColor: clearText,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: clearBorder, width: 1),
                ),
              ),
              child: const Text(
                'Yes',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await HistoryStore.instance.clear();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('History cleared'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  String _themeModeLabel(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'System default',
      ThemeMode.dark => 'Dark',
      ThemeMode.light => 'Light',
    };
  }

  Future<void> _launchExternal(Uri uri, String errorMessage) async {
    try {
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      }
    }
  }

  Future<void> _sendFeedback() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'neelsavsani7@gmail.com',
      query: 'subject=${Uri.encodeComponent('FeedBack regarding CalcVerse')}',
    );
    await _launchExternal(emailUri, 'Could not open email app');
  }

  Future<void> _openPrivacyPolicy() async {
    await _launchExternal(
      Uri.parse('https://neelsavsani.github.io/calcverse-privay-policy/'),
      'Could not open privacy policy link',
    );
  }

  Future<void> _shareApp() async {
    await SharePlus.instance.share(
      ShareParams(
        subject: 'CalcVerse',
        text:
            'Check out CalcVerse — an all-in-one calculator with Basic, Scientific, Trigonometry, Geometry, EMI, GST, and converters!',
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

  Widget _buildSettingsTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    String? trailingText,
    IconData trailingIcon = Icons.chevron_right_rounded,
    required Color primaryText,
    required Color mutedText,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: primaryText,
                  ),
                ),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: mutedText,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Icon(
                trailingIcon,
                size: trailingIcon == Icons.chevron_right_rounded ? 20 : 18,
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
    final Color headerBtnBg =
        isDark ? const Color(0xFF152441) : Colors.white;
    final Color primaryText =
        isDark ? Colors.white : const Color(0xFF0F172A);
    final Color mutedText =
        isDark ? const Color(0xFF8EA0BE) : const Color(0xFF64748B);

    final Color tealIcon =
        isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);
    final Color tealBg =
        isDark ? const Color(0xFF0D3E48) : const Color(0xFFCCFBF1);

    final Color blueIcon =
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
    final Color blueBg =
        isDark ? const Color(0xFF152C56) : const Color(0xFFDBEAFE);

    final Color purpleIcon =
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9);
    final Color purpleBg =
        isDark ? const Color(0xFF282050) : const Color(0xFFEDE9FE);

    final Color clearBtnBg =
        isDark ? const Color(0xFF3A1F2E) : const Color(0xFFFEE2E2);
    final Color clearBtnBorder =
        isDark ? const Color(0xFF562C42) : const Color(0xFFFECACA);
    final Color clearBtnText =
        isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final List<({
      String title,
      IconData icon,
      Color iconColor,
      Color iconBgColor,
      String? trailingText,
      IconData trailingIcon,
      VoidCallback onTap,
    })> items = [
      (
        title: 'Theme',
        icon: Icons.palette_outlined,
        iconColor: tealIcon,
        iconBgColor: tealBg,
        trailingText: _themeModeLabel(widget.themeMode),
        trailingIcon: Icons.chevron_right_rounded,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ThemeScreen(
                initialMode: widget.themeMode,
                onThemeModeChanged: widget.onThemeModeChanged,
              ),
            ),
          );
        },
      ),
      (
        title: 'Feedback',
        icon: Icons.feedback_outlined,
        iconColor: blueIcon,
        iconBgColor: blueBg,
        trailingText: null,
        trailingIcon: Icons.chevron_right_rounded,
        onTap: _sendFeedback,
      ),
      (
        title: 'Rate Us',
        icon: Icons.star_outline_rounded,
        iconColor: purpleIcon,
        iconBgColor: purpleBg,
        trailingText: null,
        trailingIcon: Icons.open_in_new_rounded,
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Feature coming soon'),
            ),
          );
        },
      ),
      (
        title: 'More Apps',
        icon: Icons.apps_rounded,
        iconColor: tealIcon,
        iconBgColor: tealBg,
        trailingText: null,
        trailingIcon: Icons.chevron_right_rounded,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const MoreAppsScreen(),
            ),
          );
        },
      ),
      (
        title: 'Privacy and Policy',
        icon: Icons.privacy_tip_outlined,
        iconColor: blueIcon,
        iconBgColor: blueBg,
        trailingText: null,
        trailingIcon: Icons.open_in_new_rounded,
        onTap: _openPrivacyPolicy,
      ),
      (
        title: 'Share App',
        icon: Icons.share_outlined,
        iconColor: purpleIcon,
        iconBgColor: purpleBg,
        trailingText: null,
        trailingIcon: Icons.chevron_right_rounded,
        onTap: _shareApp,
      ),
    ];

    return Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: false,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.settingsRoute,
      ),
      bottomNavigationBar: const BottomBannerAd(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // HEADER (no theme toggle button)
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
                      'Settings',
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

              // SETTINGS LIST CARD
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      _buildSettingsTile(
                        icon: items[i].icon,
                        iconColor: items[i].iconColor,
                        iconBgColor: items[i].iconBgColor,
                        title: items[i].title,
                        trailingText: items[i].trailingText,
                        trailingIcon: items[i].trailingIcon,
                        primaryText: primaryText,
                        mutedText: mutedText,
                        onTap: items[i].onTap,
                      ),
                      if (i < items.length - 1)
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

              const SizedBox(height: 16),

              // CLEAR HISTORY BUTTON
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => _confirmClearHistory(
                    cardColor: cardColor,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    clearBg: clearBtnBg,
                    clearBorder: clearBtnBorder,
                    clearText: clearBtnText,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                  label: const Text(
                    'Clear History',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: clearBtnBg,
                    foregroundColor: clearBtnText,
                    elevation: 2,
                    shadowColor: Colors.black.withValues(alpha: 0.25),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: clearBtnBorder, width: 1.5),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // APP VERSION
              Center(
                child: Text(
                  'Version $_appVersion',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: mutedText,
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
