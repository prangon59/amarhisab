import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../l10n/app_localizations.dart';

enum QuickEntryMode { expense, income, transfer }

/// Interactive calculator keypad preview sheet for Milestone 1.
/// Connects to SQLite accounts & categories in Milestone 4.
class QuickEntrySheet extends StatefulWidget {
  const QuickEntrySheet({super.key});

  @override
  State<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends State<QuickEntrySheet> {
  QuickEntryMode _mode = QuickEntryMode.expense;
  String _expression = '0';

  void _onKeyTap(String key) {
    setState(() {
      if (key == 'C') {
        _expression = '0';
        return;
      }
      if (key == '⌫') {
        _expression = _expression.length > 1
            ? _expression.substring(0, _expression.length - 1)
            : '0';
        return;
      }
      if (key == '=') {
        _expression = _evaluateExpression(_expression);
        return;
      }

      const operators = {'+', '−', '×', '÷'};
      if (operators.contains(key)) {
        final last = _expression[_expression.length - 1];
        if (operators.contains(last)) {
          _expression =
              '${_expression.substring(0, _expression.length - 1)}$key';
        } else {
          _expression = '$_expression$key';
        }
        return;
      }

      if (key == '.') {
        final parts = _expression.split(RegExp(r'[+−×÷]'));
        if (parts.last.contains('.')) return;
        _expression = '$_expression.';
        return;
      }

      if (_expression == '0') {
        _expression = key;
      } else if (_expression.length < 18) {
        _expression = '$_expression$key';
      }
    });
  }

  /// Evaluates simple left-to-right arithmetic in integer minor units (paisa)
  /// to avoid floating-point rounding drift.
  static String _evaluateExpression(String raw) {
    final tokens = <String>[];
    final buf = StringBuffer();
    const ops = {'+', '−', '×', '÷'};
    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (ops.contains(ch)) {
        if (buf.isNotEmpty) {
          tokens.add(buf.toString());
          buf.clear();
        }
        tokens.add(ch);
      } else {
        buf.write(ch);
      }
    }
    if (buf.isNotEmpty) tokens.add(buf.toString());
    if (tokens.isEmpty) return '0';

    int toMinor(String numStr) {
      final parts = numStr.split('.');
      final whole = int.tryParse(parts[0]) ?? 0;
      final fracRaw = parts.length > 1 ? parts[1] : '';
      final fracPadded = '${fracRaw}00'.substring(0, 2);
      final frac = int.tryParse(fracPadded) ?? 0;
      return whole * 100 + frac;
    }

    int acc = toMinor(tokens[0]);
    for (var i = 1; i + 1 < tokens.length; i += 2) {
      final op = tokens[i];
      final rhs = toMinor(tokens[i + 1]);
      switch (op) {
        case '+':
          acc += rhs;
        case '−':
          acc = (acc - rhs).clamp(0, 9999999999999);
        case '×':
          acc = ((acc * rhs) / 100).round();
        case '÷':
          if (rhs != 0) {
            acc = ((acc * 100) / rhs).round();
          }
      }
    }

    final whole = acc ~/ 100;
    final rem = acc % 100;
    if (rem == 0) return '$whole';
    return '$whole.${rem.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    final modeColor = switch (_mode) {
      QuickEntryMode.expense => colors.expense,
      QuickEntryMode.income => colors.income,
      QuickEntryMode.transfer => colors.transfer,
    };

    const keys = [
      '7', '8', '9', '÷',
      '4', '5', '6', '×',
      '1', '2', '3', '−',
      '.', '0', '⌫', '+',
    ];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: AppRadii.pillRadius,
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Mode pill segmented control
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: AppRadii.pillRadius,
              ),
              child: Row(
                children: [
                  _ModeTab(
                    label: l10n.modeExpense,
                    selected: _mode == QuickEntryMode.expense,
                    onTap: () => setState(() => _mode = QuickEntryMode.expense),
                  ),
                  _ModeTab(
                    label: l10n.modeIncome,
                    selected: _mode == QuickEntryMode.income,
                    onTap: () => setState(() => _mode = QuickEntryMode.income),
                  ),
                  _ModeTab(
                    label: l10n.modeTransfer,
                    selected: _mode == QuickEntryMode.transfer,
                    onTap: () => setState(() => _mode = QuickEntryMode.transfer),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Live Amount Display
            ModernCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xl,
              ),
              child: Column(
                children: [
                  Text(
                    l10n.keypadHint,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '৳ $_expression',
                      key: const Key('keypad_amount_display'),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: modeColor,
                        fontFeatures: AppTypography.tabularFeatures,
                      ),
                    ),
                  ),
                  if (_mode == QuickEntryMode.transfer) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.transferFeeHint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colors.transfer,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Calculator Keypad
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: keys.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisSpacing: AppSpacing.sm,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                final k = keys[index];
                final isOp = const {'÷', '×', '−', '+', '⌫'}.contains(k);
                return Material(
                  color: isOp ? colors.surfaceVariant : colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadii.controlRadius,
                    side: BorderSide(color: colors.border),
                  ),
                  child: InkWell(
                    borderRadius: AppRadii.controlRadius,
                    onTap: () => _onKeyTap(k),
                    child: Center(
                      child: Text(
                        k,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: isOp ? colors.primary : colors.textPrimary,
                          fontFeatures: AppTypography.tabularFeatures,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),

            // Clear & Equals row
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadii.controlRadius,
                      ),
                      side: BorderSide(color: colors.border),
                    ),
                    onPressed: () => _onKeyTap('C'),
                    child: Text(l10n.clearKey),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadii.controlRadius,
                      ),
                      side: BorderSide(color: colors.primary),
                    ),
                    onPressed: () => _onKeyTap('='),
                    child: const Text('='),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            PrimaryGradientButton(
              label: l10n.donePreviewButton,
              onPressed: () {
                final evaluated = _evaluateExpression(_expression);
                Navigator.of(context).pop(evaluated);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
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
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 40),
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
