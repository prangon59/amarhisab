import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum BookWorkspace { personal, business }

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

final activeBookProvider = StateProvider<BookWorkspace>(
  (ref) => BookWorkspace.personal,
);

final hideBalancesProvider = StateProvider<bool>((ref) => false);
