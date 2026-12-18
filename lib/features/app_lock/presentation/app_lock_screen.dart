import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/mesh_hero_card.dart';
import '../../../data/database/daos/settings_dao.dart';
import '../../../data/database/database_providers.dart';

/// Full-screen 4-digit PIN + Biometric unlock gate.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  String _pin = '';
  String? _error;
  int _cooldown = 0;
  Timer? _timer;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryAutoBiometric());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _tryAutoBiometric() async {
    final prefs =
        ref.read(preferencesProvider).valueOrNull ?? const AppPreferences();
    if (!prefs.biometricEnabled) return;
    await _triggerBiometric();
  }

  Future<void> _triggerBiometric() async {
    final service = ref.read(appLockServiceProvider);
    final ok = await service.authenticateWithBiometrics();
    if (ok && mounted) {
      widget.onUnlocked();
    }
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _cooldown = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldown <= 1) {
        t.cancel();
        setState(() {
          _cooldown = 0;
          _error = null;
        });
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _onDigit(String d) async {
    if (_verifying || _cooldown > 0 || _pin.length >= 4) return;
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length == 4) {
      setState(() => _verifying = true);
      final service = ref.read(appLockServiceProvider);
      final res = await service.verifyPin(_pin);
      if (!mounted) return;
      setState(() => _verifying = false);
      if (res.success) {
        widget.onUnlocked();
      } else {
        setState(() {
          _pin = '';
          _error = res.isLockedOut
              ? 'Too many attempts. Try again in ${res.cooldownSeconds}s.'
              : 'Incorrect PIN (${res.failedAttempts}/5).';
        });
        if (res.isLockedOut) {
          _startCooldown(res.cooldownSeconds);
        }
      }
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty || _verifying) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final prefs =
        ref.watch(preferencesProvider).valueOrNull ?? const AppPreferences();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const Spacer(),
              MeshHeroCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  children: [
                    const Icon(Icons.lock_rounded, color: Colors.white, size: 34),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Unlock Amar Hisab',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 4; i++)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < _pin.length
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 24,
                child: _error != null
                    ? Text(
                        _cooldown > 0
                            ? 'Locked for ${_cooldown}s...'
                            : _error!,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: colors.expense,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),

              // 3x4 PIN Pad
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.6,
                children: [
                  for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
                    _PinKey(label: d, onTap: () => _onDigit(d)),
                  if (prefs.biometricEnabled)
                    _PinKey(
                      icon: Icons.fingerprint_rounded,
                      onTap: _triggerBiometric,
                    )
                  else
                    const SizedBox.shrink(),
                  _PinKey(label: '0', onTap: () => _onDigit('0')),
                  _PinKey(icon: Icons.backspace_outlined, onTap: _onBackspace),
                ],
              ),
              const Spacer(),
              Text(
                '100% offline: if you forget your PIN, clear app data and restore your latest .ahbackup file.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({this.label, this.icon, required this.onTap});

  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.controlRadius,
        side: BorderSide(color: colors.border),
      ),
      child: InkWell(
        borderRadius: AppRadii.controlRadius,
        onTap: onTap,
        child: Center(
          child: icon != null
              ? Icon(icon, color: colors.primary, size: 26)
              : Text(
                  label!,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
        ),
      ),
    );
  }
}
