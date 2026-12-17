import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_catalog.dart';
import '../../../core/date/local_date.dart';
import '../../../core/errors/domain_exception.dart';
import '../../../core/money/money_expression.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/daos/ledger_dao.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/daos/transactions_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/presentation/accounts_screen.dart';
import 'transaction_row_tile.dart';

/// Fast `<10s` Add / Edit Transaction sheet supporting Expense, Income,
/// and Transfer (with optional Transfer Fee), backed by SQLite.
class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({super.key, this.existing});

  final TransactionDetail? existing;

  @override
  ConsumerState<AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  late String _mode; // 'expense' | 'income' | 'transfer'
  late String _expression;
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  late LocalDate _txDate;
  late final TextEditingController _noteCtrl;
  late final TextEditingController _feeCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final tx = widget.existing?.tx;
    final prefs =
        ref.read(preferencesProvider).valueOrNull ?? const AppPreferences();

    _mode = tx?.type ?? 'expense';
    _expression = tx != null
        ? MoneyFormatter.formatPlain(
            tx.amountMinor,
            decimalDigits: prefs.decimalDigits,
          ).replaceFirst(RegExp(r'\.00$'), '')
        : '0';
    _accountId = tx?.accountId;
    _toAccountId = tx?.toAccountId;
    _categoryId = tx?.categoryId;
    _txDate = tx != null ? LocalDate.parse(tx.txDate) : LocalDate.today();
    _noteCtrl = TextEditingController(text: tx?.note ?? '');
    _feeCtrl = TextEditingController(
      text: tx != null && tx.feeMinor > 0
          ? MoneyFormatter.formatPlain(
              tx.feeMinor,
              decimalDigits: prefs.decimalDigits,
            )
          : '',
    );
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _feeCtrl.dispose();
    super.dispose();
  }

  void _onKeyTap(String key) {
    setState(() {
      if (key == 'C') {
        _expression = '0';
        return;
      }
      if (key == '⌫') {
        _expression = _expression.length > 1
            ? _expression.substring(0, _expression.length - 1)
            : '0';
        return;
      }
      if (key == '=') {
        _expression = MoneyExpression.evaluateToDisplay(_expression);
        return;
      }

      const operators = {'+', '−', '×', '÷'};
      if (operators.contains(key)) {
        final last = _expression[_expression.length - 1];
        if (operators.contains(last)) {
          _expression =
              '${_expression.substring(0, _expression.length - 1)}$key';
        } else {
          _expression = '$_expression$key';
        }
        return;
      }

      if (key == '.') {
        final parts = _expression.split(RegExp(r'[+−×÷]'));
        if (parts.last.contains('.')) return;
        _expression = '$_expression.';
        return;
      }

      if (_expression == '0') {
        _expression = key;
      } else if (_expression.length < 18) {
        _expression = '$_expression$key';
      }
    });
  }

  Future<void> _save({
    required String bookId,
    required AppPreferences prefs,
    required List<AccountWithBalance> accounts,
    required List<CategoryRow> categories,
  }) async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final amountMinor = MoneyExpression.evaluateToMinor(
        _expression,
        decimalDigits: prefs.decimalDigits,
      );
      if (amountMinor <= 0) {
        throw const InvalidAmountException('Amount must be greater than zero.');
      }

      final fromId = _accountId ?? accounts.first.account.id;
      String? toId = _toAccountId;
      int feeMinor = 0;

      if (_mode == 'transfer') {
        final others = accounts.where((a) => a.account.id != fromId).toList();
        if (others.isEmpty) {
          throw const SameAccountTransferException(
            'Add a second wallet before making a transfer.',
          );
        }
        toId ??= others.first.account.id;
        final feeRaw = _feeCtrl.text.trim();
        if (feeRaw.isNotEmpty) {
          feeMinor = MoneyFormatter.parseToMinor(
            feeRaw,
            decimalDigits: prefs.decimalDigits,
            allowZero: true,
          );
        }
      }

      final catId = _mode == 'transfer'
          ? null
          : (_categoryId ?? (categories.isNotEmpty ? categories.first.id : null));

      final dao = ref.read(databaseProvider).transactionsDao;
      if (widget.existing == null) {
        await dao.createStandardTransaction(
          bookId: bookId,
          type: _mode,
          amountMinor: amountMinor,
          feeMinor: feeMinor,
          accountId: fromId,
          toAccountId: toId,
          categoryId: catId,
          txDateIso: _txDate.toIso(),
          note: _noteCtrl.text,
        );
      } else {
        await dao.updateStandardTransaction(
          txId: widget.existing!.tx.id,
          bookId: bookId,
          type: _mode,
          amountMinor: amountMinor,
          feeMinor: feeMinor,
          accountId: fromId,
          toAccountId: toId,
          categoryId: catId,
          txDateIso: _txDate.toIso(),
          note: _noteCtrl.text,
        );
      }

      if (mounted) Navigator.of(context).pop(true);
    } on DomainException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final book = ref.watch(activeBookRowProvider);
    final accounts =
        ref.watch(activeAccountsProvider).valueOrNull ??
        const <AccountWithBalance>[];
    final categories = _mode == 'transfer'
        ? const <CategoryRow>[]
        : (ref.watch(frequentCategoriesProvider(_mode)).valueOrNull ??
              const <CategoryRow>[]);

    if (book == null) return const SizedBox.shrink();

    // Ensure valid defaults for sub-10s entry
    final effectiveAccountId =
        accounts.any((a) => a.account.id == _accountId)
            ? _accountId
            : (accounts.isNotEmpty ? accounts.first.account.id : null);

    final destinationAccounts =
        accounts.where((a) => a.account.id != effectiveAccountId).toList();
    final effectiveToAccountId =
        destinationAccounts.any((a) => a.account.id == _toAccountId)
            ? _toAccountId
            : (destinationAccounts.isNotEmpty
                  ? destinationAccounts.first.account.id
                  : null);

    final effectiveCategoryId =
        categories.any((c) => c.id == _categoryId)
            ? _categoryId
            : (categories.isNotEmpty ? categories.first.id : null);

    if (accounts.isEmpty) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: EmptyStateView(
            icon: Icons.account_balance_wallet_rounded,
            title: l10n.emptyWalletsTitle,
            body: l10n.emptyWalletsBody,
            actionLabel: l10n.addWalletCta,
            onAction: () async {
              Navigator.of(context).pop();
              await showAccountEditorSheet(context, ref, bookId: book.id);
            },
          ),
        ),
      );
    }

    final modeColor = switch (_mode) {
      'expense' => colors.expense,
      'income' => colors.income,
      _ => colors.transfer,
    };

    const keys = [
      '7', '8', '9', '÷',
      '4', '5', '6', '×',
      '1', '2', '3', '−',
      '.', '0', '⌫', '+',
    ];

    final evaluatedMinor = MoneyExpression.evaluateToMinor(
      _expression,
      decimalDigits: prefs.decimalDigits,
    );

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row + optional delete when editing
            Row(
              children: [
                Text(
                  widget.existing == null
                      ? l10n.quickAddTitle
                      : l10n.editTxTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                if (widget.existing != null)
                  IconButton(
                    tooltip: l10n.delete,
                    icon: Icon(Icons.delete_outline_rounded, color: colors.expense),
                    onPressed: () async {
                      final existing = widget.existing!;
                      Navigator.of(context).pop();
                      await deleteTransactionWithUndo(
                        context: context,
                        ref: ref,
                        detail: existing,
                      );
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            // Mode pill selector (Expense | Income | Transfer)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: AppRadii.pillRadius,
              ),
              child: Row(
                children: [
                  _ModePill(
                    key: const Key('tx_mode_expense'),
                    label: l10n.modeExpense,
                    selected: _mode == 'expense',
                    onTap: () => setState(() {
                      _mode = 'expense';
                      _categoryId = null;
                    }),
                  ),
                  _ModePill(
                    key: const Key('tx_mode_income'),
                    label: l10n.modeIncome,
                    selected: _mode == 'income',
                    onTap: () => setState(() {
                      _mode = 'income';
                      _categoryId = null;
                    }),
                  ),
                  _ModePill(
                    key: const Key('tx_mode_transfer'),
                    label: l10n.modeTransfer,
                    selected: _mode == 'transfer',
                    onTap: () => setState(() {
                      _mode = 'transfer';
                      _categoryId = null;
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Live Amount Display
            ModernCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Column(
                children: [
                  Text(
                    '${prefs.currencySymbol} $_expression',
                    key: const Key('keypad_amount_display'),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: modeColor,
                      fontFeatures: AppTypography.tabularFeatures,
                    ),
                  ),
                  if (_expression.contains(RegExp(r'[+−×÷]')))
                    Text(
                      '= ${prefs.formatMoney(evaluatedMinor)}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Account & Date pickers
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: const Key('tx_from_account'),
                    initialValue: effectiveAccountId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: _mode == 'transfer' ? 'From Wallet' : 'Wallet',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      for (final a in accounts)
                        DropdownMenuItem(
                          value: a.account.id,
                          child: Text(
                            a.account.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() {
                      _accountId = v;
                      if (_toAccountId == v) _toAccountId = null;
                    }),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: InkWell(
                    borderRadius: AppRadii.controlRadius,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _txDate.toDateTime(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setState(() => _txDate = LocalDate.fromDateTime(picked));
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _txDate.format(prefs.dateFormat),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Category picker OR Transfer destination + optional Transfer Fee
            if (_mode == 'transfer') ...[
              if (destinationAccounts.isEmpty)
                ModernCard(
                  backgroundColor: colors.warningSoft,
                  child: Text(
                    'Add at least one more wallet to transfer money between wallets.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.warning,
                    ),
                  ),
                )
              else ...[
                DropdownButtonFormField<String>(
                  key: const Key('tx_to_account'),
                  initialValue: effectiveToAccountId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'To Wallet'),
                  items: [
                    for (final a in destinationAccounts)
                      DropdownMenuItem(
                        value: a.account.id,
                        child: Text(a.account.name),
                      ),
                  ],
                  onChanged: (v) => setState(() => _toAccountId = v),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('tx_transfer_fee'),
                  controller: _feeCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixText: '${prefs.currencySymbol} ',
                    labelText: 'Optional Transfer / Cash-out Fee (e.g. bKash)',
                    helperText: l10n.transferFeeHint,
                    helperMaxLines: 2,
                  ),
                ),
              ],
            ] else ...[
              SizedBox(
                height: 82,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final cat = categories[i];
                    final selected = cat.id == effectiveCategoryId;
                    final catColor = Color(cat.color);
                    return GestureDetector(
                      key: Key('tx_cat_${cat.name}'),
                      onTap: () => setState(() => _categoryId = cat.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 78,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: selected
                              ? colors.primarySoft
                              : colors.surface,
                          borderRadius: AppRadii.controlRadius,
                          border: Border.all(
                            color: selected ? colors.primary : colors.border,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              AppIconCatalog.iconFor(cat.icon),
                              color: catColor,
                              size: 22,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              cat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    fontSize: 11,
                                    color: selected
                                        ? colors.onPrimarySoft
                                        : colors.textPrimary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),

            // Optional Note
            TextField(
              key: const Key('tx_note_field'),
              controller: _noteCtrl,
              maxLength: 300,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.notes_rounded, size: 18),
                hintText: 'Note (optional)',
                counterText: '',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Tactile Calculator Keypad
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: keys.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 1.9,
              ),
              itemBuilder: (context, index) {
                final k = keys[index];
                final isOp = const {'÷', '×', '−', '+', '⌫'}.contains(k);
                return Material(
                  color: isOp ? colors.surfaceVariant : colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: colors.border),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _onKeyTap(k),
                    child: Center(
                      child: Text(
                        k,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: isOp ? colors.primary : colors.textPrimary,
                          fontFeatures: AppTypography.tabularFeatures,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),

            Row(
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadii.controlRadius,
                    ),
                  ),
                  onPressed: () => _onKeyTap('C'),
                  child: const Text('C'),
                ),
                const SizedBox(width: AppSpacing.sm),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadii.controlRadius,
                    ),
                  ),
                  onPressed: () => _onKeyTap('='),
                  child: const Text('='),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PrimaryGradientButton(
                    key: const Key('tx_save_button'),
                    label: evaluatedMinor > 0
                        ? '${l10n.save} · ${prefs.formatMoney(evaluatedMinor)}'
                        : l10n.save,
                    onPressed: _saving || evaluatedMinor <= 0
                        ? null
                        : () => _save(
                            bookId: book.id,
                            prefs: prefs,
                            accounts: accounts,
                            categories: categories,
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected ? colors.primaryGradient : null,
            borderRadius: AppRadii.pillRadius,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selected ? Colors.white : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
