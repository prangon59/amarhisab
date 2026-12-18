import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/app_catalog.dart';
import '../../../core/date/local_date.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/daos/transactions_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';

/// Soft-deletes a transaction (or its linked `batch_id` pair) and shows a
/// 4-second auto-dismissing Undo banner with a circular countdown indicator.
/// Permanently purges once the countdown finishes or the banner is dismissed.
Future<void> deleteTransactionWithUndo({
  required BuildContext context,
  required WidgetRef ref,
  required TransactionDetail detail,
}) async {
  final l10n = AppLocalizations.of(context);
  final dao = ref.read(databaseProvider).transactionsDao;
  final messenger = ScaffoldMessenger.of(context);
  const undoDuration = Duration(seconds: 4);

  final deletedIds = await dao.softDeleteForUndo(detail.tx.id);
  if (deletedIds.isEmpty) return;

  final isBatch = deletedIds.length > 1;
  var undone = false;
  late ScaffoldFeatureController<SnackBar, SnackBarClosedReason> controller;

  messenger.hideCurrentSnackBar();
  controller = messenger.showSnackBar(
    SnackBar(
      duration: undoDuration,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: AppRadii.controlRadius),
      content: _UndoCountdownContent(
        message: isBatch ? l10n.batchDeletedUndo : l10n.txDeletedUndo,
        undoLabel: l10n.undo,
        duration: undoDuration,
        onUndo: () {
          if (undone) return;
          undone = true;
          dao.undoSoftDelete(deletedIds);
          controller.close();
        },
      ),
    ),
  );

  // Explicit auto-close timer guarantees the banner always disappears after
  // 4 seconds even when Android accessibility services extend SnackBars.
  final autoCloseTimer = Timer(undoDuration, () {
    if (!undone) {
      controller.close();
    }
  });

  controller.closed.then((_) {
    autoCloseTimer.cancel();
    if (!undone) {
      dao.purgeSoftDeletedIds(deletedIds);
    }
  });
}

class _UndoCountdownContent extends StatelessWidget {
  const _UndoCountdownContent({
    required this.message,
    required this.undoLabel,
    required this.duration,
    required this.onUndo,
  });

  final String message;
  final String undoLabel;
  final Duration duration;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final totalSeconds = duration.inSeconds;

