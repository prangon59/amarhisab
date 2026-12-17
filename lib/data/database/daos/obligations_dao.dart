import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/domain_exception.dart';
import '../app_database.dart';
import '../tables/schema_tables.dart';
import 'ledger_dao.dart';
import 'settings_dao.dart';

part 'obligations_dao.g.dart';

/// Atomic transactional engine for Baki (Lent / Borrowed) & Informal
/// Investments (Investment Given / Capital Taken).
@DriftAccessor(tables: [Obligations, Transactions, Accounts, AppSettings])
class ObligationsDao extends DatabaseAccessor<AppDatabase>
    with _$ObligationsDaoMixin {
  ObligationsDao(super.db);

  static const _uuid = Uuid();

  static bool isAssetKind(String kind) =>
      kind == 'baki_lent' || kind == 'investment_given';

  static bool isInvestmentKind(String kind) =>
      kind == 'investment_given' || kind == 'capital_taken';

  Future<ObligationSummary?> getSummaryById(String obligationId) async {
    final row = await (select(obligations)
          ..where((o) => o.id.equals(obligationId)))
        .getSingleOrNull();
    if (row == null) return null;
    final list = await db.ledgerDao.getObligationSummaries(row.bookId);
    for (final s in list) {
      if (s.obligation.id == obligationId) return s;
    }
    return null;
  }

  /// Creates a Baki or Investment deal + its initial principal transaction.
  ///
  /// When [isOpening] is `true`, records a pre-existing deal (`accountId = NULL`)
  /// so Active Principal & True Net Worth update without changing today's wallet.
  Future<String> createObligation({
    required String bookId,
    required String personName,
    String? phone,
    required String kind,
    required int initialPrincipalMinor,
    String? accountId,
    bool isOpening = false,
    required String txDateIso,
    String? dueDateIso,
    String? note,
  }) async {
    final cleanName = personName.trim();
    if (cleanName.isEmpty) {
      throw const DuplicateNameException('Person name cannot be empty.');
    }
    if (initialPrincipalMinor <= 0) {
      throw const InvalidAmountException();
    }
    if (!isOpening && accountId == null) {
      throw const InvalidAmountException('Select a wallet for this entry.');
    }
    if (!isOpening && accountId != null) {
      final acc = await db.accountsDao.getById(accountId);
      if (acc == null || acc.bookId != bookId) {
        throw const CrossBookViolationException();
      }
    }

    final obId = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();
    final txType = isAssetKind(kind) ? 'principal_out' : 'principal_in';

    await transaction(() async {
      await into(obligations).insert(
        ObligationsCompanion.insert(
          id: obId,
          bookId: bookId,
          personName: cleanName,
          phone: Value(phone?.trim().isEmpty ?? true ? null : phone!.trim()),
          kind: kind,
          dueDate: Value(dueDateIso),
          note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
          status: 'open',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: _uuid.v4(),
          bookId: bookId,
          type: txType,
          amountMinor: initialPrincipalMinor,
          accountId: Value(isOpening ? null : accountId),
          obligationId: Value(obId),
          isOpening: Value(isOpening),
          txDate: txDateIso,
          note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await _bumpBackupCounter();
    });
    return obId;
  }

  /// Adds more capital to an existing deal (auto-reopens if settled).
  Future<void> topUpPrincipal({
    required String obligationId,
    required int amountMinor,
    required String accountId,
    required String txDateIso,
    String? note,
  }) async {
    if (amountMinor <= 0) throw const InvalidAmountException();
    await transaction(() async {
      final ob = await (select(obligations)
            ..where((o) => o.id.equals(obligationId)))
          .getSingle();
      final acc = await db.accountsDao.getById(accountId);
      if (acc == null || acc.bookId != ob.bookId) {
        throw const CrossBookViolationException();
      }
      final now = DateTime.now().toUtc().toIso8601String();
      final txType = isAssetKind(ob.kind) ? 'principal_out' : 'principal_in';

      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: _uuid.v4(),
          bookId: ob.bookId,
          type: txType,
          amountMinor: amountMinor,
          accountId: Value(accountId),
          obligationId: Value(obligationId),
          txDate: txDateIso,
          note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await recomputeStatus(obligationId);
      await _bumpBackupCounter();
    });
  }

  /// Records variable profit received (`investment_given`) or profit share paid
  /// (`capital_taken`) without altering principal.
  ///
  /// When [reinvestIntoPrincipal] is `true` (for `investment_given`), atomically
  /// records non-cash `profit_in` + `principal_out` under a shared `batchId` so
  /// Active Principal, Lifetime Profit, and True Net Worth increase while Bank stays unchanged.
  Future<void> recordProfit({
    required String obligationId,
    required int profitMinor,
    String? accountId,
    bool reinvestIntoPrincipal = false,
    required String txDateIso,
    String? note,
  }) async {
    if (profitMinor <= 0) throw const InvalidAmountException();
    await transaction(() async {
      final ob = await (select(obligations)
            ..where((o) => o.id.equals(obligationId)))
          .getSingle();
      if (!isInvestmentKind(ob.kind)) {
        throw const InvalidAmountException(
          'Profit entries apply only to Investment Given or Capital Taken.',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final cleanNote = note?.trim().isEmpty ?? true ? null : note!.trim();

      if (reinvestIntoPrincipal && ob.kind == 'investment_given') {
        final batchId = _uuid.v4();
        await batch((b) {
          b.insertAll(transactions, [
            TransactionsCompanion.insert(
              id: _uuid.v4(),
              bookId: ob.bookId,
              type: 'profit_in',
              amountMinor: profitMinor,
              accountId: const Value(null),
              obligationId: Value(obligationId),
              batchId: Value(batchId),
              txDate: txDateIso,
              note: Value(cleanNote ?? 'Reinvested profit'),
              createdAt: now,
              updatedAt: now,
            ),
            TransactionsCompanion.insert(
              id: _uuid.v4(),
              bookId: ob.bookId,
              type: 'principal_out',
              amountMinor: profitMinor,
              accountId: const Value(null),
              obligationId: Value(obligationId),
              batchId: Value(batchId),
              txDate: txDateIso,
              note: Value(cleanNote ?? 'Reinvested profit'),
              createdAt: now,
              updatedAt: now,
            ),
          ]);
        });
        await recomputeStatus(obligationId);
        await _bumpBackupCounter();
        return;
      }

      if (accountId == null) {
        throw const InvalidAmountException('Select a wallet for this entry.');
      }
      final acc = await db.accountsDao.getById(accountId);
      if (acc == null || acc.bookId != ob.bookId) {
        throw const CrossBookViolationException();
      }
      final txType = ob.kind == 'investment_given' ? 'profit_in' : 'profit_out';
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: _uuid.v4(),
          bookId: ob.bookId,
          type: txType,
          amountMinor: profitMinor,
          accountId: Value(accountId),
          obligationId: Value(obligationId),
          txDate: txDateIso,
          note: Value(cleanNote),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await (update(obligations)..where((o) => o.id.equals(obligationId)))
          .write(ObligationsCompanion(updatedAt: Value(now)));
      await _bumpBackupCounter();
    });
  }

  /// Partial or full principal return (+ optional Profit Included in 1 atomic step).
  ///
  /// Enforces `0 < principalReturnMinor <= activePrincipalMinor`.
  Future<void> returnPrincipal({
    required String obligationId,
    required int principalReturnMinor,
    int profitIncludedMinor = 0,
    required String accountId,
    required String txDateIso,
    String? note,
  }) async {
    if (principalReturnMinor <= 0) throw const InvalidAmountException();
    if (profitIncludedMinor < 0) {
      throw const InvalidAmountException('Profit amount cannot be negative.');
    }

    await transaction(() async {
      final summary = await getSummaryById(obligationId);
      if (summary == null) return;
      final ob = summary.obligation;
      if (principalReturnMinor > summary.activePrincipalMinor) {
        throw const NegativePrincipalException(
          'Return amount exceeds active principal. Put any extra return in the Profit field.',
        );
      }

      final acc = await db.accountsDao.getById(accountId);
      if (acc == null || acc.bookId != ob.bookId) {
        throw const CrossBookViolationException();
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final cleanNote = note?.trim().isEmpty ?? true ? null : note!.trim();
      final returnType =
          isAssetKind(ob.kind) ? 'principal_in' : 'principal_out';
      final hasProfit = profitIncludedMinor > 0 && isInvestmentKind(ob.kind);
      final batchId = hasProfit ? _uuid.v4() : null;

      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: _uuid.v4(),
          bookId: ob.bookId,
          type: returnType,
          amountMinor: principalReturnMinor,
          accountId: Value(accountId),
          obligationId: Value(obligationId),
          batchId: Value(batchId),
          txDate: txDateIso,
          note: Value(cleanNote),
          createdAt: now,
          updatedAt: now,
        ),
      );

      if (hasProfit) {
        final profitType =
            ob.kind == 'investment_given' ? 'profit_in' : 'profit_out';
        await into(transactions).insert(
          TransactionsCompanion.insert(
            id: _uuid.v4(),
            bookId: ob.bookId,
            type: profitType,
            amountMinor: profitIncludedMinor,
            accountId: Value(accountId),
            obligationId: Value(obligationId),
            batchId: Value(batchId),
            txDate: txDateIso,
            note: Value(cleanNote),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      await recomputeStatus(obligationId);
      await _bumpBackupCounter();
    });
  }

  /// Non-cash capital loss (`principal_loss`) or forgiven liability (`principal_forgiven`).
  Future<void> recordLossOrWriteOff({
    required String obligationId,
    required int amountMinor,
    required String txDateIso,
    String? note,
  }) async {
    if (amountMinor <= 0) throw const InvalidAmountException();
    await transaction(() async {
      final summary = await getSummaryById(obligationId);
      if (summary == null) return;
      if (amountMinor > summary.activePrincipalMinor) {
        throw const NegativePrincipalException();
      }
      final ob = summary.obligation;
      final now = DateTime.now().toUtc().toIso8601String();
      final type =
          isAssetKind(ob.kind) ? 'principal_loss' : 'principal_forgiven';

      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: _uuid.v4(),
          bookId: ob.bookId,
          type: type,
          amountMinor: amountMinor,
          accountId: const Value(null),
          obligationId: Value(obligationId),
          txDate: txDateIso,
          note: Value(note?.trim().isEmpty ?? true ? null : note!.trim()),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await recomputeStatus(obligationId);
      await _bumpBackupCounter();
    });
  }

  /// Recomputes and persists `'open'` vs `'settled'` status from the live ledger.
  Future<void> recomputeStatus(String obligationId) async {
    final summary = await getSummaryById(obligationId);
    if (summary == null) return;
    final nextStatus = summary.activePrincipalMinor <= 0 ? 'settled' : 'open';
    final now = DateTime.now().toUtc().toIso8601String();
    await (update(obligations)..where((o) => o.id.equals(obligationId))).write(
      ObligationsCompanion(status: Value(nextStatus), updatedAt: Value(now)),
    );
  }

  /// Deletes an obligation and cascades all linked principal/profit transactions.
  Future<void> deleteObligation(String obligationId) async {
    await (delete(obligations)..where((o) => o.id.equals(obligationId))).go();
  }

  Future<void> _bumpBackupCounter() async {
    final raw = await db.settingsDao.getValue(SettingKeys.txSinceBackup);
    final current = int.tryParse(raw ?? '') ?? 0;
    await db.settingsDao.setValue(
      SettingKeys.txSinceBackup,
      (current + 1).toString(),
    );
  }
}
