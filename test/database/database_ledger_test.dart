import 'package:amar_hisab/core/errors/domain_exception.dart';
import 'package:amar_hisab/data/database/app_database.dart';
import 'package:amar_hisab/data/database/daos/ledger_dao.dart';
import 'package:amar_hisab/data/database/seed/database_seeder.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase db;
  const uuid = Uuid();
  const now = '2026-12-17T12:00:00Z';

  setUp(() async {
    db = AppDatabase.inMemory();
    await DatabaseSeeder.seedIfNeeded(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('schema v1 sets PRAGMA user_version=1, foreign_keys=ON, and idempotent seeding', () async {
    final userVer = await db.customSelect('PRAGMA user_version;').getSingle();
    final fk = await db.customSelect('PRAGMA foreign_keys;').getSingle();
    expect(userVer.read<int>('user_version'), 1);
    expect(fk.read<int>('foreign_keys'), 1);

    // Calling seeder a second time must not duplicate books or categories
    await DatabaseSeeder.seedIfNeeded(db);
    final books = await db.booksDao.getActiveBooks();
    expect(books.length, 2);
    expect(books.map((b) => b.name).toList(), ['Personal', 'Business']);

    final personalCats = await (db.select(db.categories)
          ..where((c) => c.bookId.equals(books[0].id)))
        .get();
    final businessCats = await (db.select(db.categories)
          ..where((c) => c.bookId.equals(books[1].id)))
        .get();
    expect(personalCats.length, greaterThanOrEqualTo(15));
    expect(businessCats.length, greaterThanOrEqualTo(12));
  });

  test('cannot delete the last remaining active book and deleting a book cascades cleanly', () async {
    final books = await db.booksDao.getActiveBooks();
    final bizId = books[1].id;

    // Verify invalid foreign key is rejected by SQLite
    await expectLater(
      () => db.into(db.accounts).insert(
        AccountsCompanion.insert(
          id: uuid.v4(),
          bookId: 'non-existent-book-id',
          name: 'Orphan',
          type: 'cash',
          icon: 'payments',
          color: 0xFF16A34A,
          createdAt: now,
          updatedAt: now,
        ),
      ),
      throwsA(isA<Exception>()),
    );

    // Deleting Business book cascades its seeded categories cleanly
    await db.booksDao.deleteBook(bizId);
    final remainingBizCats = await (db.select(db.categories)
          ..where((c) => c.bookId.equals(bizId)))
        .get();
    expect(remainingBizCats, isEmpty);

    expect(
      () => db.booksDao.deleteBook(books[0].id),
      throwsA(isA<LastBookDeletionException>()),
    );
  });

  test('exact integer transfer + bKash cash-out fee math & strict book isolation', () async {
    final books = await db.booksDao.getActiveBooks();
    final personalId = books[0].id;
    final businessId = books[1].id;

    final bkashId = uuid.v4();
    final cashId = uuid.v4();
    final bizCashId = uuid.v4();

    await db.batch((b) {
      b.insertAll(db.accounts, [
        AccountsCompanion.insert(
          id: bkashId,
          bookId: personalId,
          name: 'bKash',
          type: 'mobile_wallet',
          openingBalanceMinor: const Value(500000), // ৳5,000.00
          icon: 'smartphone',
          color: 0xFFE11D48,
          createdAt: now,
          updatedAt: now,
        ),
        AccountsCompanion.insert(
          id: cashId,
          bookId: personalId,
          name: 'Cash',
          type: 'cash',
          openingBalanceMinor: const Value(100000), // ৳1,000.00
          icon: 'payments',
          color: 0xFF16A34A,
          createdAt: now,
          updatedAt: now,
        ),
        AccountsCompanion.insert(
          id: bizCashId,
          bookId: businessId,
          name: 'Shop Cash',
          type: 'cash',
          openingBalanceMinor: const Value(999900), // ৳9,999.00
          icon: 'store',
          color: 0xFF7C3AED,
          createdAt: now,
          updatedAt: now,
        ),
      ]);
    });

    // Transfer ৳1,000.00 from bKash to Cash with ৳18.50 fee (PRD M-05 exact test)
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        type: 'transfer',
        amountMinor: 100000, // ৳1,000.00
        feeMinor: const Value(1850), // ৳18.50
        accountId: Value(bkashId),
        toAccountId: Value(cashId),
        txDate: '2026-12-17',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final personalAccounts =
        await db.ledgerDao.getAccountsWithBalances(personalId);
    final bkashBal =
        personalAccounts.firstWhere((a) => a.account.id == bkashId).balanceMinor;
    final cashBal =
        personalAccounts.firstWhere((a) => a.account.id == cashId).balanceMinor;

    expect(bkashBal, 398150); // 5,000 - 1,018.50 = 3,981.50
    expect(cashBal, 200000); // 1,000 + 1,000 = 2,000.00

    final overview = await db.ledgerDao.getBookOverview(
      personalId,
      periodStartIso: '2026-12-01',
      periodEndIso: '2026-12-31',
    );
    expect(overview.liquidBalanceMinor, 598150); // ৳5,981.50 (never includes biz ৳9,999!)
    expect(overview.periodIncomeMinor, 0);
    expect(overview.periodExpenseMinor, 1850); // ONLY ৳18.50 fee, NOT ৳1,018.50!
    expect(overview.transferFeesMinor, 1850);
  });

  test('PRD M-12 full Aunt (৳5L) + Friend (৳4L) + partial ৳2L returns + variable profits + 1-step return + reinvest + opening + loss', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final bankId = uuid.v4();

    // Start: Bank = ৳2,00,000.00 (20,000,000 paisa)
    await db.into(db.accounts).insert(
      AccountsCompanion.insert(
        id: bankId,
        bookId: personalId,
        name: 'Bank',
        type: 'bank',
        openingBalanceMinor: const Value(20000000),
        icon: 'account_balance',
        color: 0xFF4F46E5,
        createdAt: now,
        updatedAt: now,
      ),
    );

    Future<BookOverview> checkOverview() => db.ledgerDao.getBookOverview(
      personalId,
      periodStartIso: '2026-12-01',
      periodEndIso: '2026-12-31',
    );

    // 1. Capital Taken from Aunt: ৳5,00,000 -> Bank = ৳7L, Net Worth = ৳2L, Income = 0
    final auntId = uuid.v4();
    await db.into(db.obligations).insert(
      ObligationsCompanion.insert(
        id: auntId,
        bookId: personalId,
        personName: 'Aunt',
        kind: 'capital_taken',
        status: 'open',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        type: 'principal_in',
        amountMinor: 50000000,
        accountId: Value(bankId),
        obligationId: Value(auntId),
        txDate: '2026-12-01',
        createdAt: now,
        updatedAt: now,
      ),
    );
    var ov = await checkOverview();
    expect(ov.liquidBalanceMinor, 70000000);
    expect(ov.liabilitiesMinor, 50000000);
    expect(ov.trueNetWorthMinor, 20000000);
    expect(ov.periodIncomeMinor, 0);

    // 2. Investment Given to Friend: ৳4,00,000 -> Bank = ৳3L, Invested = ৳4L, Net Worth = ৳2L, Expense = 0
    final friendId = uuid.v4();
    await db.into(db.obligations).insert(
      ObligationsCompanion.insert(
        id: friendId,
        bookId: personalId,
        personName: 'Friend',
        kind: 'investment_given',
        status: 'open',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        type: 'principal_out',
        amountMinor: 40000000,
        accountId: Value(bankId),
        obligationId: Value(friendId),
        txDate: '2026-12-02',
        createdAt: now,
        updatedAt: now,
      ),
    );
    ov = await checkOverview();
    expect(ov.liquidBalanceMinor, 30000000);
    expect(ov.externalAssetsMinor, 40000000);
    expect(ov.trueNetWorthMinor, 20000000);
    expect(ov.periodExpenseMinor, 0);

    // 3. Friend pays ৳25,000 profit (Income) & you pay Aunt ৳10,000 share (Expense)
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        type: 'profit_in',
        amountMinor: 2500000,
        accountId: Value(bankId),
        obligationId: Value(friendId),
        txDate: '2026-12-10',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        type: 'profit_out',
        amountMinor: 1000000,
        accountId: Value(bankId),
        obligationId: Value(auntId),
        txDate: '2026-12-11',
        createdAt: now,
        updatedAt: now,
      ),
    );
    ov = await checkOverview();
    expect(ov.liquidBalanceMinor, 31500000); // ৳3,15,000
    expect(ov.periodIncomeMinor, 2500000); // +৳25,000
    expect(ov.periodExpenseMinor, 1000000); // -৳10,000
    expect(ov.trueNetWorthMinor, 21500000); // ৳2,15,000 (৳2L + ৳15k net!)

    // 4. Partial returns: Friend returns ৳2L (active ৳2L left) & you return ৳2L to Aunt (active ৳3L left)
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        type: 'principal_in',
        amountMinor: 20000000,
        accountId: Value(bankId),
        obligationId: Value(friendId),
        txDate: '2026-12-14',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        type: 'principal_out',
        amountMinor: 20000000,
        accountId: Value(bankId),
        obligationId: Value(auntId),
        txDate: '2026-12-15',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final summaries = await db.ledgerDao.getObligationSummaries(personalId);
    final friendSum = summaries.firstWhere((s) => s.obligation.id == friendId);
    final auntSum = summaries.firstWhere((s) => s.obligation.id == auntId);
    expect(friendSum.activePrincipalMinor, 20000000); // ৳2,00,000 left
    expect(auntSum.activePrincipalMinor, 30000000); // ৳3,00,000 left
    ov = await checkOverview();
    expect(ov.liquidBalanceMinor, 31500000); // Bank unchanged (+2L - 2L)
    expect(ov.trueNetWorthMinor, 21500000); // Net Worth still exact ৳2,15,000

    // 5. 1-step final return from Friend: ৳2L principal + ৳15k profit (shared batch_id)
    final batchId = uuid.v4();
    await db.batch((b) {
      b.insertAll(db.transactions, [
        TransactionsCompanion.insert(
          id: uuid.v4(),
          bookId: personalId,
          type: 'principal_in',
          amountMinor: 20000000,
          accountId: Value(bankId),
          obligationId: Value(friendId),
          batchId: Value(batchId),
          txDate: '2026-12-16',
          createdAt: now,
          updatedAt: now,
        ),
        TransactionsCompanion.insert(
          id: uuid.v4(),
          bookId: personalId,
          type: 'profit_in',
          amountMinor: 1500000,
          accountId: Value(bankId),
          obligationId: Value(friendId),
          batchId: Value(batchId),
          txDate: '2026-12-16',
          createdAt: now,
          updatedAt: now,
        ),
      ]);
    });
    ov = await checkOverview();
    expect(ov.liquidBalanceMinor, 53000000); // ৳5,30,000
    expect(ov.externalAssetsMinor, 0);
    expect(ov.periodIncomeMinor, 4000000); // ৳25k + ৳15k = ৳40k (NOT +৳2L!)
    expect(ov.trueNetWorthMinor, 23000000); // ৳2,30,000

    // 6. Opening pre-existing investment (৳1L, accountId=NULL, isOpening=true) + Reinvested Profit (৳10k) + Loss (৳10k)
    final oldInvId = uuid.v4();
    await db.into(db.obligations).insert(
      ObligationsCompanion.insert(
        id: oldInvId,
        bookId: personalId,
        personName: 'Pre-existing Deal',
        kind: 'investment_given',
        status: 'open',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        type: 'principal_out',
        amountMinor: 10000000,
        accountId: const Value(null),
        obligationId: Value(oldInvId),
        isOpening: const Value(true),
        txDate: '2026-12-17',
        createdAt: now,
        updatedAt: now,
      ),
    );
    ov = await checkOverview();
    expect(ov.liquidBalanceMinor, 53000000); // Bank untouched!
    expect(ov.externalAssetsMinor, 10000000); // +৳1L asset!
    expect(ov.trueNetWorthMinor, 33000000); // ৳3,30,000

    // Reinvested profit (৳10k non-cash profit_in + principal_out)
    final reinvestBatch = uuid.v4();
    await db.batch((b) {
      b.insertAll(db.transactions, [
        TransactionsCompanion.insert(
          id: uuid.v4(),
          bookId: personalId,
          type: 'profit_in',
          amountMinor: 1000000,
          accountId: const Value(null),
          obligationId: Value(oldInvId),
          batchId: Value(reinvestBatch),
          txDate: '2026-12-17',
          createdAt: now,
          updatedAt: now,
        ),
        TransactionsCompanion.insert(
          id: uuid.v4(),
          bookId: personalId,
          type: 'principal_out',
          amountMinor: 1000000,
          accountId: const Value(null),
          obligationId: Value(oldInvId),
          batchId: Value(reinvestBatch),
          txDate: '2026-12-17',
          createdAt: now,
          updatedAt: now,
        ),
      ]);
    });
    // Non-cash capital loss of ৳10k
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        type: 'principal_loss',
        amountMinor: 1000000,
        accountId: const Value(null),
        obligationId: Value(oldInvId),
        txDate: '2026-12-17',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final oldSum = (await db.ledgerDao.getObligationSummaries(personalId))
        .firstWhere((s) => s.obligation.id == oldInvId);
    expect(oldSum.activePrincipalMinor, 10000000); // 1L + 10k reinvest - 10k loss = 1L
    expect(oldSum.lifetimeProfitMinor, 1000000);
    expect(oldSum.totalLossOrForgivenMinor, 1000000);
    ov = await checkOverview();
    expect(ov.liquidBalanceMinor, 53000000); // Bank still untouched!
  });

  test('soft-deleted Undo transactions are excluded from balances and purged cleanly', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final cashId = uuid.v4();
    await db.into(db.accounts).insert(
      AccountsCompanion.insert(
        id: cashId,
        bookId: personalId,
        name: 'Cash',
        type: 'cash',
        openingBalanceMinor: const Value(100000),
        icon: 'payments',
        color: 0xFF16A34A,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final txId = uuid.v4();
    await db.into(db.transactions).insert(
      TransactionsCompanion.insert(
        id: txId,
        bookId: personalId,
        type: 'expense',
        amountMinor: 25000,
        accountId: Value(cashId),
        txDate: '2026-12-17',
        deletedAt: const Value('2026-12-17T12:05:00Z'),
        createdAt: now,
        updatedAt: now,
      ),
    );

    final accounts = await db.ledgerDao.getAccountsWithBalances(personalId);
    expect(accounts.single.balanceMinor, 100000); // Soft-deleted row ignored!

    final purged = await db.ledgerDao.purgeExpiredSoftDeletes();
    expect(purged, 1);
  });
}
