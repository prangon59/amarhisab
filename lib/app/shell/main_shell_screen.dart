import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/floating_nav_dock.dart';
import '../../features/transactions/presentation/quick_entry_sheet.dart';
import '../../l10n/app_localizations.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final navItems = [
      NavDockItem(
        label: l10n.navHome,
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
      ),
      NavDockItem(
        label: l10n.navHistory,
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
      ),
      NavDockItem(
        label: l10n.navReports,
        icon: Icons.pie_chart_outline_rounded,
        activeIcon: Icons.pie_chart_rounded,
      ),
      NavDockItem(
        label: l10n.navMore,
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: FloatingNavDock(
        items: navItems,
        currentIndex: navigationShell.currentIndex,
        addTooltip: l10n.navAddTooltip,
        onSelect: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        onAddPressed: () => _openQuickEntry(context),
      ),
    );
  }

  Future<void> _openQuickEntry(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const QuickEntrySheet(),
    );
    if (result != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('৳ $result · ${l10n.keypadPreviewToast}')),
        );
    }
  }
}
