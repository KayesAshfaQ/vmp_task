import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_gradient_button.dart';
import 'daily_picks_footer_card.dart';

/// Deck-exhausted view anchoring VMP's D1/D7 return hook (`Daily 5 Vibe Picks`)
/// with quick recovery actions to review passed profiles or reset discovery.
class EmptyDeckView extends StatelessWidget {
  const EmptyDeckView({
    required this.matchedCount,
    required this.passedCount,
    required this.onPrimaryAction,
    required this.onViewDailyPicks,
    required this.onEditInterests,
    super.key,
  });

  final int matchedCount;
  final int passedCount;
  final VoidCallback onPrimaryAction;
  final VoidCallback onViewDailyPicks;
  final VoidCallback onEditInterests;

  @override
  Widget build(BuildContext context) {
    final primaryLabel = passedCount > 0
        ? 'Review Passed Profiles ($passedCount)'
        : 'Reset Discovery Deck';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.l,
        AppSpacing.m,
        AppSpacing.l,
        AppSpacing.m,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: AppSpacing.s),
          const _RadarEmblem(),
          const SizedBox(height: AppSpacing.m),
          Text(
            "You've seen everyone nearby",
            style: AppTypography.headline,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s,
              vertical: AppSpacing.xxs + 2,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceGlass,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Text(
              '$matchedCount matched · $passedCount passed',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.l),
          const DailyPicksFooterCard(),
          const SizedBox(height: AppSpacing.l),
          VmpGradientButton(
            key: const ValueKey('empty_deck_primary_btn'),
            label: primaryLabel,
            trailingIcon: Icons.replay_rounded,
            onPressed: onPrimaryAction,
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 2,
            children: [
              TextButton(
                onPressed: onViewDailyPicks,
                child: Text(
                  'View Daily Picks',
                  style: AppTypography.label.copyWith(
                    color: AppColors.brandPink,
                  ),
                ),
              ),
              Text('·', style: AppTypography.caption),
              TextButton(
                onPressed: onEditInterests,
                child: Text(
                  'Edit Interests',
                  style: AppTypography.label.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RadarEmblem extends StatelessWidget {
  const _RadarEmblem();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.brandPinkSoft.withValues(alpha: 0.45),
        border: Border.all(color: AppColors.brandPinkBorder.withValues(alpha: 0.3)),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 66,
        height: 66,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.brandGradient,
          boxShadow: [
            BoxShadow(
              color: Color(0x44FF3B6B),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(
          Icons.favorite_rounded,
          color: AppColors.textPrimary,
          size: 30,
        ),
      ),
    );
  }
}
