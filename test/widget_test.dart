import 'dart:async';

import 'package:calculator_app/main.dart';
import 'package:calculator_app/screens/currency_screen.dart';
import 'package:calculator_app/utils/base_converter.dart';
import 'package:calculator_app/utils/calculator_logic.dart';
import 'package:calculator_app/utils/currency_data.dart';
import 'package:calculator_app/utils/equation_solver.dart';
import 'package:calculator_app/utils/history_item.dart';
import 'package:calculator_app/utils/history_store.dart';
import 'package:calculator_app/utils/matrix_math.dart';
import 'package:calculator_app/widgets/bottom_banner_ad.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'CalcVerse',
      packageName: 'com.neelsavsani.calcverse',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    HistoryStore.instance.resetForTesting();
    await HistoryStore.instance.load();
  });

  Future<void> tapCalculate(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Calculate'));
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();
  }
  test('calculate handles valid expressions, scientific functions, and errors',
      () {
    expect(calculate('2+3×4'), '14.0');
    expect(calculate('10÷2'), '5.0');
    expect(calculate('1÷0'), 'Error');
    expect(calculate('0÷0'), 'Error');
    expect(calculate('2++'), 'Error');
    expect(calculate('sin(30)'), '0.5');
    expect(calculate('sin(30)', isDegrees: false), '-0.988031624093');
    expect(calculate('cos(60)'), '0.5');
    expect(calculate('tan(90)'), 'Error');
    expect(calculate('log(100)'), '2.0');
    expect(calculate('√(16)'), '4.0');
    expect(calculate('5!'), '120.0');
    expect(calculate('10mod3'), '1.0');
    expect(calculate('abs(-7)'), '7.0');
  });

  Future<void> openScreen(WidgetTester tester, String drawerTitle) async {
    final ScaffoldState scaffoldState =
        tester.state<ScaffoldState>(find.byType(Scaffold).first);
    scaffoldState.openDrawer();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(drawerTitle));
    await tester.tap(find.text(drawerTitle));
    await tester.pumpAndSettle();
  }

  testWidgets('all drawer screens render without errors', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('AC'), findsOneWidget);
    expect(find.byType(BottomBannerAd), findsNothing);

    final screens = <String, String>{
      'Trigonometry': 'Trigonometry',
      'Geometry': 'Geometry',
      'Equation Solver': 'Equation Solver',
      'Matrix': 'Matrix Calculator',
      'Rec to Polar': 'Rec to Polar',
      'EMI': 'EMI Calculator',
      'GST': 'GST Calculator',
      'Data': 'Data Converter',
      'Temperature': 'Temperature',
      'Unit': 'Unit Converter',
      'Base': 'Base Converter',
      'Currency': 'Currency Converter',
      'Age': 'Age Calculator',
      'BMI': 'BMI Calculator',
      'Settings': 'Settings',
      'Basic': 'AC',
    };

    for (final entry in screens.entries) {
      await openScreen(tester, entry.key);
      // Dismiss offline rate alert when opening Currency screen in test env
      if (entry.key == 'Currency' && find.text('OK').evaluate().isNotEmpty) {
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }
      expect(find.text(entry.value), findsWidgets);
      expect(find.byIcon(Icons.wb_sunny_outlined), findsNothing);
      expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
      if (entry.key != 'Settings') {
        expect(find.byIcon(Icons.menu), findsOneWidget);
        expect(find.byIcon(Icons.history), findsOneWidget);
      }
      if (entry.key == 'Basic') {
        expect(find.byType(BottomBannerAd), findsNothing);
      } else {
        expect(find.byType(BottomBannerAd), findsOneWidget);
      }
    }
  });

  testWidgets('trigonometry screen supports Functions, Triangle, and Deg/Rad',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Trigonometry');

    // Formula/figure card must NOT be present
    expect(find.text('Formula'), findsNothing);

    // Functions tab: 30 deg matches mockup values only after tapping '='
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '30');
    await tester.pump();
    expect(find.text('0.5000'), findsNothing);
    await tester.tap(find.text('='));
    await tester.pump();
    expect(find.text('0.5000'), findsOneWidget);
    expect(find.text('0.8660'), findsOneWidget);
    expect(find.text('0.5774'), findsOneWidget);
    expect(find.text('0.5479'), findsOneWidget);
    expect(find.text('1.1402'), findsOneWidget);
    expect(find.text('0.4805'), findsOneWidget);
    expect(find.text('sin⁻¹(x)'), findsNothing);
    expect(find.text('cos⁻¹(x)'), findsNothing);
    expect(find.text('tan⁻¹(x)'), findsNothing);

    // tan(90 deg) is Undefined
    await tester.enterText(fields.at(0), '90');
    await tester.tap(find.text('='));
    await tester.pump();
    expect(find.text('Undefined'), findsOneWidget);

    // AC button clears input
    await tester.tap(find.text('AC'));
    await tester.pump();
    expect(find.text('Undefined'), findsNothing);

    // Triangle tab: enter any 2 values (a=3, b=4) -> c=5.00, θ=36.87°
    // Remaining 2 fields must be disabled
    await tester.tap(find.text('Triangle'));
    await tester.pumpAndSettle();
    final triFields = find.byType(TextField);
    await tester.enterText(triFields.at(0), '3');
    await tester.enterText(triFields.at(1), '4');
    await tester.pump();
    expect(find.text('5.00'), findsNothing);
    await tapCalculate(tester);
    expect(find.text('5.00'), findsOneWidget);
    expect(find.text('36.87°'), findsOneWidget);
    expect(find.text('Formula'), findsOneWidget);
    expect(find.text('sin(θ) = a / c'), findsOneWidget);
    expect(find.text('a² + b² = c²'), findsOneWidget);
    expect(tester.widget<TextField>(triFields.at(0)).enabled, isTrue);
    expect(tester.widget<TextField>(triFields.at(1)).enabled, isTrue);
    expect(tester.widget<TextField>(triFields.at(2)).enabled, isFalse);
    expect(tester.widget<TextField>(triFields.at(3)).enabled, isFalse);

    // Clear with AC -> all 4 fields re-enable, then solve using c=10 & θ=30°
    await tester.ensureVisible(find.text('AC'));
    await tester.tap(find.text('AC'));
    await tester.pump();
    expect(tester.widget<TextField>(triFields.at(2)).enabled, isTrue);
    expect(tester.widget<TextField>(triFields.at(3)).enabled, isTrue);
    await tester.enterText(triFields.at(2), '10');
    await tester.enterText(triFields.at(3), '30');
    await tapCalculate(tester);
    expect(find.text('5.00'), findsOneWidget);
    expect(find.text('8.66'), findsOneWidget);
    expect(tester.widget<TextField>(triFields.at(0)).enabled, isFalse);
    expect(tester.widget<TextField>(triFields.at(1)).enabled, isFalse);

    // Invalid: hypotenuse <= leg shows error
    await tester.ensureVisible(find.text('AC'));
    await tester.tap(find.text('AC'));
    await tester.pump();
    await tester.enterText(triFields.at(0), '6');
    await tester.enterText(triFields.at(2), '4');
    await tapCalculate(tester);
    expect(
      find.text('Hypotenuse (c) must be greater than Opposite (a).'),
      findsOneWidget,
    );

    // Deg <-> Rad tab: 180 -> 3.1416 on Calculate
    await tester.ensureVisible(find.byIcon(Icons.swap_horiz_rounded));
    await tester.tap(find.byIcon(Icons.swap_horiz_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '180');
    await tester.pump();
    expect(find.text('3.1416'), findsNothing);
    await tapCalculate(tester);
    expect(find.text('3.1416'), findsOneWidget);

    await tester.tap(find.text('AC'));
    await tester.pump();
    expect(find.text('3.1416'), findsNothing);
  });

  testWidgets('temperature converter updates bidirectionally with formulas',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Temperature');

    expect(find.text('Formulas'), findsOneWidget);
    expect(find.text('°F = (°C × 9/5) + 32'), findsOneWidget);
    expect(find.text('K = °C + 273.15'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '25');
    await tester.pump();
    expect(tester.widget<TextField>(fields.at(1)).controller?.text, '');
    await tapCalculate(tester);
    expect(tester.widget<TextField>(fields.at(1)).controller?.text, '77');
    expect(tester.widget<TextField>(fields.at(2)).controller?.text, '298.15');

    await tester.enterText(fields.at(0), '-40');
    await tapCalculate(tester);
    expect(tester.widget<TextField>(fields.at(1)).controller?.text, '-40');
    expect(tester.widget<TextField>(fields.at(2)).controller?.text, '233.15');

    await tester.tap(find.text('AC'));
    await tester.pump();
    expect(tester.widget<TextField>(fields.at(0)).controller?.text, '');
    expect(tester.widget<TextField>(fields.at(1)).controller?.text, '');
    expect(tester.widget<TextField>(fields.at(2)).controller?.text, '');
  });

  testWidgets('geometry dropdown switches shapes and validates triangle',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Geometry');

    // Default Circle: r=5 -> Area 78.54, Perimeter 31.42, Diameter 10.00
    await tester.enterText(find.byType(TextField), '5');
    await tester.pump();
    expect(find.text('78.54'), findsNothing);
    await tapCalculate(tester);
    expect(find.text('78.54'), findsOneWidget);
    expect(find.text('31.42'), findsOneWidget);
    expect(find.text('10.00'), findsOneWidget);

    // Open dropdown and verify all 7 shapes exist
    await tester.ensureVisible(find.text('Circle'));
    await tester.tap(find.text('Circle'));
    await tester.pumpAndSettle();
    for (final shape in [
      'Rectangle',
      'Triangle',
      'Cube',
      'Cylinder',
      'Sphere',
      'Cone',
    ]) {
      expect(find.text(shape), findsOneWidget);
    }

    // Select Triangle and test invalid sides
    await tester.tap(find.text('Triangle'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '1');
    await tester.enterText(fields.at(1), '2');
    await tester.enterText(fields.at(2), '10');
    await tapCalculate(tester);

    expect(find.text('—'), findsNWidgets(2));
    expect(
      find.text('Invalid triangle: sum of any 2 sides must exceed the 3rd.'),
      findsOneWidget,
    );
  });

  testWidgets('homescreen displays new UI, live preview, and comma formatting',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('CalcVerse'), findsOneWidget);
    expect(find.text('Basic'), findsOneWidget);
    expect(find.text('Standard'), findsNothing);
    expect(find.text('Live Preview'), findsNothing);
    expect(find.text('Ready'), findsNothing);
    expect(find.text('Result'), findsNothing);

    for (final key in ['1', '2', '5', '×', '2', '5']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }

    expect(find.text('125×25'), findsOneWidget);
    expect(find.text('3,125'), findsOneWidget);

    await tester.tap(find.text('='));
    await tester.pump();
    expect(find.text('Final'), findsNothing);
  });

  testWidgets('basic mode dropdown switches to Scientific keypad',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Basic'));
    await tester.pumpAndSettle();

    expect(find.text('Basic'), findsNWidgets(2));
    expect(find.text('Scientific'), findsOneWidget);
    expect(find.text('Trigonometry'), findsNothing);
    expect(find.text('Geometry'), findsNothing);
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('Scientific'));
    await tester.pumpAndSettle();

    expect(find.text('Scientific'), findsOneWidget);
    expect(find.text('RAD'), findsOneWidget);
    expect(find.text('DEG'), findsOneWidget);
    for (final key in ['sin', 'cos', 'tan', 'log', 'ln', 'mod', 'π', '00']) {
      expect(find.text(key), findsOneWidget);
    }

    await tester.tap(find.text('sin').last);
    await tester.tap(find.text('3').last);
    await tester.tap(find.text('0').last);
    await tester.pump();

    // Scientific functions live-evaluate without needing the closing ')'
    expect(find.text('sin(30'), findsOneWidget);
    expect(find.text('0.5'), findsOneWidget);

    await tester.tap(find.text('RAD'));
    await tester.pump();
    expect(find.text('-0.988031624093'), findsOneWidget);

    // Plain grouping parentheses do NOT auto-close
    await tester.tap(find.text('AC'));
    await tester.tap(find.text('('));
    await tester.tap(find.text('1').last);
    await tester.tap(find.text('+'));
    await tester.tap(find.text('1').last);
    await tester.pump();

    expect(find.text('(1+1'), findsOneWidget);
    // Only the keypad '2' button should exist — result must NOT evaluate to 2 yet
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text(')'));
    await tester.tap(find.text('×'));
    await tester.tap(find.text('2').last);
    await tester.pump();
    // Result display '4' + keypad '4' button
    expect(find.text('4'), findsNWidgets(2));
  });

  testWidgets('homescreen smart parentheses button opens and closes cleanly',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    for (final key in ['( )', '2', '+', '3', '( )', '×', '4']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }

    expect(find.text('(2+3)×4'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('emi screen calculates live with Year/Months dropdown and table',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'EMI');

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '500000');
    await tester.enterText(fields.at(1), '8.5');
    await tester.enterText(fields.at(2), '5');
    await tester.pump();
    expect(find.text('₹10,258'), findsNothing);
    await tapCalculate(tester);

    expect(find.text('₹10,258'), findsOneWidget);
    expect(find.text('₹5,00,000'), findsOneWidget);
    expect(find.text('₹1,15,496'), findsOneWidget);
    expect(find.text('₹6,15,496'), findsOneWidget);
    expect(find.text('Yearly Amortization'), findsOneWidget);
    expect(find.text('Yr 1'), findsOneWidget);
    expect(find.text('Yr 5'), findsOneWidget);
    expect(find.text('₹0'), findsOneWidget);

    // Dropdown shows Year and Months
    await tester.ensureVisible(find.text('Year').first);
    await tester.tap(find.text('Year').first);
    await tester.pumpAndSettle();
    expect(find.text('Months'), findsOneWidget);

    await tester.tap(find.text('Months'));
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(2), '60');
    await tapCalculate(tester);
    expect(find.text('₹10,258'), findsOneWidget);
  });

  testWidgets('gst screen calculates Add/Remove GST without state tabs',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'GST');

    // Intra-State / Inter-State tabs must NOT be present
    expect(find.text('Intra-State'), findsNothing);
    expect(find.text('Inter-State'), findsNothing);

    await tester.enterText(find.byType(TextField), '10000');
    await tester.pump();
    expect(find.text('₹11,800.00'), findsNothing);
    await tapCalculate(tester);

    expect(find.text('₹10,000.00'), findsOneWidget);
    expect(find.text('₹1,800.00'), findsNWidgets(2)); // Total GST + IGST
    expect(find.text('₹900.00'), findsNWidgets(2)); // CGST + SGST
    expect(find.text('₹11,800.00'), findsOneWidget);

    await tester.tap(find.text('Remove GST (−)'));
    await tapCalculate(tester);
    expect(find.text('₹8,474.58'), findsOneWidget);
    expect(find.text('₹1,525.42'), findsNWidgets(2));
  });

  testWidgets('data converter converts 4 GB to all units without IEC badge',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Data');

    expect(find.text('1024 (IEC)'), findsNothing);

    await tester.enterText(find.byType(TextField), '4');
    await tester.pump();
    expect(find.text('4,096'), findsNothing);
    await tapCalculate(tester);

    expect(find.text('34,359,738,368'), findsOneWidget);
    expect(find.text('4,294,967,296'), findsOneWidget);
    expect(find.text('4,194,304'), findsOneWidget);
    expect(find.text('4,096'), findsNWidgets(2)); // To field + MB row
    expect(find.text('0.003906'), findsOneWidget);
    expect(find.text('0.000003815'), findsOneWidget);

    // Swap GB <-> MB
    await tester.ensureVisible(find.byIcon(Icons.swap_vert_rounded));
    await tester.tap(find.byIcon(Icons.swap_vert_rounded));
    await tapCalculate(tester);
    expect(find.text('0.003906'), findsNWidgets(2)); // To field + GB row
  });

  testWidgets('unit converter handles 10 km to quick equivalents and category switch',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Unit');

    await tester.enterText(find.byType(TextField), '10');
    await tester.pump();
    expect(find.text('6.2137'), findsNothing);
    await tapCalculate(tester);

    expect(find.text('Quick Equivalents'), findsOneWidget);
    expect(find.text('6.2137'), findsNWidgets(2)); // To field + mi row
    expect(find.text('10,000'), findsOneWidget);
    expect(find.text('1,000,000'), findsOneWidget);
    expect(find.text('10,000,000'), findsOneWidget);

    await tester.ensureVisible(find.text('Weight'));
    await tester.tap(find.text('Weight'));
    await tester.pump();
    expect(find.text('kg'), findsWidgets);
    expect(find.text('lb'), findsWidgets);
  });

  testWidgets('age calculator displays new layout without Wednesday badge',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Age');

    expect(find.text('Wednesday'), findsNothing);
    expect(find.text('EXACT AGE'), findsOneWidget);
    expect(find.text('Chronological'), findsOneWidget);
    expect(find.text('Next Birthday'), findsOneWidget);
    expect(find.text('Time Lived Summary'), findsOneWidget);
    expect(find.text('Total Months'), findsOneWidget);
    expect(find.text('Total Weeks'), findsOneWidget);
    expect(find.text('Total Days'), findsOneWidget);
    expect(find.text('Total Hours'), findsOneWidget);
  });

  testWidgets('settings screen items and sub-screens work properly',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Settings');

    // No theme toggle icon in Settings header
    expect(find.byIcon(Icons.wb_sunny_outlined), findsNothing);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);

    final expected = [
      'Theme',
      'Feedback',
      'Rate Us',
      'More Apps',
      'Privacy and Policy',
      'Share App',
    ];

    double lastY = -1;
    for (final label in expected) {
      final finder = find.text(label);
      expect(finder, findsOneWidget);
      final double y = tester.getTopLeft(finder).dy;
      expect(y, greaterThan(lastY));
      lastY = y;
    }

    // Rate Us shows coming soon
    await tester.tap(find.text('Rate Us'));
    await tester.pump();
    expect(find.text('Feature coming soon'), findsOneWidget);

    // Theme sub-screen shows 3 options and updates theme
    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    expect(find.text('System default'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Light'), findsOneWidget);

    // More Apps sub-screen shows SamVibhag
    await tester.tap(find.text('More Apps'));
    await tester.pumpAndSettle();
    expect(find.text('SamVibhag'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    // Dynamic version fetched from PackageInfo appears centered at bottom
    expect(find.text('Version 1.0.0 (1)'), findsOneWidget);

    // Clear History button confirms and clears saved history
    await HistoryStore.instance.add(
      HistoryItem(
        mode: HistoryMode.basic,
        expression: '2+2',
        displayExpression: '2+2',
        result: '4',
        displayResult: '4',
        timestamp: DateTime.now(),
      ),
    );
    expect(HistoryStore.instance.items.length, 1);

    await tester.ensureVisible(find.text('Clear History'));
    await tester.tap(find.text('Clear History'));
    await tester.pumpAndSettle();
    expect(find.text('Clear History?'), findsOneWidget);
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    expect(HistoryStore.instance.items.length, 1);

    await tester.tap(find.text('Clear History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(HistoryStore.instance.items.length, 0);
    expect(find.text('History cleared'), findsOneWidget);
  });

  testWidgets('history screen Open restores calculation and Clear All confirms',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Save a Basic calculation: 125 × 25 = 3,125
    for (final key in ['1', '2', '5', '×', '2', '5', '=']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }

    // Switch to Scientific and save: sin(30) = 0.5
    await tester.tap(find.text('Basic'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scientific'));
    await tester.pumpAndSettle();
    for (final key in ['sin', '3', '0', '=']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }

    // Open History
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    expect(find.text('2 saved'), findsOneWidget);
    expect(find.text('Basic'), findsOneWidget);
    expect(find.text('Scientific'), findsOneWidget);
    expect(find.text('= 3,125'), findsOneWidget);
    expect(find.text('= 0.5'), findsOneWidget);

    // Click Open on latest (Scientific) entry after switching back to Basic
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scientific'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Basic'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open').first);
    await tester.pumpAndSettle();

    expect(find.text('Scientific'), findsOneWidget);
    expect(find.text('sin(30)'), findsOneWidget);
    expect(find.text('0.5'), findsOneWidget);

    // Reopen History -> Delete single item
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').first);
    await tester.pumpAndSettle();
    expect(find.text('1 saved'), findsOneWidget);

    // Clear All -> No keeps data
    await tester.tap(find.text('Clear All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    expect(find.text('1 saved'), findsOneWidget);

    // Clear All -> Yes deletes all data
    await tester.tap(find.text('Clear All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(find.text('0 saved'), findsOneWidget);
    expect(find.text('No History Yet'), findsOneWidget);
  });

  testWidgets('header history icon opens History and restores BMI item (no sidebar history)',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Calculate BMI -> saves to persistent HistoryStore
    await openScreen(tester, 'BMI');
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '175');
    await tester.enterText(fields.at(1), '68');
    await tapCalculate(tester);
    expect(find.text('22.2'), findsOneWidget);

    // Simulate app restart: clear in-memory store & reload from SharedPreferences
    HistoryStore.instance.resetForTesting();
    await HistoryStore.instance.load();
    expect(HistoryStore.instance.items.length, 1);

    // Open drawer and verify the footer History icon has been removed
    final ScaffoldState scaffoldState =
        tester.state<ScaffoldState>(find.byType(Scaffold).first);
    scaffoldState.openDrawer();
    await tester.pumpAndSettle();
    expect(find.text('v1.0'), findsNothing);
    expect(find.byIcon(Icons.history_rounded), findsNothing);
    scaffoldState.closeDrawer();
    await tester.pumpAndSettle();

    // Tap the top-right header History icon on BMI Calculator
    await tester.ensureVisible(find.byIcon(Icons.history));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    expect(find.text('1 saved'), findsOneWidget);
    expect(find.text('BMI'), findsOneWidget);
    expect(find.text('22.2 (Normal)'), findsOneWidget);

    // Tap Open -> navigates to BMI Calculator with restored inputs & result
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('BMI Calculator'), findsOneWidget);
    expect(find.text('22.2'), findsOneWidget);
    expect(find.text('56.7 - 76.3 kg'), findsOneWidget);
  });

  testWidgets('bmi screen calculates on button tap with scale bar and healthy range',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'BMI');

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '175');
    await tester.enterText(fields.at(1), '68');
    await tester.pump();
    expect(find.text('22.2'), findsNothing);
    await tapCalculate(tester);

    expect(find.text('22.2'), findsOneWidget);
    expect(find.text('Normal Weight'), findsNWidgets(2)); // badge + legend
    expect(find.text('56.7 - 76.3 kg'), findsOneWidget);

    await tester.tap(find.text('AC'));
    await tester.pump();
    expect(find.text('22.2'), findsNothing);
    expect(find.text('56.7 - 76.3 kg'), findsNothing);
  });

  testWidgets('BottomBannerAd collapses immediately when offline',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomBannerAd(
            connectivityChecker: () async => [ConnectivityResult.none],
            connectivityStreamFactory: () => const Stream.empty(),
            adLoader: (context, onFailed) async => const Text('Loaded Ad'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('banner_ad_shimmer')), findsNothing);
    expect(find.text('Loaded Ad'), findsNothing);
  });

  testWidgets(
      'BottomBannerAd shows shimmer on slow network and collapses after 8s',
      (tester) async {
    final Completer<Widget?> slowAd = Completer<Widget?>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomBannerAd(
            connectivityChecker: () async => [ConnectivityResult.mobile],
            connectivityStreamFactory: () => const Stream.empty(),
            adLoader: (context, onFailed) => slowAd.future,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    // Shimmer still visible while waiting for slow network
    expect(find.byKey(const Key('banner_ad_shimmer')), findsOneWidget);

    // At 8 seconds, shimmer collapses
    await tester.pump(const Duration(seconds: 5));
    expect(find.byKey(const Key('banner_ad_shimmer')), findsNothing);
    expect(find.text('Loaded Ad'), findsNothing);
  });

  testWidgets('BottomBannerAd replaces shimmer when ad loads before 8s',
      (tester) async {
    final Completer<Widget?> adCompleter = Completer<Widget?>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomBannerAd(
            connectivityChecker: () async => [ConnectivityResult.wifi],
            connectivityStreamFactory: () => const Stream.empty(),
            adLoader: (context, onFailed) => adCompleter.future,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('banner_ad_shimmer')), findsOneWidget);

    adCompleter.complete(const SizedBox(height: 50, child: Text('Loaded Ad')));
    await tester.pump();

    expect(find.byKey(const Key('banner_ad_shimmer')), findsNothing);
    expect(find.text('Loaded Ad'), findsOneWidget);
  });

  test('equation solver handles linear systems and polynomials accurately', () {
    // 3-variable system from mockup: solution is x=2, y=3, z=-1
    final unique = solveLinearSystem([
      [2, 1, -1, 8],
      [-3, -1, 2, -11],
      [-2, 1, 2, -3],
    ]);
    expect(unique.status, LinearStatus.unique);
    expect(formatEquationNumber(unique.values[0]), '2');
    expect(formatEquationNumber(unique.values[1]), '3');
    expect(formatEquationNumber(unique.values[2]), '-1');

    // No solution
    final none = solveLinearSystem([
      [1, 1, 2],
      [2, 2, 5],
    ]);
    expect(none.status, LinearStatus.none);

    // Infinite solutions
    final inf = solveLinearSystem([
      [1, 1, 2],
      [2, 2, 4],
    ]);
    expect(inf.status, LinearStatus.infinite);

    // Quadratic real roots: x^2 - 5x + 6 = 0 -> 3, 2
    final quadReal = solvePolynomial([1, -5, 6])!;
    expect(quadReal.badgeLabel, 'Real Roots');
    expect(quadReal.roots.map(formatComplexRoot).toList(), ['3', '2']);

    // Quadratic complex roots: x^2 + 1 = 0 -> i, -i
    final quadComplex = solvePolynomial([1, 0, 1])!;
    expect(quadComplex.badgeLabel, 'Complex Roots');
    expect(quadComplex.roots.map(formatComplexRoot).toList(), ['i', '-i']);

    // Cubic: x^3 - 6x^2 + 11x - 6 = 0 -> 3, 2, 1
    final cubic = solvePolynomial([1, -6, 11, -6])!;
    expect(cubic.badgeLabel, 'Real Roots');
    expect(cubic.roots.map(formatComplexRoot).toList(), ['3', '2', '1']);
  });

  testWidgets('equation solver screen solves, saves history, and restores on Open',
      (tester) async {
    tester.view.physicalSize = const Size(390, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Equation Solver');

    // No theme toggle button; has menu, history, and banner ad
    expect(find.byIcon(Icons.wb_sunny_outlined), findsNothing);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(find.byType(BottomBannerAd), findsOneWidget);

    // Enter 3-variable system from mockup
    final linearInputs = find.byType(TextField);
    final values = [
      '2', '1', '-1', '8',
      '-3', '-1', '2', '-11',
      '-2', '1', '2', '-3',
    ];
    for (int i = 0; i < values.length; i++) {
      await tester.enterText(linearInputs.at(i), values[i]);
    }
    await tester.ensureVisible(find.text('Calculate Roots'));
    await tester.tap(find.text('Calculate Roots'));
    await tester.pumpAndSettle();

    expect(find.text('Unique Solution'), findsOneWidget);
    expect(find.text('x'), findsOneWidget);
    expect(find.text('y'), findsOneWidget);
    expect(find.text('z'), findsOneWidget);
    expect(HistoryStore.instance.items.length, 1);

    // Switch to Polynomial tab and solve x^2 - 5x + 6 = 0
    await tester.ensureVisible(find.text('Polynomial'));
    await tester.tap(find.text('Polynomial'));
    await tester.pumpAndSettle();

    final polyInputs = find.byType(TextField);
    await tester.enterText(polyInputs.at(0), '1');
    await tester.enterText(polyInputs.at(1), '-5');
    await tester.enterText(polyInputs.at(2), '6');
    await tester.ensureVisible(find.text('Calculate Roots'));
    await tester.tap(find.text('Calculate Roots'));
    await tester.pumpAndSettle();

    expect(find.text('2 Real Roots'), findsOneWidget);
    expect(find.text('x₁'), findsOneWidget);
    expect(find.text('x₂'), findsOneWidget);
    expect(find.text('Real'), findsNWidgets(2));
    expect(HistoryStore.instance.items.length, 2);

    // Open History and tap Open on the Linear entry (index 1 in reversed list)
    await tester.ensureVisible(find.byIcon(Icons.history));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('2 saved'), findsOneWidget);
    expect(find.text('Equation'), findsNWidgets(2));

    await tester.ensureVisible(find.text('Open').last);
    await tester.tap(find.text('Open').last);
    await tester.pumpAndSettle();

    expect(find.text('Equation Solver'), findsOneWidget);
    expect(find.text('Unique Solution'), findsOneWidget);
    expect(find.text('3 Variables (x, y, z)'), findsOneWidget);
    expect(find.text('3 Equations'), findsNothing);
    expect(find.text('4 Equations'), findsNothing);

    // Open dropdown: only 2 Variables, 3 Variables, and Custom number (n)
    await tester.ensureVisible(find.text('3 Variables (x, y, z)'));
    await tester.tap(find.text('3 Variables (x, y, z)'));
    await tester.pumpAndSettle();
    expect(find.text('2 Variables (x, y)'), findsOneWidget);
    expect(find.text('Custom number (n)'), findsOneWidget);
    expect(find.text('4 Variables (x, y, z, w)'), findsNothing);

    // Select Custom number (n) and enter 4
    await tester.tap(find.text('Custom number (n)'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('custom_linear_n_field')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('custom_linear_n_field')), '4');
    await tester.pumpAndSettle();
    expect(find.text('Equation 4'), findsOneWidget);
    expect(find.text('x₁, x₂, x₃, x₄'), findsOneWidget);
    expect(find.text('4 Equations'), findsNothing);

    // No horizontal scrolling for wrapped equation boxes
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView &&
            w.scrollDirection == Axis.horizontal,
      ),
      findsNothing,
    );

    // Max limit is 8 equations -> no popup, turns field red, disables inputs, shows toast
    await tester.enterText(find.byKey(const Key('custom_linear_n_field')), '9');
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Up to 8 equations are allowed.'), findsOneWidget);
    final eqFields = find.byType(TextField);
    // Index 0 is custom n field (stays enabled); equation fields (index 1+) are disabled
    expect(tester.widget<TextField>(eqFields.at(0)).enabled, isNot(false));
    expect(tester.widget<TextField>(eqFields.at(1)).enabled, isFalse);

    // Changing back to 5 re-enables equation fields
    await tester.enterText(find.byKey(const Key('custom_linear_n_field')), '5');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(eqFields.at(1)).enabled, isTrue);
    expect(find.text('Equation 5'), findsOneWidget);

    // Polynomial custom degree limit: > 8 turns field red, disables coeffs, shows toast
    await tester.ensureVisible(find.text('Polynomial'));
    await tester.tap(find.text('Polynomial'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Degree 2: Quadratic (x²)'));
    await tester.tap(find.text('Degree 2: Quadratic (x²)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom degree (n)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('custom_poly_degree_field')), '9');
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Up to degree 8 is allowed.'), findsOneWidget);
    final polyFields = find.byType(TextField);
    expect(tester.widget<TextField>(polyFields.at(0)).enabled, isNot(false));
    expect(tester.widget<TextField>(polyFields.at(1)).enabled, isFalse);

    await tester.enterText(find.byKey(const Key('custom_poly_degree_field')), '5');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(polyFields.at(1)).enabled, isTrue);
    expect(find.text('Coeff a (x⁵)'), findsOneWidget);
  });

  test('matrix math matches mockup values for all operations', () {
    const Matrix a = [
      [2, 4],
      [3, 5],
    ];
    const Matrix b = [
      [1, 2],
      [3, 4],
    ];

    expect(addMatrices(a, b), [
      [3.0, 6.0],
      [6.0, 9.0],
    ]);
    expect(subtractMatrices(a, b), [
      [1.0, 2.0],
      [0.0, 1.0],
    ]);
    expect(multiplyMatrices(a, b), [
      [14.0, 20.0],
      [18.0, 26.0],
    ]);
    expect(transposeMatrix(a), [
      [2.0, 3.0],
      [4.0, 5.0],
    ]);
    expect(matrixDeterminant(a), -2.0);
    expect(adjointMatrix(a), [
      [5.0, -4.0],
      [-3.0, 2.0],
    ]);
    expect(inverseMatrix(a), [
      [-2.5, 2.0],
      [1.5, -1.0],
    ]);
    expect(
      inverseMatrix([
        [1, 2],
        [2, 4],
      ]),
      isNull,
    );
  });

  testWidgets('matrix screen calculates, saves history, and restores on Open',
      (tester) async {
    tester.view.physicalSize = const Size(390, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Matrix');

    // No theme toggle; has menu, history, and banner ad
    expect(find.byIcon(Icons.wb_sunny_outlined), findsNothing);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(find.byType(BottomBannerAd), findsOneWidget);

    // Fill Matrix A = [[2,4],[3,5]], B = [[1,2],[3,4]]
    final inputs = find.byType(TextField);
    final vals = ['2', '4', '3', '5', '1', '2', '3', '4'];
    for (int i = 0; i < vals.length; i++) {
      await tester.enterText(inputs.at(i), vals[i]);
    }
    await tester.ensureVisible(find.text('Calculate'));
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();

    expect(find.text('Result'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('6'), findsNWidgets(2));
    expect(HistoryStore.instance.items.length, 1);

    // Switch to Determinant (det(A)) -> -2
    await tester.ensureVisible(find.text('Addition (A + B)'));
    await tester.tap(find.text('Addition (A + B)'));
    await tester.pumpAndSettle();
    expect(find.text('Dot Product (A · B)'), findsNothing);
    expect(find.text('Cross Product (A × B)'), findsNothing);
    await tester.tap(find.text('Determinant (det(A))'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Calculate'));
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();
    expect(find.text('Scalar'), findsOneWidget);
    expect(find.text('-2'), findsOneWidget);
    expect(HistoryStore.instance.items.length, 2);

    // Open History and restore the Addition entry
    await tester.ensureVisible(find.byIcon(Icons.history));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('2 saved'), findsOneWidget);
    expect(find.text('Matrix'), findsNWidgets(2));

    await tester.ensureVisible(find.text('Open').last);
    await tester.tap(find.text('Open').last);
    await tester.pumpAndSettle();

    expect(find.text('Matrix Calculator'), findsOneWidget);
    expect(find.text('Addition (A + B)'), findsOneWidget);
    expect(find.text('Result'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
  });

  test('base converter converts accurately across all 7 systems', () {
    // Matches mockup for Decimal 45
    final dec = convertBase(NumberSystem.decimal, '45');
    expect(dec.isValid, isTrue);
    expect(dec.values[NumberSystem.binary], '101101');
    expect(dec.values[NumberSystem.octal], '55');
    expect(dec.values[NumberSystem.hex], '2D');
    expect(dec.values[NumberSystem.bcd], '0100 0101');
    expect(dec.values[NumberSystem.excess3], '0111 1000');
    expect(dec.values[NumberSystem.gray], '111011');

    // Round-trip every system back to decimal 45
    expect(
      convertBase(NumberSystem.binary, '101101').values[NumberSystem.decimal],
      '45',
    );
    expect(
      convertBase(NumberSystem.octal, '55').values[NumberSystem.decimal],
      '45',
    );
    expect(
      convertBase(NumberSystem.hex, '2d').values[NumberSystem.decimal],
      '45',
    );
    expect(
      convertBase(NumberSystem.bcd, '0100 0101').values[NumberSystem.decimal],
      '45',
    );
    expect(
      convertBase(NumberSystem.excess3, '0111 1000')
          .values[NumberSystem.decimal],
      '45',
    );
    expect(
      convertBase(NumberSystem.gray, '111011').values[NumberSystem.decimal],
      '45',
    );

    // Invalid inputs
    expect(convertBase(NumberSystem.binary, '102').isValid, isFalse);
    expect(convertBase(NumberSystem.octal, '89').isValid, isFalse);
    expect(convertBase(NumberSystem.hex, '2G').isValid, isFalse);
    expect(convertBase(NumberSystem.bcd, '1010').isValid, isFalse);
    expect(convertBase(NumberSystem.excess3, '0010').isValid, isFalse);
  });

  testWidgets('base converter screen converts, saves history, and restores on Open',
      (tester) async {
    tester.view.physicalSize = const Size(390, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Base');

    // Header has menu + history, no theme toggle; banner ad present
    expect(find.byIcon(Icons.wb_sunny_outlined), findsNothing);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(find.byType(BottomBannerAd), findsOneWidget);

    await tester.enterText(find.byType(TextField), '45');
    await tester.ensureVisible(find.text('Calculate'));
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();

    expect(find.text('Conversion Results'), findsOneWidget);
    expect(find.text('101101'), findsOneWidget);
    expect(find.text('55'), findsOneWidget);
    expect(find.text('2D'), findsOneWidget);
    expect(find.text('0100 0101'), findsOneWidget);
    expect(find.text('0111 1000'), findsOneWidget);
    expect(find.text('111011'), findsOneWidget);
    expect(HistoryStore.instance.items.length, 1);

    // Open History and restore the Base entry
    await tester.ensureVisible(find.byIcon(Icons.history));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('1 saved'), findsOneWidget);
    expect(find.text('Base'), findsOneWidget);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Base Converter'), findsOneWidget);
    expect(find.text('101101'), findsOneWidget);
    expect(find.text('0111 1000'), findsOneWidget);
  });

  test('currency converter matches mockup values for 100 USD', () {
    final rates = defaultUsdRates();
    expect(
      formatCurrencyAmount(
        convertCurrencyAmount(
          amount: 100,
          fromCode: 'USD',
          toCode: 'EUR',
          usdRates: rates,
        ),
        currencyByCode('EUR'),
      ),
      '€92.00',
    );
    expect(
      formatCurrencyAmount(
        convertCurrencyAmount(
          amount: 100,
          fromCode: 'USD',
          toCode: 'GBP',
          usdRates: rates,
        ),
        currencyByCode('GBP'),
      ),
      '£79.00',
    );
    expect(
      formatCurrencyAmount(
        convertCurrencyAmount(
          amount: 100,
          fromCode: 'USD',
          toCode: 'INR',
          usdRates: rates,
        ),
        currencyByCode('INR'),
      ),
      '₹8,450.00',
    );
    expect(
      formatCurrencyAmount(
        convertCurrencyAmount(
          amount: 100,
          fromCode: 'USD',
          toCode: 'JPY',
          usdRates: rates,
        ),
        currencyByCode('JPY'),
      ),
      '¥15,420',
    );
    expect(
      formatCurrencyAmount(
        convertCurrencyAmount(
          amount: 100,
          fromCode: 'USD',
          toCode: 'CAD',
          usdRates: rates,
        ),
        currencyByCode('CAD'),
      ),
      r'C$140.00',
    );
  });

  testWidgets('currency screen converts, hides top description/Base label, and restores on Open',
      (tester) async {
    tester.view.physicalSize = const Size(390, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Currency');

    // Dismiss offline alert shown in test environment (no platform network)
    if (find.text('OK').evaluate().isNotEmpty) {
      expect(find.text('No Internet Connection'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    // No top description, no theme toggle, no Base: USD label; has menu, history, banner ad
    expect(find.text('Convert between major global currencies.'), findsNothing);
    expect(find.text('Base: USD'), findsNothing);
    expect(find.byIcon(Icons.wb_sunny_outlined), findsNothing);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(find.byType(BottomBannerAd), findsOneWidget);

    await tester.enterText(find.byType(TextField), '100');
    await tester.ensureVisible(find.text('Convert'));
    await tester.tap(find.text('Convert'));
    await tester.pumpAndSettle();

    expect(find.text('Popular Rates'), findsOneWidget);
    expect(find.text('Base: USD'), findsNothing);
    expect(find.text('€92.00'), findsNWidgets(2)); // To field + Popular Rates row
    expect(find.text('£79.00'), findsOneWidget);
    expect(find.text('₹8,450.00'), findsOneWidget);
    expect(find.text('¥15,420'), findsOneWidget);
    expect(find.text(r'C$140.00'), findsOneWidget);
    expect(HistoryStore.instance.items.length, 1);

    // Open History and restore Currency entry
    await tester.ensureVisible(find.byIcon(Icons.history));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('1 saved'), findsOneWidget);
    expect(find.text('Currency'), findsOneWidget);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    if (find.text('OK').evaluate().isNotEmpty) {
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Currency Converter'), findsOneWidget);
    expect(find.text('€92.00'), findsNWidgets(2));
  });

  testWidgets('currency screen shows last cached date when offline and fetches live when online',
      (tester) async {
    final cachedRates = defaultUsdRates()..['EUR'] = 0.85;
    await saveCachedUsdRates(cachedRates, DateTime(2026, 12, 20));

    // Offline case -> shows alert with last connection date and uses cached rate
    await tester.pumpWidget(
      MaterialApp(
        home: CurrencyScreen(
          isDark: true,
          toggleTheme: () {},
          connectivityChecker: () async => [ConnectivityResult.none],
          liveRatesFetcher: () async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No Internet Connection'), findsOneWidget);
    expect(
      find.text('Internet is not available. Rates are from 20 Dec 2026.'),
      findsOneWidget,
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('1 USD = 0.8500 EUR'), findsOneWidget);

    // Online case -> fetches live rates, no alert, updates rate and caches it
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('online_currency'),
        home: CurrencyScreen(
          isDark: true,
          toggleTheme: () {},
          connectivityChecker: () async => [ConnectivityResult.wifi],
          liveRatesFetcher: () async => defaultUsdRates()..['EUR'] = 0.91,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No Internet Connection'), findsNothing);
    expect(find.text('1 USD = 0.9100 EUR'), findsOneWidget);
    final reloaded = await loadCachedUsdRates();
    expect(reloaded.rates['EUR'], 0.91);
    expect(reloaded.lastUpdated, isNotNull);
  });

  testWidgets('rec to polar converts both ways, hides description/(x,y), and restores on Open',
      (tester) async {
    tester.view.physicalSize = const Size(390, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await openScreen(tester, 'Rec to Polar');

    // No top description, no (x, y) badge, no theme toggle; has menu, history, banner ad
    expect(
      find.text('Convert Cartesian (x, y) and Polar (r, θ) coordinates.'),
      findsNothing,
    );
    expect(find.text('(x, y)'), findsNothing);
    expect(find.byIcon(Icons.wb_sunny_outlined), findsNothing);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(find.byType(BottomBannerAd), findsOneWidget);

    // Rec -> Polar: (3, 4) -> r=5, θ=53.1301°, Quadrant I
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '3');
    await tester.enterText(fields.at(1), '4');
    await tester.ensureVisible(find.text('Calculate'));
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();

    expect(find.text('5'), findsOneWidget);
    expect(find.text('53.1301°'), findsOneWidget);
    expect(find.text('Quadrant I'), findsOneWidget);
    expect(find.text('5 ∠ 53.1301°'), findsOneWidget);
    expect(find.text('Coordinate Plane'), findsOneWidget);
    expect(HistoryStore.instance.items.length, 1);

    // Polar -> Rec: (5, 53.1301°) -> x=3, y=4, 3 + 4i
    await tester.ensureVisible(find.text('Polar → Rec'));
    await tester.tap(find.text('Polar → Rec'));
    await tester.pumpAndSettle();
    final pFields = find.byType(TextField);
    await tester.enterText(pFields.at(0), '5');
    await tester.enterText(pFields.at(1), '53.1301');
    await tester.ensureVisible(find.text('Calculate'));
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();

    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('3 + 4i'), findsOneWidget);
    expect(HistoryStore.instance.items.length, 2);

    // Open History and restore Rec -> Polar entry
    await tester.ensureVisible(find.byIcon(Icons.history));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('2 saved'), findsOneWidget);
    expect(find.text('Rec/Polar'), findsNWidgets(2));

    await tester.ensureVisible(find.text('Open').last);
    await tester.tap(find.text('Open').last);
    await tester.pumpAndSettle();

    expect(find.text('Rec to Polar'), findsOneWidget);
    expect(find.text('5 ∠ 53.1301°'), findsOneWidget);
    expect(find.text('Quadrant I'), findsOneWidget);
  });
}
