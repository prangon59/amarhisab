import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/domain_exception.dart';
import '../app_database.dart';
import '../tables/schema_tables.dart';

part 'categories_dao.g.dart';

@DriftAccessor(tables: [Categories, Transactions, Budgets, RecurringRules])
class CategoriesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoriesDaoMixin {
  CategoriesDao(super.db);

  static const _uuid = Uuid();

  /// Watches categories for [bookId] and optional [type] (`'expense'`|`'income'`).
  /// When [sortByFrequency] is true (used in fast `<10s` entry), most-used
  /// categories float to the top automatically.
  Stream<List<CategoryRow>> watchCategories(
    String bookId, {
    String? type,
    bool includeArchived = false,
    bool sortByFrequency = false,
  }) {
    if (!sortByFrequency) {
      final q = select(categories)
        ..where((c) {
          Expression<bool> expr = c.bookId.equals(bookId);
          if (type != null) expr = expr & c.type.equals(type);
          if (!includeArchived) expr = expr & c.isArchived.equals(false);
          return expr;
        })
        ..orderBy([(c) => OrderingTerm.asc(c.sortOrder), (c) => OrderingTerm.asc(c.name)]);
      return q.watch();
    }

    final typeClause = type != null ? 'AND c.type = ?' : '';
    final archivedClause = includeArchived ? '' : 'AND c.is_archived = 0';
    final sql = '''
      SELECT c.*,
        (SELECT COUNT(*) FROM transactions t
         WHERE t.category_id = c.id AND t.deleted_at IS NULL) AS usage_cnt
      FROM categories c
      WHERE c.book_id = ? $typeClause $archivedClause
      ORDER BY usage_cnt DESC, c.sort_order ASC, c.name ASC
    ''';

    return customSelect(
      sql,
      variables: [
        Variable.withString(bookId),
        if (type != null) Variable.withString(type),
      ],
      readsFrom: {categories, transactions},
    ).watch().map((rows) => rows.map((r) => categories.map(r.data)).toList());
  }

  Future<CategoryRow?> getById(String id) {
    return (select(categories)..where((c) => c.id.equals(id))).getSingleOrNull();
  }

  Future<String> createCategory({
    required String bookId,
    required String name,
    required String type,
    required String icon,
    required int color,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const DuplicateNameException('Category name cannot be empty.');
    }
    final id = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();

    await transaction(() async {
      final existing = await (select(categories)
            ..where(
              (c) =>
                  c.bookId.equals(bookId) &
                  c.type.equals(type) &
                  c.isArchived.equals(false),
            ))
          .get();
      final lower = trimmed.toLowerCase();
      if (existing.any((c) => c.name.trim().toLowerCase() == lower)) {
        throw DuplicateNameException('Category "$trimmed" already exists.');
      }
      await into(categories).insert(
        CategoriesCompanion.insert(
          id: id,
          bookId: bookId,
          name: trimmed,
          type: type,
          icon: icon,
          color: color,
          isDefault: const Value(false),
          sortOrder: Value(existing.length),
          createdAt: now,
          updatedAt: now,
        ),
      );
    });
    return id;
  }

  Future<void> updateCategory({
    required String categoryId,
    required String name,
    required String icon,
    required int color,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const DuplicateNameException('Category name cannot be empty.');
    }
    final now = DateTime.now().toUtc().toIso8601String();

    await transaction(() async {
      final current = await getById(categoryId);
      if (current == null) return;
      final existing = await (select(categories)
            ..where(
              (c) =>
                  c.bookId.equals(current.bookId) &
                  c.type.equals(current.type) &
                  c.isArchived.equals(false),
            ))
          .get();
      final lower = trimmed.toLowerCase();
      if (existing.any(
        (c) => c.id != categoryId && c.name.trim().toLowerCase() == lower,
      )) {
        throw DuplicateNameException('Category "$trimmed" already exists.');
      }
      await (update(categories)..where((c) => c.id.equals(categoryId))).write(
        CategoriesCompanion(
          name: Value(trimmed),
          icon: Value(icon),
          color: Value(color),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<int> countUsage(String categoryId) async {
    final row = await customSelect(
      'SELECT '
      '(SELECT COUNT(*) FROM transactions WHERE category_id = ? AND deleted_at IS NULL) + '
      '(SELECT COUNT(*) FROM budgets WHERE category_id = ?) + '
      '(SELECT COUNT(*) FROM recurring_rules WHERE category_id = ?) AS cnt',
      variables: [
        Variable.withString(categoryId),
        Variable.withString(categoryId),
        Variable.withString(categoryId),
      ],
      readsFrom: {transactions, budgets, recurringRules},
    ).getSingle();
    return row.read<int>('cnt');
  }

  Future<void> setArchived(String categoryId, bool archived) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await (update(categories)..where((c) => c.id.equals(categoryId))).write(
      CategoriesCompanion(isArchived: Value(archived), updatedAt: Value(now)),
    );
  }

  Future<void> deleteUnusedCategory(String categoryId) async {
    await transaction(() async {
      final usage = await countUsage(categoryId);
      if (usage > 0) {
        throw const DuplicateNameException(
          'This category is in use. Archive it or reassign its transactions first.',
        );
      }
      await (delete(categories)..where((c) => c.id.equals(categoryId))).go();
    });
  }

  /// Atomically reassigns all transactions, recurring rules, and budgets from
  /// [fromCategoryId] to [toCategoryId] (same book & type), then deletes [fromCategoryId].
  Future<void> reassignAndDelete({
    required String fromCategoryId,
    required String toCategoryId,
  }) async {
    if (fromCategoryId == toCategoryId) {
      throw const DuplicateNameException('Pick a different target category.');
    }
    await transaction(() async {
      final fromCat = await getById(fromCategoryId);
      final toCat = await getById(toCategoryId);
      if (fromCat == null || toCat == null) return;
      if (fromCat.bookId != toCat.bookId || fromCat.type != toCat.type) {
        throw const CrossBookViolationException(
          'Replacement category must be in the same book and of the same type.',
        );
      }
      final now = DateTime.now().toUtc().toIso8601String();

      await (update(transactions)
            ..where((t) => t.categoryId.equals(fromCategoryId)))
          .write(
        TransactionsCompanion(
          categoryId: Value(toCategoryId),
          updatedAt: Value(now),
        ),
      );
      await (update(recurringRules)
            ..where((r) => r.categoryId.equals(fromCategoryId)))
          .write(
        RecurringRulesCompanion(
          categoryId: Value(toCategoryId),
          updatedAt: Value(now),
        ),
      );

      // Move budgets only where target category does not already have one for that month
      final oldBudgets = await (select(budgets)
            ..where((b) => b.categoryId.equals(fromCategoryId)))
          .get();
      for (final b in oldBudgets) {
        final conflict = await (select(budgets)
              ..where(
                (t) =>
                    t.bookId.equals(b.bookId) &
                    t.categoryId.equals(toCategoryId) &
                    t.yearMonth.equals(b.yearMonth),
              ))
            .getSingleOrNull();
        if (conflict == null) {
          await (update(budgets)..where((t) => t.id.equals(b.id))).write(
            BudgetsCompanion(
              categoryId: Value(toCategoryId),
              updatedAt: Value(now),
            ),
          );
        } else {
          await (delete(budgets)..where((t) => t.id.equals(b.id))).go();
        }
      }

      await (delete(categories)..where((c) => c.id.equals(fromCategoryId))).go();
    });
  }
}
