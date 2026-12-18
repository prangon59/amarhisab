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

class BooksScreen extends ConsumerWidget {
  const BooksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final books = ref.watch(activeBooksProvider).valueOrNull ?? const <BookRow>[];
    final activeBook = ref.watch(activeBookRowProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.booksTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          Text(
            l10n.switchBookSubtitle,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final book in books) ...[
            ModernCard(
              borderColor:
                  activeBook?.id == book.id ? colors.primary : colors.border,
              backgroundColor:
                  activeBook?.id == book.id ? colors.primarySoft : colors.surface,
              onTap: () => ref
                  .read(databaseProvider)
                  .settingsDao
                  .setActiveBookId(book.id),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Color(book.color).withValues(alpha: 0.16),
                      borderRadius: AppRadii.iconRadius,
                    ),
                    child: Icon(
                      AppIconCatalog.iconFor(book.icon),
                      color: Color(book.color),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          book.bookType.toUpperCase(),
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                  if (activeBook?.id == book.id)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: colors.primaryGradient,
                        borderRadius: AppRadii.pillRadius,
                      ),
                      child: Text(
                        l10n.bookActiveBadge,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'rename') {
                        _showRenameDialog(context, ref, book);
                      } else if (action == 'delete') {
                        _confirmDelete(context, ref, book, books.length);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'rename',
                        child: Text(l10n.renameBook),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          l10n.deleteBook,
                          style: TextStyle(color: colors.expense),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.lg),
          PrimaryGradientButton(
            label: l10n.addBook,
            icon: Icons.add_rounded,
            onPressed: () => _showCreateSheet(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateSheet(BuildContext context, WidgetRef ref) async {
    var bookType = 'personal';
    var color = AppPaletteCatalog.accentColors[0];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return TextControllerScope(
          initialTexts: const [''],
          builder: (ctx, ctrls) {
            final nameCtrl = ctrls[0];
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
                          'Create New Book',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextField(
                          controller: nameCtrl,
                          autofocus: true,
                          decoration: const InputDecoration(
                            labelText: 'Book Name (e.g. Family, Side Shop)',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Default Category Template',
                          style: Theme.of(ctx).textTheme.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          children: [
                            ChoiceChip(
                              label: const Text('Personal Template'),
                              selected: bookType == 'personal',
                              onSelected: (_) =>
                                  setModalState(() => bookType = 'personal'),
                            ),
                            ChoiceChip(
                              label: const Text('Business Template'),
                              selected: bookType == 'business',
                              onSelected: (_) =>
                                  setModalState(() => bookType = 'business'),
                            ),
                          ],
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
                          label: 'Create Book',
                          onPressed: () async {
                            try {
                              final db = ref.read(databaseProvider);
                              final id =
                                  await db.booksDao.createBookWithDefaults(
                                name: nameCtrl.text,
                                bookType: bookType,
                                icon: bookType == 'business'
                                    ? 'storefront'
                                    : 'person',
                                color: color,
                              );
                              await db.settingsDao.setActiveBookId(id);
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

  Future<void> _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    BookRow book,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => TextControllerScope(
        initialTexts: [book.name],
        builder: (ctx, ctrls) {
          final ctrl = ctrls[0];
          return AlertDialog(
            title: const Text('Rename Book'),
            content: TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'New Book Name'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  try {
                    await ref.read(databaseProvider).booksDao.renameBook(
                      book.id,
                      ctrl.text,
                      DateTime.now().toUtc().toIso8601String(),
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
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    BookRow book,
    int totalCount,
  ) async {
    if (totalCount <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must keep at least one active book.')),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${book.name}"?'),
        content: const Text(
          'This permanently deletes all wallets, categories, transactions, budgets, '
          'recurring rules, and Baki records inside this book.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.expense,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ref.read(databaseProvider).booksDao.deleteBook(book.id);
      } on DomainException catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        }
      }
    }
  }
}
