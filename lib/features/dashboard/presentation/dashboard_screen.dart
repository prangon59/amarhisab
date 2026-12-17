import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/mesh_hero_card.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/daos/ledger_dao.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final books = ref.watch(activeBooksProvider).valueOrNull ?? const <BookRow>[];
    final activeBook = ref.watch(activeBookRowProvider);
    final overview =
        ref.watch(bookOverviewProvider).valueOrNull ?? BookOverview.empty;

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
          // Header: Book Switcher Pill + Privacy Eye Toggle (SQLite-persisted)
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
                        : () => _showBookSwitcher(context, ref, books, activeBook),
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

          // Mesh-Gradient Hero Balance Card (Live SQLite Integer Sums)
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
                            : '${l10n.liquidBalance} · ${overview.activeAccountCount} wallets',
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
                FrostedGlassContainer(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          l10n.trueNetWorth,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        netWorthFormatted,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontFeatures: AppTypography.tabularFeatures,
                        ),
                      ),
                    ],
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
                  label: '${l10n.monthlyIncome} (${l10n.thisMonth})',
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
                  label: '${l10n.monthlyExpense} (${l10n.thisMonth})',
                  amount: expenseFormatted,
                  amountColor: colors.expense,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          Text(
            l10n.walletsTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          EmptyStateView(
            icon: Icons.account_balance_wallet_rounded,
            title: l10n.emptyWalletsTitle,
            body: l10n.emptyWalletsBody,
          ),
          const SizedBox(height: AppSpacing.xl),

          Text(
            l10n.recentActivityTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          EmptyStateView(
            icon: Icons.receipt_long_rounded,
            title: l10n.emptyTransactionsTitle,
            body: l10n.emptyTransactionsBody,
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
                Text(
                  l10n.switchBookTitle,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.switchBookSubtitle,
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                for (final book in books) ...[
                  _BookOptionTile(
                    key: Key('book_option_${book.bookType}'),
                    title: book.name,
                    icon: book.bookType == 'business'
                        ? Icons.storefront_rounded
                        : Icons.person_rounded,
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
