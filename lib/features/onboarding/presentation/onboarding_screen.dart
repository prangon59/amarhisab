import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/app_catalog.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/mesh_hero_card.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/primary_gradient_button.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/database_providers.dart';
import '../../../l10n/app_localizations.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  CurrencyOption _currency = CurrencyOption.popular.first; // BDT ৳
  NumberGroupingFormat _grouping = NumberGroupingFormat.southAsian;
  String _dateFormat = 'DD/MM/YYYY';

  final _cashController = TextEditingController(text: '0');
  final _bkashController = TextEditingController(text: '0');
  final _bankController = TextEditingController(text: '0');
  bool _includeBkash = true;
  bool _includeBank = true;
  bool _createBusinessCash = true;
  bool _saving = false;

  @override
  void dispose() {
    _cashController.dispose();
    _bkashController.dispose();
    _bankController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final books = await db.booksDao.getActiveBooks();
      final personal = books.firstWhere(
        (b) => b.bookType == 'personal',
        orElse: () => books.first,
      );
      final business = books.where((b) => b.bookType == 'business').firstOrNull;

      int parseBal(String raw) {
        final t = raw.trim();
        if (t.isEmpty) return 0;
        return MoneyFormatter.parseToMinor(
          t,
          decimalDigits: _currency.decimalDigits,
          allowZero: true,
          allowNegative: true,
        );
      }

      await db.settingsDao.setValue(SettingKeys.currencyCode, _currency.code);
      await db.settingsDao
          .setValue(SettingKeys.currencySymbol, _currency.symbol);
      await db.settingsDao.setValue(
        SettingKeys.decimalDigits,
        _currency.decimalDigits.toString(),
      );
      await db.settingsDao
          .setValue(SettingKeys.numberFormat, _grouping.storageKey);
      await db.settingsDao.setValue(SettingKeys.dateFormat, _dateFormat);

      final existingPersonal = await db.accountsDao.getActiveByBook(personal.id);
      if (existingPersonal.isEmpty) {
        await db.accountsDao.createAccount(
          bookId: personal.id,
          name: 'Cash',
          type: 'cash',
          openingBalanceMinor: parseBal(_cashController.text),
          icon: 'payments',
          color: 0xFF16A34A,
        );
        if (_includeBkash) {
          await db.accountsDao.createAccount(
            bookId: personal.id,
            name: 'bKash',
            type: 'mobile_wallet',
            openingBalanceMinor: parseBal(_bkashController.text),
            icon: 'smartphone',
            color: 0xFFDB2777,
          );
        }
        if (_includeBank) {
          await db.accountsDao.createAccount(
            bookId: personal.id,
            name: 'Bank',
            type: 'bank',
            openingBalanceMinor: parseBal(_bankController.text),
            icon: 'account_balance',
            color: 0xFF4F46E5,
          );
        }
      }

      if (_createBusinessCash && business != null) {
        final existingBiz = await db.accountsDao.getActiveByBook(business.id);
        if (existingBiz.isEmpty) {
          await db.accountsDao.createAccount(
            bookId: business.id,
            name: 'Business Cash',
            type: 'cash',
            openingBalanceMinor: 0,
            icon: 'store',
            color: 0xFF7C3AED,
          );
        }
      }

      await db.settingsDao.setValue(SettingKeys.onboardingCompleted, 'true');
      if (mounted) context.go(AppRoutes.dashboard);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Step indicator bar
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        height: 6,
                        decoration: BoxDecoration(
                          gradient: i <= _step ? colors.primaryGradient : null,
                          color: i <= _step ? null : colors.progressTrack,
                          borderRadius: AppRadii.pillRadius,
                        ),
                      ),
                    ),
                    if (i < 2) const SizedBox(width: AppSpacing.sm),
                  ],
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: switch (_step) {
                  0 => _buildStepWelcome(context, l10n, colors),
                  1 => _buildStepCurrency(context, l10n, colors),
                  _ => _buildStepWallets(context, l10n, colors),
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  if (_step > 0) ...[
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadii.controlRadius,
                          ),
                          side: BorderSide(color: colors.border),
                        ),
                        onPressed: _saving
                            ? null
                            : () => setState(() => _step--),
                        child: Text(l10n.onboardingBack),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    flex: 3,
                    child: PrimaryGradientButton(
                      key: Key('onboarding_next_$_step'),
                      label: _step < 2
                          ? l10n.onboardingNext
                          : l10n.onboardingFinish,
                      onPressed: _saving
                          ? null
                          : () {
                              if (_step < 2) {
                                setState(() => _step++);
                              } else {
                                _finish();
                              }
                            },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepWelcome(
    BuildContext context,
    AppLocalizations l10n,
    AppColorTokens colors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MeshHeroCard(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FrostedGlassContainer(
                padding: const EdgeInsets.all(12),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.onboardingWelcomeTitle,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontSize: 24,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.onboardingWelcomeBody,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _FeatureTile(
          icon: Icons.bolt_rounded,
          color: colors.primary,
          bg: colors.primarySoft,
          title: 'Sub-10-Second Daily Entry',
          subtitle: 'Built-in calculator keypad for cash, bank, and bKash/Nagad.',
        ),
        const SizedBox(height: AppSpacing.sm),
        _FeatureTile(
          icon: Icons.layers_rounded,
          color: colors.liability,
          bg: colors.liabilitySoft,
          title: 'Separate Personal & Business Books',
          subtitle: 'Wallets, categories, budgets, and Baki never mix.',
        ),
        const SizedBox(height: AppSpacing.sm),
        _FeatureTile(
          icon: Icons.handshake_rounded,
          color: colors.income,
          bg: colors.incomeSoft,
          title: 'Baki, Investments & True Net Worth',
          subtitle: 'Track loans, profit-sharing deals, and pooled capital honestly.',
        ),
        const SizedBox(height: AppSpacing.lg),
        ModernCard(
          backgroundColor: colors.warningSoft,
          borderColor: colors.warning.withValues(alpha: 0.4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.shield_outlined, color: colors.warning),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.onboardingOfflineWarning,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepCurrency(
    BuildContext context,
    AppLocalizations l10n,
    AppColorTokens colors,
  ) {
    final previewAmount = MoneyFormatter.format(
      10000000,
      symbol: _currency.symbol,
      decimalDigits: _currency.decimalDigits,
      grouping: _grouping,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.onboardingCurrencyTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.onboardingCurrencySubtitle,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),

        // Live Format Preview
        MeshHeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Format Preview · ${_currency.code} · $_dateFormat',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                previewAmount,
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        Text('Currency', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final c in CurrencyOption.popular)
              ChoiceChip(
                selected: _currency.code == c.code,
                label: Text('${c.symbol} ${c.code}'),
                onSelected: (_) => setState(() => _currency = c),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        Text('Number Grouping', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: ModernCard(
                borderColor: _grouping == NumberGroupingFormat.southAsian
                    ? colors.primary
                    : colors.border,
                backgroundColor: _grouping == NumberGroupingFormat.southAsian
                    ? colors.primarySoft
                    : colors.surface,
                onTap: () =>
                    setState(() => _grouping = NumberGroupingFormat.southAsian),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'South Asian',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      '1,00,000.00',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: ModernCard(
                borderColor: _grouping == NumberGroupingFormat.international
                    ? colors.primary
                    : colors.border,
                backgroundColor: _grouping == NumberGroupingFormat.international
                    ? colors.primarySoft
                    : colors.surface,
                onTap: () => setState(
                  () => _grouping = NumberGroupingFormat.international,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'International',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      '100,000.00',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        Text('Date Format', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final fmt in const ['DD/MM/YYYY', 'MM/DD/YYYY', 'YYYY-MM-DD'])
              ChoiceChip(
                selected: _dateFormat == fmt,
                label: Text(fmt),
                onSelected: (_) => setState(() => _dateFormat = fmt),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepWallets(
    BuildContext context,
    AppLocalizations l10n,
    AppColorTokens colors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.onboardingWalletsTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.onboardingWalletsSubtitle,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),

        _WalletSetupRow(
          title: 'Cash (Required)',
          icon: Icons.payments_rounded,
          color: const Color(0xFF16A34A),
          symbol: _currency.symbol,
          controller: _cashController,
          enabled: true,
        ),
        const SizedBox(height: AppSpacing.sm),
        _WalletSetupRow(
          title: 'bKash / Mobile Wallet',
          icon: Icons.smartphone_rounded,
          color: const Color(0xFFDB2777),
          symbol: _currency.symbol,
          controller: _bkashController,
          enabled: _includeBkash,
          onToggle: (v) => setState(() => _includeBkash = v),
        ),
        const SizedBox(height: AppSpacing.sm),
        _WalletSetupRow(
          title: 'Bank Account',
          icon: Icons.account_balance_rounded,
          color: const Color(0xFF4F46E5),
          symbol: _currency.symbol,
          controller: _bankController,
          enabled: _includeBank,
          onToggle: (v) => setState(() => _includeBank = v),
        ),
        const SizedBox(height: AppSpacing.md),
        ModernCard(
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Also create starter wallet in Business book'),
            subtitle: const Text('Adds a "Business Cash" wallet (৳ 0.00) ready to use.'),
            value: _createBusinessCash,
            onChanged: (v) => setState(() => _createBusinessCash = v),
          ),
        ),
      ],
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ModernCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: AppRadii.iconRadius,
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.bodyLarge),
                Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletSetupRow extends StatelessWidget {
  const _WalletSetupRow({
    required this.title,
    required this.icon,
    required this.color,
    required this.symbol,
    required this.controller,
    required this.enabled,
    this.onToggle,
  });

  final String title;
  final IconData icon;
  final Color color;
  final String symbol;
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<bool>? onToggle;

  @override
  Widget build(BuildContext context) {
    return ModernCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: AppRadii.iconRadius,
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(title, style: Theme.of(context).textTheme.bodyLarge),
              ),
              if (onToggle != null)
                Switch.adaptive(value: enabled, onChanged: onToggle),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                prefixText: '$symbol ',
                labelText: 'Opening Balance',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
