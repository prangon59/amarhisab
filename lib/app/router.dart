import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/database/database_providers.dart';
import '../features/accounts/presentation/accounts_screen.dart';
import '../features/backup/presentation/backup_screen.dart';
import '../features/books/presentation/books_screen.dart';
import '../features/categories/presentation/categories_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/history/presentation/history_screen.dart';
import '../features/more/presentation/more_screen.dart';
import '../features/obligations/presentation/obligation_detail_screen.dart';
import '../features/obligations/presentation/obligations_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/recurring/presentation/recurring_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'shell/main_shell_screen.dart';

abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String dashboard = '/dashboard';
  static const String history = '/history';
  static const String reports = '/reports';
  static const String more = '/more';
  static const String accounts = '/accounts';
  static const String categories = '/categories';
  static const String books = '/books';
  static const String obligations = '/obligations';
  static const String recurring = '/recurring';
  static const String backup = '/backup';
  static const String settings = '/settings';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final onboardingNotifier = ValueNotifier<bool?>(
    ref.read(preferencesProvider).valueOrNull?.onboardingCompleted,
  );
  ref.listen<bool?>(
    preferencesProvider.select((v) => v.valueOrNull?.onboardingCompleted),
    (prev, next) {
      if (onboardingNotifier.value != next) {
        onboardingNotifier.value = next;
      }
    },
  );

  final router = GoRouter(
    initialLocation: AppRoutes.dashboard,
    refreshListenable: onboardingNotifier,
    redirect: (context, state) {
      final onboarded = onboardingNotifier.value;
      if (onboarded == null) return null;
      final atOnboarding = state.matchedLocation == AppRoutes.onboarding;
      if (!onboarded && !atOnboarding) return AppRoutes.onboarding;
      if (onboarded && atOnboarding) return AppRoutes.dashboard;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.reports,
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.more,
                builder: (context, state) => const MoreScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.accounts,
        builder: (context, state) => const AccountsScreen(),
      ),
      GoRoute(
        path: AppRoutes.categories,
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: AppRoutes.books,
        builder: (context, state) => const BooksScreen(),
      ),
      GoRoute(
        path: AppRoutes.obligations,
        builder: (context, state) => const ObligationsScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.obligations}/:id',
        builder: (context, state) => ObligationDetailScreen(
          obligationId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.recurring,
        builder: (context, state) => const RecurringScreen(),
      ),
      GoRoute(
        path: AppRoutes.backup,
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    onboardingNotifier.dispose();
  });
  return router;
});
