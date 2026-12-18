import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_catalog.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/mesh_hero_card.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/modern_progress_bar.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/daos/budgets_dao.dart';
import '../../../data/database/daos/ledger_dao.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/daos/transactions_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/presentation/accounts_screen.dart';
import '../../transactions/presentation/add_transaction_sheet.dart';
import '../../transactions/presentation/transaction_row_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final books =
        ref.watch(activeBooksProvider).valueOrNull ?? const <BookRow>[];
    final activeBook = ref.watch(activeBookRowProvider);
    final overview =
        ref.watch(bookOverviewProvider).valueOrNull ?? BookOverview.empty;
    final accounts =
        ref.watch(activeAccountsProvider).valueOrNull ??
        const <AccountWithBalance>[];
    final recent =
        ref.watch(recentTransactionsProvider).valueOrNull ??
        const <TransactionDetail>[];
    final budgetAlerts =
        (ref.watch(currentPeriodBudgetsProvider).valueOrNull ??
                const <BudgetProgress>[])
            .where((b) => b.isWarning || b.isExceeded)
            .toList();
    final showBackupBanner =
        ref.watch(shouldShowBackupReminderProvider).valueOrNull ?? false;

    final bookLabel = activeBook?.name ?? l10n.bookPersonal;
    final bookDotColor =
        activeBook != null ? Color(activeBook.color) : colors.primary;

    final liquidFormatted = prefs.formatMoney(
      overview.liquidBalanceMinor,
      maskIfHidden: true,
    );
    final netWorthFormatted = prefs.formatMoney(
      overview.trueNetWorthMinor,
      maskIfHidden: true,
    );
    final incomeFormatted = prefs.formatMoney(
      overview.periodIncomeMinor,
      showPlus: true,
      maskIfHidden: true,
    );
    final expenseFormatted = prefs.formatMoney(
      -overview.periodExpenseMinor,
      maskIfHidden: true,
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.md,
          AppSpacing.screenHorizontal,
          AppSpacing.dockClearance,
        ),
        children: [
          // Header: Book Switcher Pill + Privacy Eye Toggle
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ModernCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 10,
                    ),
                    borderRadius: AppRadii.pillRadius,
                    onTap: books.isEmpty
                        ? null
                        : () =>
                            _showBookSwitcher(context, ref, books, activeBook),
                    child: Row(
                      key: const Key('book_switcher_pill'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: bookDotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            bookLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: colors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Semantics(
                button: true,
                label: prefs.hideBalances
                    ? l10n.showBalancesTooltip
                    : l10n.hideBalancesTooltip,
                child: ModernCard(
                  padding: EdgeInsets.zero,
                  borderRadius: AppRadii.pillRadius,
                  onTap: () => ref
                      .read(databaseProvider)
                      .settingsDao
                      .setHideBalances(!prefs.hideBalances),
                  child: SizedBox(
                    key: const Key('privacy_toggle_button'),
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    child: Icon(
                      prefs.hideBalances
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 20,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Mesh-Gradient Hero Card (Liquid Balance + Live True Net Worth)
          MeshHeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        overview.activeAccountCount == 0
                            ? '${l10n.liquidBalance} · ${l10n.walletsCountZero}'
                            : '${l10n.liquidBalance} · ${overview.activeAccountCount} wallet${overview.activeAccountCount == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FrostedGlassContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      borderRadius: AppRadii.pillRadius,
                      child: Text(
                        '${prefs.currencyCode} ${prefs.currencySymbol}',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    liquidFormatted,
                    key: const Key('hero_balance_value'),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                InkWell(
                  borderRadius: AppRadii.controlRadius,
                  onTap: () => context.push(AppRoutes.obligations),
                  child: FrostedGlassContainer(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      l10n.trueNetWorth,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: Colors.white
                                                .withValues(alpha: 0.9),
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 16,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              netWorthFormatted,
                              key: const Key('hero_net_worth_value'),
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontFeatures: AppTypography.tabularFeatures,
                                  ),
                            ),
                          ],
                        ),
                        if (overview.hasObligationDelta) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Out ${prefs.formatMoney(overview.externalAssetsMinor, showPlus: true, maskIfHidden: true)}',
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: Colors.white
                                            .withValues(alpha: 0.82),
                                        fontFeatures:
                                            AppTypography.tabularFeatures,
                                      ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Flexible(
                                child: Text(
                                  'Held ${prefs.formatMoney(-overview.liabilitiesMinor, maskIfHidden: true)}',
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: Colors.white
                                            .withValues(alpha: 0.82),
                                        fontFeatures:
                                            AppTypography.tabularFeatures,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Pure Spring Green Income & Bold Red Expense cards
          Row(
            children: [
              Expanded(
                child: _FlowSummaryCard(
                  icon: Icons.arrow_downward_rounded,
                  iconColor: colors.income,
                  iconBg: colors.incomeSoft,
                  label: 'This Month In',
                  amount: incomeFormatted,
                  amountColor: colors.income,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _FlowSummaryCard(
                  icon: Icons.arrow_upward_rounded,
                  iconColor: colors.expense,
                  iconBg: colors.expenseSoft,
                  label: 'This Month Out',
                  amount: expenseFormatted,
                  amountColor: colors.expense,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Wallets Section
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.walletsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.accounts),
                child: Text(l10n.manage),
              ),
            ],
          ),
          if (accounts.isEmpty)
            EmptyStateView(
              icon: Icons.account_balance_wallet_rounded,
              title: l10n.emptyWalletsTitle,
              body: l10n.emptyWalletsBody,
              actionLabel: l10n.addWalletCta,
              onAction: activeBook == null
                  ? null
                  : () => showAccountEditorSheet(
                      context,
                      ref,
                      bookId: activeBook.id,
                    ),
            )
          else
            SizedBox(
              height: 98,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: accounts.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (ctx, i) {
                  if (i == accounts.length) {
                    return ModernCard(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      onTap: activeBook == null
                          ? null
                          : () => showAccountEditorSheet(
                              context,
                              ref,
                              bookId: activeBook.id,
                            ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_rounded, color: colors.primary),
                          const SizedBox(height: 4),
                          Text(
                            l10n.addWalletCta,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: colors.primary),
                          ),
                        ],
                      ),
                    );
                  }
                  final item = accounts[i];
                  final acc = item.account;
                  return SizedBox(
                    width: 152,
                    child: ModernCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      onTap: () => context.push(AppRoutes.accounts),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                AppIconCatalog.iconForAccountType(acc.type),
                                size: 18,
                                color: Color(acc.color),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  acc.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelMedium,
                                ),
                              ),
                            ],
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              prefs.formatMoney(
                                item.balanceMinor,
                                maskIfHidden: true,
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    color: item.balanceMinor < 0
                                        ? colors.expense
                                        : colors.textPrimary,
                                    fontFeatures: AppTypography.tabularFeatures,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: AppSpacing.xl),

          // Quick-Access Baki & Investments Card (1 tap from Home)
          ModernCard(
            key: const Key('home_baki_investments_card'),
            padding: const EdgeInsets.all(AppSpacing.md),
            onTap: () => context.push(AppRoutes.obligations),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.primarySoft,
                        borderRadius: AppRadii.iconRadius,
                      ),
                      child: Icon(
                        Icons.handshake_rounded,
                        color: colors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Baki & Investments',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            overview.openObligationCount == 0
                                ? 'Track loans, baki & profit-sharing deals'
                                : '${overview.openObligationCount} active deal${overview.openObligationCount == 1 ? '' : 's'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
                if (overview.hasObligationDelta) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: colors.incomeSoft,
                            borderRadius: AppRadii.iconRadius,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Out / Invested',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  prefs.formatMoney(
                                    overview.externalAssetsMinor,
                                    maskIfHidden: true,
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: colors.income,
                                        fontFeatures:
                                            AppTypography.tabularFeatures,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: colors.expenseSoft,
                            borderRadius: AppRadii.iconRadius,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Held / Borrowed',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  prefs.formatMoney(
                                    overview.liabilitiesMinor,
                                    maskIfHidden: true,
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                        color: colors.expense,
                                        fontFeatures:
                                            AppTypography.tabularFeatures,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Non-intrusive Backup Reminder Banner (when due)
          if (showBackupBanner) ...[
            ModernCard(
              backgroundColor: colors.warningSoft,
              borderColor: colors.warning.withValues(alpha: 0.45),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: colors.warning),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Backup reminder',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: colors.warning,
                          ),
                        ),
                        Text(
                          'Uninstalling deletes local data. Save an .ahbackup copy.',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colors.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final snoozeUntil = DateTime.now()
                          .toUtc()
                          .add(const Duration(days: 7))
                          .toIso8601String();
                      ref.read(databaseProvider).settingsDao.setValue(
                        SettingKeys.backupReminderSnoozedUntil,
                        snoozeUntil,
                      );
                    },
                    child: const Text('Snooze'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.warning,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () => context.push(AppRoutes.backup),
                    child: const Text('Backup'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Active Budget Warning / Exceeded Highlights
          if (budgetAlerts.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Budget Alerts',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.reports),
                  child: Text(l10n.seeAll),
                ),
              ],
            ),
            for (final b in budgetAlerts.take(2)) ...[
              ModernCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap: () => context.go(AppRoutes.reports),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            b.categoryName,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                        Text(
                          b.isExceeded
                              ? '${b.percent}% · Over'
                              : '${b.percent}% · Alert',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: b.isExceeded ? colors.expense : colors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ModernProgressBar(
                      fraction: b.fraction,
                      status: b.isExceeded
                          ? ProgressStatus.exceeded
                          : ProgressStatus.warning,
                      height: 9,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.md),
          ],

          // Recent Transactions Section
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.recentActivityTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutes.history),
                child: Text(l10n.seeAll),
              ),
            ],
          ),
          if (recent.isEmpty)
            EmptyStateView(
              icon: Icons.receipt_long_rounded,
              title: l10n.emptyTransactionsTitle,
              body: l10n.emptyTransactionsBody,
            )
          else
            ModernCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  for (var i = 0; i < recent.length; i++) ...[
                    TransactionRowTile(
                      detail: recent[i],
                      prefs: prefs,
                      onTap: recent[i].isStandardEditable
                          ? () => showModalBottomSheet<void>(
                              context: context,
                              useRootNavigator: true,
                              isScrollControlled: true,
                              builder: (_) =>
                                  AddTransactionSheet(existing: recent[i]),
                            )
                          : (recent[i].tx.obligationId != null
                                ? () => context.push(
                                    '${AppRoutes.obligations}/${recent[i].tx.obligationId}',
                                  )
                                : null),
                      onDelete: () => deleteTransactionWithUndo(
                        context: context,
                        ref: ref,
                        detail: recent[i],
                      ),
                    ),
                    if (i < recent.length - 1) const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showBookSwitcher(
    BuildContext context,
    WidgetRef ref,
    List<BookRow> books,
    BookRow? activeBook,
  ) {
    final l10n = AppLocalizations.of(context);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.switchBookTitle,
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        context.push(AppRoutes.books);
                      },
                      child: Text(l10n.manage),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.switchBookSubtitle,
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                for (final book in books) ...[
                  _BookOptionTile(
                    key: Key('book_option_${book.bookType}_${book.name}'),
                    title: book.name,
                    icon: AppIconCatalog.iconFor(book.icon),
                    accent: Color(book.color),
                    selected: activeBook?.id == book.id,
                    activeBadge: l10n.bookActiveBadge,
                    onTap: () {
                      ref
                          .read(databaseProvider)
                          .settingsDao
                          .setActiveBookId(book.id);
                      Navigator.of(ctx).pop();
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FlowSummaryCard extends StatelessWidget {
  const _FlowSummaryCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.amount,
    required this.amountColor,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String amount;
  final Color amountColor;

  @override
  Widget build(BuildContext context) {
    return ModernCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: AppRadii.iconRadius,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amount,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: amountColor,
                      fontFeatures: AppTypography.tabularFeatures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookOptionTile extends StatelessWidget {
  const _BookOptionTile({
    super.key,
    required this.title,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.activeBadge,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final bool selected;
  final String activeBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ModernCard(
      borderColor: selected ? colors.primary : colors.border,
      backgroundColor: selected ? colors.primarySoft : colors.surface,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: AppRadii.iconRadius,
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (selected)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: colors.primaryGradient,
                borderRadius: AppRadii.pillRadius,
              ),
              child: Text(
                activeBadge,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
