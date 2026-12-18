import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/accounts_dao.dart';
import 'daos/books_dao.dart';
import 'daos/budgets_dao.dart';
import 'daos/categories_dao.dart';
import 'daos/ledger_dao.dart';
import 'daos/obligations_dao.dart';
import 'daos/recurring_dao.dart';
import 'daos/reports_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/transactions_dao.dart';
import 'tables/schema_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    AppSettings,
    Books,
    Accounts,
    Categories,
    Obligations,
    RecurringRules,
    Transactions,
    Budgets,
  ],
  daos: [
    SettingsDao,
    BooksDao,
    AccountsDao,
    CategoriesDao,
    TransactionsDao,
    ObligationsDao,
    ReportsDao,
    BudgetsDao,
    RecurringDao,
    LedgerDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the persistent local SQLite database file on Android/iOS.
  factory AppDatabase.openLocal() {
    return AppDatabase(
      LazyDatabase(() async {
        final dir = await getApplicationDocumentsDirectory();
        final file = File(p.join(dir.path, 'amar_hisab.sqlite'));
        return NativeDatabase.createInBackground(file);
      }),
    );
  }

  /// Opens an isolated real SQLite database in RAM for automated tests.
  /// Uses [closeStreamsSynchronously] so Drift cleans up cleanly inside `flutter_test`.
  factory AppDatabase.inMemory() => AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexes();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
      await customStatement('PRAGMA journal_mode = WAL;');
      await customStatement('PRAGMA synchronous = NORMAL;');
    },
  );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_book_date '
      'ON transactions(book_id, tx_date DESC) WHERE deleted_at IS NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_account '
      'ON transactions(account_id) WHERE deleted_at IS NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_to_account '
      'ON transactions(to_account_id) '
      'WHERE to_account_id IS NOT NULL AND deleted_at IS NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_category '
      'ON transactions(category_id) '
      'WHERE category_id IS NOT NULL AND deleted_at IS NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_obligation '
      'ON transactions(obligation_id) WHERE obligation_id IS NOT NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_batch '
      'ON transactions(batch_id) WHERE batch_id IS NOT NULL;',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_tx_recurring_unique '
      'ON transactions(recurring_rule_id, recurring_occurrence_date) '
      'WHERE recurring_rule_id IS NOT NULL;',
    );
  }
}
