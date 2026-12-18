import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/date/local_date.dart';
import '../../core/date/period_calculator.dart';
import '../services/app_lock_service.dart';
import 'app_database.dart';
import 'daos/budgets_dao.dart';
import 'daos/ledger_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/transactions_dao.dart';
import 'seed/database_seeder.dart';

/// Single database instance (overridden with [AppDatabase.inMemory] in tests).
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.openLocal();
  ref.onDispose(db.close);
  return db;
});

/// Singleton App Lock service (Keystore PIN + Biometrics).
final appLockServiceProvider = Provider<AppLockService>(
  (ref) => AppLockService(),
);

/// Tracks whether the App Lock overlay is currently blocking access.
final isAppLockedProvider = StateProvider<bool>((ref) => false);

/// Runs idempotent first-launch seeding, purges expired Undo rows,
/// runs duplicate-proof recurring catch-up, and initializes App Lock state.
final appBootstrapProvider = FutureProvider<int>((ref) async {
  final db = ref.watch(databaseProvider);
  await DatabaseSeeder.seedIfNeeded(db);
  await db.ledgerDao.purgeExpiredSoftDeletes();
  final postedRecurring = await db.recurringDao.processDueRules();

  final prefs = await db.settingsDao.getPreferences();
  if (prefs.appLockEnabled) {
    final hasPin = await ref.read(appLockServiceProvider).hasPinConfigured();
    if (hasPin) {
      ref.read(isAppLockedProvider.notifier).state = true;
    }
  }
  return postedRecurring;
});

/// Reactive app settings stream backed by `app_settings`.
final preferencesProvider = StreamProvider<AppPreferences>((ref) {
  final db = ref.watch(databaseProvider);
  return db.settingsDao.watchPreferences();
});

/// Reactive active books list (`Personal`, `Business`, plus custom books).
final activeBooksProvider = StreamProvider<List<BookRow>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.booksDao.watchActiveBooks();
});

/// Currently selected [BookRow] (defaults to Personal / first active book).
final activeBookRowProvider = Provider<BookRow?>((ref) {
  final books = ref.watch(activeBooksProvider).valueOrNull;
  if (books == null || books.isEmpty) return null;
  final activeId = ref.watch(preferencesProvider).valueOrNull?.activeBookId;
  if (activeId != null) {
    for (final book in books) {
      if (book.id == activeId) return book;
    }
  }
  return books.first;
});

/// Current calendar period aligned to the user's `first_day_of_month` setting.
final currentPeriodProvider = Provider<DatePeriod>((ref) {
  final firstDay =
      ref.watch(preferencesProvider).valueOrNull?.firstDayOfMonth ?? 1;
  return PeriodCalculator.periodForDate(
    LocalDate.today(),
    firstDayOfMonth: firstDay,
  );
});

/// Live Liquid Balance, External Assets, Liabilities, True Net Worth,
/// and current period Income/Expense for the active book.
final bookOverviewProvider = StreamProvider<BookOverview>((ref) {
  final db = ref.watch(databaseProvider);
  final book = ref.watch(activeBookRowProvider);
  final period = ref.watch(currentPeriodProvider);
  if (book == null) return Stream.value(BookOverview.empty);
  return db.ledgerDao.watchBookOverview(
    book.id,
    periodStartIso: period.start.toIso(),
    periodEndIso: period.end.toIso(),
  );
});

/// Live active accounts (wallets) with computed balances in the active book.
final activeAccountsProvider = StreamProvider<List<AccountWithBalance>>((ref) {
  final db = ref.watch(databaseProvider);
  final book = ref.watch(activeBookRowProvider);
  if (book == null) return Stream.value(const []);
  return db.ledgerDao.watchAccountsWithBalances(book.id);
});

/// All accounts (including archived) with balances in the active book.
final allAccountsProvider = StreamProvider<List<AccountWithBalance>>((ref) {
  final db = ref.watch(databaseProvider);
  final book = ref.watch(activeBookRowProvider);
  if (book == null) return Stream.value(const []);
  return db.ledgerDao.watchAccountsWithBalances(
    book.id,
    includeArchived: true,
  );
});