    return Row(
      children: [
        Expanded(
          child: Text(
            message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 10),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 1.0, end: 0.0),
          duration: duration,
          builder: (context, value, _) {
            final secsLeft = (value * totalSeconds).ceil().clamp(0, totalSeconds);
            return SizedBox(
              width: 26,
              height: 26,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: value,
                    strokeWidth: 2.5,
                    color: const Color(0xFF818CF8),
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                  ),
                  Text(
                    '$secsLeft',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: 6),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFFA5B4FC),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: const Size(48, 36),
          ),
          onPressed: onUndo,
          child: Text(
            undoLabel.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

/// Modern transaction list tile supporting Expense, Income, Transfer (+ fee),
/// and Baki / Investment ledger rows.
class TransactionRowTile extends StatelessWidget {
  const TransactionRowTile({
    super.key,
    required this.detail,
    required this.prefs,
    this.onTap,
    this.onDelete,
  });

  final TransactionDetail detail;
  final AppPreferences prefs;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tx = detail.tx;

    final (
      String title,
      IconData icon,
      Color accent,
      Color bg,
      String amountText,
    ) = switch (tx.type) {
      'income' => (
        detail.categoryName ?? 'Income',
        AppIconCatalog.iconFor(detail.categoryIcon ?? 'payments'),
        colors.income,
        colors.incomeSoft,
        prefs.formatMoney(tx.amountMinor, showPlus: true, maskIfHidden: true),
      ),
      'expense' => (
        detail.categoryName ?? 'Expense',
        AppIconCatalog.iconFor(detail.categoryIcon ?? 'receipt'),
        colors.expense,
        colors.expenseSoft,
        prefs.formatMoney(-tx.amountMinor, maskIfHidden: true),
      ),
      'transfer' => (
        '${detail.accountName ?? 'Wallet'} → ${detail.toAccountName ?? 'Wallet'}',
        Icons.swap_horiz_rounded,
        colors.transfer,
        colors.transferSoft,
        '⇄ ${prefs.formatMoney(tx.amountMinor, maskIfHidden: true)}',
      ),
      'profit_in' => (
        'Investment Profit · ${detail.obligationPersonName ?? ''}',
        Icons.trending_up_rounded,
        colors.income,
        colors.incomeSoft,
        prefs.formatMoney(tx.amountMinor, showPlus: true, maskIfHidden: true),
      ),
      'profit_out' => (
        'Profit Share · ${detail.obligationPersonName ?? ''}',
        Icons.outbound_rounded,
        colors.expense,
        colors.expenseSoft,
        prefs.formatMoney(-tx.amountMinor, maskIfHidden: true),
      ),
      'principal_out' => (
        '${_principalLabel(detail.obligationKind, isOut: true)} · ${detail.obligationPersonName ?? ''}',
        Icons.handshake_rounded,
        colors.transfer,
        colors.transferSoft,
        prefs.formatMoney(-tx.amountMinor, maskIfHidden: true),
      ),
      'principal_in' => (
        '${_principalLabel(detail.obligationKind, isOut: false)} · ${detail.obligationPersonName ?? ''}',
        Icons.handshake_rounded,
        colors.transfer,
        colors.transferSoft,
        prefs.formatMoney(tx.amountMinor, showPlus: true, maskIfHidden: true),
      ),
      'principal_loss' => (
        'Capital Loss · ${detail.obligationPersonName ?? ''}',
        Icons.trending_down_rounded,
        colors.warning,
        colors.warningSoft,
        prefs.formatMoney(-tx.amountMinor, maskIfHidden: true),
      ),
      'principal_forgiven' => (
        'Debt Forgiven · ${detail.obligationPersonName ?? ''}',
        Icons.check_circle_outline_rounded,
        colors.warning,
        colors.warningSoft,
        prefs.formatMoney(tx.amountMinor, maskIfHidden: true),
      ),
      _ => (
        tx.type,
        Icons.receipt_long_rounded,
        colors.primary,
        colors.primarySoft,
        prefs.formatMoney(tx.amountMinor, maskIfHidden: true),
      ),
    };

    final subParts = <String>[];
    if (tx.type == 'transfer') {
      subParts.add('Transfer');
      if (tx.feeMinor > 0) {
        subParts.add('Fee ${prefs.formatMoney(tx.feeMinor)}');
      }
    } else if (tx.isOpening) {
      subParts.add('Opening Record');
    } else if (detail.accountName != null) {
      subParts.add(detail.accountName!);
    } else {
      subParts.add('Non-cash');
    }

    if (tx.note != null && tx.note!.isNotEmpty) {
      subParts.add(tx.note!);
    } else {
      subParts.add(LocalDate.parse(tx.txDate).format(prefs.dateFormat));
    }

    return Material(
      color: colors.surfaceVariant,
      borderRadius: AppRadii.controlRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.controlRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 10,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: AppRadii.iconRadius,
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                amountText,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: accent,
                  fontFeatures: AppTypography.tabularFeatures,
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Delete',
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
        ),
      ),
    );
  }

  static String _principalLabel(String? kind, {required bool isOut}) {
    return switch ((kind, isOut)) {
      ('investment_given', true) => 'Invested',
      ('investment_given', false) => 'Principal Returned',
      ('capital_taken', false) => 'Capital Received',
      ('capital_taken', true) => 'Capital Returned',
      ('baki_lent', true) => 'Baki Lent',
      ('baki_lent', false) => 'Baki Collected',
      ('baki_borrowed', false) => 'Baki Borrowed',
      ('baki_borrowed', true) => 'Baki Repaid',
      _ => isOut ? 'Principal Out' : 'Principal In',
    };
  }
}
