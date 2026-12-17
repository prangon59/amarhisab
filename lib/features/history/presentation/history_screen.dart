import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/date/local_date.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../data/database/daos/ledger_dao.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/daos/transactions_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/presentation/add_transaction_sheet.dart';
import '../../transactions/presentation/transaction_row_tile.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final filter = ref.watch(historyFilterProvider);
    final items =
        ref.watch(filteredTransactionsProvider).valueOrNull ??
        const <TransactionDetail>[];
    final accounts =
        ref.watch(activeAccountsProvider).valueOrNull ??
        const <AccountWithBalance>[];

    // Group by txDate (preserving sort order when sorted by date)
    final groupedByDate = filter.sort == HistorySort.newest ||
        filter.sort == HistorySort.oldest;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      l10n.historyTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    PopupMenuButton<HistorySort>(
                      tooltip: 'Sort',
                      icon: const Icon(Icons.sort_rounded),
                      initialValue: filter.sort,
                      onSelected: (s) => ref
                          .read(historyFilterProvider.notifier)
                          .state = filter.copyWith(sort: s),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: HistorySort.newest,
                          child: Text('Newest first'),
                        ),
                        PopupMenuItem(
                          value: HistorySort.oldest,
                          child: Text('Oldest first'),
                        ),
                        PopupMenuItem(
                          value: HistorySort.highestAmount,
                          child: Text('Highest amount'),
                        ),
                        PopupMenuItem(
                          value: HistorySort.lowestAmount,
                          child: Text('Lowest amount'),
                        ),
                      ],
                    ),
                    IconButton(
                      tooltip: 'Date & Wallet Filters',
                      icon: Icon(
                        Icons.tune_rounded,
                        color: filter.hasActiveFilters
                            ? colors.primary
                            : colors.textPrimary,
                      ),
                      onPressed: () =>
                          _showAdvancedFilters(context, filter, accounts),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('history_search_field'),
                  controller: _searchCtrl,
                  onChanged: (v) => ref
                      .read(historyFilterProvider.notifier)
                      .state = filter.copyWith(searchQuery: v),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: l10n.historySearchHint,
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              ref.read(historyFilterProvider.notifier).state =
                                  filter.copyWith(searchQuery: '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in const [
                        ('all', 'All'),
                        ('expense', 'Expense'),
                        ('income', 'Income'),
                        ('transfer', 'Transfers'),
                        ('obligations', 'Baki & Inv.'),
                      ]) ...[
                        ChoiceChip(
                          label: Text(entry.$2),
                          selected: filter.typeGroup == entry.$1,
                          onSelected: (_) => ref
                              .read(historyFilterProvider.notifier)
                              .state = filter.copyWith(typeGroup: entry.$1),
                        ),
                        const SizedBox(width: 6),
                      ],
                      if (filter.hasActiveFilters)
                        ActionChip(
                          label: const Text('Reset'),
                          onPressed: () => ref
                              .read(historyFilterProvider.notifier)
                              .state = HistoryFilter(
                            searchQuery: filter.searchQuery,
                            sort: filter.sort,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: items.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.md,
                      AppSpacing.screenHorizontal,
                      AppSpacing.dockClearance,
                    ),
                    children: [
                      EmptyStateView(
                        icon: Icons.history_rounded,
                        title: l10n.historyEmptyTitle,
                        body: l10n.historyEmptyBody,
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.xs,
                      AppSpacing.screenHorizontal,
                      AppSpacing.dockClearance,
                    ),
                    itemCount: items.length,
                    itemBuilder: (ctx, i) {
                      final detail = items[i];
                      final showDateHeader = groupedByDate &&
                          (i == 0 || items[i - 1].tx.txDate != detail.tx.txDate);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showDateHeader) ...[
                            if (i > 0) const SizedBox(height: AppSpacing.md),
                            Padding(
                              padding: const EdgeInsets.only(
                                left: 4,
                                bottom: AppSpacing.xs,
                              ),
                              child: Text(
                                LocalDate.parse(detail.tx.txDate)
                                    .format(prefs.dateFormat),
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ),
                          ],
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: TransactionRowTile(
                              detail: detail,
                              prefs: prefs,
                              onTap: detail.isStandardEditable
                                  ? () => showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      builder: (_) =>
                                          AddTransactionSheet(existing: detail),
                                    )
                                  : (detail.tx.obligationId != null
                                        ? () => context.push(
                                            '${AppRoutes.obligations}/${detail.tx.obligationId}',
                                          )
                                        : null),
                              onDelete: () => deleteTransactionWithUndo(
                                context: context,
                                ref: ref,
                                detail: detail,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAdvancedFilters(
    BuildContext context,
    HistoryFilter current,
    List<AccountWithBalance> accounts,
  ) async {
    var selectedAccount = current.accountId;
    var startIso = current.startDateIso;
    var endIso = current.endDateIso;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Filter History', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String?>(
                initialValue: selectedAccount,
                decoration: const InputDecoration(labelText: 'Wallet'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Wallets')),
                  for (final a in accounts)
                    DropdownMenuItem(
                      value: a.account.id,
                      child: Text(a.account.name),
                    ),
                ],
                onChanged: (v) => setModalState(() => selectedAccount = v),
              ),
              const SizedBox(height: AppSpacing.md),
              ModernCard(
                onTap: () async {
                  final range = await showDateRangePicker(
                    context: ctx,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (range != null) {
                    setModalState(() {
                      startIso = LocalDate.fromDateTime(range.start).toIso();
                      endIso = LocalDate.fromDateTime(range.end).toIso();
                    });
                  }
                },
                child: Row(
                  children: [
                    const Icon(Icons.date_range_rounded),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        startIso != null && endIso != null
                            ? '$startIso  →  $endIso'
                            : 'Select Date Range (Optional)',
                      ),
                    ),
                    if (startIso != null)
                      IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () => setModalState(() {
                          startIso = null;
                          endIso = null;
                        }),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        ref.read(historyFilterProvider.notifier).state =
                            HistoryFilter(
                          searchQuery: current.searchQuery,
                          sort: current.sort,
                        );
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Clear All'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        ref.read(historyFilterProvider.notifier).state =
                            current.copyWith(
                          accountId: selectedAccount,
                          clearAccount: selectedAccount == null,
                          startDateIso: startIso,
                          endDateIso: endIso,
                          clearDates: startIso == null,
                        );
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
