import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/domain_exception.dart';
import '../app_database.dart';
import '../tables/schema_tables.dart';
import 'settings_dao.dart';

part 'transactions_dao.g.dart';

enum HistorySort { newest, oldest, highestAmount, lowestAmount }

class HistoryFilter {
  const HistoryFilter({
    this.searchQuery = '',
    this.typeGroup = 'all', // all | expense | income | transfer | obligations
    this.accountId,
    this.categoryId,
    this.startDateIso,
    this.endDateIso,
    this.sort = HistorySort.newest,
  });

  final String searchQuery;
  final String typeGroup;
  final String? accountId;
  final String? categoryId;
  final String? startDateIso;
  final String? endDateIso;
  final HistorySort sort;

  bool get hasActiveFilters =>
      typeGroup != 'all' ||
      accountId != null ||
      categoryId != null ||
      startDateIso != null ||
      endDateIso != null;

  HistoryFilter copyWith({
    String? searchQuery,
    String? typeGroup,
    String? accountId,
    bool clearAccount = false,
    String? categoryId,
    bool clearCategory = false,
    String? startDateIso,
    String? endDateIso,
    bool clearDates = false,
    HistorySort? sort,
  }) {
    return HistoryFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      typeGroup: typeGroup ?? this.typeGroup,
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      startDateIso: clearDates ? null : (startDateIso ?? this.startDateIso),
      endDateIso: clearDates ? null : (endDateIso ?? this.endDateIso),
      sort: sort ?? this.sort,
    );
  }
}

/// Enriched transaction row joined with category, wallets, and obligation metadata.
class TransactionDetail {
  const TransactionDetail({
    required this.tx,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
    this.accountName,
    this.toAccountName,
    this.obligationPersonName,
    this.obligationKind,
  });

  final TransactionRow tx;
  final String? categoryName;
  final String? categoryIcon;
  final int? categoryColor;
  final String? accountName;
  final String? toAccountName;
  final String? obligationPersonName;
  final String? obligationKind;

  bool get isObligationTx => tx.obligationId != null;
  bool get isStandardEditable =>
      tx.type == 'income' || tx.type == 'expense' || tx.type == 'transfer';
}

