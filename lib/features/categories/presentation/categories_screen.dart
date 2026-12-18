import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/app_catalog.dart';
import '../../../core/errors/domain_exception.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../core/widgets/text_controller_scope.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  String _type = 'expense';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final book = ref.watch(activeBookRowProvider);
    final all =
        ref.watch(allCategoriesProvider(_type)).valueOrNull ??
        const <CategoryRow>[];

    final active = all.where((c) => !c.isArchived).toList();
    final archived = all.where((c) => c.isArchived).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.categoriesTitle),
        actions: [
          IconButton(
            tooltip: l10n.addCategory,
            icon: const Icon(Icons.add_rounded),
            onPressed: book == null
                ? null
                : () => _showCategoryEditor(context, bookId: book.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              borderRadius: AppRadii.pillRadius,
            ),
            child: Row(
              children: [
                _TypePill(
                  label: l10n.modeExpense,
                  selected: _type == 'expense',
                  onTap: () => setState(() => _type = 'expense'),
                ),
                _TypePill(
                  label: l10n.modeIncome,
                  selected: _type == 'income',
                  onTap: () => setState(() => _type = 'income'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final cat in active) ...[
            _buildCategoryRow(context, cat, active),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.md),
          PrimaryGradientButton(
            label: l10n.addCategory,
            icon: Icons.add_rounded,
            onPressed: book == null
                ? null
                : () => _showCategoryEditor(context, bookId: book.id),
          ),
          if (archived.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Archived Categories',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final cat in archived) ...[
              _buildCategoryRow(context, cat, active),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryRow(
    BuildContext context,
    CategoryRow cat,
    List<CategoryRow> activeSiblings,
  ) {
    final colors = context.colors;

    return ModernCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      onTap: () => _showCategoryEditor(
        context,
        bookId: cat.bookId,
        existing: cat,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Color(cat.color).withValues(alpha: 0.16),
              borderRadius: AppRadii.iconRadius,
            ),
            child: Icon(
              AppIconCatalog.iconFor(cat.icon),
              color: Color(cat.color),
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(cat.name, style: Theme.of(context).textTheme.bodyLarge),
          ),
          PopupMenuButton<String>(
            onSelected: (action) =>
                _handleCategoryAction(context, cat, action, activeSiblings),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(
                value: cat.isArchived ? 'unarchive' : 'archive',
                child: Text(cat.isArchived ? 'Restore' : 'Archive'),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete',
                  style: TextStyle(color: colors.expense),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleCategoryAction(
    BuildContext context,
    CategoryRow cat,
    String action,
    List<CategoryRow> activeSiblings,
  ) async {
    final dao = ref.read(databaseProvider).categoriesDao;
    try {
      if (action == 'edit') {
        await _showCategoryEditor(context, bookId: cat.bookId, existing: cat);
      } else if (action == 'archive') {
        await dao.setArchived(cat.id, true);
      } else if (action == 'unarchive') {
        await dao.setArchived(cat.id, false);
      } else if (action == 'delete') {
        final usage = await dao.countUsage(cat.id);
        if (usage == 0) {
          await dao.deleteUnusedCategory(cat.id);
          return;
        }
        if (!context.mounted) return;
        final candidates =
            activeSiblings.where((c) => c.id != cat.id).toList();
        if (candidates.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'No other active category to reassign transactions to. Archive instead.',
              ),
            ),
          );
          return;
        }
        await _showReassignDialog(context, cat, usage, candidates);
      }
    } on DomainException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _showReassignDialog(
    BuildContext context,
    CategoryRow fromCat,
    int usageCount,
    List<CategoryRow> candidates,
  ) async {
    var targetId = candidates.first.id;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Delete "${fromCat.name}"?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This category is used in $usageCount record(s). Choose a category '
                'to move them to before deleting (or Archive instead):',
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: targetId,
                items: [
                  for (final c in candidates)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => targetId = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await ref
                    .read(databaseProvider)
                    .categoriesDao
                    .setArchived(fromCat.id, true);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Archive Instead'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.colors.expense,
              ),
              onPressed: () async {
                await ref.read(databaseProvider).categoriesDao.reassignAndDelete(
                  fromCategoryId: fromCat.id,
                  toCategoryId: targetId,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Reassign & Delete'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCategoryEditor(
    BuildContext context, {
    required String bookId,
    CategoryRow? existing,
  }) async {
    var iconKey = existing?.icon ?? AppIconCatalog.categoryPickerKeys.first;
    var color = existing?.color ?? AppPaletteCatalog.accentColors.first;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => TextControllerScope(
        initialTexts: [existing?.name ?? ''],
        builder: (ctx, ctrls) {
          final nameCtrl = ctrls[0];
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
                      existing == null ? 'Add Category' : 'Edit Category',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: nameCtrl,
                      autofocus: existing == null,
                      decoration: const InputDecoration(
                        labelText: 'Category Name',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Color', style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final c in AppPaletteCatalog.accentColors)
                          GestureDetector(
                            onTap: () => setModalState(() => color = c),
                            child: Container(
                              width: 32,
                              height: 32,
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
                    const SizedBox(height: AppSpacing.md),
                    Text('Icon', style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final key in AppIconCatalog.categoryPickerKeys)
                          GestureDetector(
                            onTap: () => setModalState(() => iconKey = key),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: iconKey == key
                                    ? Color(color).withValues(alpha: 0.2)
                                    : Theme.of(ctx)
                                        .colorScheme
                                        .surfaceContainerHighest,
                                borderRadius: AppRadii.iconRadius,
                                border: iconKey == key
                                    ? Border.all(color: Color(color), width: 2)
                                    : null,
                              ),
                              child: Icon(
                                AppIconCatalog.iconFor(key),
                                color: iconKey == key
                                    ? Color(color)
                                    : Theme.of(ctx)
                                        .colorScheme
                                        .onSurfaceVariant,
                                size: 20,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryGradientButton(
                      label: existing == null ? 'Create Category' : 'Save Changes',
                      onPressed: () async {
                        try {
                          final dao = ref.read(databaseProvider).categoriesDao;
                          if (existing == null) {
                            await dao.createCategory(
                              bookId: bookId,
                              name: nameCtrl.text,
                              type: _type,
                              icon: iconKey,
                              color: color,
                            );
                          } else {
                            await dao.updateCategory(
                              categoryId: existing.id,
                              name: nameCtrl.text,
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
            ),
          );
        },
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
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
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? Colors.white : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
