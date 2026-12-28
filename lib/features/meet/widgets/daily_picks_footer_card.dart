import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_glass_card.dart';

/// D1/D7 return hook planted at the bottom of the Meet feed.
class DailyPicksFooterCard extends StatelessWidget {
  const DailyPicksFooterCard({super.key});

  @override
  Widget build(BuildContext context) {
    return VmpGlassCard(
      backgroundColor: AppColors.accentPurpleSoft,
      borderColor: AppColors.accentPurple.withValues(alpha: 0.45),
      borderRadius: AppRadii.l,
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Row(
        children: [
          Container(
            width: AppSizes.avatarS + 6,
            height: AppSizes.avatarS + 6,
            decoration: BoxDecoration(
              color: AppColors.accentPurple.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppRadii.s),
            ),
            child: const Icon(
              Icons.schedule_rounded,
              color: AppColors.textPrimary,
              size: AppSizes.iconM + 2,
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily 5 Vibe Picks',
                  style: AppTypography.titleM,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Your next 5 active, interest-matched people nearby refresh tomorrow at 8:00 PM.',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
