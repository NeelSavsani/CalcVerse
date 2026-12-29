import 'package:flutter/material.dart';

class AppDrawer extends StatelessWidget {
  // ROUTES
  static const String basicCalculatorRoute = '/';
  static const String trigonometryRoute = '/trigonometry';
  static const String geometryRoute = '/geometry';
  static const String equationRoute = '/equation';
  static const String matrixRoute = '/matrix';
  static const String polarRoute = '/polar';
  static const String emiRoute = '/emi';
  static const String gstRoute = '/gst';
  static const String dataRoute = '/data';
  static const String temperatureRoute = '/temperature';
  static const String unitRoute = '/unit';
  static const String baseRoute = '/base';
  static const String currencyRoute = '/currency';
  static const String ageRoute = '/age';
  static const String bmiRoute = '/bmi';
  static const String settingsRoute = '/settings';
  static const String historyRoute = '/history';

  final String currentRoute;

  const AppDrawer({
    super.key,
    required this.currentRoute,
  });

  void openRoute(BuildContext context, String routeName) {
    Navigator.pop(context);
    if (currentRoute == routeName) {
      return;
    }
    Navigator.pushReplacementNamed(context, routeName);
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.0,
          color: color,
        ),
      ),
    );
  }

  Widget _buildDrawerTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String routeName,
    required bool isDark,
    required Color primaryText,
  }) {
    final bool isActive = currentRoute == routeName;
    final Color activeBg =
        isDark ? const Color(0xFF132645) : const Color(0xFFE0F2FE);
    final Color activeBorder =
        isDark ? const Color(0xFF2B6D87) : const Color(0xFF38BDF8);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: isActive ? activeBg : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(
            color: isActive ? activeBorder : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => openRoute(context, routeName),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 17,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                      color: primaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color bgColor =
        isDark ? const Color(0xFF0F1B33) : Colors.white;
    final Color borderColor =
        isDark ? const Color(0xFF1E3156) : const Color(0xFFDCE5F2);
    final Color primaryText =
        isDark ? Colors.white : const Color(0xFF0F172A);
    final Color mutedText =
        isDark ? const Color(0xFF7C8FAD) : const Color(0xFF64748B);

    // Category icon badge palettes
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

    return Drawer(
      width: 260,
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: borderColor, width: 1),
          ),
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(24),
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/images/Logo.png',
                        width: 34,
                        height: 34,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 34,
                          height: 34,
                          color: tealBg,
                          child: Icon(
                            Icons.calculate,
                            size: 20,
                            color: tealIcon,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'CalcVerse',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: primaryText,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close menu',
                      icon: Icon(Icons.close, color: mutedText, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // SCROLLABLE SECTIONS
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionHeader('MATHEMATICS', mutedText),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.calculate_outlined,
                        iconColor: tealIcon,
                        iconBgColor: tealBg,
                        title: 'Basic',
                        routeName: basicCalculatorRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.change_history,
                        iconColor: blueIcon,
                        iconBgColor: blueBg,
                        title: 'Trigonometry',
                        routeName: trigonometryRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.category_outlined,
                        iconColor: tealIcon,
                        iconBgColor: tealBg,
                        title: 'Geometry',
                        routeName: geometryRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.square_foot_outlined,
                        iconColor: purpleIcon,
                        iconBgColor: purpleBg,
                        title: 'Equation Solver',
                        routeName: equationRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.grid_on_rounded,
                        iconColor: tealIcon,
                        iconBgColor: tealBg,
                        title: 'Matrix',
                        routeName: matrixRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.radar_rounded,
                        iconColor: blueIcon,
                        iconBgColor: blueBg,
                        title: 'Rec to Polar',
                        routeName: polarRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),

                      _buildSectionHeader('FINANCE', mutedText),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.account_balance_outlined,
                        iconColor: tealIcon,
                        iconBgColor: tealBg,
                        title: 'EMI',
                        routeName: emiRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.receipt_long_outlined,
                        iconColor: purpleIcon,
                        iconBgColor: purpleBg,
                        title: 'GST',
                        routeName: gstRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),

                      _buildSectionHeader('CONVERTERS', mutedText),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.storage_outlined,
                        iconColor: blueIcon,
                        iconBgColor: blueBg,
                        title: 'Data',
                        routeName: dataRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.thermostat_outlined,
                        iconColor: tealIcon,
                        iconBgColor: tealBg,
                        title: 'Temperature',
                        routeName: temperatureRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.straighten_outlined,
                        iconColor: purpleIcon,
                        iconBgColor: purpleBg,
                        title: 'Unit',
                        routeName: unitRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.pin_outlined,
                        iconColor: blueIcon,
                        iconBgColor: blueBg,
                        title: 'Base',
                        routeName: baseRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.currency_exchange_rounded,
                        iconColor: tealIcon,
                        iconBgColor: tealBg,
                        title: 'Currency',
                        routeName: currencyRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),

                      _buildSectionHeader('HEALTH & AGE', mutedText),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.cake_outlined,
                        iconColor: blueIcon,
                        iconBgColor: blueBg,
                        title: 'Age',
                        routeName: ageRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.monitor_weight_outlined,
                        iconColor: tealIcon,
                        iconBgColor: tealBg,
                        title: 'BMI',
                        routeName: bmiRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                      _buildDrawerTile(
                        context: context,
                        icon: Icons.settings_outlined,
                        iconColor: blueIcon,
                        iconBgColor: blueBg,
                        title: 'Settings',
                        routeName: settingsRoute,
                        isDark: isDark,
                        primaryText: primaryText,
                      ),
                    ],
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
