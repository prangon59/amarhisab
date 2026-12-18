import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/date/period_calculator.dart';
import '../../../core/errors/domain_exception.dart';
import '../app_database.dart';
import '../tables/schema_tables.dart';

part 'budgets_dao.g.dart';

class BudgetProgress {
  const BudgetProgress({
    required this.budget,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.spentMinor,
  });

  final BudgetRow budget;
  final String categoryName;
  final String categoryIcon;
  final int categoryColor;
  final int spentMinor;

  int get percent => budget.limitMinor > 0
      ? ((spentMinor * 100) / budget.limitMinor).round()
      : 0;

  double get fraction =>
      budget.limitMinor > 0 ? spentMinor / budget.limitMinor : 0.0;

  bool get isExceeded => spentMinor >= budget.limitMinor;
  bool get isWarning => !isExceeded && percent >= budget.warningPercent;
  int get remainingMinor => budget.limitMinor - spentMinor;
}

@DriftAccessor(tables: [Budgets, Categories, Transactions])
class BudgetsDao extends DatabaseAccessor<AppDatabase> with _$BudgetsDaoMixin {
  BudgetsDao(super.db);

  static const _uuid = Uuid();

  /// Watches monthly category budgets paired with exact integer spent totals
  /// for `[periodStartIso, periodEndIso]`, sorted highest % used first.
  Stream<List<BudgetProgress>> watchBudgetsForPeriod({
    required String bookId,
    required String yearMonth,
    required String periodStartIso,
    required String periodEndIso,
  }) {
    const sql = '''
      SELECT
        b.*,
        c.name AS cat_name,
        c.icon AS cat_icon,
        c.color AS cat_color,
        COALESCE((
          SELECT SUM(t.amount_minor)
          FROM transactions t
          WHERE t.book_id = b.book_id
            AND t.category_id = b.category_id
            AND t.type = 'expense'
            AND t.deleted_at IS NULL
            AND t.tx_date >= ? AND t.tx_date <= ?
        ), 0) AS spent_minor
      FROM budgets b
      INNER JOIN categories c ON c.id = b.category_id
      WHERE b.book_id = ? AND b.year_month = ?
    ''';

    return customSelect(
      sql,
      variables: [
        Variable.withString(periodStartIso),
        Variable.withString(periodEndIso),
        Variable.withString(bookId),
        Variable.withString(yearMonth),
      ],
      readsFrom: {budgets, categories, transactions},
    ).watch().map((rows) {
      final list = rows.map((r) {
        return BudgetProgress(
          budget: budgets.map(r.data),
          categoryName: r.read<String>('cat_name'),
          categoryIcon: r.read<String>('cat_icon'),
          categoryColor: r.read<int>('cat_color'),
          spentMinor: r.read<int>('spent_minor'),
        );
      }).toList();
      list.sort((a, b) => b.percent.compareTo(a.percent));
      return list;
    });
  }

  Future<void> upsertBudget({
    required String bookId,
    required String categoryId,
    required String yearMonth,
    required int limitMinor,
    int warningPercent = 80,
  }) async {
    if (limitMinor <= 0) throw const InvalidAmountException();
    final safeWarn = warningPercent.clamp(1, 99);
    final now = DateTime.now().toUtc().toIso8601String();

    await transaction(() async {
      final existing = await (select(budgets)
            ..where(
              (b) =>
                  b.bookId.equals(bookId) &
                  b.categoryId.equals(categoryId) &
                  b.yearMonth.equals(yearMonth),
            ))
          .getSingleOrNull();

      if (existing != null) {
        await (update(budgets)..where((b) => b.id.equals(existing.id))).write(
          BudgetsCompanion(
            limitMinor: Value(limitMinor),
            warningPercent: Value(safeWarn),
            updatedAt: Value(now),
          ),
        );
      } else {
        await into(budgets).insert(
          BudgetsCompanion.insert(
            id: _uuid.v4(),
            bookId: bookId,
            categoryId: categoryId,
            yearMonth: yearMonth,
            limitMinor: limitMinor,
            warningPercent: Value(safeWarn),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
  }

  Future<void> deleteBudget(String budgetId) {
    return (delete(budgets)..where((b) => b.id.equals(budgetId))).go();
  }

  /// Copies budgets from the previous month into [targetYearMonth] without
  /// overwriting any budgets already defined for [targetYearMonth].
  Future<int> copyFromPreviousMonth({
    required String bookId,
    required String targetYearMonth,
  }) async {
    final prevPeriod = PeriodCalculator.shiftMonth(targetYearMonth, -1);
    final now = DateTime.now().toUtc().toIso8601String();

    return transaction(() async {
      final prevBudgets = await (select(budgets)
            ..where(
              (b) =>
                  b.bookId.equals(bookId) &
                  b.yearMonth.equals(prevPeriod.yearMonth),
            ))
          .get();
      if (prevBudgets.isEmpty) return 0;

      final existingTarget = await (select(budgets)
            ..where(
              (b) =>
                  b.bookId.equals(bookId) &
                  b.yearMonth.equals(targetYearMonth),
            ))
          .get();
      final existingCatIds = existingTarget.map((b) => b.categoryId).toSet();

      var copied = 0;
      for (final prev in prevBudgets) {
        if (existingCatIds.contains(prev.categoryId)) continue;
        await into(budgets).insert(
          BudgetsCompanion.insert(
            id: _uuid.v4(),
            bookId: bookId,
            categoryId: prev.categoryId,
            yearMonth: targetYearMonth,
            limitMinor: prev.limitMinor,
            warningPercent: Value(prev.warningPercent),
            createdAt: now,
            updatedAt: now,
          ),
        );
        copied++;
      }
      return copied;
    });
  }
}
