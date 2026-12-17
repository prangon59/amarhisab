import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers/app_shell_providers.dart';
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
    final books = ref.watch(activeBooksProvider).valueOrNull ?? const <BookRow>[];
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

          // Active Book Workspace Switcher (live from SQLite)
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
