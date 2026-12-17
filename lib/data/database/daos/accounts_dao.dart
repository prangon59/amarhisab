import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/domain_exception.dart';
import '../app_database.dart';
import '../tables/schema_tables.dart';

part 'accounts_dao.g.dart';

@DriftAccessor(tables: [Accounts, Transactions, RecurringRules])
class AccountsDao extends DatabaseAccessor<AppDatabase>
    with _$AccountsDaoMixin {
  AccountsDao(super.db);

  static const _uuid = Uuid();

  Future<AccountRow?> getById(String id) {
    return (select(accounts)..where((a) => a.id.equals(id))).getSingleOrNull();
  }

  Future<List<AccountRow>> getActiveByBook(String bookId) {
    return (select(accounts)
          ..where((a) => a.bookId.equals(bookId) & a.isArchived.equals(false))
          ..orderBy([(a) => OrderingTerm.asc(a.sortOrder)]))
        .get();
  }

  Future<String> createAccount({
    required String bookId,
    required String name,
    required String type,
    required int openingBalanceMinor,
    required String icon,
    required int color,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const DuplicateNameException('Wallet name cannot be empty.');
    }
    final id = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();

    await transaction(() async {
      final existing = await getActiveByBook(bookId);
      final lower = trimmed.toLowerCase();
      if (existing.any((a) => a.name.trim().toLowerCase() == lower)) {
        throw DuplicateNameException('Wallet "$trimmed" already exists.');
      }
      await into(accounts).insert(
        AccountsCompanion.insert(
          id: id,
          bookId: bookId,
          name: trimmed,
          type: type,
          openingBalanceMinor: Value(openingBalanceMinor),
          icon: icon,
          color: color,
          sortOrder: Value(existing.length),
          createdAt: now,
          updatedAt: now,
        ),
      );
    });
    return id;
  }

  Future<void> updateAccount({
    required String accountId,
    required String name,
    required String type,
    required int openingBalanceMinor,
    required String icon,
    required int color,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const DuplicateNameException('Wallet name cannot be empty.');
    }
    final now = DateTime.now().toUtc().toIso8601String();

    await transaction(() async {
      final current = await getById(accountId);
      if (current == null) return;
      final siblings = await getActiveByBook(current.bookId);
      final lower = trimmed.toLowerCase();
      if (siblings.any(
        (a) => a.id != accountId && a.name.trim().toLowerCase() == lower,
      )) {
        throw DuplicateNameException('Wallet "$trimmed" already exists.');
      }
      await (update(accounts)..where((a) => a.id.equals(accountId))).write(
        AccountsCompanion(
          name: Value(trimmed),
          type: Value(type),
          openingBalanceMinor: Value(openingBalanceMinor),
          icon: Value(icon),
          color: Value(color),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<int> countTransactionsForAccount(String accountId) async {
    final row = await customSelect(
      'SELECT COUNT(*) AS cnt FROM transactions '
      'WHERE (account_id = ? OR to_account_id = ?) AND deleted_at IS NULL',
      variables: [
        Variable.withString(accountId),
        Variable.withString(accountId),
      ],
      readsFrom: {transactions},
    ).getSingle();
    return row.read<int>('cnt');
  }

  Future<int> countActiveRecurringRulesForAccount(String accountId) async {
    final row = await customSelect(
      'SELECT COUNT(*) AS cnt FROM recurring_rules '
      'WHERE (account_id = ? OR to_account_id = ?) AND is_active = 1',
      variables: [
        Variable.withString(accountId),
        Variable.withString(accountId),
      ],
      readsFrom: {recurringRules},
    ).getSingle();
    return row.read<int>('cnt');
  }

  Future<void> archiveAccount(String accountId) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await transaction(() async {
      final current = await getById(accountId);
      if (current == null || current.isArchived) return;
      final active = await getActiveByBook(current.bookId);
      if (active.length <= 1) {
        throw const LastAccountArchiveException();
      }
      await (update(accounts)..where((a) => a.id.equals(accountId))).write(
        AccountsCompanion(isArchived: const Value(true), updatedAt: Value(now)),
      );
    });
  }

  Future<void> unarchiveAccount(String accountId) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await (update(accounts)..where((a) => a.id.equals(accountId))).write(
      AccountsCompanion(isArchived: const Value(false), updatedAt: Value(now)),
    );
  }

  /// Hard-deletes an account ONLY if it has zero transactions and is not the
  /// last active account in its book.
  Future<void> deleteAccountIfUnused(String accountId) async {
    await transaction(() async {
      final current = await getById(accountId);
      if (current == null) return;
      final txCount = await countTransactionsForAccount(accountId);
      if (txCount > 0) {
        throw const AccountHasTransactionsException();
      }
      if (!current.isArchived) {
        final active = await getActiveByBook(current.bookId);
        if (active.length <= 1) {
          throw const LastAccountArchiveException();
        }
      }
      await (delete(accounts)..where((a) => a.id.equals(accountId))).go();
    });
  }
}
