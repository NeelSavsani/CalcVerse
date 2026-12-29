import '../widgets/app_drawer.dart';

enum HistoryMode {
  basic('Basic', AppDrawer.basicCalculatorRoute),
  scientific('Scientific', AppDrawer.basicCalculatorRoute),
  trigonometry('Trigonometry', AppDrawer.trigonometryRoute),
  geometry('Geometry', AppDrawer.geometryRoute),
  equation('Equation', AppDrawer.equationRoute),
  matrix('Matrix', AppDrawer.matrixRoute),
  polar('Rec/Polar', AppDrawer.polarRoute),
  emi('EMI', AppDrawer.emiRoute),
  gst('GST', AppDrawer.gstRoute),
  data('Data', AppDrawer.dataRoute),
  temperature('Temperature', AppDrawer.temperatureRoute),
  unit('Unit', AppDrawer.unitRoute),
  base('Base', AppDrawer.baseRoute),
  currency('Currency', AppDrawer.currencyRoute),
  age('Age', AppDrawer.ageRoute),
  bmi('BMI', AppDrawer.bmiRoute);

  final String label;
  final String route;
  const HistoryMode(this.label, this.route);

  static HistoryMode fromName(String name) {
    return HistoryMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => HistoryMode.basic,
    );
  }
}

class HistoryItem {
  final HistoryMode mode;
  final String expression;
  final String displayExpression;
  final String result;
  final String displayResult;
  final bool isDegrees;
  final DateTime timestamp;
  final Map<String, dynamic> inputs;

  const HistoryItem({
    required this.mode,
    required this.expression,
    required this.displayExpression,
    required this.result,
    required this.displayResult,
    required this.timestamp,
    this.isDegrees = true,
    this.inputs = const {},
  });

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'expression': expression,
        'displayExpression': displayExpression,
        'result': result,
        'displayResult': displayResult,
        'isDegrees': isDegrees,
        'timestamp': timestamp.toIso8601String(),
        'inputs': inputs,
      };

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      mode: HistoryMode.fromName(json['mode'] as String? ?? 'basic'),
      expression: json['expression'] as String? ?? '',
      displayExpression: json['displayExpression'] as String? ?? '',
      result: json['result'] as String? ?? '',
      displayResult: json['displayResult'] as String? ?? '',
      isDegrees: json['isDegrees'] as bool? ?? true,
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      inputs: json['inputs'] is Map
          ? Map<String, dynamic>.from(json['inputs'] as Map)
          : const {},
    );
  }
}
