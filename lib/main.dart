import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'screens/currency_screen.dart';
import 'screens/data_screen.dart';
import 'screens/emi_screen.dart';
import 'screens/equation_screen.dart';
import 'screens/geo_screen.dart';
import 'screens/gst_screen.dart';
import 'screens/home_screen.dart';
import 'screens/matrix_screen.dart';
import 'screens/polar_screen.dart';
import 'screens/temperature_screen.dart';
import 'screens/trigo_screen.dart';
import 'screens/uni_screen.dart';
import 'widgets/app_drawer.dart';
import 'screens/age_screen.dart';
import 'screens/base_screen.dart';
import 'screens/bmi_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';
import 'utils/history_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HistoryStore.instance.load();

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    unawaited(
      MobileAds.instance.initialize().catchError((Object _) {
        return InitializationStatus(const <String, AdapterStatus>{});
      }),
    );
  }

  runApp(
    const MyApp(),
  );
}

class MyApp extends StatefulWidget {

  const MyApp({
    super.key,
  });

  @override
  State<MyApp> createState() =>
      _MyAppState();
}

class _MyAppState
    extends State<MyApp> {

  ThemeMode themeMode = ThemeMode.dark;

  bool get isDark => themeMode == ThemeMode.dark;

  void setThemeMode(ThemeMode mode) {
    setState(() {
      themeMode = mode;
    });
  }

  void toggleTheme() {
    setState(() {
      themeMode =
          themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {

    return MaterialApp(

      debugShowCheckedModeBanner: false,

      title: 'CalcVerse',

      // LIGHT THEME

      theme: ThemeData(

        brightness: Brightness.light,

        scaffoldBackgroundColor:
        Colors.white,

        primaryColor: Colors.orange,

        fontFamily: 'Roboto',

        splashColor: Colors.transparent,

        highlightColor:
        Colors.transparent,

        appBarTheme:
        const AppBarTheme(

          elevation: 0,

          backgroundColor:
          Colors.white,

          foregroundColor:
          Colors.black,
        ),
      ),

      // DARK THEME

      darkTheme: ThemeData(

        brightness: Brightness.dark,

        scaffoldBackgroundColor:
        const Color(0xFF0D1326),

        primaryColor: Colors.orange,

        fontFamily: 'Roboto',

        splashColor: Colors.transparent,

        highlightColor:
        Colors.transparent,

        appBarTheme:
        const AppBarTheme(

          elevation: 0,

          backgroundColor:
          Color(0xFF0D1326),

          foregroundColor:
          Colors.white,
        ),
      ),

      themeMode: themeMode,

      initialRoute:
      AppDrawer.basicCalculatorRoute,

      routes: {

        // BASIC CALCULATOR

        AppDrawer
            .basicCalculatorRoute:

            (_) => HomeScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        // TRIGONOMETRY

        AppDrawer
            .trigonometryRoute:

            (_) => TrigoScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        // GEOMETRY

        AppDrawer
            .geometryRoute:

            (_) => GeoScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        // EQUATION SOLVER

        AppDrawer.equationRoute: (_) => EquationScreen(
              isDark: isDark,
              toggleTheme: toggleTheme,
            ),

        // MATRIX CALCULATOR

        AppDrawer.matrixRoute: (_) => MatrixScreen(
              isDark: isDark,
              toggleTheme: toggleTheme,
            ),

        // REC TO POLAR

        AppDrawer.polarRoute: (_) => PolarScreen(
              isDark: isDark,
              toggleTheme: toggleTheme,
            ),

        // EMI

        AppDrawer.emiRoute:

            (_) => EmiScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        // GST

        AppDrawer.gstRoute:

            (_) => GstScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        // DATA CONVERTER

        AppDrawer.dataRoute:

            (_) => DataScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        // TEMPERATURE CONVERTER

        AppDrawer.temperatureRoute:

            (_) => TemperatureScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        //UNIT CONVERTER
        AppDrawer.unitRoute:

            (_) => UniScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        //BASE CONVERTER
        AppDrawer.baseRoute: (_) => BaseScreen(
              isDark: isDark,
              toggleTheme: toggleTheme,
            ),

        //CURRENCY CONVERTER
        AppDrawer.currencyRoute: (_) => CurrencyScreen(
              isDark: isDark,
              toggleTheme: toggleTheme,
            ),

        //AGE CALCULATOR
        AppDrawer.ageRoute:

            (_) => AgeScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        //BMI CALCULATOR
        AppDrawer.bmiRoute:

            (_) => BmiScreen(

          isDark: isDark,

          toggleTheme:
          toggleTheme,
        ),

        // SETTINGS
        AppDrawer.settingsRoute:

            (_) => SettingsScreen(

          themeMode: themeMode,

          onThemeModeChanged: setThemeMode,
        ),

        // HISTORY
        AppDrawer.historyRoute: (_) => const HistoryScreen(),
      },
    );
  }
}