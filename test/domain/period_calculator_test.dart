import 'package:amar_hisab/core/date/local_date.dart';
import 'package:amar_hisab/core/date/period_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocalDate & PeriodCalculator', () {
    test('standard firstDayOfMonth=1 computes exact month bounds including leap years', () {
      final febLeap = PeriodCalculator.monthPeriod(2024, 2);
      expect(febLeap.yearMonth, '2024-02');
      expect(febLeap.start, const LocalDate(2024, 2, 1));
      expect(febLeap.end, const LocalDate(2024, 2, 29));

      final febNormal = PeriodCalculator.monthPeriod(2026, 2);
      expect(febNormal.end, const LocalDate(2026, 2, 28));
    });

    test('custom salary day (25th) aligns periods across year boundary cleanly', () {
      final dec10 = const LocalDate(2026, 12, 10);
      final period = PeriodCalculator.periodForDate(dec10, firstDayOfMonth: 25);
      expect(period.yearMonth, '2026-11');
      expect(period.start, const LocalDate(2026, 11, 25));
      expect(period.end, const LocalDate(2026, 12, 24));

      final dec26 = const LocalDate(2026, 12, 26);
      final decPeriod = PeriodCalculator.periodForDate(dec26, firstDayOfMonth: 25);
      expect(decPeriod.yearMonth, '2026-12');
      expect(decPeriod.start, const LocalDate(2026, 12, 25));
      expect(decPeriod.end, const LocalDate(2027, 1, 24));
    });

    test('week starts Saturday (weekday=6) by default for Bangladesh', () {
      // 2026-12-17 is Thursday (weekday 4)
      final thu = const LocalDate(2026, 12, 17);
      final week = PeriodCalculator.weekForDate(thu, firstDayOfWeek: 6);
      expect(week.start, const LocalDate(2026, 12, 12)); // Saturday
      expect(week.end, const LocalDate(2026, 12, 18)); // Friday
    });

    test('recurring monthly anchorDay=31 clamps Feb 28/29 and restores Mar 31', () {
      final jan31 = const LocalDate(2026, 1, 31);
      final feb = PeriodCalculator.nextRecurringDate(
        currentDate: jan31,
        frequency: 'monthly',
        anchorDay: 31,
      );
      expect(feb, const LocalDate(2026, 2, 28));

      final mar = PeriodCalculator.nextRecurringDate(
        currentDate: feb,
        frequency: 'monthly',
        anchorDay: 31,
      );
      expect(mar, const LocalDate(2026, 3, 31));

      final apr = PeriodCalculator.nextRecurringDate(
        currentDate: mar,
        frequency: 'monthly',
        anchorDay: 31,
      );
      expect(apr, const LocalDate(2026, 4, 30));
    });

    test('formats LocalDate for DD/MM/YYYY, MM/DD/YYYY, and YYYY-MM-DD', () {
      final d = const LocalDate(2026, 12, 5);
      expect(d.format('DD/MM/YYYY'), '05/12/2026');
      expect(d.format('MM/DD/YYYY'), '12/05/2026');
      expect(d.format('YYYY-MM-DD'), '2026-12-05');
    });
  });
}
