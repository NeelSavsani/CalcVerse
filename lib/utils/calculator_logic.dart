import 'dart:math' as math;

import 'package:math_expressions/math_expressions.dart';

String calculate(String expression, {bool isDegrees = true}) {
  try {
    String normalized = expression
        .replaceAll('\u00d7', '*')
        .replaceAll('\u00f7', '/')
        .replaceAll('\u2212', '-')
        .replaceAll('mod', '%')
        .replaceAll('sin\u207b\u00b9(', 'asind(')
        .replaceAll('cos\u207b\u00b9(', 'acosd(')
        .replaceAll('tan\u207b\u00b9(', 'atand(')
        .replaceAll('sin(', 'sind(')
        .replaceAll('cos(', 'cosd(')
        .replaceAll('tan(', 'tand(')
        .replaceAll('log(', 'logten(')
        .replaceAll('ln(', 'lnfn(')
        .replaceAll('\u221a(', 'sqrtfn(')
        .replaceAll('abs(', 'absfn(')
        .replaceAll('e^(', 'expfn(');

    // Replace π and standalone Euler's constant e (skip scientific notation like 1e+5)
    normalized = normalized.replaceAll('\u03c0', '(${math.pi})');
    normalized = normalized.replaceAllMapped(
      RegExp(r'(?<![a-zA-Z0-9.])e(?![a-zA-Z0-9])'),
      (_) => '(${math.e})',
    );

    final double toRad = isDegrees ? math.pi / 180 : 1.0;
    final double fromRad = isDegrees ? 180 / math.pi : 1.0;

    final ExpressionParser parser = ShuntingYardParser();
    parser.addFunction(
      'sind',
      (List<double> args) {
        final double res = math.sin(args[0] * toRad);
        return res.abs() < 1e-12 ? 0.0 : res;
      },
      replace: true,
    );
    parser.addFunction(
      'cosd',
      (List<double> args) {
        final double res = math.cos(args[0] * toRad);
        return res.abs() < 1e-12 ? 0.0 : res;
      },
      replace: true,
    );
    parser.addFunction(
      'tand',
      (List<double> args) {
        final double rad = args[0] * toRad;
        final double c = math.cos(rad);
        if (c.abs() < 1e-12) {
          return double.nan;
        }
        final double res = math.sin(rad) / c;
        return res.abs() < 1e-12 ? 0.0 : res;
      },
      replace: true,
    );
    parser.addFunction(
      'asind',
      (List<double> args) => math.asin(args[0]) * fromRad,
      replace: true,
    );
    parser.addFunction(
      'acosd',
      (List<double> args) => math.acos(args[0]) * fromRad,
      replace: true,
    );
    parser.addFunction(
      'atand',
      (List<double> args) => math.atan(args[0]) * fromRad,
      replace: true,
    );
    parser.addFunction(
      'logten',
      (List<double> args) => math.log(args[0]) / math.ln10,
      replace: true,
    );
    parser.addFunction(
      'lnfn',
      (List<double> args) => math.log(args[0]),
      replace: true,
    );
    parser.addFunction(
      'sqrtfn',
      (List<double> args) => math.sqrt(args[0]),
      replace: true,
    );
    parser.addFunction(
      'absfn',
      (List<double> args) => args[0].abs(),
      replace: true,
    );
    parser.addFunction(
      'expfn',
      (List<double> args) => math.exp(args[0]),
      replace: true,
    );

    final Expression parsedExpression = parser.parse(normalized);
    final ContextModel contextModel = ContextModel();
    double value = parsedExpression.evaluate(EvaluationType.REAL, contextModel);

    if (!value.isFinite) {
      return 'Error';
    }

    if (value.abs() < 1e-12) {
      value = 0.0;
    } else {
      value = double.parse(value.toStringAsPrecision(12));
    }

    return value.toString();
  } catch (_) {
    return 'Error';
  }
}
