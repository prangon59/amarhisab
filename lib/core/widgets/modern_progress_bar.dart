import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

enum ProgressStatus { onTrack, warning, exceeded }

/// Thick modern pill progress bar with animated gradient fill.
class ModernProgressBar extends StatelessWidget {
  const ModernProgressBar({
    super.key,
    required this.fraction,
    this.status = ProgressStatus.onTrack,
    this.height = 11,
  });

  /// Clamped visually to [0.0, 1.0].
  final double fraction;
  final ProgressStatus status;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final clamped = fraction.clamp(0.0, 1.0);
    final gradient = switch (status) {
      ProgressStatus.onTrack => colors.progressOkGradient,
      ProgressStatus.warning => colors.progressWarningGradient,
      ProgressStatus.exceeded => colors.progressExceededGradient,
    };

    return ClipRRect(
      borderRadius: AppRadii.pillRadius,
      child: Container(
        height: height,
        width: double.infinity,
        color: colors.progressTrack,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: clamped),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return FractionallySizedBox(
              widthFactor: value,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: AppRadii.pillRadius,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
