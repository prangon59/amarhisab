import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database/database_providers.dart';
import '../features/app_lock/presentation/app_lock_screen.dart';
import '../l10n/app_localizations.dart';
import 'providers/app_shell_providers.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class AmarHisabApp extends ConsumerStatefulWidget {
  const AmarHisabApp({super.key});

  @override
  ConsumerState<AmarHisabApp> createState() => _AmarHisabAppState();
}

class _AmarHisabAppState extends ConsumerState<AmarHisabApp>
    with WidgetsBindingObserver {
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final prefs = ref.read(preferencesProvider).valueOrNull;
      if (prefs != null && prefs.appLockEnabled && _pausedAt != null) {
        final elapsed = DateTime.now().difference(_pausedAt!).inSeconds;
        if (elapsed >= prefs.lockTimeoutSeconds) {
          ref.read(isAppLockedProvider.notifier).state = true;
        }
      }
      _pausedAt = null;
      // Evaluate recurring rules cleanly on foreground resume (duplicate-proof)
      ref.read(databaseProvider).recurringDao.processDueRules();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bootstrap = ref.watch(appBootstrapProvider);
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isLocked = ref.watch(isAppLockedProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) {
        return Stack(
          children: [
            child ?? const SizedBox.shrink(),
            if (bootstrap.isLoading)
              const Positioned.fill(
                child: Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (bootstrap.hasError)
              Positioned.fill(
                child: Scaffold(
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Failed to initialize local database: ${bootstrap.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              )
            else if (isLocked)
              Positioned.fill(
                child: AppLockScreen(
                  onUnlocked: () =>
                      ref.read(isAppLockedProvider.notifier).state = false,
                ),
              ),
          ],
        );
      },
    );
  }
}
