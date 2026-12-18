import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_catalog.dart';
import '../../../core/errors/domain_exception.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../core/widgets/text_controller_scope.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/daos/ledger_dao.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final book = ref.watch(activeBookRowProvider);
    final all =
        ref.watch(allAccountsProvider).valueOrNull ?? const <AccountWithBalance>[];

    final active = all.where((a) => !a.account.isArchived).toList();
    final archived = all.where((a) => a.account.isArchived).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.accountsTitle),
        actions: [
          IconButton(
            tooltip: l10n.addAccount,
            icon: const Icon(Icons.add_rounded),
            onPressed: book == null
                ? null
                : () => showAccountEditorSheet(context, ref, bookId: book.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          if (active.isEmpty)
            EmptyStateView(
              icon: Icons.account_balance_wallet_rounded,
              title: l10n.emptyWalletsTitle,
              body: l10n.emptyWalletsBody,
              actionLabel: l10n.addAccount,
              onAction: book == null
                  ? null
                  : () => showAccountEditorSheet(context, ref, bookId: book.id),
            )
          else ...[
            for (final item in active) ...[
              _AccountTile(item: item, prefs: prefs, colors: colors),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryGradientButton(
              label: l10n.addAccount,
              icon: Icons.add_rounded,
              onPressed: book == null
                  ? null
                  : () => showAccountEditorSheet(context, ref, bookId: book.id),
            ),
          ],
          if (archived.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Archived Wallets',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final item in archived) ...[
              _AccountTile(item: item, prefs: prefs, colors: colors),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ],
      ),
    );
  }
}

class _AccountTile extends ConsumerWidget {
  const _AccountTile({
    required this.item,
    required this.prefs,
    required this.colors,
  });

  final AccountWithBalance item;
  final AppPreferences prefs;
  final AppColorTokens colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final acc = item.account;
    final isNeg = item.balanceMinor < 0;

    return ModernCard(
      onTap: () => showAccountEditorSheet(
        context,
        ref,
        bookId: acc.bookId,
        existing: acc,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Color(acc.color).withValues(alpha: 0.16),
              borderRadius: AppRadii.iconRadius,
            ),
            child: Icon(
              AppIconCatalog.iconForAccountType(acc.type),
              color: Color(acc.color),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  acc.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${_typeLabel(acc.type)} · Opening ${prefs.formatMoney(acc.openingBalanceMinor)}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            prefs.formatMoney(item.balanceMinor),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: isNeg ? colors.expense : colors.textPrimary,
              fontFeatures: AppTypography.tabularFeatures,
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (action) => _handleAction(context, ref, action),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(
                value: acc.isArchived ? 'unarchive' : 'archive',
                child: Text(acc.isArchived ? 'Restore Wallet' : 'Archive'),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete (if unused)',
                  style: TextStyle(color: colors.expense),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    final db = ref.read(databaseProvider);
    final acc = item.account;
    try {
      if (action == 'edit') {
        await showAccountEditorSheet(
          context,
          ref,
          bookId: acc.bookId,
          existing: acc,
        );
      } else if (action == 'unarchive') {
        await db.accountsDao.unarchiveAccount(acc.id);
      } else if (action == 'archive') {
        final recCount =
            await db.accountsDao.countActiveRecurringRulesForAccount(acc.id);
        if (recCount > 0 && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Pause or reassign $recCount active recurring rule(s) using "${acc.name}" before archiving.',
              ),
            ),
          );
          return;
        }
        await db.accountsDao.archiveAccount(acc.id);
      } else if (action == 'delete') {
        await db.accountsDao.deleteAccountIfUnused(acc.id);
      }
    } on DomainException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  static String _typeLabel(String type) => switch (type) {
    'cash' => 'Cash',
    'bank' => 'Bank',
    'mobile_wallet' => 'Mobile Wallet',
    'savings' => 'Savings',
    _ => type,
  };
}

/// Reusable modal sheet to add or edit an Account/Wallet.
Future<void> showAccountEditorSheet(
  BuildContext context,
  WidgetRef ref, {
  required String bookId,
  AccountRow? existing,
}) async {
  final prefs =
      ref.read(preferencesProvider).valueOrNull ?? const AppPreferences();
  final initialBal = existing != null
      ? MoneyFormatter.formatPlain(
          existing.openingBalanceMinor,
          decimalDigits: prefs.decimalDigits,
        )
      : '0';
  var type = existing?.type ?? 'cash';
  var color = existing?.color ?? AppPaletteCatalog.accentColors[0];

  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      return TextControllerScope(
        initialTexts: [existing?.name ?? '', initialBal],
        builder: (ctx, ctrls) {
          final nameCtrl = ctrls[0];
          final balCtrl = ctrls[1];
          return StatefulBuilder(
            builder: (ctx, setModalState) {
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
                        existing == null ? 'Add Wallet' : 'Edit Wallet',
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        controller: nameCtrl,
                        autofocus: existing == null,
                        decoration: const InputDecoration(
                          labelText: 'Wallet Name (e.g. Cash, bKash, City Bank)',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text('Type', style: Theme.of(ctx).textTheme.labelLarge),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final entry in const [
                            ('cash', 'Cash'),
                            ('mobile_wallet', 'Mobile Wallet'),
                            ('bank', 'Bank'),
                            ('savings', 'Savings'),
                          ])
                            ChoiceChip(
                              label: Text(entry.$2),
                              selected: type == entry.$1,
                              onSelected: (_) =>
                                  setModalState(() => type = entry.$1),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextField(
                        controller: balCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: InputDecoration(
                          prefixText: '${prefs.currencySymbol} ',
                          labelText: 'Opening Balance',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final c in AppPaletteCatalog.accentColors)
                            GestureDetector(
                              onTap: () => setModalState(() => color = c),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Color(c),
                                  shape: BoxShape.circle,
                                  border: color == c
                                      ? Border.all(
                                          color: Theme.of(ctx)
                                              .colorScheme
                                              .onSurface,
                                          width: 3,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PrimaryGradientButton(
                        label: existing == null ? 'Add Wallet' : 'Save Changes',
                        onPressed: () async {
                          try {
                            final raw = balCtrl.text.trim();
                            final openingMinor = raw.isEmpty
                                ? 0
                                : MoneyFormatter.parseToMinor(
                                    raw,
                                    decimalDigits: prefs.decimalDigits,
                                    allowZero: true,
                                    allowNegative: true,
                                  );
                            final iconKey = switch (type) {
                              'bank' => 'account_balance',
                              'mobile_wallet' => 'smartphone',
                              'savings' => 'savings',
                              _ => 'payments',
                            };
                            final dao = ref.read(databaseProvider).accountsDao;
                            if (existing == null) {
                              await dao.createAccount(
                                bookId: bookId,
                                name: nameCtrl.text,
                                type: type,
                                openingBalanceMinor: openingMinor,
                                icon: iconKey,
                                color: color,
                              );
                            } else {
                              await dao.updateAccount(
                                accountId: existing.id,
                                name: nameCtrl.text,
                                type: type,
                                openingBalanceMinor: openingMinor,
                                icon: iconKey,
                                color: color,
                              );
                            }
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
      );
    },
  );
}
