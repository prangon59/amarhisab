import 'package:drift/drift.dart';

import '../../../data/database/app_database.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../domain/backup_codec.dart';

/// Reads/writes complete database snapshots for `.ahbackup` export and
/// atomic all-or-nothing SQLite restore.
class BackupService {
  const BackupService(this.db);

  final AppDatabase db;

  /// Exports all 8 tables (excluding PIN secrets and soft-deleted Undo rows)
  /// into a versioned `.ahbackup` JSON string (plain or AES-256-GCM encrypted).
  Future<String> exportToJsonString({
    String? password,
    String appVersion = '1.0.0',
    int pbkdf2Iterations = BackupCodec.defaultPbkdf2Iterations,
  }) async {
    final settings = await db.select(db.appSettings).get();
    final books = await db.select(db.books).get();
    final accounts = await db.select(db.accounts).get();
    final categories = await db.select(db.categories).get();
    final obligations = await db.select(db.obligations).get();
    final recurring = await db.select(db.recurringRules).get();
    final txs = await (db.select(db.transactions)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final budgets = await db.select(db.budgets).get();

    // Never include app-lock enabled state if device has no PIN on fresh install,
    // or keep user format preferences cleanly.
    final safeSettings = settings
        .where(
          (s) =>
              s.key != SettingKeys.appLockEnabled &&
              s.key != SettingKeys.biometricEnabled,
        )
        .map((s) => {'key': s.key, 'value': s.value})
        .toList();

    final payload = <String, dynamic>{
      'app_settings': safeSettings,
      'books': books
          .map(
            (b) => {
              'id': b.id,
              'name': b.name,
              'book_type': b.bookType,
              'icon': b.icon,
              'color': b.color,
              'is_archived': b.isArchived ? 1 : 0,
              'sort_order': b.sortOrder,
              'created_at': b.createdAt,
              'updated_at': b.updatedAt,
            },
          )
          .toList(),
      'accounts': accounts
          .map(
            (a) => {
              'id': a.id,
              'book_id': a.bookId,
              'name': a.name,
              'type': a.type,
              'opening_balance_minor': a.openingBalanceMinor,
              'icon': a.icon,
              'color': a.color,
              'is_archived': a.isArchived ? 1 : 0,
              'sort_order': a.sortOrder,
              'created_at': a.createdAt,
              'updated_at': a.updatedAt,
            },
          )
          .toList(),
      'categories': categories
          .map(
            (c) => {
              'id': c.id,
              'book_id': c.bookId,
              'name': c.name,
              'type': c.type,
              'icon': c.icon,
              'color': c.color,
              'is_default': c.isDefault ? 1 : 0,
              'is_archived': c.isArchived ? 1 : 0,
              'sort_order': c.sortOrder,
              'created_at': c.createdAt,
              'updated_at': c.updatedAt,
            },
          )
          .toList(),
      'obligations': obligations
          .map(
            (o) => {
              'id': o.id,
              'book_id': o.bookId,
              'person_name': o.personName,
              'phone': o.phone,
              'kind': o.kind,
              'due_date': o.dueDate,
              'note': o.note,
              'status': o.status,
              'created_at': o.createdAt,
              'updated_at': o.updatedAt,
            },
          )
          .toList(),
      'recurring_rules': recurring
          .map(
            (r) => {
              'id': r.id,
              'book_id': r.bookId,
              'type': r.type,
              'amount_minor': r.amountMinor,
              'fee_minor': r.feeMinor,
              'category_id': r.categoryId,
              'account_id': r.accountId,
              'to_account_id': r.toAccountId,
              'note': r.note,
              'frequency': r.frequency,
              'interval_count': r.intervalCount,
              'anchor_day': r.anchorDay,
              'start_date': r.startDate,
              'end_date': r.endDate,
              'next_run_date': r.nextRunDate,
              'is_active': r.isActive ? 1 : 0,
              'created_at': r.createdAt,
              'updated_at': r.updatedAt,
            },
          )
          .toList(),
      'transactions': txs
          .map(
            (t) => {
              'id': t.id,
              'book_id': t.bookId,
              'type': t.type,
              'amount_minor': t.amountMinor,
              'fee_minor': t.feeMinor,
              'account_id': t.accountId,
              'to_account_id': t.toAccountId,
              'category_id': t.categoryId,
              'obligation_id': t.obligationId,
              'batch_id': t.batchId,
              'is_opening': t.isOpening ? 1 : 0,
              'recurring_rule_id': t.recurringRuleId,
              'recurring_occurrence_date': t.recurringOccurrenceDate,
              'tx_date': t.txDate,
              'note': t.note,
              'deleted_at': null,
              'created_at': t.createdAt,
              'updated_at': t.updatedAt,
            },
          )
          .toList(),
      'budgets': budgets
          .map(
            (b) => {
              'id': b.id,
              'book_id': b.bookId,
              'category_id': b.categoryId,
              'year_month': b.yearMonth,
              'limit_minor': b.limitMinor,
              'warning_percent': b.warningPercent,
              'created_at': b.createdAt,
              'updated_at': b.updatedAt,
            },
          )
          .toList(),
    };

    final encoded = await BackupCodec.encodeBackup(
      payload: payload,
      appVersion: appVersion,
      password: password,
      pbkdf2Iterations: pbkdf2Iterations,
    );

    final now = DateTime.now().toUtc().toIso8601String();
    await db.settingsDao.setValue(SettingKeys.lastBackupAt, now);
    await db.settingsDao.setValue(SettingKeys.txSinceBackup, '0');
    await db.settingsDao.setValue(SettingKeys.backupReminderSnoozedUntil, '');

    return encoded;
  }

  /// Atomically replaces all local database rows with a validated [BackupPreview].
  /// Any failure rolls back the entire SQLite transaction leaving existing data untouched.
  Future<void> applyValidatedRestore(BackupPreview preview) async {
    final p = preview.validatedPayload;
    final now = DateTime.now().toUtc().toIso8601String();

    await db.transaction(() async {
      // Preserve device-local App Lock flags so restoring never locks out a fresh device
      final lockEnabled =
          await db.settingsDao.getValue(SettingKeys.appLockEnabled) ?? 'false';
      final bioEnabled =
          await db.settingsDao.getValue(SettingKeys.biometricEnabled) ?? 'false';

      // Delete existing rows in child-first FK order
      await db.delete(db.transactions).go();
      await db.delete(db.budgets).go();
      await db.delete(db.recurringRules).go();
      await db.delete(db.obligations).go();
      await db.delete(db.categories).go();
      await db.delete(db.accounts).go();
      await db.delete(db.books).go();
      await db.delete(db.appSettings).go();

      // Insert restored rows in parent-first FK order
      await db.batch((batch) {
        final books = (p['books'] as List).cast<Map<String, dynamic>>();
        batch.insertAll(db.books, [
          for (final b in books)
            BooksCompanion.insert(
              id: b['id'] as String,
              name: b['name'] as String,
              bookType: b['book_type'] as String,
              icon: b['icon'] as String,
              color: b['color'] as int,
              isArchived: Value(b['is_archived'] == 1 || b['is_archived'] == true),
              sortOrder: Value((b['sort_order'] as int?) ?? 0),
              createdAt: b['created_at'] as String,
              updatedAt: b['updated_at'] as String,
            ),
        ]);

        final accounts = (p['accounts'] as List).cast<Map<String, dynamic>>();
        batch.insertAll(db.accounts, [
          for (final a in accounts)
            AccountsCompanion.insert(
              id: a['id'] as String,
              bookId: a['book_id'] as String,
              name: a['name'] as String,
              type: a['type'] as String,
              openingBalanceMinor: Value((a['opening_balance_minor'] as int?) ?? 0),
              icon: a['icon'] as String,
              color: a['color'] as int,
              isArchived: Value(a['is_archived'] == 1 || a['is_archived'] == true),
              sortOrder: Value((a['sort_order'] as int?) ?? 0),
              createdAt: a['created_at'] as String,
              updatedAt: a['updated_at'] as String,
            ),
        ]);

        final categories =
            (p['categories'] as List).cast<Map<String, dynamic>>();
        batch.insertAll(db.categories, [
          for (final c in categories)
            CategoriesCompanion.insert(
              id: c['id'] as String,
              bookId: c['book_id'] as String,
              name: c['name'] as String,
              type: c['type'] as String,
              icon: c['icon'] as String,
              color: c['color'] as int,
              isDefault: Value(c['is_default'] == 1 || c['is_default'] == true),
              isArchived: Value(c['is_archived'] == 1 || c['is_archived'] == true),
              sortOrder: Value((c['sort_order'] as int?) ?? 0),
              createdAt: c['created_at'] as String,
              updatedAt: c['updated_at'] as String,
            ),
        ]);

        final obligations =
            (p['obligations'] as List).cast<Map<String, dynamic>>();
        batch.insertAll(db.obligations, [
          for (final o in obligations)
            ObligationsCompanion.insert(
              id: o['id'] as String,
              bookId: o['book_id'] as String,
              personName: o['person_name'] as String,
              phone: Value(o['phone'] as String?),
              kind: o['kind'] as String,
              dueDate: Value(o['due_date'] as String?),
              note: Value(o['note'] as String?),
              status: o['status'] as String,
              createdAt: o['created_at'] as String,
              updatedAt: o['updated_at'] as String,
            ),
        ]);

        final rules =
            (p['recurring_rules'] as List).cast<Map<String, dynamic>>();
        batch.insertAll(db.recurringRules, [
          for (final r in rules)
            RecurringRulesCompanion.insert(
              id: r['id'] as String,
              bookId: r['book_id'] as String,
              type: r['type'] as String,
              amountMinor: r['amount_minor'] as int,
              feeMinor: Value((r['fee_minor'] as int?) ?? 0),
              categoryId: Value(r['category_id'] as String?),
              accountId: r['account_id'] as String,
              toAccountId: Value(r['to_account_id'] as String?),
              note: Value(r['note'] as String?),
              frequency: r['frequency'] as String,
              intervalCount: Value((r['interval_count'] as int?) ?? 1),
              anchorDay: Value(r['anchor_day'] as int?),
              startDate: r['start_date'] as String,
              endDate: Value(r['end_date'] as String?),
              nextRunDate: r['next_run_date'] as String,
              isActive: Value(r['is_active'] == 1 || r['is_active'] == true),
              createdAt: r['created_at'] as String,
              updatedAt: r['updated_at'] as String,
            ),
        ]);

        final txs = (p['transactions'] as List).cast<Map<String, dynamic>>();
        batch.insertAll(db.transactions, [
          for (final t in txs)
            TransactionsCompanion.insert(
              id: t['id'] as String,
              bookId: t['book_id'] as String,
              type: t['type'] as String,
              amountMinor: t['amount_minor'] as int,
              feeMinor: Value((t['fee_minor'] as int?) ?? 0),
              accountId: Value(t['account_id'] as String?),
              toAccountId: Value(t['to_account_id'] as String?),
              categoryId: Value(t['category_id'] as String?),
              obligationId: Value(t['obligation_id'] as String?),
              batchId: Value(t['batch_id'] as String?),
              isOpening: Value(t['is_opening'] == 1 || t['is_opening'] == true),
              recurringRuleId: Value(t['recurring_rule_id'] as String?),
              recurringOccurrenceDate:
                  Value(t['recurring_occurrence_date'] as String?),
              txDate: t['tx_date'] as String,
              note: Value(t['note'] as String?),
              deletedAt: const Value(null),
              createdAt: t['created_at'] as String,
              updatedAt: t['updated_at'] as String,
            ),
        ]);

        final budgets = (p['budgets'] as List).cast<Map<String, dynamic>>();
        batch.insertAll(db.budgets, [
          for (final b in budgets)
            BudgetsCompanion.insert(
              id: b['id'] as String,
              bookId: b['book_id'] as String,
              categoryId: b['category_id'] as String,
              yearMonth: b['year_month'] as String,
              limitMinor: b['limit_minor'] as int,
              warningPercent: Value((b['warning_percent'] as int?) ?? 80),
              createdAt: b['created_at'] as String,
              updatedAt: b['updated_at'] as String,
            ),
        ]);

        final settings =
            (p['app_settings'] as List).cast<Map<String, dynamic>>();
        final merged = <String, String>{
          for (final s in settings) s['key'] as String: s['value'] as String,
          SettingKeys.onboardingCompleted: 'true',
          SettingKeys.lastBackupAt: now,
          SettingKeys.txSinceBackup: '0',
          SettingKeys.appLockEnabled: lockEnabled,
          SettingKeys.biometricEnabled: bioEnabled,
        };
        batch.insertAll(db.appSettings, [
          for (final e in merged.entries)
            AppSettingsCompanion.insert(key: e.key, value: e.value),
        ]);
      });

      final fkViolations =
          await db.customSelect('PRAGMA foreign_key_check;').get();
      if (fkViolations.isNotEmpty) {
        throw const CorruptBackupException(
          'Foreign key integrity check failed during restore; rolled back safely.',
        );
      }
    });
  }
}
