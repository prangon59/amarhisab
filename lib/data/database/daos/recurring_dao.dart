import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/date/local_date.dart';
import '../../../core/date/period_calculator.dart';
import '../../../core/errors/domain_exception.dart';
import '../app_database.dart';
import '../tables/schema_tables.dart';

part 'recurring_dao.g.dart';

class RecurringRuleDetail {
  const RecurringRuleDetail({
    required this.rule,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
    required this.accountName,
    this.toAccountName,
  });

  final RecurringRuleRow rule;
  final String? categoryName;
  final String? categoryIcon;
  final int? categoryColor;
  final String accountName;
  final String? toAccountName;
}

@DriftAccessor(tables: [RecurringRules, Transactions, Accounts, Categories])
class RecurringDao extends DatabaseAccessor<AppDatabase>
    with _$RecurringDaoMixin {
  RecurringDao(super.db);

  static const _uuid = Uuid();

  Stream<List<RecurringRuleDetail>> watchRules(String bookId) {
    const sql = '''
      SELECT
        r.*,
        c.name AS cat_name,
        c.icon AS cat_icon,
        c.color AS cat_color,
        a1.name AS acc_name,
        a2.name AS to_acc_name
      FROM recurring_rules r
      LEFT JOIN categories c ON c.id = r.category_id
      INNER JOIN accounts a1 ON a1.id = r.account_id
      LEFT JOIN accounts a2 ON a2.id = r.to_account_id
      WHERE r.book_id = ?
      ORDER BY r.is_active DESC, r.next_run_date ASC
    ''';

    return customSelect(
      sql,
      variables: [Variable.withString(bookId)],
      readsFrom: {recurringRules, categories, accounts},
    ).watch().map((rows) {
      return rows.map((r) {
        return RecurringRuleDetail(
          rule: recurringRules.map(r.data),
          categoryName: r.readNullable<String>('cat_name'),
          categoryIcon: r.readNullable<String>('cat_icon'),
          categoryColor: r.readNullable<int>('cat_color'),
          accountName: r.read<String>('acc_name'),
          toAccountName: r.readNullable<String>('to_acc_name'),
        );
      }).toList();
    });
  }

  Future<String> createRule({
    required String bookId,
    required String type,
    required int amountMinor,
    int feeMinor = 0,
    String? categoryId,
    required String accountId,
    String? toAccountId,
    String? note,
    required String frequency,
    int intervalCount = 1,
    required LocalDate startDate,
    LocalDate? endDate,
  }) async {
    if (amountMinor <= 0) throw const InvalidAmountException();
    if (type == 'transfer' && (toAccountId == null || toAccountId == accountId)) {
      throw const SameAccountTransferException();
    }
    if (type != 'transfer' && categoryId == null) {
      throw const InvalidAmountException('Select a category.');
    }

    final id = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();
    final startIso = startDate.toIso();

    await into(recurringRules).insert(
      RecurringRulesCompanion.insert(
        id: id,
        bookId: bookId,
        type: type,
        amountMinor: amountMinor,
        feeMinor: Value(type == 'transfer' ? feeMinor : 0),
        categoryId: Value(type == 'transfer' ? null : categoryId),
        accountId: accountId,
        toAccountId: Value(type == 'transfer' ? toAccountId : null),
        note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
        frequency: frequency,
        intervalCount: Value(intervalCount < 1 ? 1 : intervalCount),
        anchorDay: Value(startDate.day),
        startDate: startIso,
        endDate: Value(endDate?.toIso()),
        nextRunDate: startIso,
        isActive: const Value(true),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  /// Updates future occurrences only; already-generated transactions stay untouched.
  Future<void> updateRuleFutureOnly({
    required String ruleId,
    required int amountMinor,
    int feeMinor = 0,
    String? categoryId,
    required String accountId,
    String? toAccountId,
    String? note,
    required String frequency,
    int intervalCount = 1,
    required LocalDate nextRunDate,
    LocalDate? endDate,
  }) async {
    if (amountMinor <= 0) throw const InvalidAmountException();
    final now = DateTime.now().toUtc().toIso8601String();
    await (update(recurringRules)..where((r) => r.id.equals(ruleId))).write(
      RecurringRulesCompanion(
        amountMinor: Value(amountMinor),
        feeMinor: Value(feeMinor),
        categoryId: Value(categoryId),
        accountId: Value(accountId),
        toAccountId: Value(toAccountId),
        note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
        frequency: Value(frequency),
        intervalCount: Value(intervalCount < 1 ? 1 : intervalCount),
        anchorDay: Value(nextRunDate.day),
        nextRunDate: Value(nextRunDate.toIso()),
        endDate: Value(endDate?.toIso()),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> setActive(String ruleId, bool active) {
    final now = DateTime.now().toUtc().toIso8601String();
    return (update(recurringRules)..where((r) => r.id.equals(ruleId))).write(
      RecurringRulesCompanion(isActive: Value(active), updatedAt: Value(now)),
    );
  }

  Future<void> deleteRule(String ruleId) {
    return (delete(recurringRules)..where((r) => r.id.equals(ruleId))).go();
  }

  /// Automatically posts every due occurrence (`next_run_date <= today`) across
  /// all active rules atomically. Duplicate-proof via unique index
  /// `(recurring_rule_id, recurring_occurrence_date)`.
  Future<int> processDueRules({LocalDate? today}) async {
    final cutoff = today ?? LocalDate.today();
    final cutoffIso = cutoff.toIso();
    final nowUtc = DateTime.now().toUtc().toIso8601String();

    return transaction(() async {
      final dueRules = await (select(recurringRules)
            ..where(
              (r) =>
                  r.isActive.equals(true) &
                  r.nextRunDate.isSmallerOrEqualValue(cutoffIso),
            ))
          .get();

      var postedCount = 0;

      for (final rule in dueRules) {
        var next = LocalDate.parse(rule.nextRunDate);
        final end =
            rule.endDate != null ? LocalDate.parse(rule.endDate!) : null;
        final anchor = rule.anchorDay ?? next.day;

        // Safety cap (max 400 occurrences per rule per launch) to prevent
        // runaway loops if device clock jumped years ahead.
        var safety = 0;
        while (next <= cutoff && (end == null || next <= end) && safety < 400) {
          safety++;
          final occIso = next.toIso();

          final inserted = await into(transactions).insert(
            TransactionsCompanion.insert(
              id: _uuid.v4(),
              bookId: rule.bookId,
              type: rule.type,
              amountMinor: rule.amountMinor,
              feeMinor: Value(rule.feeMinor),
              accountId: Value(rule.accountId),
              toAccountId: Value(rule.toAccountId),
              categoryId: Value(rule.categoryId),
              recurringRuleId: Value(rule.id),
              recurringOccurrenceDate: Value(occIso),
              txDate: occIso,
              note: Value(rule.note),
              createdAt: nowUtc,
              updatedAt: nowUtc,
            ),
            mode: InsertMode.insertOrIgnore,
          );
          if (inserted > 0) postedCount++;

          next = PeriodCalculator.nextRecurringDate(
            currentDate: next,
            frequency: rule.frequency,
            intervalCount: rule.intervalCount,
            anchorDay: anchor,
          );
        }

        final shouldDeactivate = end != null && next > end;
        await (update(recurringRules)..where((r) => r.id.equals(rule.id)))
            .write(
          RecurringRulesCompanion(
            nextRunDate: Value(next.toIso()),
            isActive: Value(!shouldDeactivate),
            updatedAt: Value(nowUtc),
          ),
        );
      }

      return postedCount;
    });
  }
}
