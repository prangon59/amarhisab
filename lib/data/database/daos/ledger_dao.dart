import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/schema_tables.dart';

part 'ledger_dao.g.dart';

/// Account paired with its exact integer balance derived live from the ledger.
class AccountWithBalance {
  const AccountWithBalance({
    required this.account,
    required this.balanceMinor,
  });

  final AccountRow account;
  final int balanceMinor;
}

/// Baki / Investment record paired with live derived active principal & profit.
class ObligationSummary {
  const ObligationSummary({
    required this.obligation,
    required this.activePrincipalMinor,
    required this.totalDeployedOrReceivedMinor,
    required this.totalReturnedMinor,
    required this.totalLossOrForgivenMinor,
    required this.lifetimeProfitMinor,
  });

  final ObligationRow obligation;
  final int activePrincipalMinor;
  final int totalDeployedOrReceivedMinor;
  final int totalReturnedMinor;
  final int totalLossOrForgivenMinor;
  final int lifetimeProfitMinor;

  bool get isAsset =>
      obligation.kind == 'baki_lent' || obligation.kind == 'investment_given';
  bool get isLiability =>
      obligation.kind == 'baki_borrowed' || obligation.kind == 'capital_taken';
}

/// Single-source-of-truth financial snapshot for a book and period.
class BookOverview {
  const BookOverview({
    required this.liquidBalanceMinor,
    required this.externalAssetsMinor,
    required this.liabilitiesMinor,
    required this.periodIncomeMinor,
    required this.periodExpenseMinor,
    required this.transferFeesMinor,
    required this.activeAccountCount,
    required this.openObligationCount,
  });

  final int liquidBalanceMinor;
  final int externalAssetsMinor;
  final int liabilitiesMinor;
  final int periodIncomeMinor;
  final int periodExpenseMinor;
  final int transferFeesMinor;
  final int activeAccountCount;
  final int openObligationCount;

  /// True Net Worth = Liquid Balance + External Assets (Invested & Lent) - Liabilities (Capital Held & Borrowed).
  int get trueNetWorthMinor =>
      liquidBalanceMinor + externalAssetsMinor - liabilitiesMinor;

  bool get hasObligationDelta =>
      externalAssetsMinor != 0 || liabilitiesMinor != 0;

  static const empty = BookOverview(
    liquidBalanceMinor: 0,
    externalAssetsMinor: 0,
    liabilitiesMinor: 0,
    periodIncomeMinor: 0,
    periodExpenseMinor: 0,
    transferFeesMinor: 0,
    activeAccountCount: 0,
    openObligationCount: 0,
  );
}

@DriftAccessor(tables: [Accounts, Obligations, Transactions])
class LedgerDao extends DatabaseAccessor<AppDatabase> with _$LedgerDaoMixin {
  LedgerDao(super.db);

  /// Permanently purges any expired soft-deleted Undo rows on startup.
  Future<int> purgeExpiredSoftDeletes() {
    return (delete(transactions)..where((t) => t.deletedAt.isNotNull())).go();
  }

  /// Watches all accounts in [bookId] with live integer balances derived
  /// directly from `opening_balance_minor + inflows - outflows`.
  Stream<List<AccountWithBalance>> watchAccountsWithBalances(
    String bookId, {
    bool includeArchived = false,
  }) {
    final sql = '''
      SELECT
        a.*,
        a.opening_balance_minor + COALESCE((
          SELECT SUM(
            CASE
              WHEN t.account_id = a.id AND t.type IN ('income', 'principal_in', 'profit_in')
                THEN t.amount_minor
              WHEN t.to_account_id = a.id AND t.type = 'transfer'
                THEN t.amount_minor
              WHEN t.account_id = a.id AND t.type IN ('expense', 'principal_out', 'profit_out')
                THEN -t.amount_minor
              WHEN t.account_id = a.id AND t.type = 'transfer'
                THEN -(t.amount_minor + t.fee_minor)
              ELSE 0
            END
          )
          FROM transactions t
          WHERE t.deleted_at IS NULL
            AND (t.account_id = a.id OR t.to_account_id = a.id)
        ), 0) AS computed_balance_minor
      FROM accounts a
      WHERE a.book_id = ?
        ${includeArchived ? '' : 'AND a.is_archived = 0'}
      ORDER BY a.sort_order ASC, a.created_at ASC
    ''';

    return customSelect(
      sql,
      variables: [Variable.withString(bookId)],
      readsFrom: {accounts, transactions},
    ).watch().map((rows) {
      return rows.map((row) {
        final account = accounts.map(row.data);
        final balance = row.read<int>('computed_balance_minor');
        return AccountWithBalance(account: account, balanceMinor: balance);
      }).toList();
    });
  }

