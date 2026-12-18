import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_catalog.dart';
import '../../../core/date/local_date.dart';
import '../../../core/errors/domain_exception.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../core/widgets/text_controller_scope.dart';
import '../../../data/database/daos/ledger_dao.dart';
import '../../../data/database/daos/recurring_dao.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/database_providers.dart';

class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final book = ref.watch(activeBookRowProvider);
    final accounts =
        ref.watch(activeAccountsProvider).valueOrNull ??
        const <AccountWithBalance>[];
    final db = ref.watch(databaseProvider);

    if (book == null) return const Scaffold();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recurring Transactions'),
        actions: [
          IconButton(
            tooltip: 'Check due rules now',
            icon: const Icon(Icons.play_circle_outline_rounded),
            onPressed: () async {
              final count = await db.recurringDao.processDueRules();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      count > 0
                          ? 'Posted $count due recurring transaction(s).'
                          : 'All recurring rules are up to date.',
                    ),
                  ),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'New Recurring Rule',
            icon: const Icon(Icons.add_rounded),
            onPressed: accounts.isEmpty
                ? null
                : () => _showRuleSheet(
                    context,
                    ref,
                    bookId: book.id,
                    prefs: prefs,
                    accounts: accounts,
                  ),
          ),
        ],
      ),
      body: StreamBuilder<List<RecurringRuleDetail>>(
        stream: db.recurringDao.watchRules(book.id),
        builder: (ctx, snap) {
          final rules = snap.data ?? const <RecurringRuleDetail>[];

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              if (rules.isEmpty)
                EmptyStateView(
                  icon: Icons.autorenew_rounded,
                  title: 'No recurring rules yet',
                  body:
                      'Automate rent, salary, internet bills, or monthly transfers. Due entries post automatically on app open with duplicate protection.',
                  actionLabel: 'Add Recurring Rule',
                  onAction: accounts.isEmpty
                      ? null
                      : () => _showRuleSheet(
                          context,
                          ref,
                          bookId: book.id,
                          prefs: prefs,
                          accounts: accounts,
                        ),
                )
              else ...[
                for (final detail in rules) ...[
                  _RecurringCard(
                    detail: detail,
                    prefs: prefs,
                    colors: colors,
                    onToggle: (v) =>
                        db.recurringDao.setActive(detail.rule.id, v),
                    onDelete: () => db.recurringDao.deleteRule(detail.rule.id),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                const SizedBox(height: AppSpacing.md),
                PrimaryGradientButton(
                  label: 'Add Recurring Rule',
                  icon: Icons.add_rounded,
                  onPressed: accounts.isEmpty
                      ? null
                      : () => _showRuleSheet(
                          context,
                          ref,
                          bookId: book.id,
                          prefs: prefs,
                          accounts: accounts,
                        ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _showRuleSheet(
    BuildContext context,
    WidgetRef ref, {
    required String bookId,
    required AppPreferences prefs,
    required List<AccountWithBalance> accounts,
  }) async {
    var type = 'expense';
    var frequency = 'monthly';
    var accountId = accounts.first.account.id;
    String? toAccountId =
        accounts.length > 1 ? accounts[1].account.id : null;
    String? categoryId;
    var startDate = LocalDate.today();

    final expCats = await ref
        .read(databaseProvider)
        .categoriesDao
        .watchCategories(bookId, type: 'expense')
        .first;
    final incCats = await ref
        .read(databaseProvider)
        .categoriesDao
        .watchCategories(bookId, type: 'income')
        .first;
    categoryId = expCats.isNotEmpty ? expCats.first.id : null;

    if (!context.mounted) return;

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
            builder: (ctx, setModalState) {
          final cats = type == 'income' ? incCats : expCats;
          if (type != 'transfer' &&
              cats.isNotEmpty &&
              !cats.any((c) => c.id == categoryId)) {
            categoryId = cats.first.id;
          }

          return Padding(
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
                    'New Recurring Rule',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final t in const ['expense', 'income', 'transfer'])
                        ChoiceChip(
                          label: Text(t[0].toUpperCase() + t.substring(1)),
                          selected: type == t,
                          onSelected: (_) => setModalState(() => type = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: amountCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      prefixText: '${prefs.currencySymbol} ',
                      labelText: 'Amount',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    initialValue: frequency,
                    decoration: const InputDecoration(labelText: 'Frequency'),
                    items: const [
                      DropdownMenuItem(value: 'daily', child: Text('Daily')),
                      DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                      DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                      DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => frequency = v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    initialValue: accountId,
                    decoration: InputDecoration(
                      labelText: type == 'transfer' ? 'From Wallet' : 'Wallet',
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
                  if (type == 'transfer')
                    DropdownButtonFormField<String>(
                      initialValue: accounts.any(
                        (a) => a.account.id == toAccountId && a.account.id != accountId,
                      )
                          ? toAccountId
                          : accounts
                              .where((a) => a.account.id != accountId)
                              .firstOrNull
                              ?.account
                              .id,
                      decoration: const InputDecoration(labelText: 'To Wallet'),
                      items: [
                        for (final a in accounts.where((x) => x.account.id != accountId))
                          DropdownMenuItem(
                            value: a.account.id,
                            child: Text(a.account.name),
                          ),
                      ],
                      onChanged: (v) => setModalState(() => toAccountId = v),
                    )
                  else if (cats.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: categoryId,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        for (final c in cats)
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: (v) => setModalState(() => categoryId = v),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_rounded),
                    title: const Text('First Due Date'),
                    subtitle: Text(startDate.format(prefs.dateFormat)),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: startDate.toDateTime(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setModalState(
                          () => startDate = LocalDate.fromDateTime(picked),
                        );
                      }
                    },
                  ),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Description / Note (e.g. House Rent, Salary)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryGradientButton(
                    label: 'Save Recurring Rule',
                    onPressed: () async {
                      try {
                        final minor = MoneyFormatter.parseToMinor(
                          amountCtrl.text,
                          decimalDigits: prefs.decimalDigits,
                        );
                        final dao = ref.read(databaseProvider).recurringDao;
                        await dao.createRule(
                          bookId: bookId,
                          type: type,
                          amountMinor: minor,
                          categoryId: type == 'transfer' ? null : categoryId,
                          accountId: accountId,
                          toAccountId: type == 'transfer' ? toAccountId : null,
                          note: noteCtrl.text,
                          frequency: frequency,
                          startDate: startDate,
                        );
                        await dao.processDueRules();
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
          );
        },
      );
        },
      ),
    );
  }
}

class _RecurringCard extends StatelessWidget {
  const _RecurringCard({
    required this.detail,
    required this.prefs,
    required this.colors,
    required this.onToggle,
    required this.onDelete,
  });

  final RecurringRuleDetail detail;
  final AppPreferences prefs;
  final AppColorTokens colors;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final rule = detail.rule;
    final title = rule.type == 'transfer'
        ? '${detail.accountName} → ${detail.toAccountName ?? 'Wallet'}'
        : (detail.categoryName ?? rule.type);
    final amountColor = switch (rule.type) {
      'income' => colors.income,
      'expense' => colors.expense,
      _ => colors.transfer,
    };

    return ModernCard(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: amountColor.withValues(alpha: 0.14),
              borderRadius: AppRadii.iconRadius,
            ),
            child: Icon(
              rule.type == 'transfer'
                  ? Icons.swap_horiz_rounded
                  : AppIconCatalog.iconFor(detail.categoryIcon ?? 'autorenew'),
              color: amountColor,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rule.note ?? title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                Text(
                  '${rule.frequency.toUpperCase()} · Next: ${LocalDate.parse(rule.nextRunDate).format(prefs.dateFormat)}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                Text(
                  prefs.formatMoney(rule.amountMinor, maskIfHidden: true),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: amountColor,
                    fontFeatures: AppTypography.tabularFeatures,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(value: rule.isActive, onChanged: onToggle),
          IconButton(
            tooltip: 'Delete rule',
            icon: Icon(Icons.delete_outline_rounded, color: colors.textSecondary),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
