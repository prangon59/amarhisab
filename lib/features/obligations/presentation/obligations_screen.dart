import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/date/local_date.dart';
import '../../../core/errors/domain_exception.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../core/widgets/text_controller_scope.dart';
import '../../../data/database/daos/ledger_dao.dart';
import '../../../data/database/daos/obligations_dao.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';

class ObligationsScreen extends ConsumerStatefulWidget {
  const ObligationsScreen({super.key});

  @override
  ConsumerState<ObligationsScreen> createState() => _ObligationsScreenState();
}

class _ObligationsScreenState extends ConsumerState<ObligationsScreen> {
  String _groupFilter = 'all'; // all | baki | investments
  String _statusFilter = 'open'; // open | settled

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final book = ref.watch(activeBookRowProvider);
    final all =
        ref.watch(obligationsProvider).valueOrNull ?? const <ObligationSummary>[];
    final accounts =
        ref.watch(activeAccountsProvider).valueOrNull ??
        const <AccountWithBalance>[];

    var totalOut = 0;
    var totalIn = 0;
    for (final s in all) {
      if (s.isAsset) {
        totalOut += s.activePrincipalMinor;
      } else {
        totalIn += s.activePrincipalMinor;
      }
    }
    final netPos = totalOut - totalIn;

    final filtered = all.where((s) {
      if (s.obligation.status != _statusFilter) return false;
      if (_groupFilter == 'baki' &&
          ObligationsDao.isInvestmentKind(s.obligation.kind)) {
        return false;
      }
      if (_groupFilter == 'investments' &&
          !ObligationsDao.isInvestmentKind(s.obligation.kind)) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.bakiInvestmentsTitle),
        actions: [
          IconButton(
            tooltip: l10n.addDeal,
            icon: const Icon(Icons.add_rounded),
            onPressed: book == null
                ? null
                : () => _showCreateDealSheet(
                    context,
                    bookId: book.id,
                    prefs: prefs,
                    accounts: accounts,
                  ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          // Top Summary Strip
          Row(
            children: [
              Expanded(
                child: _SummaryMiniCard(
                  label: 'Out (Inv + Lent)',
                  amount: prefs.formatMoney(totalOut, maskIfHidden: true),
                  color: colors.income,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _SummaryMiniCard(
                  label: 'In (Held + Owed)',
                  amount: prefs.formatMoney(totalIn, maskIfHidden: true),
                  color: colors.liability,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ModernCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Net External Position',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  prefs.formatMoney(netPos, showPlus: true, maskIfHidden: true),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: netPos >= 0 ? colors.income : colors.expense,
                    fontFeatures: AppTypography.tabularFeatures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Open / Settled pill switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              borderRadius: AppRadii.pillRadius,
            ),
            child: Row(
              children: [
                _FilterPill(
                  label: 'Open',
                  selected: _statusFilter == 'open',
                  onTap: () => setState(() => _statusFilter = 'open'),
                ),
                _FilterPill(
                  label: 'Settled',
                  selected: _statusFilter == 'settled',
                  onTap: () => setState(() => _statusFilter = 'settled'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // All / Baki / Investments chips
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _groupFilter == 'all',
                onSelected: (_) => setState(() => _groupFilter = 'all'),
              ),
              ChoiceChip(
                label: const Text('Baki'),
                selected: _groupFilter == 'baki',
                onSelected: (_) => setState(() => _groupFilter = 'baki'),
              ),
              ChoiceChip(
                label: const Text('Investments & Capital'),
                selected: _groupFilter == 'investments',
                onSelected: (_) => setState(() => _groupFilter = 'investments'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          if (filtered.isEmpty)
            EmptyStateView(
              icon: Icons.handshake_rounded,
              title: _statusFilter == 'open'
                  ? 'No open Baki or Investment deals'
                  : 'No settled deals yet',
              body:
                  'Track loans (Baki), informal profit-sharing investments, or pooled family capital with exact Net Worth accounting.',
              actionLabel: l10n.addDeal,
              onAction: book == null
                  ? null
                  : () => _showCreateDealSheet(
                      context,
                      bookId: book.id,
                      prefs: prefs,
                      accounts: accounts,
                    ),
            )
          else ...[
            for (final item in filtered) ...[
              _DealCard(item: item, prefs: prefs),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryGradientButton(
              label: l10n.addDeal,
              icon: Icons.add_rounded,
              onPressed: book == null
                  ? null
                  : () => _showCreateDealSheet(
                      context,
                      bookId: book.id,
                      prefs: prefs,
                      accounts: accounts,
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showCreateDealSheet(
    BuildContext context, {
    required String bookId,
    required AppPreferences prefs,
    required List<AccountWithBalance> accounts,
  }) async {
    var kind = 'investment_given';
    var isOpening = accounts.isEmpty;
    String? accountId = accounts.isNotEmpty ? accounts.first.account.id : null;
    var txDate = LocalDate.today();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => TextControllerScope(
        initialTexts: const ['', '', '', ''],
        builder: (ctx, ctrls) {
          final nameCtrl = ctrls[0];
          final amountCtrl = ctrls[1];
          final phoneCtrl = ctrls[2];
          final noteCtrl = ctrls[3];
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
                  'New Baki or Investment',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final entry in const [
                      ('investment_given', 'Investment Given'),
                      ('capital_taken', 'Capital Taken'),
                      ('baki_lent', 'Baki Lent'),
                      ('baki_borrowed', 'Baki Borrowed'),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: kind == entry.$1,
                        onSelected: (_) =>
                            setModalState(() => kind = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Person / Partner Name (e.g. Friend, Aunt)',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixText: '${prefs.currencySymbol} ',
                    labelText: 'Principal Amount',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Already existed before today'),
                  subtitle: const Text(
                    'Records active principal & Net Worth without changing your current wallet balance.',
                  ),
                  value: isOpening,
                  onChanged: accounts.isEmpty
                      ? null
                      : (v) => setModalState(() => isOpening = v),
                ),
                if (!isOpening && accounts.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: accountId,
                    decoration: InputDecoration(
                      labelText: ObligationsDao.isAssetKind(kind)
                          ? 'Paid From Wallet'
                          : 'Received Into Wallet',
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
                  const SizedBox(height: AppSpacing.sm),
                ],
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone (optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Deal Notes / Terms (optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryGradientButton(
                  label: 'Save Deal',
                  onPressed: () async {
                    try {
                      final amountMinor = MoneyFormatter.parseToMinor(
                        amountCtrl.text,
                        decimalDigits: prefs.decimalDigits,
                      );
                      await ref.read(databaseProvider).obligationsDao
                          .createObligation(
                            bookId: bookId,
                            personName: nameCtrl.text,
                            phone: phoneCtrl.text,
                            kind: kind,
                            initialPrincipalMinor: amountMinor,
                            accountId: isOpening ? null : accountId,
                            isOpening: isOpening,
                            txDateIso: txDate.toIso(),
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
}

class _DealCard extends StatelessWidget {
  const _DealCard({required this.item, required this.prefs});

  final ObligationSummary item;
  final AppPreferences prefs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ob = item.obligation;
    final isInv = ObligationsDao.isInvestmentKind(ob.kind);
    final badgeColor = item.isAsset ? colors.primary : colors.liability;
    final badgeBg = item.isAsset ? colors.primarySoft : colors.liabilitySoft;

    return ModernCard(
      onTap: () => context.push('${AppRoutes.obligations}/${ob.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ob.personName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Text(
                  _kindLabel(ob.kind),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Active Principal',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  Text(
                    prefs.formatMoney(
                      item.activePrincipalMinor,
                      maskIfHidden: true,
                    ),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontFeatures: AppTypography.tabularFeatures,
                    ),
                  ),
                ],
              ),
              if (isInv)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.isAsset ? 'Lifetime Profit' : 'Profit Shared',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    Text(
                      prefs.formatMoney(
                        item.lifetimeProfitMinor,
                        showPlus: item.isAsset,
                        maskIfHidden: true,
                      ),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: item.isAsset ? colors.income : colors.expense,
                        fontFeatures: AppTypography.tabularFeatures,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _kindLabel(String kind) => switch (kind) {
    'investment_given' => 'Investment Given',
    'capital_taken' => 'Capital Taken',
    'baki_lent' => 'Baki Lent',
    'baki_borrowed' => 'Baki Borrowed',
    _ => kind,
  };
}

class _SummaryMiniCard extends StatelessWidget {
  const _SummaryMiniCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ModernCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: color,
                fontFeatures: AppTypography.tabularFeatures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.pillRadius,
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
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? Colors.white : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
