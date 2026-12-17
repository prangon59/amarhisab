import 'local_date.dart';

/// Inclusive calendar range `[start, end]` used identically across
/// Dashboard, Reports, and Monthly Budgets.
final class DatePeriod {
  const DatePeriod({
    required this.yearMonth,
    required this.start,
    required this.end,
  });

  /// Canonical key (`YYYY-MM`) identifying the monthly budget/report period.
  final String yearMonth;
  final LocalDate start;
  final LocalDate end;

  bool contains(LocalDate date) => date >= start && date <= end;

  @override
  bool operator ==(Object other) =>
      other is DatePeriod &&
      yearMonth == other.yearMonth &&
      start == other.start &&
      end == other.end;

  @override
  int get hashCode => Object.hash(yearMonth, start, end);

  @override
  String toString() => 'DatePeriod($yearMonth: $start .. $end)';
}

/// Shared period & calendar boundary helper.
abstract final class PeriodCalculator {
  /// Returns the monthly [DatePeriod] for a given `year` & `month` (`1..12`),
  /// aligned to [firstDayOfMonth] (`1..28`, default `1`).
  ///
  /// - When `firstDayOfMonth == 1`: `YYYY-MM-01` .. `YYYY-MM-<lastDay>`.
  /// - When `firstDayOfMonth == D` (`2..28`): `YYYY-MM-D` .. `(nextMonth)-(D-1)`.
  static DatePeriod monthPeriod(
    int year,
    int month, {
    int firstDayOfMonth = 1,
  }) {
    final startDay = firstDayOfMonth.clamp(1, 28);
    final start = LocalDate.clamped(year, month, startDay);
    final LocalDate end;
    if (startDay == 1) {
      end = LocalDate(year, month, LocalDate.daysInMonth(year, month));
    } else {
      final nextStart = start.addMonths(1, anchorDay: startDay);
      end = nextStart.addDays(-1);
    }
    return DatePeriod(
      yearMonth: start.toYearMonth(),
      start: start,
      end: end,
    );
  }

  /// Resolves the monthly [DatePeriod] containing [date] for [firstDayOfMonth].
  ///
  /// Example: `firstDayOfMonth = 25`, `date = 2026-12-10` -> period `2026-11`
  /// (`2026-11-25 .. 2026-12-24`).
  static DatePeriod periodForDate(
    LocalDate date, {
    int firstDayOfMonth = 1,
  }) {
    final startDay = firstDayOfMonth.clamp(1, 28);
    if (startDay == 1 || date.day >= startDay) {
      return monthPeriod(date.year, date.month, firstDayOfMonth: startDay);
    }
    final prevMonth = LocalDate(date.year, date.month, 1).addMonths(-1);
    return monthPeriod(
      prevMonth.year,
      prevMonth.month,
      firstDayOfMonth: startDay,
    );
  }

  /// Parses a `YYYY-MM` key into its [DatePeriod].
  static DatePeriod periodFromYearMonth(
    String yearMonth, {
    int firstDayOfMonth = 1,
  }) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) {
      throw FormatException('Invalid yearMonth: $yearMonth');
    }
    return monthPeriod(
      int.parse(parts[0]),
      int.parse(parts[1]),
      firstDayOfMonth: firstDayOfMonth,
    );
  }

  /// Shifts a `YYYY-MM` period by [deltaMonths] (e.g. `-1` for previous month).
  static DatePeriod shiftMonth(
    String yearMonth,
    int deltaMonths, {
    int firstDayOfMonth = 1,
  }) {
    final current = periodFromYearMonth(
      yearMonth,
      firstDayOfMonth: firstDayOfMonth,
    );
    final shifted = current.start.addMonths(
      deltaMonths,
      anchorDay: firstDayOfMonth.clamp(1, 28),
    );
    return monthPeriod(
      shifted.year,
      shifted.month,
      firstDayOfMonth: firstDayOfMonth,
    );
  }

  /// Returns the 7-day week `[start, end]` containing [date],
  /// starting on [firstDayOfWeek] (Dart weekday: 1=Mon .. 6=Sat, 7=Sun).
  /// Default is `6` (Saturday) for Bangladesh.
  static DatePeriod weekForDate(LocalDate date, {int firstDayOfWeek = 6}) {
    final startWeekday = firstDayOfWeek.clamp(1, 7);
    final diff = (date.weekday - startWeekday + 7) % 7;
    final start = date.addDays(-diff);
    final end = start.addDays(6);
    return DatePeriod(
      yearMonth: start.toYearMonth(),
      start: start,
      end: end,
    );
  }

  /// Advances a recurring occurrence date by frequency + interval count,
  /// preserving [anchorDay] across shorter months (e.g. Jan 31 -> Feb 28 -> Mar 31).
  static LocalDate nextRecurringDate({
    required LocalDate currentDate,
    required String frequency,
    int intervalCount = 1,
    int? anchorDay,
  }) {
    final step = intervalCount < 1 ? 1 : intervalCount;
    return switch (frequency) {
      'daily' => currentDate.addDays(step),
      'weekly' => currentDate.addDays(step * 7),
      'monthly' => currentDate.addMonths(step, anchorDay: anchorDay ?? currentDate.day),
      'yearly' => currentDate.addYears(step, anchorDay: anchorDay ?? currentDate.day),
      _ => throw ArgumentError.value(frequency, 'frequency'),
    };
  }
}
