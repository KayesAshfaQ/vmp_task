import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_glass_card.dart';
import '../../../core/widgets/vmp_gradient_button.dart';

/// Value-driven Just-in-Time notification card that slides in ONLY AFTER
/// the user sends their first icebreaker — contrasting directly with VMP's
/// real bug of showing the OS notification dialog over a VIP paywall.
class JitNotificationCard extends StatelessWidget {
  const JitNotificationCard({
    required this.matchFirstName,
    required this.onEnable,
    required this.onDismiss,
    super.key,
  });

  final String matchFirstName;
  final VoidCallback onEnable;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.m,
        AppSpacing.xs,
        AppSpacing.m,
        AppSpacing.xs,
      ),
      child: VmpGlassCard(
        backgroundColor: AppColors.surfaceElevated,
        borderColor: AppColors.brandPinkBorder,
        borderRadius: AppRadii.l,
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: AppSizes.avatarS,
                  height: AppSizes.avatarS,
                  decoration: const BoxDecoration(
                    color: AppColors.brandPinkSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: AppColors.brandPink,
                    size: AppSizes.iconM,
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Don\'t miss $matchFirstName\'s reply',
                        style: AppTypography.titleM,
                      ),
                      Text(
                        'Real replies & Daily Picks only — zero promo spam.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s),
            Row(
              children: [
                Expanded(
                  child: VmpGradientButton(
                    key: const ValueKey('jit_enable_alerts_btn'),
                    label: 'Enable Reply Alerts',
                    height: AppSizes.buttonHeightM,
                    onPressed: onEnable,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                TextButton(
                  key: const ValueKey('jit_not_now_btn'),
                  onPressed: onDismiss,
                  child: Text(
                    'Not now',
                    style: AppTypography.label.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.18, end: 0);
  }
}
