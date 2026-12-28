import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Shared online / last-active pill badge used on swipe cards & profile sheets.
class VmpStatusPill extends StatelessWidget {
  const VmpStatusPill({
    required this.label,
    required this.dotColor,
    super.key,
  });

  final String label;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s - 2,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSizes.dotS,
            height: AppSizes.dotS,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.xs - 2),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared Face Verified pill badge used on swipe cards & profile sheets.
class VmpVerifiedBadge extends StatelessWidget {
  const VmpVerifiedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s - 2,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: AppColors.statusVerified.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_rounded,
            size: AppSizes.iconXs,
            color: AppColors.statusVerified,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(
              'Face Verified',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: AppColors.statusVerified,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared interest tag pill highlighting shared interests in VMP pink.
class VmpInterestPill extends StatelessWidget {
  const VmpInterestPill({
    required this.label,
    required this.isShared,
    this.useSurfaceBackground = false,
    super.key,
  });

  final String label;
  final bool isShared;
  final bool useSurfaceBackground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s - 2,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: isShared
            ? AppColors.brandPinkSoft
            : (useSurfaceBackground
                  ? AppColors.surfaceGlass
                  : AppColors.background.withValues(alpha: 0.48)),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: isShared
              ? AppColors.brandPinkBorder
              : (useSurfaceBackground
                    ? AppColors.borderSubtle
                    : AppColors.borderStrong),
        ),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: isShared ? AppColors.textPrimary : AppColors.textSecondary,
          fontWeight: isShared ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}
