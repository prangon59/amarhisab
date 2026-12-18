import 'package:drift/drift.dart';

import '../../../core/date/period_calculator.dart';
import '../app_database.dart';
import '../tables/schema_tables.dart';

part 'reports_dao.g.dart';

class MonthlyCashflowPoint {
  const MonthlyCashflowPoint({
    required this.yearMonth,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final String yearMonth;
  final int incomeMinor;
  final int expenseMinor;
}

class CategorySpendSlice {
  const CategorySpendSlice({
    required this.key,
    required this.name,
    required this.icon,
    required this.color,
    required this.amountMinor,
  });

  final String key;
  final String name;
  final String icon;
  final int color;
  final int amountMinor;
}

@DriftAccessor(tables: [Transactions, Categories])
class ReportsDao extends DatabaseAccessor<AppDatabase> with _$ReportsDaoMixin {
  ReportsDao(super.db);

  /// Computes Income vs Expense across the last [monthsCount] periods ending
  /// at [anchorYearMonth], aligned to [firstDayOfMonth].
  Future<List<MonthlyCashflowPoint>> getMonthlyTrend({
    required String bookId,
    required String anchorYearMonth,
    int firstDayOfMonth = 1,
    int monthsCount = 6,
    bool includeInvestmentFlows = true,
  }) async {
    final points = <MonthlyCashflowPoint>[];
    for (var offset = -(monthsCount - 1); offset <= 0; offset++) {
      final period = PeriodCalculator.shiftMonth(
        anchorYearMonth,
        offset,
        firstDayOfMonth: firstDayOfMonth,
      );
      final incomeTypes = includeInvestmentFlows
          ? "('income', 'profit_in')"
          : "('income')";
      final expenseTypes = includeInvestmentFlows
          ? "('expense', 'profit_out')"
          : "('expense')";

      final row = await customSelect(
        '''
        SELECT
          COALESCE(SUM(CASE WHEN type IN $incomeTypes THEN amount_minor ELSE 0 END), 0) AS inc_minor,
          COALESCE(SUM(
            CASE
              WHEN type IN $expenseTypes THEN amount_minor
              WHEN type = 'transfer' AND fee_minor > 0 THEN fee_minor
              ELSE 0
            END
          ), 0) AS exp_minor
        FROM transactions
        WHERE book_id = ?
          AND deleted_at IS NULL
          AND tx_date >= ? AND tx_date <= ?
        ''',
        variables: [
          Variable.withString(bookId),
          Variable.withString(period.start.toIso()),
          Variable.withString(period.end.toIso()),
        ],
        readsFrom: {transactions},
      ).getSingle();

      points.add(
        MonthlyCashflowPoint(
          yearMonth: period.yearMonth,
          incomeMinor: row.read<int>('inc_minor'),
          expenseMinor: row.read<int>('exp_minor'),
        ),
      );
    }
    return points;
  }

  /// Watches ranked expense category breakdown for `[periodStartIso, periodEndIso]`.
  /// Automatically appends `"Transfer Fees"` (if > 0) and `"Profit Share Paid"`
  /// (when [includeInvestmentFlows] is true and > 0).
  Stream<List<CategorySpendSlice>> watchExpenseBreakdown({
    required String bookId,
    required String periodStartIso,
    required String periodEndIso,
    bool includeInvestmentFlows = true,
  }) {
    const catSql = '''
      SELECT
        c.id AS cat_id,
        c.name AS cat_name,
        c.icon AS cat_icon,
        c.color AS cat_color,
        SUM(t.amount_minor) AS total_minor
      FROM transactions t
      INNER JOIN categories c ON c.id = t.category_id
      WHERE t.book_id = ?
        AND t.deleted_at IS NULL
        AND t.type = 'expense'
        AND t.tx_date >= ? AND t.tx_date <= ?
      GROUP BY c.id
      HAVING total_minor > 0
      ORDER BY total_minor DESC
    ''';

    const extrasSql = '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'transfer' AND fee_minor > 0 THEN fee_minor ELSE 0 END), 0) AS fees_minor,
        COALESCE(SUM(CASE WHEN type = 'profit_out' THEN amount_minor ELSE 0 END), 0) AS profit_out_minor
      FROM transactions
      WHERE book_id = ?
        AND deleted_at IS NULL
        AND tx_date >= ? AND tx_date <= ?
    ''';

    return customSelect(
      catSql,
      variables: [
        Variable.withString(bookId),
        Variable.withString(periodStartIso),
        Variable.withString(periodEndIso),
      ],
      readsFrom: {transactions, categories},
    ).watch().asyncMap((catRows) async {
      final slices = <CategorySpendSlice>[
        for (final r in catRows)
          CategorySpendSlice(
            key: r.read<String>('cat_id'),
            name: r.read<String>('cat_name'),
            icon: r.read<String>('cat_icon'),
            color: r.read<int>('cat_color'),
            amountMinor: r.read<int>('total_minor'),
          ),
      ];

      final extras = await customSelect(
        extrasSql,
        variables: [
          Variable.withString(bookId),
          Variable.withString(periodStartIso),
          Variable.withString(periodEndIso),
        ],
        readsFrom: {transactions},
      ).getSingle();

      final fees = extras.read<int>('fees_minor');
      final profitOut = extras.read<int>('profit_out_minor');

      if (includeInvestmentFlows && profitOut > 0) {
        slices.add(
          CategorySpendSlice(
            key: '__profit_share_paid__',
            name: 'Profit Share Paid',
            icon: 'handshake',
            color: 0xFF7C3AED,
            amountMinor: profitOut,
          ),
        );
      }
      if (fees > 0) {
        slices.add(
          CategorySpendSlice(
            key: '__transfer_fees__',
            name: 'Transfer Fees',
            icon: 'percent',
            color: 0xFFD97706,
            amountMinor: fees,
          ),
        );
      }

      slices.sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
      return slices;
    });
  }
}
