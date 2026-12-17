import 'money_formatter.dart';

/// Pure integer arithmetic evaluator for the built-in quick-entry keypad.
///
/// Supports `+`, `−` (or `-`), `×` (or `*`), `÷` (or `/`) left-to-right
/// in integer minor units (100 minor = 1.00 major), preventing float drift.
abstract final class MoneyExpression {
  static const Set<String> operators = {'+', '−', '-', '×', '*', '÷', '/'};

  /// Evaluates [expression] into integer minor units (clamped to >= 0).
  static int evaluateToMinor(String expression, {int decimalDigits = 2}) {
    final trimmed = expression.trim();
    if (trimmed.isEmpty) return 0;

    final tokens = <String>[];
    final buf = StringBuffer();
    for (var i = 0; i < trimmed.length; i++) {
      final ch = trimmed[i];
      if (ch == ' ' || ch == ',') continue;
      if (operators.contains(ch)) {
        if (buf.isNotEmpty) {
          tokens.add(buf.toString());
          buf.clear();
        }
        tokens.add(ch);
      } else {
        buf.write(ch);
      }
    }
    if (buf.isNotEmpty) tokens.add(buf.toString());
    if (tokens.isEmpty) return 0;

    final scale = _pow10(decimalDigits);

    int parsePart(String part) {
      final split = part.split('.');
      final wholeStr = split[0].isEmpty ? '0' : split[0];
      final whole = int.tryParse(wholeStr) ?? 0;
      if (decimalDigits == 0) return whole;
      final fracRaw = split.length > 1 ? split[1] : '';
      final fracPadded = fracRaw.length >= decimalDigits
          ? fracRaw.substring(0, decimalDigits)
          : fracRaw.padRight(decimalDigits, '0');
      final frac = int.tryParse(fracPadded) ?? 0;
      return whole * scale + frac;
    }

    var acc = parsePart(tokens[0]);
    for (var i = 1; i + 1 < tokens.length; i += 2) {
      final op = tokens[i];
      final rhs = parsePart(tokens[i + 1]);
      switch (op) {
        case '+':
          acc = (acc + rhs).clamp(0, MoneyFormatter.maxMinorAmount);
        case '−':
        case '-':
          acc = (acc - rhs).clamp(0, MoneyFormatter.maxMinorAmount);
        case '×':
        case '*':
          // Exact integer rounding half-up: (acc * rhs + scale ~/ 2) ~/ scale
          final prod = acc * rhs;
          acc = ((prod + (scale ~/ 2)) ~/ scale)
              .clamp(0, MoneyFormatter.maxMinorAmount);
        case '÷':
        case '/':
          if (rhs > 0) {
            final num = acc * scale;
            acc = ((num + (rhs ~/ 2)) ~/ rhs)
                .clamp(0, MoneyFormatter.maxMinorAmount);
          }
      }
    }
    return acc;
  }

  /// Evaluates [expression] and returns a clean keypad display string
  /// (dropping trailing `.00` for whole numbers).
  static String evaluateToDisplay(String expression, {int decimalDigits = 2}) {
    final minor = evaluateToMinor(expression, decimalDigits: decimalDigits);
    if (decimalDigits == 0) return '$minor';
    final scale = _pow10(decimalDigits);
    final whole = minor ~/ scale;
    final rem = minor % scale;
    if (rem == 0) return '$whole';
    return '$whole.${rem.toString().padLeft(decimalDigits, '0')}';
  }

  static int _pow10(int exp) {
    var r = 1;
    for (var i = 0; i < exp; i++) {
      r *= 10;
    }
    return r;
  }
}
