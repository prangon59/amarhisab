/// Timezone-independent calendar date stored in SQLite as `YYYY-MM-DD`.
///
/// Using local calendar dates ensures changing phone timezones never shifts
/// a transaction or recurring occurrence to the previous/next day.
final class LocalDate implements Comparable<LocalDate> {
  const LocalDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  factory LocalDate.today() {
    final now = DateTime.now();
    return LocalDate(now.year, now.month, now.day);
  }

  factory LocalDate.fromDateTime(DateTime dt) =>
      LocalDate(dt.year, dt.month, dt.day);

  factory LocalDate.parse(String iso) {
    final parts = iso.trim().split('-');
    if (parts.length != 3) {
      throw FormatException('Invalid LocalDate string: $iso');
    }
    final y = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final d = int.parse(parts[2]);
    if (m < 1 || m > 12 || d < 1 || d > daysInMonth(y, m)) {
      throw FormatException('Out-of-range LocalDate string: $iso');
    }
    return LocalDate(y, m, d);
  }

  static bool isLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);

  static int daysInMonth(int year, int month) {
    return switch (month) {
      1 || 3 || 5 || 7 || 8 || 10 || 12 => 31,
      4 || 6 || 9 || 11 => 30,
      2 => isLeapYear(year) ? 29 : 28,
      _ => throw ArgumentError.value(month, 'month', 'Must be 1..12'),
    };
  }

  /// Creates a date with [day] clamped to the valid length of `(year, month)`.
  factory LocalDate.clamped(int year, int month, int desiredDay) {
    final maxDay = daysInMonth(year, month);
    final safeDay = desiredDay < 1
        ? 1
        : (desiredDay > maxDay ? maxDay : desiredDay);
    return LocalDate(year, month, safeDay);
  }

  DateTime toDateTime() => DateTime(year, month, day);

  /// Dart weekday: Monday = 1 .. Saturday = 6, Sunday = 7.
  int get weekday => toDateTime().weekday;

  LocalDate addDays(int days) {
    final dt = DateTime(year, month, day + days);
    return LocalDate(dt.year, dt.month, dt.day);
  }

  /// Advances by [months] while preserving [anchorDay] (defaults to [day]).
  /// Example: Jan 31 with anchorDay 31 + 1 month -> Feb 28/29; + 2 months -> Mar 31.
  LocalDate addMonths(int months, {int? anchorDay}) {
    final totalMonths = (year * 12 + (month - 1)) + months;
    final newYear = totalMonths ~/ 12;
    final newMonth = (totalMonths % 12) + 1;
    return LocalDate.clamped(newYear, newMonth, anchorDay ?? day);
  }

  LocalDate addYears(int years, {int? anchorDay}) =>
      LocalDate.clamped(year + years, month, anchorDay ?? day);

  /// ISO-8601 date string (`YYYY-MM-DD`) used as SQLite text storage & sorting.
  String toIso() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  /// Period key (`YYYY-MM`).
  String toYearMonth() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  /// Formats for display according to user setting (`DD/MM/YYYY`, `MM/DD/YYYY`, `YYYY-MM-DD`).
  String format(String pattern) {
    final dd = day.toString().padLeft(2, '0');
    final mm = month.toString().padLeft(2, '0');
    final yyyy = year.toString().padLeft(4, '0');
    return switch (pattern) {
      'MM/DD/YYYY' => '$mm/$dd/$yyyy',
      'YYYY-MM-DD' => '$yyyy-$mm-$dd',
      _ => '$dd/$mm/$yyyy',
    };
  }

  @override
  int compareTo(LocalDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  bool operator <(LocalDate other) => compareTo(other) < 0;
  bool operator <=(LocalDate other) => compareTo(other) <= 0;
  bool operator >(LocalDate other) => compareTo(other) > 0;
  bool operator >=(LocalDate other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      year == other.year &&
      month == other.month &&
      day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso();
}
