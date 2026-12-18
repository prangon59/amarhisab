import 'dart:convert';

import 'package:amar_hisab/core/date/local_date.dart';
import 'package:amar_hisab/data/database/app_database.dart';
import 'package:amar_hisab/data/database/daos/transactions_dao.dart';
import 'package:amar_hisab/data/database/seed/database_seeder.dart';
import 'package:amar_hisab/data/services/app_lock_service.dart';
import 'package:amar_hisab/features/backup/data/backup_service.dart';
import 'package:amar_hisab/features/backup/domain/backup_codec.dart';
import 'package:amar_hisab/features/backup/domain/csv_exporter.dart';
import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

class _MemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> delete(String key) async => _data.remove(key);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.inMemory();
    await DatabaseSeeder.seedIfNeeded(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('ReportsDao & BudgetsDao: living-only toggle, Transfer Fees, 80% warning, 100% exceeded & copy last month', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final bankId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Bank',
      type: 'bank',
      openingBalanceMinor: 10000000,
      icon: 'account_balance',
      color: 0xFF4F46E5,
    );
    final cashId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Cash',
      type: 'cash',
      openingBalanceMinor: 100000,
      icon: 'payments',
      color: 0xFF16A34A,
    );
    final expCats = await db.categoriesDao
        .watchCategories(personalId, type: 'expense')
        .first;
    final foodCat = expCats.firstWhere((c) => c.name == 'Food & Dining');
    final transCat = expCats.firstWhere((c) => c.name == 'Transport');

    // Food spent ৳8,400 / ৳10,000 cap -> 84% Warning
    await db.budgetsDao.upsertBudget(
      bookId: personalId,
      categoryId: foodCat.id,
      yearMonth: '2026-12',
      limitMinor: 1000000,
      warningPercent: 80,
    );
    await db.transactionsDao.createStandardTransaction(
      bookId: personalId,
      type: 'expense',
      amountMinor: 840000,
      accountId: cashId,
      categoryId: foodCat.id,
      txDateIso: '2026-12-10',
    );

    // Transport spent ৳3,400 / ৳3,000 cap -> 113% Exceeded
    await db.budgetsDao.upsertBudget(
      bookId: personalId,
      categoryId: transCat.id,
      yearMonth: '2026-12',
      limitMinor: 300000,
    );
    await db.transactionsDao.createStandardTransaction(
      bookId: personalId,
      type: 'expense',
      amountMinor: 340000,
      accountId: cashId,
      categoryId: transCat.id,
      txDateIso: '2026-12-11',
    );

    // Transfer fee ৳18.50 + Aunt profit share paid ৳10,000
    await db.transactionsDao.createStandardTransaction(
      bookId: personalId,
      type: 'transfer',
      amountMinor: 100000,
      feeMinor: 1850,
      accountId: bankId,
      toAccountId: cashId,
      txDateIso: '2026-12-12',
    );
    final auntId = await db.obligationsDao.createObligation(
      bookId: personalId,
      personName: 'Aunt',
      kind: 'capital_taken',
      initialPrincipalMinor: 50000000,
      accountId: bankId,
      txDateIso: '2026-12-01',
    );
    await db.obligationsDao.recordProfit(
      obligationId: auntId,
      profitMinor: 1000000,
      accountId: bankId,
      txDateIso: '2026-12-15',
    );

    // Verify Budgets sorted Exceeded -> Warning
    final budgets = await db.budgetsDao
        .watchBudgetsForPeriod(
          bookId: personalId,
          yearMonth: '2026-12',
          periodStartIso: '2026-12-01',
          periodEndIso: '2026-12-31',
        )
        .first;
    expect(budgets.length, 2);
    expect(budgets[0].categoryName, 'Transport');
    expect(budgets[0].isExceeded, isTrue);
    expect(budgets[1].categoryName, 'Food & Dining');
    expect(budgets[1].isWarning, isTrue);

    // Copy Dec budgets into Jan 2027 without duplicates
    final copied1 = await db.budgetsDao.copyFromPreviousMonth(
      bookId: personalId,
      targetYearMonth: '2027-01',
    );
    expect(copied1, 2);
    final copied2 = await db.budgetsDao.copyFromPreviousMonth(
      bookId: personalId,
      targetYearMonth: '2027-01',
    );
    expect(copied2, 0);

    // Verify Reports breakdown with & without investment flows
    final fullSlices = await db.reportsDao
        .watchExpenseBreakdown(
          bookId: personalId,
          periodStartIso: '2026-12-01',
          periodEndIso: '2026-12-31',
          includeInvestmentFlows: true,
        )
        .first;
    expect(fullSlices.any((s) => s.name == 'Profit Share Paid'), isTrue);
    expect(fullSlices.any((s) => s.name == 'Transfer Fees' && s.amountMinor == 1850), isTrue);

    final livingSlices = await db.reportsDao
        .watchExpenseBreakdown(
          bookId: personalId,
          periodStartIso: '2026-12-01',
          periodEndIso: '2026-12-31',
          includeInvestmentFlows: false,
        )
        .first;
    expect(livingSlices.any((s) => s.name == 'Profit Share Paid'), isFalse);
    expect(livingSlices.any((s) => s.name == 'Transfer Fees'), isTrue);
  });

  test('RecurringDao clamps anchorDay=31 across Feb/Mar/Apr and is 100% duplicate-proof', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final cashId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Cash',
      type: 'cash',
      openingBalanceMinor: 5000000,
      icon: 'payments',
      color: 0xFF16A34A,
    );
    final rentCat = (await db.categoriesDao
            .watchCategories(personalId, type: 'expense')
            .first)
        .firstWhere((c) => c.name == 'Rent & Housing');

    await db.recurringDao.createRule(
      bookId: personalId,
      type: 'expense',
      amountMinor: 1000000, // ৳10,000
      categoryId: rentCat.id,
      accountId: cashId,
      note: 'Monthly Rent',
      frequency: 'monthly',
      startDate: const LocalDate(2026, 1, 31),
    );

    // Catch up through April 30 -> Jan 31, Feb 28, Mar 31, Apr 30 (4 runs!)
    final posted = await db.recurringDao.processDueRules(
      today: const LocalDate(2026, 4, 30),
    );
    expect(posted, 4);

    // Re-running on same day must post 0 duplicates!
    final repeat = await db.recurringDao.processDueRules(
      today: const LocalDate(2026, 4, 30),
    );
    expect(repeat, 0);

    final txs = await db.transactionsDao
        .watchFilteredTransactions(
          personalId,
          const HistoryFilter(sort: HistorySort.oldest),
        )
        .first;
    expect(
      txs.map((t) => t.tx.txDate).toList(),
      ['2026-01-31', '2026-02-28', '2026-03-31', '2026-04-30'],
    );
  });

  test('BackupService + BackupCodec: plain & AES-256 encrypted round-trip, wrong password, corrupt checksum, and v0->v1 migration', () async {
    final books = await db.booksDao.getActiveBooks();
    final personalId = books[0].id;
    final businessId = books[1].id;

    final bankId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Bank',
      type: 'bank',
      openingBalanceMinor: 20000000,
      icon: 'account_balance',
      color: 0xFF4F46E5,
    );
    await db.accountsDao.createAccount(
      bookId: businessId,
      name: 'Shop Cash',
      type: 'cash',
      openingBalanceMinor: 5000000,
      icon: 'store',
      color: 0xFF7C3AED,
    );
    final auntId = await db.obligationsDao.createObligation(
      bookId: personalId,
      personName: 'Aunt',
      kind: 'capital_taken',
      initialPrincipalMinor: 50000000,
      accountId: bankId,
      txDateIso: '2026-12-01',
    );
    await db.obligationsDao.recordProfit(
      obligationId: auntId,
      profitMinor: 1000000,
      accountId: bankId,
      txDateIso: '2026-12-10',
    );

    final service = BackupService(db);

    // 1. Export AES-256-GCM encrypted backup (use fast 2000 iterations in unit tests)
    final encryptedJson = await service.exportToJsonString(
      password: 'MyStrongPassword!2026',
      pbkdf2Iterations: 2000,
    );
    expect(BackupCodec.isEncryptedFile(encryptedJson), isTrue);

    // Wrong password must fail cleanly
    await expectLater(
      () => BackupCodec.decodeAndValidate(
        rawJson: encryptedJson,
        password: 'WrongPassword',
      ),
      throwsA(isA<InvalidBackupPasswordException>()),
    );

    // Decrypt & Preview
    final preview = await BackupCodec.decodeAndValidate(
      rawJson: encryptedJson,
      password: 'MyStrongPassword!2026',
    );
    expect(preview.bookSummaries.length, 2);
    expect(preview.bookSummaries[0].liquidBalanceMinor, 69000000); // 2L + 5L - 10k
    expect(preview.bookSummaries[0].trueNetWorthMinor, 19000000); // 2L - 10k
    expect(preview.bookSummaries[1].liquidBalanceMinor, 5000000);

    // Simulate Uninstall -> Fresh Reinstall -> Restore into a brand-new DB!
    final freshDb = AppDatabase.inMemory();
    addTearDown(freshDb.close);
    await DatabaseSeeder.seedIfNeeded(freshDb);
    await BackupService(freshDb).applyValidatedRestore(preview);

    final restoredBooks = await freshDb.booksDao.getActiveBooks();
    expect(restoredBooks.length, 2);
    final restoredOv = await freshDb.ledgerDao.getBookOverview(
      personalId,
      periodStartIso: '2026-12-01',
      periodEndIso: '2026-12-31',
    );
    expect(restoredOv.liquidBalanceMinor, 69000000);
    expect(restoredOv.trueNetWorthMinor, 19000000);

    // 2. Corrupt/tampered plain backup must fail checksum & leave existing DB untouched
    final plainJson = await service.exportToJsonString();
    final tampered = plainJson.replaceFirst('Shop Cash', 'Hacked Cash');
    await expectLater(
      () => BackupCodec.decodeAndValidate(rawJson: tampered),
      throwsA(isA<CorruptBackupException>()),
    );

    // 3. Future version rejected cleanly
    final futureMap = jsonDecode(plainJson) as Map<String, dynamic>;
    futureMap['format_version'] = 99;
    await expectLater(
      () => BackupCodec.decodeAndValidate(rawJson: jsonEncode(futureMap)),
      throwsA(isA<UnsupportedBackupVersionException>()),
    );

    // 4. Older legacy format (format_version: 0 without obligations/budgets) migrates to v1!
    final legacyPayload = <String, dynamic>{
      'app_settings': [
        {'key': 'currency_symbol', 'value': '৳'},
      ],
      'books': [
        {
          'id': 'b1',
          'name': 'Personal',
          'book_type': 'personal',
          'icon': 'person',
          'color': 0xFF4F46E5,
          'is_archived': 0,
          'sort_order': 0,
          'created_at': '2025-01-01T00:00:00Z',
          'updated_at': '2025-01-01T00:00:00Z',
        },
      ],
      'accounts': [
        {
          'id': 'a1',
          'book_id': 'b1',
          'name': 'Cash',
          'type': 'cash',
          'opening_balance_minor': 50000,
          'icon': 'payments',
          'color': 0xFF16A34A,
          'is_archived': 0,
          'sort_order': 0,
          'created_at': '2025-01-01T00:00:00Z',
          'updated_at': '2025-01-01T00:00:00Z',
        },
      ],
      'categories': <dynamic>[],
      'transactions': <dynamic>[],
    };
    final legacyCanon = BackupCodec.canonicalJsonEncode(legacyPayload);
    final digest = await Sha256().hash(utf8.encode(legacyCanon));
    final hex = digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final legacyEnvelope = jsonEncode({
      'app': 'amar_hisab',
      'format_version': 0,
      'schema_version': 1,
      'app_version': '0.9.0',
      'exported_at': '2025-01-01T00:00:00Z',
      'encrypted': false,
      'checksum_sha256': hex,
      'payload': legacyPayload,
    });
    final legacyPreview =
        await BackupCodec.decodeAndValidate(rawJson: legacyEnvelope);
    expect(legacyPreview.bookSummaries.single.liquidBalanceMinor, 50000);
  });

  test('CsvExporter outputs UTF-8 BOM and RFC-4180 escaped commas, quotes, and Bangla notes', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final cashId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Cash',
      type: 'cash',
      openingBalanceMinor: 100000,
      icon: 'payments',
      color: 0xFF16A34A,
    );
    final foodCat = (await db.categoriesDao
            .watchCategories(personalId, type: 'expense')
            .first)
        .first;
    await db.transactionsDao.createStandardTransaction(
      bookId: personalId,
      type: 'expense',
      amountMinor: 12550,
      accountId: cashId,
      categoryId: foodCat.id,
      txDateIso: '2026-12-17',
      note: 'রহিমের দোকান, চা "স্পেশাল"',
    );

    final items = await db.transactionsDao
        .watchFilteredTransactions(personalId, const HistoryFilter())
        .first;
    final csv = CsvExporter.exportTransactions(
      bookName: 'Personal',
      currencyCode: 'BDT',
      decimalDigits: 2,
      items: items,
    );
    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv.contains('125.50'), isTrue);
    expect(csv.contains('"রহিমের দোকান, চা ""স্পেশাল"""'), isTrue);
  });

  test('AppLockService stores salted PBKDF2 PIN hash and enforces 30s lockout after 5 wrong attempts', () async {
    final store = _MemorySecureStore();
    final lock = AppLockService(store: store, pbkdf2Iterations: 1000);

    await lock.setPin('4829');
    expect(await lock.hasPinConfigured(), isTrue);
    // Verify plaintext PIN is never stored
    expect(await store.read('amar_hisab_pin_hash_v1'), isNot('4829'));

    // 4 wrong attempts -> not locked out yet
    for (var i = 1; i <= 4; i++) {
      final res = await lock.verifyPin('0000');
      expect(res.success, isFalse);
      expect(res.failedAttempts, i);
      expect(res.isLockedOut, isFalse);
    }
    // 5th wrong attempt triggers 30s lockout
    final lockedRes = await lock.verifyPin('0000');
    expect(lockedRes.isLockedOut, isTrue);
    expect(lockedRes.cooldownSeconds, 30);

    // Fresh lock instance verifies correct PIN unlocks cleanly
    final freshLock = AppLockService(store: store, pbkdf2Iterations: 1000);
    final ok = await freshLock.verifyPin('4829');
    expect(ok.success, isTrue);
  });

  test('Performance & ledger accuracy: 5,000 transactions query and balance in <1s', () async {
    final personalId = (await db.booksDao.getActiveBooks()).first.id;
    final cashId = await db.accountsDao.createAccount(
      bookId: personalId,
      name: 'Cash',
      type: 'cash',
      openingBalanceMinor: 10000000,
      icon: 'payments',
      color: 0xFF16A34A,
    );
    final expCats = await db.categoriesDao
        .watchCategories(personalId, type: 'expense')
        .first;
    final foodId = expCats.first.id;
    final now = DateTime.now().toUtc().toIso8601String();

    await db.batch((batch) {
      batch.insertAll(
        db.transactions,
        [
          for (var i = 0; i < 5000; i++)
            TransactionsCompanion.insert(
              id: 'perf-tx-$i',
              bookId: personalId,
              type: 'expense',
              amountMinor: 1000, // ৳10.00 each -> ৳50,000.00 total
              accountId: Value(cashId),
              categoryId: Value(foodId),
              txDate: '2026-12-${((i % 28) + 1).toString().padLeft(2, '0')}',
              createdAt: now,
              updatedAt: now,
            ),
        ],
      );
    });

    final sw = Stopwatch()..start();
    final ov = await db.ledgerDao.getBookOverview(
      personalId,
      periodStartIso: '2026-12-01',
      periodEndIso: '2026-12-31',
    );
    final recent = await db.transactionsDao.watchRecentTransactions(personalId, limit: 50).first;
    final trend = await db.reportsDao.getMonthlyTrend(
      bookId: personalId,
      anchorYearMonth: '2026-12',
    );
    sw.stop();

    expect(ov.periodExpenseMinor, 5000000); // 5,000 * ৳10.00 = ৳50,000.00
    expect(recent.length, 50);
    expect(trend.last.expenseMinor, 5000000);
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });
}
