import 'package:amar_hisab/core/errors/domain_exception.dart';
import 'package:amar_hisab/data/database/app_database.dart';
import 'package:amar_hisab/data/database/daos/transactions_dao.dart';
import 'package:amar_hisab/data/database/seed/database_seeder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase db;
  const uuid = Uuid();

  setUp(() async {
    db = AppDatabase.inMemory();
    await DatabaseSeeder.seedIfNeeded(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('AccountsDao enforces last-wallet guard and transaction deletion protection', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final cashId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Cash',
      type: 'cash',
      openingBalanceMinor: 500000,
      icon: 'payments',
      color: 0xFF16A34A,
    );

    // Cannot archive or delete the only active account in a book
    await expectLater(
      () => db.accountsDao.archiveAccount(cashId),
      throwsA(isA<LastAccountArchiveException>()),
    );

    final bkashId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'bKash',
      type: 'mobile_wallet',
      openingBalanceMinor: 100000,
      icon: 'smartphone',
      color: 0xFFDB2777,
    );

    final cats = await db.categoriesDao
        .watchCategories(personalId, type: 'expense')
        .first;
    await db.transactionsDao.createStandardTransaction(
      bookId: personalId,
      type: 'expense',
      amountMinor: 25000,
      accountId: cashId,
      categoryId: cats.first.id,
      txDateIso: '2026-12-17',
      note: 'Lunch',
    );

    // Cash has a transaction -> hard delete blocked, archiving succeeds
    await expectLater(
      () => db.accountsDao.deleteAccountIfUnused(cashId),
      throwsA(isA<AccountHasTransactionsException>()),
    );
    await db.accountsDao.archiveAccount(cashId);
    final archivedRow = await db.accountsDao.getById(cashId);
    expect(archivedRow?.isArchived, isTrue);

    // Unused second wallet cannot be deleted while it's the last active wallet
    await expectLater(
      () => db.accountsDao.deleteAccountIfUnused(bkashId),
      throwsA(isA<LastAccountArchiveException>()),
    );
  });

  test('CategoriesDao reassignAndDelete moves transactions & budgets with zero orphans', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final cashId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Cash',
      type: 'cash',
      openingBalanceMinor: 1000000,
      icon: 'payments',
      color: 0xFF16A34A,
    );

    final customCatId = await db.categoriesDao.createCategory(
      bookId: personalId,
      name: 'Tea & Snacks',
      type: 'expense',
      icon: 'coffee',
      color: 0xFFD97706,
    );
    final foodCat = (await db.categoriesDao
            .watchCategories(personalId, type: 'expense')
            .first)
        .firstWhere((c) => c.name == 'Food & Dining');

    final txId = await db.transactionsDao.createStandardTransaction(
      bookId: personalId,
      type: 'expense',
      amountMinor: 15000,
      accountId: cashId,
      categoryId: customCatId,
      txDateIso: '2026-12-17',
      note: 'Tong tea',
    );
    await db.into(db.budgets).insert(
      BudgetsCompanion.insert(
        id: uuid.v4(),
        bookId: personalId,
        categoryId: customCatId,
        yearMonth: '2026-12',
        limitMinor: 200000,
        createdAt: '2026-12-17T00:00:00Z',
        updatedAt: '2026-12-17T00:00:00Z',
      ),
    );

    await db.categoriesDao.reassignAndDelete(
      fromCategoryId: customCatId,
      toCategoryId: foodCat.id,
    );

    expect(await db.categoriesDao.getById(customCatId), isNull);
    final updatedTx = await (db.select(db.transactions)
          ..where((t) => t.id.equals(txId)))
        .getSingle();
    expect(updatedTx.categoryId, foodCat.id);
    final movedBudget = await (db.select(db.budgets)
          ..where((b) => b.categoryId.equals(foodCat.id)))
        .getSingle();
    expect(movedBudget.limitMinor, 200000);
  });

  test('TransactionsDao validates transfers, filters history, and supports 5s Undo', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final bkashId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'bKash',
      type: 'mobile_wallet',
      openingBalanceMinor: 500000,
      icon: 'smartphone',
      color: 0xFFDB2777,
    );
    final cashId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Cash',
      type: 'cash',
      openingBalanceMinor: 100000,
      icon: 'payments',
      color: 0xFF16A34A,
    );

    // Same-account transfer blocked
    await expectLater(
      () => db.transactionsDao.createStandardTransaction(
        bookId: personalId,
        type: 'transfer',
        amountMinor: 50000,
        accountId: bkashId,
        toAccountId: bkashId,
        txDateIso: '2026-12-17',
      ),
      throwsA(isA<SameAccountTransferException>()),
    );

    // Valid transfer with ৳18.50 fee
    final trfId = await db.transactionsDao.createStandardTransaction(
      bookId: personalId,
      type: 'transfer',
      amountMinor: 100000,
      feeMinor: 1850,
      accountId: bkashId,
      toAccountId: cashId,
      txDateIso: '2026-12-17',
      note: 'Cash out near office',
    );

    // Search & filter
    final matches = await db.transactionsDao
        .watchFilteredTransactions(
          personalId,
          const HistoryFilter(searchQuery: 'office', typeGroup: 'transfer'),
        )
        .first;
    expect(matches.length, 1);
    expect(matches.single.tx.feeMinor, 1850);

    // Soft-delete + Undo restores exact balances
    final deletedIds = await db.transactionsDao.softDeleteForUndo(trfId);
    expect(deletedIds, [trfId]);
    var bkashBal = (await db.ledgerDao.getAccountsWithBalances(personalId))
        .firstWhere((a) => a.account.id == bkashId)
        .balanceMinor;
    expect(bkashBal, 500000); // Reverted!

    await db.transactionsDao.undoSoftDelete(deletedIds);
    bkashBal = (await db.ledgerDao.getAccountsWithBalances(personalId))
        .firstWhere((a) => a.account.id == bkashId)
        .balanceMinor;
    expect(bkashBal, 398150); // Restored!
  });

  test('ObligationsDao handles Aunt + Friend partial returns, variable profits, 1-step batch Undo, reinvest, opening & loss', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final bankId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Bank',
      type: 'bank',
      openingBalanceMinor: 20000000, // ৳2,00,000
      icon: 'account_balance',
      color: 0xFF4F46E5,
    );

    // 1. Capital Taken from Aunt: ৳5L
    final auntId = await db.obligationsDao.createObligation(
      bookId: personalId,
      personName: 'Aunt',
      kind: 'capital_taken',
      initialPrincipalMinor: 50000000,
      accountId: bankId,
      txDateIso: '2026-12-01',
    );

    // 2. Investment Given to Friend: ৳4L
    final friendId = await db.obligationsDao.createObligation(
      bookId: personalId,
      personName: 'Friend',
      kind: 'investment_given',
      initialPrincipalMinor: 40000000,
      accountId: bankId,
      txDateIso: '2026-12-02',
    );

    // 3. Variable profits: Friend +৳25k, Aunt -৳10k
    await db.obligationsDao.recordProfit(
      obligationId: friendId,
      profitMinor: 2500000,
      accountId: bankId,
      txDateIso: '2026-12-10',
    );
    await db.obligationsDao.recordProfit(
      obligationId: auntId,
      profitMinor: 1000000,
      accountId: bankId,
      txDateIso: '2026-12-11',
    );

    // 4. Partial returns: ৳2L from Friend, ৳2L to Aunt
    await db.obligationsDao.returnPrincipal(
      obligationId: friendId,
      principalReturnMinor: 20000000,
      accountId: bankId,
      txDateIso: '2026-12-14',
    );
    await db.obligationsDao.returnPrincipal(
      obligationId: auntId,
      principalReturnMinor: 20000000,
      accountId: bankId,
      txDateIso: '2026-12-15',
    );

    expect(
      (await db.obligationsDao.getSummaryById(friendId))!.activePrincipalMinor,
      20000000,
    );
    expect(
      (await db.obligationsDao.getSummaryById(auntId))!.activePrincipalMinor,
      30000000,
    );

    // Over-principal return blocked cleanly
    await expectLater(
      () => db.obligationsDao.returnPrincipal(
        obligationId: friendId,
        principalReturnMinor: 20000001,
        accountId: bankId,
        txDateIso: '2026-12-16',
      ),
      throwsA(isA<NegativePrincipalException>()),
    );

    // 5. 1-step final return from Friend: ৳2L principal + ৳15k profit -> Settled!
    await db.obligationsDao.returnPrincipal(
      obligationId: friendId,
      principalReturnMinor: 20000000,
      profitIncludedMinor: 1500000,
      accountId: bankId,
      txDateIso: '2026-12-16',
    );
    var friendSum = (await db.obligationsDao.getSummaryById(friendId))!;
    expect(friendSum.activePrincipalMinor, 0);
    expect(friendSum.obligation.status, 'settled');
    expect(friendSum.lifetimeProfitMinor, 4000000); // ৳40k

    // Atomic batch Undo on that 1-step return deletes BOTH rows & reopens Friend to 'open'
    final friendLedger =
        await db.transactionsDao.watchTransactionsForObligation(friendId).first;
    final batchTx = friendLedger.firstWhere((t) => t.tx.batchId != null);
    final batchDeleted = await db.transactionsDao.softDeleteForUndo(batchTx.tx.id);
    expect(batchDeleted.length, 2); // Both principal + profit undone together!
    friendSum = (await db.obligationsDao.getSummaryById(friendId))!;
    expect(friendSum.obligation.status, 'open');
    expect(friendSum.activePrincipalMinor, 20000000);

    // Undo restores Settled cleanly
    await db.transactionsDao.undoSoftDelete(batchDeleted);
    friendSum = (await db.obligationsDao.getSummaryById(friendId))!;
    expect(friendSum.obligation.status, 'settled');

    // 6. Opening pre-existing deal + Reinvested profit + Capital loss
    final oldId = await db.obligationsDao.createObligation(
      bookId: personalId,
      personName: 'Old Venture',
      kind: 'investment_given',
      initialPrincipalMinor: 10000000, // ৳1L
      isOpening: true,
      txDateIso: '2026-12-17',
    );
    await db.obligationsDao.recordProfit(
      obligationId: oldId,
      profitMinor: 1500000, // ৳15k reinvested
      reinvestIntoPrincipal: true,
      txDateIso: '2026-12-17',
    );
    var oldSum = (await db.obligationsDao.getSummaryById(oldId))!;
    expect(oldSum.activePrincipalMinor, 11500000); // ৳1,15,000
    expect(oldSum.lifetimeProfitMinor, 1500000);

    await db.obligationsDao.recordLossOrWriteOff(
      obligationId: oldId,
      amountMinor: 11500000,
      txDateIso: '2026-12-17',
      note: 'Write off',
    );
    oldSum = (await db.obligationsDao.getSummaryById(oldId))!;
    expect(oldSum.activePrincipalMinor, 0);
    expect(oldSum.obligation.status, 'settled');

    // Verify Bank Liquid Balance remained untouched by opening/reinvest/loss
    final ov = await db.ledgerDao.getBookOverview(
      personalId,
      periodStartIso: '2026-12-01',
      periodEndIso: '2026-12-31',
    );
    expect(ov.liquidBalanceMinor, 53000000); // ৳5,30,000 exact!
    expect(ov.liabilitiesMinor, 30000000); // Aunt ৳3L left
    expect(ov.trueNetWorthMinor, 23000000); // ৳2,30,000 exact!
  });
}
