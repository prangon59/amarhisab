import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../app_database.dart';
import '../daos/settings_dao.dart';

class _CategorySeed {
  const _CategorySeed(this.name, this.type, this.icon, this.color);

  final String name;
  final String type;
  final String icon;
  final int color;
}

/// Idempotent first-launch database seeder creating default Personal & Business
/// books, tailored default categories, and default app preferences.
abstract final class DatabaseSeeder {
  static const _uuid = Uuid();

  static const List<_CategorySeed> _personalCategories = [
    // Expense
    _CategorySeed('Food & Dining', 'expense', 'restaurant', 0xFFEF4444),
    _CategorySeed('Transport', 'expense', 'directions_bus', 0xFF0284C7),
    _CategorySeed('Groceries', 'expense', 'shopping_basket', 0xFF16A34A),
    _CategorySeed('Rent & Housing', 'expense', 'home', 0xFF4F46E5),
    _CategorySeed('Utilities & Bills', 'expense', 'bolt', 0xFFD97706),
    _CategorySeed('Mobile & Internet', 'expense', 'smartphone', 0xFF7C3AED),
    _CategorySeed('Health & Medicine', 'expense', 'medical_services', 0xFFDC2626),
    _CategorySeed('Education', 'expense', 'school', 0xFF2563EB),
    _CategorySeed('Shopping', 'expense', 'shopping_bag', 0xFFDB2777),
    _CategorySeed('Family & Home', 'expense', 'family_restroom', 0xFF0D9488),
    _CategorySeed('Entertainment', 'expense', 'movie', 0xFF9333EA),
    _CategorySeed('Other Expense', 'expense', 'more_horiz', 0xFF64748B),
    // Income
    _CategorySeed('Salary', 'income', 'payments', 0xFF16A34A),
    _CategorySeed('Freelance', 'income', 'laptop', 0xFF4F46E5),
    _CategorySeed('Allowance', 'income', 'account_balance_wallet', 0xFF0284C7),
    _CategorySeed('Bonus', 'income', 'star', 0xFFD97706),
    _CategorySeed('Gift', 'income', 'card_giftcard', 0xFF7C3AED),
    _CategorySeed('Other Income', 'income', 'attach_money', 0xFF059669),
  ];

  static const List<_CategorySeed> _businessCategories = [
    // Expense
    _CategorySeed('Stock & Inventory', 'expense', 'inventory_2', 0xFF4F46E5),
    _CategorySeed('Supplier Payment', 'expense', 'local_shipping', 0xFF0284C7),
    _CategorySeed('Shop / Office Rent', 'expense', 'store', 0xFF7C3AED),
    _CategorySeed('Staff Salary', 'expense', 'groups', 0xFFEF4444),
    _CategorySeed('Delivery & Logistics', 'expense', 'delivery_dining', 0xFFD97706),
    _CategorySeed('Utilities & Internet', 'expense', 'bolt', 0xFF0D9488),
    _CategorySeed('Marketing & Ads', 'expense', 'campaign', 0xFFDB2777),
    _CategorySeed('Equipment & Tools', 'expense', 'build', 0xFF2563EB),
    _CategorySeed('Maintenance', 'expense', 'handyman', 0xFFEA580C),
    _CategorySeed('Other Expense', 'expense', 'more_horiz', 0xFF64748B),
    // Income
    _CategorySeed('Sales Revenue', 'income', 'point_of_sale', 0xFF16A34A),
    _CategorySeed('Service Income', 'income', 'work', 0xFF4F46E5),
    _CategorySeed('Client Payment', 'income', 'handshake', 0xFF0284C7),
    _CategorySeed('Commission', 'income', 'percent', 0xFFD97706),
    _CategorySeed('Other Income', 'income', 'attach_money', 0xFF059669),
  ];

  /// Seeds initial Personal & Business books, curated categories, and default
  /// settings if the database has no books yet. Safe to call on every launch.
  static Future<void> seedIfNeeded(AppDatabase db) async {
    await db.transaction(() async {
      final existingBooks = await db.select(db.books).get();
      if (existingBooks.isNotEmpty) return;

      final now = DateTime.now().toUtc().toIso8601String();
      final personalId = _uuid.v4();
      final businessId = _uuid.v4();

      await db.batch((batch) {
        batch.insertAll(db.books, [
          BooksCompanion.insert(
            id: personalId,
            name: 'Personal',
            bookType: 'personal',
            icon: 'person',
            color: 0xFF4F46E5,
            sortOrder: const Value(0),
            createdAt: now,
            updatedAt: now,
          ),
          BooksCompanion.insert(
            id: businessId,
            name: 'Business',
            bookType: 'business',
            icon: 'storefront',
            color: 0xFF7C3AED,
            sortOrder: const Value(1),
            createdAt: now,
            updatedAt: now,
          ),
        ]);

        batch.insertAll(db.categories, [
          for (var i = 0; i < _personalCategories.length; i++)
            CategoriesCompanion.insert(
              id: _uuid.v4(),
              bookId: personalId,
              name: _personalCategories[i].name,
              type: _personalCategories[i].type,
              icon: _personalCategories[i].icon,
              color: _personalCategories[i].color,
              isDefault: const Value(true),
              sortOrder: Value(i),
              createdAt: now,
              updatedAt: now,
            ),
          for (var i = 0; i < _businessCategories.length; i++)
            CategoriesCompanion.insert(
              id: _uuid.v4(),
              bookId: businessId,
              name: _businessCategories[i].name,
              type: _businessCategories[i].type,
              icon: _businessCategories[i].icon,
              color: _businessCategories[i].color,
              isDefault: const Value(true),
              sortOrder: Value(i),
              createdAt: now,
              updatedAt: now,
            ),
        ]);

        batch.insertAll(
          db.appSettings,
          [
            AppSettingsCompanion.insert(
              key: SettingKeys.activeBookId,
              value: personalId,
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.currencyCode,
              value: 'BDT',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.currencySymbol,
              value: '৳',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.decimalDigits,
              value: '2',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.numberFormat,
              value: 'south_asian',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.dateFormat,
              value: 'DD/MM/YYYY',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.firstDayOfWeek,
              value: '6',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.firstDayOfMonth,
              value: '1',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.themeMode,
              value: 'system',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.locale,
              value: 'en',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.onboardingCompleted,
              value: 'false',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.backupReminderEnabled,
              value: 'true',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.txSinceBackup,
              value: '0',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.appLockEnabled,
              value: 'false',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.biometricEnabled,
              value: 'false',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.lockTimeoutSeconds,
              value: '0',
            ),
            AppSettingsCompanion.insert(
              key: SettingKeys.hideBalances,
              value: 'false',
            ),
          ],
          mode: InsertMode.insertOrIgnore,
        );
      });
    });
  }

  /// Helper to seed default categories into a newly created custom book.
  static List<CategoriesCompanion> defaultCategoriesForBook({
    required String bookId,
    required String bookType,
    required String nowUtc,
  }) {
    final source =
        bookType == 'business' ? _businessCategories : _personalCategories;
    return [
      for (var i = 0; i < source.length; i++)
        CategoriesCompanion.insert(
          id: _uuid.v4(),
          bookId: bookId,
          name: source[i].name,
          type: source[i].type,
          icon: source[i].icon,
          color: source[i].color,
          isDefault: const Value(true),
          sortOrder: Value(i),
          createdAt: nowUtc,
          updatedAt: nowUtc,
        ),
    ];
  }
}