/// Active categories in the active book filtered by type (`'expense'`|`'income'`),
/// sorted by most-used first for `<10s` transaction entry.
final frequentCategoriesProvider =
    StreamProvider.family<List<CategoryRow>, String>((ref, type) {
      final db = ref.watch(databaseProvider);
      final book = ref.watch(activeBookRowProvider);
      if (book == null) return Stream.value(const []);
      return db.categoriesDao.watchCategories(
        book.id,
        type: type,
        sortByFrequency: true,
      );
    });

/// All categories (including archived) in the active book for Categories screen.
final allCategoriesProvider =
    StreamProvider.family<List<CategoryRow>, String>((ref, type) {
      final db = ref.watch(databaseProvider);
      final book = ref.watch(activeBookRowProvider);
      if (book == null) return Stream.value(const []);
      return db.categoriesDao.watchCategories(
        book.id,
        type: type,
        includeArchived: true,
      );
    });

/// Latest 5 transactions in the active book for Dashboard.
final recentTransactionsProvider = StreamProvider<List<TransactionDetail>>((ref) {
  final db = ref.watch(databaseProvider);
  final book = ref.watch(activeBookRowProvider);
  if (book == null) return Stream.value(const []);
  return db.transactionsDao.watchRecentTransactions(book.id, limit: 5);
});

/// Live filter state for Transaction History tab.
final historyFilterProvider = StateProvider<HistoryFilter>(
  (ref) => const HistoryFilter(),
);

/// Filtered & sorted transactions in the active book for History tab.
final filteredTransactionsProvider = StreamProvider<List<TransactionDetail>>((ref) {
  final db = ref.watch(databaseProvider);
  final book = ref.watch(activeBookRowProvider);
  final filter = ref.watch(historyFilterProvider);
  if (book == null) return Stream.value(const []);
  return db.transactionsDao.watchFilteredTransactions(book.id, filter);
});

/// Live Baki & Investments summaries in the active book.
final obligationsProvider = StreamProvider<List<ObligationSummary>>((ref) {
  final db = ref.watch(databaseProvider);
  final book = ref.watch(activeBookRowProvider);
  if (book == null) return Stream.value(const []);
  return db.ledgerDao.watchObligationSummaries(book.id);
});

/// Activity ledger for a single Baki/Investment obligation.
final obligationLedgerProvider =
    StreamProvider.family<List<TransactionDetail>, String>((ref, obligationId) {
      final db = ref.watch(databaseProvider);
      return db.transactionsDao.watchTransactionsForObligation(obligationId);
    });

/// Current month's budget progress for Dashboard alert highlights.
final currentPeriodBudgetsProvider = StreamProvider<List<BudgetProgress>>((ref) {
  final db = ref.watch(databaseProvider);
  final book = ref.watch(activeBookRowProvider);
  final period = ref.watch(currentPeriodProvider);
  if (book == null) return Stream.value(const []);
  return db.budgetsDao.watchBudgetsForPeriod(
    bookId: book.id,
    yearMonth: period.yearMonth,
    periodStartIso: period.start.toIso(),
    periodEndIso: period.end.toIso(),
  );
});

/// Determines whether the non-intrusive Dashboard Backup Reminder banner is due.
final shouldShowBackupReminderProvider = FutureProvider<bool>((ref) async {
  final prefs = ref.watch(preferencesProvider).valueOrNull;
  if (prefs == null || !prefs.backupReminderEnabled) return false;

  final db = ref.watch(databaseProvider);
  final snoozed =
      await db.settingsDao.getValue(SettingKeys.backupReminderSnoozedUntil);
  if (snoozed != null && snoozed.isNotEmpty) {
    final until = DateTime.tryParse(snoozed);
    if (until != null && DateTime.now().toUtc().isBefore(until)) {
      return false;
    }
  }

  if (prefs.lastBackupAt == null) {
    return prefs.txSinceBackup >= 5;
  }
  final last = DateTime.tryParse(prefs.lastBackupAt!);
  final daysSince = last != null ? DateTime.now().toUtc().difference(last).inDays : 0;
  return daysSince >= 14 || prefs.txSinceBackup >= 25;
});
