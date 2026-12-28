import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Warm crimson-blurred top glow matching VMP Messenger's onboarding screens.
class VmpBackgroundGlow extends StatelessWidget {
  const VmpBackgroundGlow({
    required this.child,
    this.intensity = 1.0,
    super.key,
  });

  final Widget child;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        gradient: RadialGradient(
          center: const Alignment(0.15, -0.78),
          radius: 1.05,
          colors: [
            AppColors.glowCrimson.withValues(alpha: 0.85 * intensity),
            AppColors.brandPink.withValues(alpha: 0.14 * intensity),
            AppColors.background,
          ],
          stops: const [0.0, 0.42, 0.86],
        ),
      ),
      child: child,
    );
  }
}
