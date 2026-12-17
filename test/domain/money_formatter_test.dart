import 'package:amar_hisab/core/errors/domain_exception.dart';
import 'package:amar_hisab/core/money/money_expression.dart';
import 'package:amar_hisab/core/money/money_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyFormatter — South Asian & International integer formatting', () {
    test('formats South Asian grouping accurately across lakh & crore scales', () {
      expect(MoneyFormatter.format(0), '৳ 0.00');
      expect(MoneyFormatter.format(5025), '৳ 50.25');
      expect(MoneyFormatter.format(100000), '৳ 1,000.00');
      expect(MoneyFormatter.format(10000000), '৳ 1,00,000.00');
      expect(MoneyFormatter.format(20000000), '৳ 2,00,000.00');
      expect(MoneyFormatter.format(50000000), '৳ 5,00,000.00');
      expect(MoneyFormatter.format(12345678900), '৳ 12,34,56,789.00');
      expect(MoneyFormatter.format(9999999999999), '৳ 99,99,99,99,999.99');
    });

    test('formats negative and explicit plus signs cleanly', () {
      expect(MoneyFormatter.format(-50000), '-৳ 500.00');
      expect(MoneyFormatter.format(2500000, showPlus: true), '+৳ 25,000.00');
      expect(MoneyFormatter.format(0, showPlus: true), '৳ 0.00');
    });

    test('formats International grouping accurately', () {
      expect(
        MoneyFormatter.format(
          10000000,
          symbol: r'$',
          grouping: NumberGroupingFormat.international,
        ),
        r'$ 100,000.00',
      );
      expect(
        MoneyFormatter.format(
          12345678905,
          symbol: r'$',
          grouping: NumberGroupingFormat.international,
        ),
        r'$ 123,456,789.05',
      );
    });

    test('parses formatted strings strictly into integer minor units', () {
      expect(MoneyFormatter.parseToMinor('1,00,000.25'), 10000025);
      expect(MoneyFormatter.parseToMinor('৳ 18.5'), 1850);
      expect(MoneyFormatter.parseToMinor('250'), 25000);
      expect(MoneyFormatter.parseToMinor('0', allowZero: true), 0);
      expect(
        MoneyFormatter.parseToMinor('-500.50', allowNegative: true),
        -50050,
      );
    });

    test('rejects invalid, zero, negative, or overflowing amounts', () {
      expect(
        () => MoneyFormatter.parseToMinor('0'),
        throwsA(isA<InvalidAmountException>()),
      );
      expect(
        () => MoneyFormatter.parseToMinor('-100'),
        throwsA(isA<InvalidAmountException>()),
      );
      expect(
        () => MoneyFormatter.parseToMinor('12.345'),
        throwsA(isA<InvalidAmountException>()),
      );
      expect(
        () => MoneyFormatter.parseToMinor('100000000000'),
        throwsA(isA<AmountOverflowException>()),
      );
    });
  });

  group('MoneyExpression — Pure integer calculator math', () {
    test('evaluates addition, subtraction, multiplication, and division cleanly', () {
      expect(MoneyExpression.evaluateToMinor('120 + 45'), 16500);
      expect(MoneyExpression.evaluateToDisplay('120 + 45'), '165');
      expect(MoneyExpression.evaluateToMinor('100.50 × 2'), 20100);
      expect(MoneyExpression.evaluateToDisplay('100.50 × 2'), '201');
      expect(MoneyExpression.evaluateToMinor('100 ÷ 3'), 3333);
      expect(MoneyExpression.evaluateToDisplay('18.50 + 1000'), '1018.50');
      expect(MoneyExpression.evaluateToMinor('50 − 100'), 0);
      expect(MoneyExpression.evaluateToMinor('100 ÷ 0'), 10000);
    });
  });
}
