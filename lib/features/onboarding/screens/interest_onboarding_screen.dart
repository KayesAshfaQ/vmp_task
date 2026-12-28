import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_background_glow.dart';
import '../../../core/widgets/vmp_gradient_button.dart';
import '../../meet/providers/meet_provider.dart';
import '../models/interest_item.dart';
import '../providers/onboarding_provider.dart';

/// Screen 1: Lightweight, skippable `What are you into?` step matching VMP's
/// real onboarding visual language (dark glow + 5-segment progress + pink accent).
class InterestOnboardingScreen extends StatelessWidget {
  const InterestOnboardingScreen({super.key});

  static const int _totalSteps = 5;
  static const int _activeStepIndex = 3; // Segment 4 of 5 (after "Looking for")

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final meet = context.watch<MeetProvider>();
    final selectedIds = onboarding.selectedInterestIds;
    final matchingCount = meet.countMatchingActiveProfiles(selectedIds);
    final remaining = OnboardingProvider.minRequiredInterests - selectedIds.length;

    final String ctaLabel = onboarding.hasMinimumInterests
        ? 'See $matchingCount Active People Nearby'
        : 'Pick $remaining more interest${remaining == 1 ? '' : 's'}';

    return Scaffold(
      body: VmpBackgroundGlow(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.s),
                const _OnboardingProgressBar(
                  totalSteps: _totalSteps,
                  filledSteps: _activeStepIndex + 1,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text.rich(
                  TextSpan(
                    style: AppTypography.display,
                    children: const [
                      TextSpan(text: 'What are you '),
                      TextSpan(
                        text: 'into?',
                        style: TextStyle(color: AppColors.brandPink),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.12, end: 0),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Pick at least 3 so we can match you with active, verified people nearby who share your vibe.',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ).animate().fadeIn(delay: 80.ms, duration: 320.ms),
                const SizedBox(height: AppSpacing.s),
                _SelectionCounterPill(
                  selectedCount: onboarding.selectedCount,
                  matchingCount: matchingCount,
                ),
                const SizedBox(height: AppSpacing.l),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Wrap(
                      spacing: AppSpacing.s,
                      runSpacing: AppSpacing.s,
                      children: [
                        for (int i = 0; i < InterestCatalog.items.length; i++)
                          _InterestChip(
                                key: ValueKey(InterestCatalog.items[i].id),
                                item: InterestCatalog.items[i],
                                isSelected: onboarding.isSelected(
                                  InterestCatalog.items[i].id,
                                ),
                                onTap: () => onboarding.toggleInterest(
                                  InterestCatalog.items[i].id,
                                ),
                              )
                              .animate()
                              .fadeIn(
                                delay: Duration(milliseconds: 100 + i * 35),
                                duration: 260.ms,
                              )
                              .scale(
                                begin: const Offset(0.94, 0.94),
                                end: const Offset(1, 1),
                              ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.m),
                VmpGradientButton(
                  key: const ValueKey('onboarding_continue_btn'),
                  label: ctaLabel,
                  trailingIcon: onboarding.hasMinimumInterests
                      ? Icons.arrow_forward_rounded
                      : null,
                  onPressed: onboarding.hasMinimumInterests
                      ? () async {
                          await onboarding.completeOnboarding();
                          if (context.mounted) context.go('/meet');
                        }
                      : null,
                ),
                const SizedBox(height: AppSpacing.xs),
                Center(
                  child: TextButton(
                    key: const ValueKey('onboarding_skip_btn'),
                    onPressed: () async {
                      await onboarding.skipOnboarding();
                      if (context.mounted) context.go('/meet');
                    },
                    child: Text(
                      'Skip for now',
                      style: AppTypography.label.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingProgressBar extends StatelessWidget {
  const _OnboardingProgressBar({
    required this.totalSteps,
    required this.filledSteps,
  });

  final int totalSteps;
  final int filledSteps;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < totalSteps; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              height: AppSizes.progressBarHeight,
              decoration: BoxDecoration(
                color: i < filledSteps
                    ? AppColors.brandPink
                    : AppColors.borderStrong,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
          ),
          if (i < totalSteps - 1) const SizedBox(width: AppSpacing.xs),
        ],
      ],
    );
  }
}

class _SelectionCounterPill extends StatelessWidget {
  const _SelectionCounterPill({
    required this.selectedCount,
    required this.matchingCount,
  });

  final int selectedCount;
  final int matchingCount;

  @override
  Widget build(BuildContext context) {
    final bool ready = selectedCount >= OnboardingProvider.minRequiredInterests;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: ready ? AppColors.statusOnlineSoft : AppColors.surfaceGlass,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: ready
              ? AppColors.statusOnline.withValues(alpha: 0.45)
              : AppColors.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSizes.dotS,
            height: AppSizes.dotS,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ready ? AppColors.statusOnline : AppColors.brandPink,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              ready
                  ? '$matchingCount active nearby match your vibe'
                  : '$selectedCount / ${OnboardingProvider.minRequiredInterests} selected',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: ready ? AppColors.statusOnline : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InterestChip extends StatelessWidget {
  const _InterestChip({
    required this.item,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final InterestItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.s,
        ),
        decoration: BoxDecoration(
          gradient: isSelected ? AppColors.brandGradient : null,
          color: isSelected ? null : AppColors.surfaceGlass,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : AppColors.borderSubtle,
            width: AppSizes.borderThin,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x38FF3B6B),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              item.icon,
              size: AppSizes.iconS + 2,
              color: isSelected
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              item.label,
              style: AppTypography.label.copyWith(
                color: isSelected
                    ? AppColors.textPrimary
                    : AppColors.textPrimary.withValues(alpha: 0.9),
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
