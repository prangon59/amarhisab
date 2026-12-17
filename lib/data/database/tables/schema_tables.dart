import 'package:drift/drift.dart';

/// 1. Key-value app preferences (never stores PIN secrets).
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  @override
  String get tableName => 'app_settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// 2. Separate Workspaces ("Personal", "Business", and custom books).
@DataClassName('BookRow')
class Books extends Table {
  @override
  String get tableName => 'books';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get bookType => text().named('book_type')();
  TextColumn get icon => text()();
  IntColumn get color => integer()();
  BoolColumn get isArchived =>
      boolean().named('is_archived').withDefault(const Constant(false))();
  IntColumn get sortOrder =>
      integer().named('sort_order').withDefault(const Constant(0))();
  TextColumn get createdAt => text().named('created_at')();
  TextColumn get updatedAt => text().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// 3. Wallets / Accounts (Cash, Bank, Mobile Wallet, Savings).
@DataClassName('AccountRow')
class Accounts extends Table {
  @override
  String get tableName => 'accounts';

  TextColumn get id => text()();
  TextColumn get bookId => text().named('book_id')();
  TextColumn get name => text()();
  TextColumn get type => text()();
  IntColumn get openingBalanceMinor => integer()
      .named('opening_balance_minor')
      .withDefault(const Constant(0))();
  TextColumn get icon => text()();
  IntColumn get color => integer()();
  BoolColumn get isArchived =>
      boolean().named('is_archived').withDefault(const Constant(false))();
  IntColumn get sortOrder =>
      integer().named('sort_order').withDefault(const Constant(0))();
  TextColumn get createdAt => text().named('created_at')();
  TextColumn get updatedAt => text().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE',
  ];
}

/// 4. Flat Income & Expense categories scoped per book.
@DataClassName('CategoryRow')
class Categories extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get bookId => text().named('book_id')();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get icon => text()();
  IntColumn get color => integer()();
  BoolColumn get isDefault =>
      boolean().named('is_default').withDefault(const Constant(false))();
  BoolColumn get isArchived =>
      boolean().named('is_archived').withDefault(const Constant(false))();
  IntColumn get sortOrder =>
      integer().named('sort_order').withDefault(const Constant(0))();
  TextColumn get createdAt => text().named('created_at')();
  TextColumn get updatedAt => text().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE',
  ];
}

/// 5. Baki loans, informal investments (Friend), and pooled capital (Aunt).
@DataClassName('ObligationRow')
class Obligations extends Table {
  @override
  String get tableName => 'obligations';

  TextColumn get id => text()();
  TextColumn get bookId => text().named('book_id')();
  TextColumn get personName => text().named('person_name')();
  TextColumn get phone => text().nullable()();
  TextColumn get kind => text()();
  TextColumn get dueDate => text().named('due_date').nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get status => text()();
  TextColumn get createdAt => text().named('created_at')();
  TextColumn get updatedAt => text().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE',
  ];
}

/// 6. Recurring transaction rules evaluated automatically on app open.
@DataClassName('RecurringRuleRow')
class RecurringRules extends Table {
  @override
  String get tableName => 'recurring_rules';

  TextColumn get id => text()();
  TextColumn get bookId => text().named('book_id')();
  TextColumn get type => text()();
  IntColumn get amountMinor => integer().named('amount_minor')();
  IntColumn get feeMinor =>
      integer().named('fee_minor').withDefault(const Constant(0))();
  TextColumn get categoryId => text().named('category_id').nullable()();
  TextColumn get accountId => text().named('account_id')();
  TextColumn get toAccountId => text().named('to_account_id').nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get frequency => text()();
  IntColumn get intervalCount =>
      integer().named('interval_count').withDefault(const Constant(1))();
  IntColumn get anchorDay => integer().named('anchor_day').nullable()();
  TextColumn get startDate => text().named('start_date')();
  TextColumn get endDate => text().named('end_date').nullable()();
  TextColumn get nextRunDate => text().named('next_run_date')();
  BoolColumn get isActive =>
      boolean().named('is_active').withDefault(const Constant(true))();
  TextColumn get createdAt => text().named('created_at')();
  TextColumn get updatedAt => text().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK (amount_minor > 0)',
    'CHECK (fee_minor >= 0)',
    'CHECK (interval_count >= 1)',
    'FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE',
    'FOREIGN KEY (category_id) REFERENCES categories(id)',
    'FOREIGN KEY (account_id) REFERENCES accounts(id)',
    'FOREIGN KEY (to_account_id) REFERENCES accounts(id)',
  ];
}

/// 7. Unified financial ledger (single source of truth for all balances).
@DataClassName('TransactionRow')
class Transactions extends Table {
  @override
  String get tableName => 'transactions';

  TextColumn get id => text()();
  TextColumn get bookId => text().named('book_id')();
  TextColumn get type => text()();
  IntColumn get amountMinor => integer().named('amount_minor')();
  IntColumn get feeMinor =>
      integer().named('fee_minor').withDefault(const Constant(0))();
  TextColumn get accountId => text().named('account_id').nullable()();
  TextColumn get toAccountId => text().named('to_account_id').nullable()();
  TextColumn get categoryId => text().named('category_id').nullable()();
  TextColumn get obligationId => text().named('obligation_id').nullable()();
  TextColumn get batchId => text().named('batch_id').nullable()();
  BoolColumn get isOpening =>
      boolean().named('is_opening').withDefault(const Constant(false))();
  TextColumn get recurringRuleId =>
      text().named('recurring_rule_id').nullable()();
  TextColumn get recurringOccurrenceDate =>
      text().named('recurring_occurrence_date').nullable()();
  TextColumn get txDate => text().named('tx_date')();
  TextColumn get note => text().nullable()();
  TextColumn get deletedAt => text().named('deleted_at').nullable()();
  TextColumn get createdAt => text().named('created_at')();
  TextColumn get updatedAt => text().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK (amount_minor > 0)',
    'CHECK (fee_minor >= 0)',
    'FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE',
    'FOREIGN KEY (account_id) REFERENCES accounts(id)',
    'FOREIGN KEY (to_account_id) REFERENCES accounts(id)',
    'FOREIGN KEY (category_id) REFERENCES categories(id)',
    'FOREIGN KEY (obligation_id) REFERENCES obligations(id) ON DELETE CASCADE',
    'FOREIGN KEY (recurring_rule_id) REFERENCES recurring_rules(id) ON DELETE SET NULL',
  ];
}

/// 8. Monthly category spending budgets with configurable warning thresholds.
@DataClassName('BudgetRow')
class Budgets extends Table {
  @override
  String get tableName => 'budgets';

  TextColumn get id => text()();
  TextColumn get bookId => text().named('book_id')();
  TextColumn get categoryId => text().named('category_id')();
  TextColumn get yearMonth => text().named('year_month')();
  IntColumn get limitMinor => integer().named('limit_minor')();
  IntColumn get warningPercent =>
      integer().named('warning_percent').withDefault(const Constant(80))();
  TextColumn get createdAt => text().named('created_at')();
  TextColumn get updatedAt => text().named('updated_at')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {bookId, categoryId, yearMonth},
  ];

  @override
  List<String> get customConstraints => const [
    'CHECK (limit_minor > 0)',
    'CHECK (warning_percent BETWEEN 1 AND 99)',
    'FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE',
    'FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE',
  ];
}
