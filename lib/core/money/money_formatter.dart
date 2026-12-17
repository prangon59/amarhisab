import '../errors/domain_exception.dart';

enum NumberGroupingFormat {
  southAsian('south_asian'),
  international('international');

  const NumberGroupingFormat(this.storageKey);
  final String storageKey;

  static NumberGroupingFormat fromKey(String? raw) {
    return raw == international.storageKey ? international : southAsian;
  }
}

/// Exact 64-bit integer minor-unit money formatter & parser.
///
/// Floating-point types are never used for financial formatting or parsing.
abstract final class MoneyFormatter {
  /// Max 11 whole digits (99,99,99,99,999.99) so sums never overflow 64-bit int.
  static const int maxWholeDigits = 11;
  static const int maxMinorAmount = 9999999999999; // 99,99,99,99,999.99

  /// Formats [minorUnits] using [symbol], [decimalDigits] (0 or 2), and [grouping].
  ///
  /// Examples (BDT, 2 decimals, South Asian):
  /// - `10000000` -> `৳ 1,00,000.00`
  /// - `-50000` -> `-৳ 500.00`
  /// - `10000000` (showPlus: true) -> `+৳ 1,00,000.00`
  static String format(
    int minorUnits, {
    String symbol = '৳',
    int decimalDigits = 2,
    NumberGroupingFormat grouping = NumberGroupingFormat.southAsian,
    bool showPlus = false,
    bool includeSpaceAfterSymbol = true,
  }) {
    final isNegative = minorUnits < 0;
    final absMinor = isNegative ? -minorUnits : minorUnits;
    final divisor = _pow10(decimalDigits);
    final whole = absMinor ~/ divisor;
    final frac = absMinor % divisor;

    final groupedWhole = _groupDigits(whole.toString(), grouping);
    final numberPart = decimalDigits > 0
        ? '$groupedWhole.${frac.toString().padLeft(decimalDigits, '0')}'
        : groupedWhole;

    final sign = isNegative
        ? '-'
        : (showPlus && minorUnits > 0 ? '+' : '');
    final sep = includeSpaceAfterSymbol ? ' ' : '';
    return '$sign$symbol$sep$numberPart';
  }

  /// Formats without currency symbol (for CSV export or numeric input fields).
  static String formatPlain(
    int minorUnits, {
    int decimalDigits = 2,
    bool grouped = false,
    NumberGroupingFormat grouping = NumberGroupingFormat.international,
  }) {
    final isNegative = minorUnits < 0;
    final absMinor = isNegative ? -minorUnits : minorUnits;
    final divisor = _pow10(decimalDigits);
    final whole = absMinor ~/ divisor;
    final frac = absMinor % divisor;

    final wholeStr = grouped
        ? _groupDigits(whole.toString(), grouping)
        : whole.toString();
    final sign = isNegative ? '-' : '';
    if (decimalDigits == 0) return '$sign$wholeStr';
    return '$sign$wholeStr.${frac.toString().padLeft(decimalDigits, '0')}';
  }

  /// Parses a user-entered string (e.g. `"1,00,000.25"`, `"৳ 500"`, `"18.5"`)
  /// strictly into integer minor units. Throws [InvalidAmountException] or
  /// [AmountOverflowException] on malformed/out-of-range inputs.
  static int parseToMinor(
    String input, {
    int decimalDigits = 2,
    bool allowZero = false,
    bool allowNegative = false,
  }) {
    final cleaned = input
        .trim()
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .replaceAll(RegExp(r'[^0-9.\-]'), '');

    if (cleaned.isEmpty || cleaned == '-' || cleaned == '.' || cleaned == '-.') {
      throw const InvalidAmountException();
    }

    final isNegative = cleaned.startsWith('-');
    if (isNegative && !allowNegative) {
      throw const InvalidAmountException();
    }

    final unsigned = isNegative ? cleaned.substring(1) : cleaned;
    if (unsigned.contains('-')) {
      throw const InvalidAmountException();
    }

    final dotParts = unsigned.split('.');
    if (dotParts.length > 2) {
      throw const InvalidAmountException();
    }

    final rawWhole = dotParts[0].replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final wholeStr = rawWhole.isEmpty ? '0' : rawWhole;
    if (wholeStr.length > maxWholeDigits) {
      throw const AmountOverflowException();
    }

    final rawFrac = dotParts.length == 2 ? dotParts[1] : '';
    if (decimalDigits == 0 && rawFrac.isNotEmpty) {
      throw const InvalidAmountException('This currency does not support decimals.');
    }
    if (rawFrac.length > decimalDigits) {
      throw InvalidAmountException(
        'Enter at most $decimalDigits decimal places.',
      );
    }

    final whole = int.parse(wholeStr);
    final divisor = _pow10(decimalDigits);
    final frac = decimalDigits == 0
        ? 0
        : int.parse(rawFrac.padRight(decimalDigits, '0'));

    final magnitude = whole * divisor + frac;
    if (magnitude > maxMinorAmount) {
      throw const AmountOverflowException();
    }
    if (!allowZero && magnitude == 0) {
      throw const InvalidAmountException();
    }

    return isNegative ? -magnitude : magnitude;
  }

  static String _groupDigits(String digits, NumberGroupingFormat grouping) {
    if (digits.length <= 3) return digits;
    if (grouping == NumberGroupingFormat.international) {
      final buf = StringBuffer();
      final rem = digits.length % 3;
      if (rem > 0) {
        buf.write(digits.substring(0, rem));
        if (digits.length > rem) buf.write(',');
      }
      for (var i = rem; i < digits.length; i += 3) {
        if (i > rem) buf.write(',');
        buf.write(digits.substring(i, i + 3));
      }
      return buf.toString();
    }

    // South Asian grouping: last 3 digits, then groups of 2 (1,00,000)
    final lastThree = digits.substring(digits.length - 3);
    final head = digits.substring(0, digits.length - 3);
    final buf = StringBuffer();
    final rem = head.length % 2;
    if (rem > 0) {
      buf.write(head.substring(0, rem));
      if (head.length > rem) buf.write(',');
    }
    for (var i = rem; i < head.length; i += 2) {
      if (i > rem) buf.write(',');
      buf.write(head.substring(i, i + 2));
    }
    buf.write(',');
    buf.write(lastThree);
    return buf.toString();
  }

  static int _pow10(int exp) {
    var result = 1;
    for (var i = 0; i < exp; i++) {
      result *= 10;
    }
    return result;
  }
}