  Future<List<AccountWithBalance>> getAccountsWithBalances(
    String bookId, {
    bool includeArchived = false,
  }) =>
      watchAccountsWithBalances(
        bookId,
        includeArchived: includeArchived,
      ).first;

  /// Watches all Baki & Investment obligations in [bookId] with live derived
  /// active principal and lifetime profit earned/paid.
  Stream<List<ObligationSummary>> watchObligationSummaries(String bookId) {
    const sql = '''
      SELECT
        o.*,
        COALESCE((
          SELECT SUM(t.amount_minor) FROM transactions t
          WHERE t.obligation_id = o.id AND t.deleted_at IS NULL AND t.type = 'principal_out'
        ), 0) AS sum_principal_out,
        COALESCE((
          SELECT SUM(t.amount_minor) FROM transactions t
          WHERE t.obligation_id = o.id AND t.deleted_at IS NULL AND t.type = 'principal_in'
        ), 0) AS sum_principal_in,
        COALESCE((
          SELECT SUM(t.amount_minor) FROM transactions t
          WHERE t.obligation_id = o.id AND t.deleted_at IS NULL AND t.type = 'principal_loss'
        ), 0) AS sum_principal_loss,
        COALESCE((
          SELECT SUM(t.amount_minor) FROM transactions t
          WHERE t.obligation_id = o.id AND t.deleted_at IS NULL AND t.type = 'principal_forgiven'
        ), 0) AS sum_principal_forgiven,
        COALESCE((
          SELECT SUM(t.amount_minor) FROM transactions t
          WHERE t.obligation_id = o.id AND t.deleted_at IS NULL AND t.type = 'profit_in'
        ), 0) AS sum_profit_in,
        COALESCE((
          SELECT SUM(t.amount_minor) FROM transactions t
          WHERE t.obligation_id = o.id AND t.deleted_at IS NULL AND t.type = 'profit_out'
        ), 0) AS sum_profit_out
      FROM obligations o
      WHERE o.book_id = ?
      ORDER BY o.status ASC, o.updated_at DESC
    ''';

    return customSelect(
      sql,
      variables: [Variable.withString(bookId)],
      readsFrom: {obligations, transactions},
    ).watch().map((rows) {
      return rows.map((row) {
        final ob = obligations.map(row.data);
        final pOut = row.read<int>('sum_principal_out');
        final pIn = row.read<int>('sum_principal_in');
        final pLoss = row.read<int>('sum_principal_loss');
        final pForgiven = row.read<int>('sum_principal_forgiven');
        final profitIn = row.read<int>('sum_profit_in');
        final profitOut = row.read<int>('sum_profit_out');

        final isAsset =
            ob.kind == 'baki_lent' || ob.kind == 'investment_given';
        final active = isAsset
            ? (pOut - pIn - pLoss)
            : (pIn - pOut - pForgiven);

        return ObligationSummary(
          obligation: ob,
          activePrincipalMinor: active,
          totalDeployedOrReceivedMinor: isAsset ? pOut : pIn,
          totalReturnedMinor: isAsset ? pIn : pOut,
          totalLossOrForgivenMinor: isAsset ? pLoss : pForgiven,
          lifetimeProfitMinor: isAsset ? profitIn : profitOut,
        );
      }).toList();
    });
  }

  Future<List<ObligationSummary>> getObligationSummaries(String bookId) =>
      watchObligationSummaries(bookId).first;

