import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/date/local_date.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/mesh_hero_card.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../core/widgets/text_controller_scope.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/daos/transactions_dao.dart';
import '../../../data/database/database_providers.dart';
import '../data/backup_service.dart';
import '../domain/backup_codec.dart';
import '../domain/csv_exporter.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  Future<void> _exportBackup({required bool encrypted}) async {
    String? password;
    if (encrypted) {
      password = await _promptNewEncryptionPassword(context);
      if (password == null) return;
    }

    setState(() => _busy = true);
    try {
      final db = ref.read(databaseProvider);
      final service = BackupService(db);
      final content = await service.exportToJsonString(password: password);
      final dateStr = LocalDate.today().toIso();
      final suffix = encrypted ? '_encrypted' : '';
      final fileName = 'amar_hisab_$dateStr$suffix.ahbackup';

      final tempDir = await getTemporaryDirectory();
      final file = File(p.join(tempDir.path, fileName));
      await file.writeAsString(content);

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Amar Hisab Offline Backup ($dateStr)',
        text: 'Save this .ahbackup file outside the app (Google Drive, Files, or another device).',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup prepared: $fileName')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackup() async {
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.any);
      if (picked == null || picked.files.single.path == null) return;

      final raw = await File(picked.files.single.path!).readAsString();
      final encrypted = BackupCodec.isEncryptedFile(raw);
      String? password;
      if (encrypted) {
        if (!mounted) return;
        password = await _promptRestorePassword(context);
        if (password == null) return;
      }

      final preview = await BackupCodec.decodeAndValidate(
        rawJson: raw,
        password: password,
      );

      if (!mounted) return;
      final confirmed = await _showRestorePreviewDialog(context, preview);
      if (confirmed != true) return;

      final db = ref.read(databaseProvider);
      await BackupService(db).applyValidatedRestore(preview);

      // Refresh providers so restored books & balances render immediately
      ref.invalidate(preferencesProvider);
      ref.invalidate(activeBooksProvider);
      ref.invalidate(bookOverviewProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup restored successfully! All balances verified.'),
          ),
        );
      }
    } on BackupException catch (e) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Restore Blocked Safely'),
            content: Text(e.message),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not read backup file (existing data untouched): $e',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv({required bool obligationsSummary}) async {
    setState(() => _busy = true);
    try {
      final db = ref.read(databaseProvider);
      final prefs =
          ref.read(preferencesProvider).valueOrNull ?? const AppPreferences();
      final book = ref.read(activeBookRowProvider);
      if (book == null) return;

      final dateStr = LocalDate.today().toIso();
      final safeBook =
          book.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
      final String csv;
      final String fileName;

      if (obligationsSummary) {
        final items = await db.ledgerDao.getObligationSummaries(book.id);
        csv = CsvExporter.exportObligationsSummary(
          bookName: book.name,
          currencyCode: prefs.currencyCode,
          decimalDigits: prefs.decimalDigits,
          items: items,
        );
        fileName = 'amar_hisab_${safeBook}_baki_investments_$dateStr.csv';
      } else {
        final items = await db.transactionsDao
            .watchFilteredTransactions(book.id, const HistoryFilter())
            .first;
        csv = CsvExporter.exportTransactions(
          bookName: book.name,
          currencyCode: prefs.currencyCode,
          decimalDigits: prefs.decimalDigits,
          items: items,
        );
        fileName = 'amar_hisab_${safeBook}_transactions_$dateStr.csv';
      }

      final tempDir = await getTemporaryDirectory();
      final file = File(p.join(tempDir.path, fileName));
      await file.writeAsString(csv);

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Amar Hisab CSV Export — ${book.name}',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final book = ref.watch(activeBookRowProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Backup, Restore & CSV')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          MeshHeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shield_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '100% Offline Data Ownership',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Uninstalling Amar Hisab permanently removes local device data. Export an .ahbackup file regularly to Google Drive, SD card, or another device.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FrostedGlassContainer(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Last Backup',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      Text(
                        prefs.lastBackupAt != null
                            ? prefs.lastBackupAt!.substring(0, 10)
                            : 'Never backed up',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          if (_busy) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: AppSpacing.md),
          ],

          Text('Full Backup (.ahbackup)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          PrimaryGradientButton(
            label: 'Export Encrypted Backup (AES-256)',
            icon: Icons.lock_rounded,
            onPressed: _busy ? null : () => _exportBackup(encrypted: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: AppRadii.controlRadius),
            ),
            icon: const Icon(Icons.upload_file_rounded),
            label: const Text('Export Plain Backup (SHA-256 Verified)'),
            onPressed: _busy ? null : () => _exportBackup(encrypted: false),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              side: BorderSide(color: colors.primary, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: AppRadii.controlRadius),
            ),
            icon: Icon(Icons.restore_rounded, color: colors.primary),
            label: Text(
              'Import & Restore Backup',
              style: TextStyle(color: colors.primary, fontWeight: FontWeight.w700),
            ),
            onPressed: _busy ? null : _importBackup,
          ),
          const SizedBox(height: AppSpacing.xl),

          Text(
            'Spreadsheet Export (${book?.name ?? 'Active Book'})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          ModernCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.table_chart_rounded, color: colors.income),
                  title: const Text('Export Transactions CSV'),
                  subtitle: const Text('UTF-8 BOM format for Excel & Google Sheets'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _busy ? null : () => _exportCsv(obligationsSummary: false),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: Icon(Icons.handshake_rounded, color: colors.liability),
                  title: const Text('Export Baki & Investments Summary CSV'),
                  subtitle: const Text('Open & settled deals with lifetime profit'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _busy ? null : () => _exportCsv(obligationsSummary: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          ModernCard(
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Backup Reminder Banner'),
              subtitle: const Text(
                'Reminds you on the Dashboard after 14 days or 25 new transactions.',
              ),
              value: prefs.backupReminderEnabled,
              onChanged: (v) => ref
                  .read(databaseProvider)
                  .settingsDao
                  .setValue(SettingKeys.backupReminderEnabled, v ? 'true' : 'false'),
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _promptNewEncryptionPassword(BuildContext context) async {
    return showDialog<String>(
      context: context,
      builder: (ctx) {
        String? err;
        return TextControllerScope(
          initialTexts: const ['', ''],
          builder: (ctx, ctrls) {
            final p1 = ctrls[0];
            final p2 = ctrls[1];
            return StatefulBuilder(
              builder: (ctx, setState) => AlertDialog(
                title: const Text('Encrypt Backup (AES-256)'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Choose a strong password. Because Amar Hisab is 100% offline, a forgotten password cannot be recovered.',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: p1,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password (min 6 chars)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: p2,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Confirm Password',
                        errorText: err,
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (p1.text.length < 6) {
                        setState(() => err = 'Use at least 6 characters.');
                      } else if (p1.text != p2.text) {
                        setState(() => err = 'Passwords do not match.');
                      } else {
                        Navigator.of(ctx).pop(p1.text);
                      }
                    },
                    child: const Text('Encrypt & Export'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<String?> _promptRestorePassword(BuildContext context) async {
    return showDialog<String>(
      context: context,
      builder: (ctx) => TextControllerScope(
        initialTexts: const [''],
        builder: (ctx, ctrls) {
          final ctrl = ctrls[0];
          return AlertDialog(
            title: const Text('Enter Backup Password'),
            content: TextField(
              controller: ctrl,
              autofocus: true,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'Encryption Password'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(ctrl.text),
                child: const Text('Decrypt & Preview'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<bool?> _showRestorePreviewDialog(
    BuildContext context,
    BackupPreview preview,
  ) {
    final colors = context.colors;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Preview (Verified)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.incomeSoft,
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Text(
                  '✓ SHA-256 Verified · ${preview.encrypted ? 'AES-256-GCM' : 'Plain JSON'}',
                  style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                    color: colors.income,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('Exported: ${preview.exportedAt.substring(0, preview.exportedAt.length.clamp(0, 19))}'),
              Text('Books: ${preview.bookSummaries.length} · Wallets: ${preview.accountCount}'),
              Text('Transactions: ${preview.transactionCount} · Budgets: ${preview.budgetCount}'),
              Text('Recurring: ${preview.recurringCount} · Open Deals: ${preview.openObligationCount}'),
              const SizedBox(height: 12),
              Text(
                'Verified Balances in Backup:',
                style: Theme.of(ctx).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              for (final b in preview.bookSummaries) ...[
                Text(
                  '• ${b.name}: Liquid ${MoneyFormatter.format(b.liquidBalanceMinor, symbol: preview.currencySymbol)} '
                  '(Net Worth ${MoneyFormatter.format(b.trueNetWorthMinor, symbol: preview.currencySymbol)})',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    fontFeatures: AppTypography.tabularFeatures,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.warningSoft,
                  borderRadius: AppRadii.iconRadius,
                ),
                child: Text(
                  'Restoring replaces all current data on this phone inside a single atomic SQLite transaction. If anything fails, existing data stays 100% untouched.',
                  style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                    color: colors.warning,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Replace & Restore'),
          ),
        ],
      ),
    );
  }
}
