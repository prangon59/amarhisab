import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/date/local_date.dart';
import '../../../core/errors/domain_exception.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/mesh_hero_card.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/modern_progress_bar.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../core/widgets/text_controller_scope.dart';
import '../../../data/database/daos/ledger_dao.dart';
import '../../../data/database/daos/obligations_dao.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/daos/transactions_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../transactions/presentation/transaction_row_tile.dart';

class ObligationDetailScreen extends ConsumerWidget {
  const ObligationDetailScreen({super.key, required this.obligationId});

  final String obligationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final all =
        ref.watch(obligationsProvider).valueOrNull ?? const <ObligationSummary>[];
    final summary =
        all.where((s) => s.obligation.id == obligationId).firstOrNull;
    final ledger =
        ref.watch(obligationLedgerProvider(obligationId)).valueOrNull ??
        const <TransactionDetail>[];
    final accounts =
        ref.watch(activeAccountsProvider).valueOrNull ??
        const <AccountWithBalance>[];

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Deal Detail')),
        body: const Center(child: Text('Deal not found.')),
      );
    }

    final ob = summary.obligation;
    final isInv = ObligationsDao.isInvestmentKind(ob.kind);
    final isOpen = ob.status == 'open';
    final totalBase = summary.totalDeployedOrReceivedMinor;
    final settledAmount =
        summary.totalReturnedMinor + summary.totalLossOrForgivenMinor;
    final returnFraction =
        totalBase > 0 ? (settledAmount / totalBase).clamp(0.0, 1.0) : 0.0;
    final returnPct = (returnFraction * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Text(ob.personName),
        actions: [
          PopupMenuButton<String>(
            onSelected: (action) {
              if (action == 'loss' && summary.activePrincipalMinor > 0) {
                _showLossSheet(context, ref, summary, prefs);
              } else if (action == 'delete') {
                _confirmDeleteDeal(context, ref, summary);
              }
            },
            itemBuilder: (_) => [
              if (summary.activePrincipalMinor > 0)
                PopupMenuItem(
                  value: 'loss',
                  child: Text(
                    summary.isAsset
                        ? 'Record Capital Loss / Write-Off'
                        : 'Record Debt Forgiven',
                  ),
                ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete Entire Deal',
                  style: TextStyle(color: colors.expense),
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          // Mesh Hero Deal Card
          MeshHeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    FrostedGlassContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      borderRadius: AppRadii.pillRadius,
                      child: Text(
                        _kindTitle(ob.kind),
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isOpen
                            ? const Color(0xFF4ADE80)
                            : Colors.white.withValues(alpha: 0.25),
                        borderRadius: AppRadii.pillRadius,
                      ),
                      child: Text(
                        isOpen ? 'OPEN' : 'SETTLED',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: isOpen
                              ? const Color(0xFF052E16)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Active Principal (Live from Ledger)',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  prefs.formatMoney(
                    summary.activePrincipalMinor,
                    maskIfHidden: true,
                  ),
                  key: const Key('deal_active_principal'),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Returned $returnPct%',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    Text(
                      '${prefs.formatMoney(settledAmount)} / ${prefs.formatMoney(totalBase)}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontFeatures: AppTypography.tabularFeatures,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ModernProgressBar(
                  fraction: returnFraction,
                  status: ProgressStatus.onTrack,
                  height: 8,
                ),
                const SizedBox(height: AppSpacing.md),
                FrostedGlassContainer(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              summary.isAsset ? 'Total Out' : 'Total In',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                            ),
                            Text(
                              prefs.formatMoney(totalBase, maskIfHidden: true),
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontFeatures: AppTypography.tabularFeatures,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      if (isInv)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                summary.isAsset
                                    ? 'Lifetime Profit'
                                    : 'Profit Shared',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.8),
                                    ),
                              ),
                              Text(
                                prefs.formatMoney(
                                  summary.lifetimeProfitMinor,
                                  showPlus: summary.isAsset,
                                  maskIfHidden: true,
                                ),
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontFeatures:
                                          AppTypography.tabularFeatures,
                                    ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Action Buttons (Profit, Top-Up, Return Principal + Profit)
          if (isInv) ...[
            Row(
              children: [
                Expanded(
                  child: PrimaryGradientButton(
                    key: const Key('deal_profit_btn'),
                    label: summary.isAsset ? '+ Record Profit' : 'Pay Profit Share',
                    onPressed: () =>
                        _showProfitSheet(context, ref, summary, prefs, accounts),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadii.controlRadius,
                      ),
                    ),
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                    label: const Text('Top-Up'),
                    onPressed: accounts.isEmpty
                        ? null
                        : () => _showTopUpSheet(
                            context,
                            ref,
                            summary,
                            prefs,
                            accounts,
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ] else ...[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadii.controlRadius,
                ),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: const Text('Add More Principal (Top-Up)'),
              onPressed: accounts.isEmpty
                  ? null
                  : () => _showTopUpSheet(context, ref, summary, prefs, accounts),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          if (summary.activePrincipalMinor > 0)
            OutlinedButton.icon(
              key: const Key('deal_return_btn'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                side: BorderSide(color: colors.primary, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadii.controlRadius,
                ),
              ),
              icon: Icon(Icons.undo_rounded, color: colors.primary),
              label: Text(
                isInv
                    ? 'Return Principal (+ Optional Profit)'
                    : 'Record Repayment',
                style: TextStyle(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: accounts.isEmpty
                  ? null
                  : () =>
                      _showReturnSheet(context, ref, summary, prefs, accounts),
            ),
          const SizedBox(height: AppSpacing.xl),

          Text(
            'Activity Ledger (${ledger.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          ModernCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                for (var i = 0; i < ledger.length; i++) ...[
                  TransactionRowTile(
                    detail: ledger[i],
                    prefs: prefs,
                    onDelete: () => deleteTransactionWithUndo(
                      context: context,
                      ref: ref,
                      detail: ledger[i],
                    ),
                  ),
                  if (i < ledger.length - 1) const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showProfitSheet(
    BuildContext context,
    WidgetRef ref,
    ObligationSummary summary,
    AppPreferences prefs,
    List<AccountWithBalance> accounts,
  ) async {
    var reinvest = false;
    String? accountId = accounts.isNotEmpty ? accounts.first.account.id : null;
    final isGiven = summary.obligation.kind == 'investment_given';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => TextControllerScope(
        initialTexts: const ['', ''],
        builder: (ctx, ctrls) {
          final amountCtrl = ctrls[0];
          final noteCtrl = ctrls[1];
          return StatefulBuilder(
            builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.xl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isGiven ? 'Record Profit Received' : 'Record Profit Share Paid',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Counts as ${isGiven ? 'Investment Profit (Income)' : 'Profit Share Paid (Expense)'}. Active principal stays untouched unless reinvested.',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: amountCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixText: '${prefs.currencySymbol} ',
                    labelText: 'Profit Amount',
                  ),
                ),
                if (isGiven)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Reinvest into Principal'),
                    subtitle: const Text(
                      'Rolls profit straight into active principal without touching your bank wallet.',
                    ),
                    value: reinvest,
                    onChanged: (v) => setModalState(() => reinvest = v),
                  ),
                if (!reinvest && accounts.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    initialValue: accountId,
                    decoration: InputDecoration(
                      labelText: isGiven ? 'Received Into Wallet' : 'Paid From Wallet',
                    ),
                    items: [
                      for (final a in accounts)
                        DropdownMenuItem(
                          value: a.account.id,
                          child: Text(a.account.name),
                        ),
                    ],
                    onChanged: (v) => setModalState(() => accountId = v),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Note (optional)'),
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryGradientButton(
                  label: 'Save Profit',
                  onPressed: () async {
                    try {
                      final minor = MoneyFormatter.parseToMinor(
                        amountCtrl.text,
                        decimalDigits: prefs.decimalDigits,
                      );
                      await ref.read(databaseProvider).obligationsDao.recordProfit(
                        obligationId: summary.obligation.id,
                        profitMinor: minor,
                        accountId: reinvest ? null : accountId,
                        reinvestIntoPrincipal: reinvest,
                        txDateIso: LocalDate.today().toIso(),
                        note: noteCtrl.text,
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    } on DomainException catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(e.message)),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
        },
      ),
    );
  }

  Future<void> _showTopUpSheet(
    BuildContext context,
    WidgetRef ref,
    ObligationSummary summary,
    AppPreferences prefs,
    List<AccountWithBalance> accounts,
  ) async {
    var accountId = accounts.first.account.id;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => TextControllerScope(
        initialTexts: const ['', ''],
        builder: (ctx, ctrls) {
          final amountCtrl = ctrls[0];
          final noteCtrl = ctrls[1];
          return StatefulBuilder(
            builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.xl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Top-Up Principal', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: amountCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixText: '${prefs.currencySymbol} ',
                    labelText: 'Additional Principal Amount',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: accountId,
                  decoration: const InputDecoration(labelText: 'Wallet'),
                  items: [
                    for (final a in accounts)
                      DropdownMenuItem(
                        value: a.account.id,
                        child: Text(a.account.name),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => accountId = v);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Note (optional)'),
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryGradientButton(
                  label: 'Save Top-Up',
                  onPressed: () async {
                    try {
                      final minor = MoneyFormatter.parseToMinor(
                        amountCtrl.text,
                        decimalDigits: prefs.decimalDigits,
                      );
                      await ref
                          .read(databaseProvider)
                          .obligationsDao
                          .topUpPrincipal(
                            obligationId: summary.obligation.id,
                            amountMinor: minor,
                            accountId: accountId,
                            txDateIso: LocalDate.today().toIso(),
                            note: noteCtrl.text,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    } on DomainException catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(e.message)),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
        },
      ),
    );
  }

  Future<void> _showReturnSheet(
    BuildContext context,
    WidgetRef ref,
    ObligationSummary summary,
    AppPreferences prefs,
    List<AccountWithBalance> accounts,
  ) async {
    var accountId = accounts.first.account.id;
    final isInv = ObligationsDao.isInvestmentKind(summary.obligation.kind);
    final activePlain = MoneyFormatter.formatPlain(
      summary.activePrincipalMinor,
      decimalDigits: prefs.decimalDigits,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => TextControllerScope(
        initialTexts: const ['', '', ''],
        builder: (ctx, ctrls) {
          final principalCtrl = ctrls[0];
          final profitCtrl = ctrls[1];
          final noteCtrl = ctrls[2];
          return StatefulBuilder(
            builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.xl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isInv ? 'Return Principal (+ Profit)' : 'Record Repayment',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Text(
                      'Active: ${prefs.formatMoney(summary.activePrincipalMinor)}',
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ActionChip(
                      label: Text('Full ${prefs.formatMoney(summary.activePrincipalMinor)}'),
                      onPressed: () => principalCtrl.text = activePlain,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: principalCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixText: '${prefs.currencySymbol} ',
                    labelText: 'Principal Returned (Partial or Full)',
                  ),
                ),
                if (isInv) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: profitCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      prefixText: '${prefs.currencySymbol} ',
                      labelText: 'Profit Included (Optional — logged atomically)',
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: accountId,
                  decoration: InputDecoration(
                    labelText: summary.isAsset
                        ? 'Received Into Wallet'
                        : 'Paid From Wallet',
                  ),
                  items: [
                    for (final a in accounts)
                      DropdownMenuItem(
                        value: a.account.id,
                        child: Text(a.account.name),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => accountId = v);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Note (optional)'),
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryGradientButton(
                  label: 'Save Return',
                  onPressed: () async {
                    try {
                      final principalMinor = MoneyFormatter.parseToMinor(
                        principalCtrl.text,
                        decimalDigits: prefs.decimalDigits,
                      );
                      final profitRaw = profitCtrl.text.trim();
                      final profitMinor = profitRaw.isEmpty
                          ? 0
                          : MoneyFormatter.parseToMinor(
                              profitRaw,
                              decimalDigits: prefs.decimalDigits,
                              allowZero: true,
                            );
                      await ref
                          .read(databaseProvider)
                          .obligationsDao
                          .returnPrincipal(
                            obligationId: summary.obligation.id,
                            principalReturnMinor: principalMinor,
                            profitIncludedMinor: profitMinor,
                            accountId: accountId,
                            txDateIso: LocalDate.today().toIso(),
                            note: noteCtrl.text,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    } on DomainException catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(e.message)),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
        },
      ),
    );
  }

  Future<void> _showLossSheet(
    BuildContext context,
    WidgetRef ref,
    ObligationSummary summary,
    AppPreferences prefs,
  ) async {
    final initialAmount = MoneyFormatter.formatPlain(
      summary.activePrincipalMinor,
      decimalDigits: prefs.decimalDigits,
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => TextControllerScope(
        initialTexts: [initialAmount, ''],
        builder: (ctx, ctrls) {
          final ctrl = ctrls[0];
          final noteCtrl = ctrls[1];
          return AlertDialog(
            title: Text(
              summary.isAsset
                  ? 'Record Capital Loss / Write-Off'
                  : 'Record Forgiven Amount',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Non-cash adjustment: updates active principal and True Net Worth without changing wallet cash.',
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: ctrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixText: '${prefs.currencySymbol} ',
                    labelText: 'Amount',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: noteCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Reason (optional)'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  try {
                    final minor = MoneyFormatter.parseToMinor(
                      ctrl.text,
                      decimalDigits: prefs.decimalDigits,
                    );
                    await ref
                        .read(databaseProvider)
                        .obligationsDao
                        .recordLossOrWriteOff(
                          obligationId: summary.obligation.id,
                          amountMinor: minor,
                          txDateIso: LocalDate.today().toIso(),
                          note: noteCtrl.text,
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  } on DomainException catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
                child: const Text('Record'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteDeal(
    BuildContext context,
    WidgetRef ref,
    ObligationSummary summary,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${summary.obligation.personName}"?'),
        content: const Text(
          'This removes this deal and ALL its linked principal/profit transactions, reversing their effect on wallet balances.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.expense,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref
          .read(databaseProvider)
          .obligationsDao
          .deleteObligation(summary.obligation.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  static String _kindTitle(String kind) => switch (kind) {
    'investment_given' => 'Investment Given',
    'capital_taken' => 'Capital Taken',
    'baki_lent' => 'Baki Lent',
    'baki_borrowed' => 'Baki Borrowed',
    _ => kind,
  };
}
