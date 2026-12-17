import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/database_providers.dart';

/// Persisted theme mode backed by SQLite `app_settings`.
final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(preferencesProvider).valueOrNull?.themeMode ??
      ThemeMode.system;
});

/// Persisted privacy balance mask backed by SQLite `app_settings`.
final hideBalancesProvider = Provider<bool>((ref) {
  return ref.watch(preferencesProvider).valueOrNull?.hideBalances ?? false;
});