@DriftAccessor(tables: [Transactions, Accounts, Categories, Obligations, AppSettings])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.db);

  static const _uuid = Uuid();

  static const _baseSelect = '''
    SELECT
      t.*,
      c.name AS cat_name,
      c.icon AS cat_icon,
      c.color AS cat_color,
      a1.name AS acc_name,
      a2.name AS to_acc_name,
      o.person_name AS ob_person,
      o.kind AS ob_kind
    FROM transactions t
    LEFT JOIN categories c ON c.id = t.category_id
    LEFT JOIN accounts a1 ON a1.id = t.account_id
    LEFT JOIN accounts a2 ON a2.id = t.to_account_id
    LEFT JOIN obligations o ON o.id = t.obligation_id
  ''';

  TransactionDetail _mapDetail(QueryRow row) {
    return TransactionDetail(
      tx: transactions.map(row.data),
      categoryName: row.readNullable<String>('cat_name'),
      categoryIcon: row.readNullable<String>('cat_icon'),
      categoryColor: row.readNullable<int>('cat_color'),
      accountName: row.readNullable<String>('acc_name'),
      toAccountName: row.readNullable<String>('to_acc_name'),
      obligationPersonName: row.readNullable<String>('ob_person'),
      obligationKind: row.readNullable<String>('ob_kind'),
    );
  }

  Stream<List<TransactionDetail>> watchRecentTransactions(
    String bookId, {
    int limit = 5,
  }) {
    const sql = '''
      $_baseSelect
      WHERE t.book_id = ? AND t.deleted_at IS NULL
      ORDER BY t.tx_date DESC, t.created_at DESC
      LIMIT ?
    ''';

    return customSelect(
      sql,
      variables: [Variable.withString(bookId), Variable.withInt(limit)],
      readsFrom: {transactions, categories, accounts, obligations},
    ).watch().map((rows) => rows.map(_mapDetail).toList());
  }

  Stream<List<TransactionDetail>> watchTransactionsForObligation(
    String obligationId,
  ) {
    const sql = '''
      $_baseSelect
      WHERE t.obligation_id = ? AND t.deleted_at IS NULL
      ORDER BY t.tx_date DESC, t.created_at DESC
    ''';
    return customSelect(
      sql,
      variables: [Variable.withString(obligationId)],
      readsFrom: {transactions, categories, accounts, obligations},
    ).watch().map((rows) => rows.map(_mapDetail).toList());
  }

  Stream<List<TransactionDetail>> watchFilteredTransactions(
    String bookId,
    HistoryFilter filter,
  ) {
    final clauses = <String>['t.book_id = ?', 't.deleted_at IS NULL'];
    final vars = <Variable<Object>>[Variable.withString(bookId)];

    switch (filter.typeGroup) {
      case 'expense':
        clauses.add("t.type IN ('expense', 'profit_out')");
      case 'income':
        clauses.add("t.type IN ('income', 'profit_in')");
      case 'transfer':
        clauses.add("t.type = 'transfer'");
      case 'obligations':
        clauses.add('t.obligation_id IS NOT NULL');
    }

    if (filter.accountId != null) {
      clauses.add('(t.account_id = ? OR t.to_account_id = ?)');
      vars.add(Variable.withString(filter.accountId!));
      vars.add(Variable.withString(filter.accountId!));
    }

    if (filter.categoryId != null) {
      clauses.add('t.category_id = ?');
      vars.add(Variable.withString(filter.categoryId!));
    }

    if (filter.startDateIso != null) {
      clauses.add('t.tx_date >= ?');
      vars.add(Variable.withString(filter.startDateIso!));
    }

    if (filter.endDateIso != null) {
      clauses.add('t.tx_date <= ?');
      vars.add(Variable.withString(filter.endDateIso!));
    }

    final q = filter.searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      final like = '%$q%';
      clauses.add(
        '(LOWER(COALESCE(t.note, \'\')) LIKE ? '
        'OR LOWER(COALESCE(c.name, \'\')) LIKE ? '
        'OR LOWER(COALESCE(o.person_name, \'\')) LIKE ? '
        'OR LOWER(COALESCE(a1.name, \'\')) LIKE ?)',
      );
      vars.add(Variable.withString(like));
      vars.add(Variable.withString(like));
      vars.add(Variable.withString(like));
      vars.add(Variable.withString(like));
    }

    final orderBy = switch (filter.sort) {
      HistorySort.newest => 't.tx_date DESC, t.created_at DESC',
      HistorySort.oldest => 't.tx_date ASC, t.created_at ASC',
      HistorySort.highestAmount => 't.amount_minor DESC, t.tx_date DESC',
      HistorySort.lowestAmount => 't.amount_minor ASC, t.tx_date DESC',
    };

    final sql = '''
      $_baseSelect
      WHERE ${clauses.join(' AND ')}
      ORDER BY $orderBy
    ''';

    return customSelect(
      sql,
      variables: vars,
      readsFrom: {transactions, categories, accounts, obligations},
    ).watch().map((rows) => rows.map(_mapDetail).toList());
  }

  /// Atomically inserts a validated income, expense, or transfer entry.
  Future<String> createStandardTransaction({
    required String bookId,
    required String type,
    required int amountMinor,
    int feeMinor = 0,
    required String accountId,
    String? toAccountId,
    String? categoryId,
    required String txDateIso,
    String? note,
  }) async {
    await _validateStandardTx(
      bookId: bookId,
      type: type,
      amountMinor: amountMinor,
      feeMinor: feeMinor,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
    );

    final id = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();
    final cleanNote = note?.trim();

    await transaction(() async {
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: id,
          bookId: bookId,
          type: type,
          amountMinor: amountMinor,
          feeMinor: Value(type == 'transfer' ? feeMinor : 0),
          accountId: Value(accountId),
          toAccountId: Value(type == 'transfer' ? toAccountId : null),
          categoryId: Value(type == 'transfer' ? null : categoryId),
          txDate: txDateIso,
          note: Value(cleanNote != null && cleanNote.isNotEmpty ? cleanNote : null),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await _incrementTxSinceBackup();
    });
    return id;
  }

  /// Atomically updates an existing income, expense, or transfer entry.
  Future<void> updateStandardTransaction({
    required String txId,
    required String bookId,
    required String type,
    required int amountMinor,
    int feeMinor = 0,
    required String accountId,
    String? toAccountId,
    String? categoryId,
    required String txDateIso,
    String? note,
  }) async {
    await _validateStandardTx(
      bookId: bookId,
      type: type,
      amountMinor: amountMinor,
      feeMinor: feeMinor,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
    );

    final now = DateTime.now().toUtc().toIso8601String();
    final cleanNote = note?.trim();

    await (update(transactions)..where((t) => t.id.equals(txId))).write(
      TransactionsCompanion(
        type: Value(type),
        amountMinor: Value(amountMinor),
        feeMinor: Value(type == 'transfer' ? feeMinor : 0),
        accountId: Value(accountId),
        toAccountId: Value(type == 'transfer' ? toAccountId : null),
        categoryId: Value(type == 'transfer' ? null : categoryId),
        txDate: Value(txDateIso),
        note: Value(cleanNote != null && cleanNote.isNotEmpty ? cleanNote : null),
        updatedAt: Value(now),
      ),
    );
  }

  /// Soft-deletes a transaction (and all siblings sharing its `batch_id`, e.g.
  /// 1-step Return Principal + Profit or Reinvested Profit) for the 5s Undo window.
  Future<List<String>> softDeleteForUndo(String txId) async {
    return transaction(() async {
      final target = await (select(transactions)
            ..where((t) => t.id.equals(txId)))
          .getSingleOrNull();
      if (target == null) return const <String>[];

      final now = DateTime.now().toUtc().toIso8601String();
      final List<TransactionRow> rowsToDelete;
      if (target.batchId != null) {
        rowsToDelete = await (select(transactions)
              ..where(
                (t) =>
                    t.batchId.equals(target.batchId!) & t.deletedAt.isNull(),
              ))
            .get();
      } else {
        rowsToDelete = [target];
      }

      final ids = rowsToDelete.map((r) => r.id).toList();
      await (update(transactions)..where((t) => t.id.isIn(ids))).write(
        TransactionsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );

      if (target.obligationId != null) {
        await db.obligationsDao.recomputeStatus(target.obligationId!);
      }
      return ids;
    });
  }

  /// Restores soft-deleted rows when user taps Undo within the 5-second window.
  Future<void> undoSoftDelete(List<String> txIds) async {
    if (txIds.isEmpty) return;
    await transaction(() async {
      final now = DateTime.now().toUtc().toIso8601String();
      final rows = await (select(transactions)..where((t) => t.id.isIn(txIds)))
          .get();
      await (update(transactions)..where((t) => t.id.isIn(txIds))).write(
        TransactionsCompanion(
          deletedAt: const Value(null),
          updatedAt: Value(now),
        ),
      );
      final obIds = rows.map((r) => r.obligationId).whereType<String>().toSet();
      for (final obId in obIds) {
        await db.obligationsDao.recomputeStatus(obId);
      }
    });
  }

  /// Permanently purges specific soft-deleted rows once the Undo snackbar closes.
  Future<void> purgeSoftDeletedIds(List<String> txIds) async {
    if (txIds.isEmpty) return;
    await (delete(transactions)
          ..where((t) => t.id.isIn(txIds) & t.deletedAt.isNotNull()))
        .go();
  }

  Future<void> _validateStandardTx({
    required String bookId,
    required String type,
    required int amountMinor,
    required int feeMinor,
    required String accountId,
    String? toAccountId,
    String? categoryId,
  }) async {
    if (amountMinor <= 0) throw const InvalidAmountException();
    if (feeMinor < 0) {
      throw const InvalidAmountException('Transfer fee cannot be negative.');
    }
    final acc = await db.accountsDao.getById(accountId);
    if (acc == null || acc.bookId != bookId) {
      throw const CrossBookViolationException();
    }

    if (type == 'transfer') {
      if (toAccountId == null || toAccountId == accountId) {
        throw const SameAccountTransferException();
      }
      final toAcc = await db.accountsDao.getById(toAccountId);
      if (toAcc == null || toAcc.bookId != bookId) {
        throw const CrossBookViolationException();
      }
    } else if (type == 'income' || type == 'expense') {
      if (categoryId == null) {
        throw const InvalidAmountException('Please select a category.');
      }
      final cat = await db.categoriesDao.getById(categoryId);
      if (cat == null || cat.bookId != bookId || cat.type != type) {
        throw const CrossBookViolationException();
      }
    } else {
      throw const InvalidAmountException('Unsupported transaction type.');
    }
  }

  Future<void> _incrementTxSinceBackup() async {
    final raw = await db.settingsDao.getValue(SettingKeys.txSinceBackup);
    final current = int.tryParse(raw ?? '') ?? 0;
    await db.settingsDao.setValue(
      SettingKeys.txSinceBackup,
      (current + 1).toString(),
    );
  }
}
