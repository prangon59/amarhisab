import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/app_catalog.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/modern_card.dart';
import '../../../core/widgets/text_controller_scope.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/database_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _biometricHardwareAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final ok = await ref.read(appLockServiceProvider).isBiometricAvailable();
    if (mounted) setState(() => _biometricHardwareAvailable = ok);
  }

  static const _weekdays = {
    6: 'Saturday',
    7: 'Sunday',
    1: 'Monday',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();
    final settingsDao = ref.read(databaseProvider).settingsDao;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
        children: [
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ModernCard(
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {prefs.themeMode},
              onSelectionChanged: (s) => settingsDao.setThemeMode(s.first),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          Text('Currency & Formats', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ModernCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.currency_exchange_rounded, color: colors.primary),
                  title: const Text('Currency'),
                  subtitle: Text('${prefs.currencyCode} (${prefs.currencySymbol})'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickCurrency(context, prefs),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: Icon(Icons.numbers_rounded, color: colors.primary),
                  title: const Text('Number Grouping'),
                  subtitle: Text(
                    prefs.numberFormat == NumberGroupingFormat.southAsian
                        ? 'South Asian (1,00,000.00)'
                        : 'International (100,000.00)',
                  ),
                  trailing: const Icon(Icons.swap_horiz_rounded),
                  onTap: () {
                    final next =
                        prefs.numberFormat == NumberGroupingFormat.southAsian
                            ? NumberGroupingFormat.international
                            : NumberGroupingFormat.southAsian;
                    settingsDao.setValue(
                      SettingKeys.numberFormat,
                      next.storageKey,
                    );
                  },
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: Icon(Icons.calendar_today_rounded, color: colors.primary),
                  title: const Text('Date Format'),
                  subtitle: Text(prefs.dateFormat),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickDateFormat(context, prefs),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: Icon(Icons.view_week_rounded, color: colors.primary),
                  title: const Text('First Day of Week'),
                  subtitle: Text(_weekdays[prefs.firstDayOfWeek] ?? 'Saturday'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickFirstDayOfWeek(context, prefs),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: Icon(Icons.event_repeat_rounded, color: colors.primary),
                  title: const Text('First Day of Month (Budget Cycle)'),
                  subtitle: Text('Day ${prefs.firstDayOfMonth}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickFirstDayOfMonth(context, prefs),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          Text('App Lock & Privacy', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ModernCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  secondary: Icon(Icons.lock_rounded, color: colors.primary),
                  title: const Text('4-Digit PIN Lock'),
                  subtitle: Text(
                    prefs.appLockEnabled
                        ? 'PIN stored safely in device Keystore'
                        : 'Protect your finances when sharing your phone',
                  ),
                  value: prefs.appLockEnabled,
                  onChanged: (enable) => _togglePinLock(context, enable),
                ),
                if (prefs.appLockEnabled) ...[
                  const Divider(indent: 56),
                  ListTile(
                    leading: Icon(Icons.pin_rounded, color: colors.primary),
                    title: const Text('Change 4-Digit PIN'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _promptSetNewPin(context),
                  ),
                  const Divider(indent: 56),
                  SwitchListTile.adaptive(
                    secondary: Icon(Icons.fingerprint_rounded, color: colors.primary),
                    title: const Text('Biometric Unlock (Fingerprint / Face)'),
                    subtitle: Text(
                      _biometricHardwareAvailable
                          ? 'Unlock instantly with your enrolled fingerprint'
                          : 'No device biometrics enrolled',
                    ),
                    value: prefs.biometricEnabled && _biometricHardwareAvailable,
                    onChanged: _biometricHardwareAvailable
                        ? (v) => settingsDao.setValue(
                            SettingKeys.biometricEnabled,
                            v ? 'true' : 'false',
                          )
                        : null,
                  ),
                  const Divider(indent: 56),
                  ListTile(
                    leading: Icon(Icons.timer_outlined, color: colors.primary),
                    title: const Text('Background Lock Timeout'),
                    subtitle: Text(
                      prefs.lockTimeoutSeconds == 0
                          ? 'Immediately'
                          : '${prefs.lockTimeoutSeconds} seconds',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _pickLockTimeout(context, prefs),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          Text('About', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ModernCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Amar Hisab · v1.0.0',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'MIT Open-Source License · 100% Offline SQLite · Zero Ads · Zero Telemetry · English (Bangla-ready v1.1).',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCurrency(BuildContext context, AppPreferences prefs) async {
    final chosen = await showDialog<CurrencyOption>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Choose Currency'),
        children: [
          for (final c in CurrencyOption.popular)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(c),
              child: Text('${c.symbol}  ${c.code} — ${c.name}'),
            ),
        ],
      ),
    );
    if (chosen == null || chosen.code == prefs.currencyCode || !context.mounted) {
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Switch symbol to ${chosen.code} (${chosen.symbol})?'),
        content: const Text(
          'Changing currency updates the display symbol across the app without converting historical numbers.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Update Symbol'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final dao = ref.read(databaseProvider).settingsDao;
      await dao.setValue(SettingKeys.currencyCode, chosen.code);
      await dao.setValue(SettingKeys.currencySymbol, chosen.symbol);
      await dao.setValue(
        SettingKeys.decimalDigits,
        chosen.decimalDigits.toString(),
      );
    }
  }

  Future<void> _pickDateFormat(BuildContext context, AppPreferences prefs) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Date Format'),
        children: [
          for (final f in const ['DD/MM/YYYY', 'MM/DD/YYYY', 'YYYY-MM-DD'])
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(f),
              child: Text(f),
            ),
        ],
      ),
    );
    if (chosen != null) {
      await ref
          .read(databaseProvider)
          .settingsDao
          .setValue(SettingKeys.dateFormat, chosen);
    }
  }

  Future<void> _pickFirstDayOfWeek(
    BuildContext context,
    AppPreferences prefs,
  ) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('First Day of Week'),
        children: [
          for (final e in _weekdays.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(e.key),
              child: Text(e.value),
            ),
        ],
      ),
    );
    if (chosen != null) {
      await ref
          .read(databaseProvider)
          .settingsDao
          .setValue(SettingKeys.firstDayOfWeek, chosen.toString());
    }
  }

  Future<void> _pickFirstDayOfMonth(
    BuildContext context,
    AppPreferences prefs,
  ) async {
    var selected = prefs.firstDayOfMonth;
    final chosen = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('First Day of Month'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Set to 1 for standard calendar months, or match your salary day (1–28).',
              ),
              const SizedBox(height: 12),
              Text(
                'Day $selected',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              Slider(
                value: selected.toDouble(),
                min: 1,
                max: 28,
                divisions: 27,
                onChanged: (v) => setState(() => selected = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(selected),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await ref
          .read(databaseProvider)
          .settingsDao
          .setValue(SettingKeys.firstDayOfMonth, chosen.toString());
    }
  }

  Future<void> _togglePinLock(BuildContext context, bool enable) async {
    final settingsDao = ref.read(databaseProvider).settingsDao;
    final lockService = ref.read(appLockServiceProvider);

    if (enable) {
      final ok = await _promptSetNewPin(context);
      if (ok) {
        await settingsDao.setValue(SettingKeys.appLockEnabled, 'true');
      }
    } else {
      await lockService.clearPin();
      await settingsDao.setValue(SettingKeys.appLockEnabled, 'false');
      await settingsDao.setValue(SettingKeys.biometricEnabled, 'false');
    }
  }

  Future<bool> _promptSetNewPin(BuildContext context) async {
    final saved = await showDialog<bool>(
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
                title: const Text('Set 4-Digit PIN'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: p1,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 4,
                      decoration: const InputDecoration(
                        labelText: 'Enter 4-digit PIN',
                      ),
                    ),
                    TextField(
                      controller: p2,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 4,
                      decoration: InputDecoration(
                        labelText: 'Confirm 4-digit PIN',
                        errorText: err,
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () async {
                      if (!RegExp(r'^\d{4}$').hasMatch(p1.text)) {
                        setState(() => err = 'Enter exactly 4 digits.');
                      } else if (p1.text != p2.text) {
                        setState(() => err = 'PINs do not match.');
                      } else {
                        await ref.read(appLockServiceProvider).setPin(p1.text);
                        if (ctx.mounted) Navigator.of(ctx).pop(true);
                      }
                    },
                    child: const Text('Save PIN'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    return saved == true;
  }

  Future<void> _pickLockTimeout(
    BuildContext context,
    AppPreferences prefs,
  ) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Lock After Background'),
        children: const [
          SimpleDialogOption(child: Text('Immediately (0s)')),
        ].isEmpty
            ? []
            : [
                for (final e in const [
                  (0, 'Immediately'),
                  (30, '30 seconds'),
                  (60, '1 minute'),
                  (300, '5 minutes'),
                ])
                  SimpleDialogOption(
                    onPressed: () => Navigator.of(ctx).pop(e.$1),
                    child: Text(e.$2),
                  ),
              ],
      ),
    );
    if (chosen != null) {
      await ref
          .read(databaseProvider)
          .settingsDao
          .setValue(SettingKeys.lockTimeoutSeconds, chosen.toString());
    }
  }
}
