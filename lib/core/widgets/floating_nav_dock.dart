import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

class NavDockItem {
  const NavDockItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Detached frosted-glass bottom navigation dock with glowing center `+` CTA.
class FloatingNavDock extends StatelessWidget {
  const FloatingNavDock({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    required this.onAddPressed,
    required this.addTooltip,
  });

  final List<NavDockItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAddPressed;
  final String addTooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.background.withValues(alpha: 0.0),
            colors.background.withValues(alpha: 0.88),
            colors.background,
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            18,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            ClipRRect(
              borderRadius: AppRadii.cardRadius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  height: 68,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.dockBackground,
                    borderRadius: AppRadii.cardRadius,
                    border: Border.all(color: colors.border),
                    boxShadow: [
                      BoxShadow(
                        color: colors.cardShadowColor,
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(child: _buildTab(context, 0)),
                      Expanded(child: _buildTab(context, 1)),
                      const SizedBox(width: 64),
                      Expanded(child: _buildTab(context, 2)),
                      Expanded(child: _buildTab(context, 3)),
                    ],
                  ),
                ),
              ),
            ),
            // Elevated glowing `+` Quick Add button
            Positioned(
              top: -16,
              child: Tooltip(
                message: addTooltip,
                child: Semantics(
                  button: true,
                  label: addTooltip,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: colors.primaryGradient,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: colors.buttonGlowColor,
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const Key('dock_add_button'),
                        borderRadius: BorderRadius.circular(18),
                        onTap: onAddPressed,
                        child: const Icon(
                          Icons.add_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildTab(BuildContext context, int index) {
    final colors = context.colors;
    final item = items[index];
    final active = currentIndex == index;

    return Semantics(
      selected: active,
      button: true,
      label: item.label,
      child: InkWell(
        key: Key('dock_tab_$index'),
        onTap: () => onSelect(index),
        borderRadius: AppRadii.controlRadius,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            color: active ? colors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                active ? item.activeIcon : item.icon,
                size: 21,
                color: active ? colors.primary : colors.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 11.5,
                  color: active ? colors.primary : colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