  /// Reactive exact financial overview for Dashboard: Liquid Balance,
  /// External Assets, Liabilities, True Net Worth, and Period Income/Expense.
  Stream<BookOverview> watchBookOverview(
    String bookId, {
    required String periodStartIso,
    required String periodEndIso,
  }) {
    const sql = '''
      SELECT
        COALESCE((
          SELECT COUNT(*) FROM accounts a
          WHERE a.book_id = ? AND a.is_archived = 0
        ), 0) AS active_account_count,

        COALESCE((
          SELECT SUM(
            a.opening_balance_minor + COALESCE((
              SELECT SUM(
                CASE
                  WHEN t.account_id = a.id AND t.type IN ('income', 'principal_in', 'profit_in')
                    THEN t.amount_minor
                  WHEN t.to_account_id = a.id AND t.type = 'transfer'
                    THEN t.amount_minor
                  WHEN t.account_id = a.id AND t.type IN ('expense', 'principal_out', 'profit_out')
                    THEN -t.amount_minor
                  WHEN t.account_id = a.id AND t.type = 'transfer'
                    THEN -(t.amount_minor + t.fee_minor)
                  ELSE 0
                END
              )
              FROM transactions t
              WHERE t.deleted_at IS NULL
                AND (t.account_id = a.id OR t.to_account_id = a.id)
            ), 0)
          )
          FROM accounts a
          WHERE a.book_id = ? AND a.is_archived = 0
        ), 0) AS liquid_balance_minor,

        COALESCE((
          SELECT SUM(
            CASE
              WHEN t.type = 'principal_out' THEN t.amount_minor
              WHEN t.type IN ('principal_in', 'principal_loss') THEN -t.amount_minor
              ELSE 0
            END
          )
          FROM transactions t
          INNER JOIN obligations o ON o.id = t.obligation_id
          WHERE o.book_id = ?
            AND o.kind IN ('baki_lent', 'investment_given')
            AND t.deleted_at IS NULL
        ), 0) AS external_assets_minor,

        COALESCE((
          SELECT SUM(
            CASE
              WHEN t.type = 'principal_in' THEN t.amount_minor
              WHEN t.type IN ('principal_out', 'principal_forgiven') THEN -t.amount_minor
              ELSE 0
            END
          )
          FROM transactions t
          INNER JOIN obligations o ON o.id = t.obligation_id
          WHERE o.book_id = ?
            AND o.kind IN ('baki_borrowed', 'capital_taken')
            AND t.deleted_at IS NULL
        ), 0) AS liabilities_minor,

        COALESCE((
          SELECT COUNT(*) FROM obligations o
          WHERE o.book_id = ? AND o.status = 'open'
        ), 0) AS open_obligation_count,

        COALESCE((
          SELECT SUM(t.amount_minor)
          FROM transactions t
          WHERE t.book_id = ?
            AND t.deleted_at IS NULL
            AND t.type IN ('income', 'profit_in')
            AND t.tx_date >= ? AND t.tx_date <= ?
        ), 0) AS period_income_minor,

        COALESCE((
          SELECT SUM(
            CASE
              WHEN t.type IN ('expense', 'profit_out') THEN t.amount_minor
              WHEN t.type = 'transfer' AND t.fee_minor > 0 THEN t.fee_minor
              ELSE 0
            END
          )
          FROM transactions t
          WHERE t.book_id = ?
            AND t.deleted_at IS NULL
            AND t.tx_date >= ? AND t.tx_date <= ?
        ), 0) AS period_expense_minor,

        COALESCE((
          SELECT SUM(t.fee_minor)
          FROM transactions t
          WHERE t.book_id = ?
            AND t.deleted_at IS NULL
            AND t.type = 'transfer'
            AND t.fee_minor > 0
            AND t.tx_date >= ? AND t.tx_date <= ?
        ), 0) AS transfer_fees_minor
    ''';

    return customSelect(
      sql,
      variables: [
        Variable.withString(bookId),
        Variable.withString(bookId),
        Variable.withString(bookId),
        Variable.withString(bookId),
        Variable.withString(bookId),
        Variable.withString(bookId),
        Variable.withString(periodStartIso),
        Variable.withString(periodEndIso),
        Variable.withString(bookId),
        Variable.withString(periodStartIso),
        Variable.withString(periodEndIso),
        Variable.withString(bookId),
        Variable.withString(periodStartIso),
        Variable.withString(periodEndIso),
      ],
      readsFrom: {accounts, obligations, transactions},
    ).watchSingle().map((row) {
      return BookOverview(
        liquidBalanceMinor: row.read<int>('liquid_balance_minor'),
        externalAssetsMinor: row.read<int>('external_assets_minor'),
        liabilitiesMinor: row.read<int>('liabilities_minor'),
        periodIncomeMinor: row.read<int>('period_income_minor'),
        periodExpenseMinor: row.read<int>('period_expense_minor'),
        transferFeesMinor: row.read<int>('transfer_fees_minor'),
        activeAccountCount: row.read<int>('active_account_count'),
        openObligationCount: row.read<int>('open_obligation_count'),
      );
    });
  }

  Future<BookOverview> getBookOverview(
    String bookId, {
    required String periodStartIso,
    required String periodEndIso,
  }) =>
      watchBookOverview(
        bookId,
        periodStartIso: periodStartIso,
        periodEndIso: periodEndIso,
      ).first;
}
