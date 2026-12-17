import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/date/local_date.dart';
import '../../core/date/period_calculator.dart';
import 'app_database.dart';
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

/// Runs idempotent first-launch seeding and cleans up any expired Undo rows.
final appBootstrapProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(databaseProvider);
  await DatabaseSeeder.seedIfNeeded(db);
  await db.ledgerDao.purgeExpiredSoftDeletes();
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
