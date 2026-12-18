import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_catalog.dart';
import '../../../core/date/local_date.dart';
import '../../../core/date/period_calculator.dart';
import '../../../core/errors/domain_exception.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/mesh_hero_card.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/modern_progress_bar.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../core/widgets/text_controller_scope.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/daos/budgets_dao.dart';
import '../../../data/database/daos/reports_dao.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  int _segment = 0; // 0 = Reports, 1 = Budgets
  int _monthOffset = 0;
  bool _includeInvestmentFlows = true;

  static const _monthNames = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatYearMonthLabel(String ym) {
    final parts = ym.split('-');
    if (parts.length != 2) return ym;
    final m = int.tryParse(parts[1]) ?? 1;
    return '${_monthNames[m.clamp(1, 12)]} ${parts[0]}';
  }

  String _shortMonth(String ym) {
    final parts = ym.split('-');
    if (parts.length != 2) return ym;
    final m = int.tryParse(parts[1]) ?? 1;
    return _monthNames[m.clamp(1, 12)];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final book = ref.watch(activeBookRowProvider);
    final basePeriod = PeriodCalculator.periodForDate(
      LocalDate.today(),
      firstDayOfMonth: prefs.firstDayOfMonth,
    );
    final period = PeriodCalculator.shiftMonth(
      basePeriod.yearMonth,
      _monthOffset,
      firstDayOfMonth: prefs.firstDayOfMonth,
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
          Text(l10n.reportsTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),

          // Reports | Budgets segmented pill switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              borderRadius: AppRadii.pillRadius,
            ),
            child: Row(
              children: [
                _SegmentPill(
                  key: const Key('segment_reports'),
                  label: l10n.tabReports,
                  selected: _segment == 0,
                  onTap: () => setState(() => _segment = 0),
                ),
                _SegmentPill(
                  key: const Key('segment_budgets'),
                  label: l10n.tabBudgets,
                  selected: _segment == 1,
                  onTap: () => setState(() => _segment = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Period Navigator
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ModernCard(
                padding: EdgeInsets.zero,
                borderRadius: AppRadii.pillRadius,
                onTap: () => setState(() => _monthOffset--),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.chevron_left_rounded),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  child: Column(
                    children: [
                      Text(
                        _formatYearMonthLabel(period.yearMonth),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${period.start.format(prefs.dateFormat)} – ${period.end.format(prefs.dateFormat)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
              ),
              ModernCard(
                padding: EdgeInsets.zero,
                borderRadius: AppRadii.pillRadius,
                onTap: () => setState(() => _monthOffset++),
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.chevron_right_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          if (book == null)
            const SizedBox.shrink()
          else if (_segment == 0)
            _buildReportsBody(context, book.id, period, prefs, colors)
          else
            _buildBudgetsBody(context, book.id, period, prefs, colors),
        ],
      ),
    );
  }

  Widget _buildReportsBody(
    BuildContext context,
    String bookId,
    DatePeriod period,
    AppPreferences prefs,
    AppColorTokens colors,
  ) {
    final db = ref.watch(databaseProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1-tap toggle: Include Investment Profit & Profit Share Paid
        ModernCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Include Investment Profit & Shares',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
            ),
            subtitle: Text(
              _includeInvestmentFlows
                  ? 'Showing total cashflow (daily + investment profits)'
                  : 'Pure living mode (daily income & expenses only)',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            value: _includeInvestmentFlows,
            onChanged: (v) => setState(() => _includeInvestmentFlows = v),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 6-Month Income vs Expense Grouped Bar Chart
        FutureBuilder<List<MonthlyCashflowPoint>>(
          future: db.reportsDao.getMonthlyTrend(
            bookId: bookId,
            anchorYearMonth: period.yearMonth,
            firstDayOfMonth: prefs.firstDayOfMonth,
            includeInvestmentFlows: _includeInvestmentFlows,
          ),
          builder: (ctx, snap) {
            final points = snap.data ?? const <MonthlyCashflowPoint>[];
            final hasAny = points.any(
              (p) => p.incomeMinor > 0 || p.expenseMinor > 0,
            );
            if (!hasAny) {
              return const EmptyStateView(
                icon: Icons.bar_chart_rounded,
                title: 'No monthly cashflow data yet',
                body:
                    'Record income or expenses to see your 6-month Spring Green vs Bold Red cashflow chart.',
              );
            }

            final maxVal = points.fold<int>(
              100,
              (prev, p) => [prev, p.incomeMinor, p.expenseMinor]
                  .reduce((a, b) => a > b ? a : b),
            );

            return ModernCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Income vs Expense (6 Months)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      _LegendDot(color: colors.income, label: 'In'),
                      const SizedBox(width: 10),
                      _LegendDot(color: colors.expense, label: 'Out'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    height: 190,
                    child: BarChart(
                      BarChartData(
                        maxY: (maxVal * 1.15).toDouble(),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: colors.border,
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, meta) {
                                final idx = val.toInt();
                                if (idx < 0 || idx >= points.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    _shortMonth(points[idx].yearMonth),
                                    style:
                                        Theme.of(context).textTheme.labelMedium,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < points.length; i++)
                            BarChartGroupData(
                              x: i,
                              barsSpace: 4,
                              barRods: [
                                BarChartRodData(
                                  toY: points[i].incomeMinor.toDouble(),
                                  width: 11,
                                  gradient: colors.incomeGradient,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                                BarChartRodData(
                                  toY: points[i].expenseMinor.toDouble(),
                                  width: 11,
                                  gradient: colors.expenseGradient,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),

        // Category Spending Donut + Ranked Breakdown
        StreamBuilder<List<CategorySpendSlice>>(
          stream: db.reportsDao.watchExpenseBreakdown(
            bookId: bookId,
            periodStartIso: period.start.toIso(),
            periodEndIso: period.end.toIso(),
            includeInvestmentFlows: _includeInvestmentFlows,
          ),
          builder: (ctx, snap) {
            final slices = snap.data ?? const <CategorySpendSlice>[];
            if (slices.isEmpty) {
              return const EmptyStateView(
                icon: Icons.pie_chart_rounded,
                title: 'No expenses in this period',
                body:
                    'Expense categories (plus Transfer Fees and Profit Share Paid) will break down here automatically.',
              );
            }
            final totalSpent =
                slices.fold<int>(0, (sum, s) => sum + s.amountMinor);

            return ModernCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Category Breakdown',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        prefs.formatMoney(totalSpent, maskIfHidden: true),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colors.expense,
                          fontFeatures: AppTypography.tabularFeatures,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 170,
                    child: PieChart(
                      PieChartData(
                        centerSpaceRadius: 44,
                        sectionsSpace: 2,
                        sections: [
                          for (final s in slices)
                            PieChartSectionData(
                              value: s.amountMinor.toDouble(),
                              color: Color(s.color),
                              radius: 32,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final s in slices) ...[
                    Builder(
                      builder: (context) {
                        final pct = totalSpent > 0
                            ? ((s.amountMinor * 100) / totalSpent).round()
                            : 0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    AppIconCatalog.iconFor(s.icon),
                                    size: 18,
                                    color: Color(s.color),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      s.name,
                                      style:
                                          Theme.of(context).textTheme.bodyLarge,
                                    ),
                                  ),
                                  Text(
                                    '${prefs.formatMoney(s.amountMinor, maskIfHidden: true)} ($pct%)',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          fontFeatures:
                                              AppTypography.tabularFeatures,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: AppRadii.pillRadius,
                                child: LinearProgressIndicator(
                                  minHeight: 8,
                                  value: totalSpent > 0
                                      ? s.amountMinor / totalSpent
                                      : 0,
                                  backgroundColor: colors.progressTrack,
                                  valueColor: AlwaysStoppedAnimation(
                                    Color(s.color),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBudgetsBody(
    BuildContext context,
    String bookId,
    DatePeriod period,
    AppPreferences prefs,
    AppColorTokens colors,
  ) {
    final db = ref.watch(databaseProvider);
    final expenseCategories =
        ref.watch(frequentCategoriesProvider('expense')).valueOrNull ??
        const <CategoryRow>[];

    return StreamBuilder<List<BudgetProgress>>(
      stream: db.budgetsDao.watchBudgetsForPeriod(
        bookId: bookId,
        yearMonth: period.yearMonth,
        periodStartIso: period.start.toIso(),
        periodEndIso: period.end.toIso(),
      ),
      builder: (ctx, snap) {
        final items = snap.data ?? const <BudgetProgress>[];
        final totalSpent = items.fold<int>(0, (s, b) => s + b.spentMinor);
        final totalLimit =
            items.fold<int>(0, (s, b) => s + b.budget.limitMinor);

        return Column(
          children: [
            MeshHeroCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Monthly Budgets (${_formatYearMonthLabel(period.yearMonth)})',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${prefs.formatMoney(totalSpent, maskIfHidden: true)} / ${prefs.formatMoney(totalLimit, maskIfHidden: true)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontFeatures: AppTypography.tabularFeatures,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FrostedGlassContainer(
                    padding: EdgeInsets.zero,
                    child: TextButton(
                      onPressed: () async {
                        final copied =
                            await db.budgetsDao.copyFromPreviousMonth(
                          bookId: bookId,
                          targetYearMonth: period.yearMonth,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                copied > 0
                                    ? 'Copied $copied budget(s) from last month.'
                                    : 'No new budgets to copy from last month.',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text(
                        'Copy Last',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            if (items.isEmpty)
              EmptyStateView(
                icon: Icons.track_changes_rounded,
                title: 'No budgets set for ${_formatYearMonthLabel(period.yearMonth)}',
                body:
                    'Set monthly caps on your spending categories to catch overspending early with 80% alerts.',
                actionLabel: 'Set Category Budget',
                onAction: expenseCategories.isEmpty
                    ? null
                    : () => _showBudgetEditor(
                        context,
                        bookId: bookId,
                        yearMonth: period.yearMonth,
                        categories: expenseCategories,
                        prefs: prefs,
                      ),
              )
            else ...[
              for (final item in items) ...[
                _BudgetProgressCard(
                  item: item,
                  prefs: prefs,
                  onEdit: () => _showBudgetEditor(
                    context,
                    bookId: bookId,
                    yearMonth: period.yearMonth,
                    categories: expenseCategories,
                    prefs: prefs,
                    existing: item,
                  ),
                  onDelete: () => db.budgetsDao.deleteBudget(item.budget.id),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.md),
              PrimaryGradientButton(
                label: 'Set Category Budget',
                icon: Icons.add_rounded,
                onPressed: expenseCategories.isEmpty
                    ? null
                    : () => _showBudgetEditor(
                        context,
                        bookId: bookId,
                        yearMonth: period.yearMonth,
                        categories: expenseCategories,
                        prefs: prefs,
                      ),
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _showBudgetEditor(
    BuildContext context, {
    required String bookId,
    required String yearMonth,
    required List<CategoryRow> categories,
    required AppPreferences prefs,
    BudgetProgress? existing,
  }) async {
    if (categories.isEmpty) return;
    var catId = existing?.budget.categoryId ?? categories.first.id;
    if (!categories.any((c) => c.id == catId)) {
      catId = categories.first.id;
    }
    final initialLimit = existing != null
        ? MoneyFormatter.formatPlain(
            existing.budget.limitMinor,
            decimalDigits: prefs.decimalDigits,
          )
        : '';
    var warnPct = existing?.budget.warningPercent ?? 80;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => TextControllerScope(
        initialTexts: [initialLimit],
        builder: (ctx, ctrls) {
          final limitCtrl = ctrls[0];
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
                      existing == null ? 'Set Category Budget' : 'Edit Budget',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: catId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Expense Category',
                      ),
                      items: [
                        for (final c in categories)
                          DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              c.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: existing != null
                          ? null
                          : (v) {
                              if (v != null) setModalState(() => catId = v);
                            },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: limitCtrl,
                      autofocus: true,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        prefixText: '${prefs.currencySymbol} ',
                        labelText: 'Monthly Limit',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Warning Alert Threshold',
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(ctx).textTheme.labelLarge,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('$warnPct%'),
                      ],
                    ),
                    Slider(
                      value: warnPct.toDouble(),
                      min: 50,
                      max: 95,
                      divisions: 9,
                      label: '$warnPct%',
                      onChanged: (v) =>
                          setModalState(() => warnPct = v.round()),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PrimaryGradientButton(
                      label: 'Save Budget',
                      onPressed: () async {
                        try {
                          final limitMinor = MoneyFormatter.parseToMinor(
                            limitCtrl.text,
                            decimalDigits: prefs.decimalDigits,
                          );
                          await ref.read(databaseProvider).budgetsDao.upsertBudget(
                            bookId: bookId,
                            categoryId: catId,
                            yearMonth: yearMonth,
                            limitMinor: limitMinor,
                            warningPercent: warnPct,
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

class _BudgetProgressCard extends StatelessWidget {
  const _BudgetProgressCard({
    required this.item,
    required this.prefs,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetProgress item;
  final AppPreferences prefs;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final status = item.isExceeded
        ? ProgressStatus.exceeded
        : (item.isWarning ? ProgressStatus.warning : ProgressStatus.onTrack);
    final badgeColor = item.isExceeded
        ? colors.expense
        : (item.isWarning ? colors.warning : colors.primary);
    final badgeBg = item.isExceeded
        ? colors.expenseSoft
        : (item.isWarning ? colors.warningSoft : colors.primarySoft);
    final badgeText = item.isExceeded
        ? '${item.percent}% · Over'
        : (item.isWarning ? '${item.percent}% · Alert' : '${item.percent}% · On Track');

    return ModernCard(
      onTap: onEdit,
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                AppIconCatalog.iconFor(item.categoryIcon),
                color: Color(item.categoryColor),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.categoryName,
                  style: Theme.of(context).textTheme.bodyLarge,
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
                  badgeText,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: badgeColor,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Delete budget',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: colors.textSecondary,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ModernProgressBar(fraction: item.fraction, status: status),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${prefs.formatMoney(item.spentMinor, maskIfHidden: true)} spent',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontFeatures: AppTypography.tabularFeatures,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  item.isExceeded
                      ? 'Over by ${prefs.formatMoney(-item.remainingMinor)}'
                      : 'Cap ${prefs.formatMoney(item.budget.limitMinor, maskIfHidden: true)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color:
                        item.isExceeded ? colors.expense : colors.textSecondary,
                    fontFeatures: AppTypography.tabularFeatures,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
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
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.pillRadius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 44),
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
