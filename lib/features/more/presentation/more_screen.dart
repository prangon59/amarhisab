import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers/app_shell_providers.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final themeMode = ref.watch(themeModeProvider);
    final books =
        ref.watch(activeBooksProvider).valueOrNull ?? const <BookRow>[];
    final activeBook = ref.watch(activeBookRowProvider);
    final settingsDao = ref.read(databaseProvider).settingsDao;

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
          Text(l10n.moreTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.lg),

          // Primary Tools Hub
          Text(
            l10n.toolsSectionTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          ModernCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                _HubRow(
                  icon: Icons.account_balance_wallet_rounded,
                  color: colors.primary,
                  bg: colors.primarySoft,
                  title: l10n.accountsTitle,
                  subtitle: 'Cash, Bank, bKash/Nagad, Savings',
                  onTap: () => context.push(AppRoutes.accounts),
                ),
                const Divider(indent: 68),
                _HubRow(
                  icon: Icons.handshake_rounded,
                  color: colors.income,
                  bg: colors.incomeSoft,
                  title: l10n.bakiInvestmentsTitle,
                  subtitle: 'Loans, profit-sharing & pooled capital',
                  onTap: () => context.push(AppRoutes.obligations),
                ),
                const Divider(indent: 68),
                _HubRow(
                  icon: Icons.category_rounded,
                  color: colors.warning,
                  bg: colors.warningSoft,
                  title: l10n.categoriesTitle,
                  subtitle: 'Default & custom income/expense tags',
                  onTap: () => context.push(AppRoutes.categories),
                ),
                const Divider(indent: 68),
                _HubRow(
                  icon: Icons.layers_rounded,
                  color: colors.liability,
                  bg: colors.liabilitySoft,
                  title: l10n.booksTitle,
                  subtitle: 'Personal, Business & custom workspaces',
                  onTap: () => context.push(AppRoutes.books),
                ),
                const Divider(indent: 68),
                _HubRow(
                  icon: Icons.autorenew_rounded,
                  color: colors.transfer,
                  bg: colors.transferSoft,
                  title: 'Recurring Transactions',
                  subtitle: 'Rent, salary & automated schedules',
                  onTap: () => context.push(AppRoutes.recurring),
                ),
                const Divider(indent: 68),
                _HubRow(
                  icon: Icons.backup_rounded,
                  color: colors.income,
                  bg: colors.incomeSoft,
                  title: 'Backup, Restore & CSV',
                  subtitle: 'AES-256 encrypted .ahbackup & spreadsheets',
                  onTap: () => context.push(AppRoutes.backup),
                ),
                const Divider(indent: 68),
                _HubRow(
                  icon: Icons.settings_rounded,
                  color: colors.primary,
                  bg: colors.primarySoft,
                  title: 'Settings & App Lock',
                  subtitle: 'Currency, formats, PIN & fingerprint lock',
                  onTap: () => context.push(AppRoutes.settings),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Live SQLite-persisted Appearance Switcher
          ModernCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.appearanceTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius: AppRadii.pillRadius,
                  ),
                  child: Row(
                    children: [
                      _ThemeChip(
                        key: const Key('theme_system_btn'),
                        label: l10n.themeSystem,
                        selected: themeMode == ThemeMode.system,
                        onTap: () => settingsDao.setThemeMode(ThemeMode.system),
                      ),
                      _ThemeChip(
                        key: const Key('theme_light_btn'),
                        label: l10n.themeLight,
                        selected: themeMode == ThemeMode.light,
                        onTap: () => settingsDao.setThemeMode(ThemeMode.light),
                      ),
                      _ThemeChip(
                        key: const Key('theme_dark_btn'),
                        label: l10n.themeDark,
                        selected: themeMode == ThemeMode.dark,
                        onTap: () => settingsDao.setThemeMode(ThemeMode.dark),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Active Book Workspace Switcher
          if (books.isNotEmpty) ...[
            ModernCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.activeBookLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colors.surfaceVariant,
                      borderRadius: AppRadii.pillRadius,
                    ),
                    child: Row(
                      children: [
                        for (final book in books.take(3))
                          _ThemeChip(
                            label: book.name,
                            selected: activeBook?.id == book.id,
                            onTap: () => settingsDao.setActiveBookId(book.id),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Offline Privacy Promise Card
          ModernCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.incomeSoft,
                    borderRadius: AppRadii.iconRadius,
                  ),
                  child: Icon(Icons.shield_rounded, color: colors.income),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.privacyPromiseTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.privacyPromiseBody,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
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

class _HubRow extends StatelessWidget {
  const _HubRow({
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      minVerticalPadding: 10,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadii.iconRadius,
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(title, style: Theme.of(context).textTheme.bodyLarge),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.labelMedium),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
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
          constraints: const BoxConstraints(minHeight: 42),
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
