import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money_formatter.dart';
import '../app_database.dart';
import '../tables/schema_tables.dart';

part 'settings_dao.g.dart';

abstract final class SettingKeys {
  static const activeBookId = 'active_book_id';
  static const currencyCode = 'currency_code';
  static const currencySymbol = 'currency_symbol';
  static const decimalDigits = 'decimal_digits';
  static const numberFormat = 'number_format';
  static const dateFormat = 'date_format';
  static const firstDayOfWeek = 'first_day_of_week';
  static const firstDayOfMonth = 'first_day_of_month';
  static const themeMode = 'theme_mode';
  static const locale = 'locale';
  static const onboardingCompleted = 'onboarding_completed';
  static const lastBackupAt = 'last_backup_at';
  static const txSinceBackup = 'tx_since_backup';
  static const backupReminderEnabled = 'backup_reminder_enabled';
  static const backupReminderSnoozedUntil = 'backup_reminder_snoozed_until';
  static const appLockEnabled = 'app_lock_enabled';
  static const biometricEnabled = 'biometric_enabled';
  static const lockTimeoutSeconds = 'lock_timeout_seconds';
  static const hideBalances = 'hide_balances';
}

@immutable
class AppPreferences {
  const AppPreferences({
    this.activeBookId,
    this.currencyCode = 'BDT',
    this.currencySymbol = '৳',
    this.decimalDigits = 2,
    this.numberFormat = NumberGroupingFormat.southAsian,
    this.dateFormat = 'DD/MM/YYYY',
    this.firstDayOfWeek = 6, // Saturday
    this.firstDayOfMonth = 1,
    this.themeMode = ThemeMode.system,
    this.locale = 'en',
    this.onboardingCompleted = false,
    this.hideBalances = false,
    this.backupReminderEnabled = true,
    this.txSinceBackup = 0,
    this.lastBackupAt,
    this.appLockEnabled = false,
    this.biometricEnabled = false,
    this.lockTimeoutSeconds = 0,
  });

  final String? activeBookId;
  final String currencyCode;
  final String currencySymbol;
  final int decimalDigits;
  final NumberGroupingFormat numberFormat;
  final String dateFormat;
  final int firstDayOfWeek;
  final int firstDayOfMonth;
  final ThemeMode themeMode;
  final String locale;
  final bool onboardingCompleted;
  final bool hideBalances;
  final bool backupReminderEnabled;
  final int txSinceBackup;
  final String? lastBackupAt;
  final bool appLockEnabled;
  final bool biometricEnabled;
  final int lockTimeoutSeconds;

  String formatMoney(
    int minorUnits, {
    bool showPlus = false,
    bool maskIfHidden = false,
  }) {
    if (maskIfHidden && hideBalances) {
      return '$currencySymbol ••••••';
    }
    return MoneyFormatter.format(
      minorUnits,
      symbol: currencySymbol,
      decimalDigits: decimalDigits,
      grouping: numberFormat,
      showPlus: showPlus,
    );
  }

  factory AppPreferences.fromMap(Map<String, String> map) {
    ThemeMode parseTheme(String? v) => switch (v) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    return AppPreferences(
      activeBookId: map[SettingKeys.activeBookId],
      currencyCode: map[SettingKeys.currencyCode] ?? 'BDT',
      currencySymbol: map[SettingKeys.currencySymbol] ?? '৳',
      decimalDigits: int.tryParse(map[SettingKeys.decimalDigits] ?? '') ?? 2,
      numberFormat: NumberGroupingFormat.fromKey(map[SettingKeys.numberFormat]),
      dateFormat: map[SettingKeys.dateFormat] ?? 'DD/MM/YYYY',
      firstDayOfWeek: int.tryParse(map[SettingKeys.firstDayOfWeek] ?? '') ?? 6,
      firstDayOfMonth:
          (int.tryParse(map[SettingKeys.firstDayOfMonth] ?? '') ?? 1)
              .clamp(1, 28),
      themeMode: parseTheme(map[SettingKeys.themeMode]),
      locale: map[SettingKeys.locale] ?? 'en',
      onboardingCompleted: map[SettingKeys.onboardingCompleted] == 'true',
      hideBalances: map[SettingKeys.hideBalances] == 'true',
      backupReminderEnabled:
          map[SettingKeys.backupReminderEnabled] != 'false',
      txSinceBackup: int.tryParse(map[SettingKeys.txSinceBackup] ?? '') ?? 0,
      lastBackupAt: map[SettingKeys.lastBackupAt],
      appLockEnabled: map[SettingKeys.appLockEnabled] == 'true',
      biometricEnabled: map[SettingKeys.biometricEnabled] == 'true',
      lockTimeoutSeconds:
          int.tryParse(map[SettingKeys.lockTimeoutSeconds] ?? '') ?? 0,
    );
  }
}

@DriftAccessor(tables: [AppSettings])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  Stream<AppPreferences> watchPreferences() {
    return select(appSettings).watch().map((rows) {
      final map = {for (final r in rows) r.key: r.value};
      return AppPreferences.fromMap(map);
    });
  }

  Future<AppPreferences> getPreferences() async {
    final rows = await select(appSettings).get();
    final map = {for (final r in rows) r.key: r.value};
    return AppPreferences.fromMap(map);
  }

  Future<String?> getValue(String key) async {
    final row = await (select(appSettings)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setValue(String key, String value) async {
    await into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(key: key, value: value),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) {
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    return setValue(SettingKeys.themeMode, raw);
  }

  Future<void> setActiveBookId(String bookId) =>
      setValue(SettingKeys.activeBookId, bookId);

  Future<void> setHideBalances(bool hide) =>
      setValue(SettingKeys.hideBalances, hide ? 'true' : 'false');
}
