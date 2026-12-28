import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_avatar.dart';
import '../../../core/widgets/vmp_background_glow.dart';
import '../../../core/widgets/vmp_glass_card.dart';
import '../../../core/widgets/vmp_gradient_button.dart';
import '../../meet/models/user_profile.dart';
import '../../meet/providers/meet_provider.dart';
import '../models/interest_item.dart';
import '../providers/onboarding_provider.dart';

/// Screen 1: Lightweight, skippable `What are you into?` step matching VMP's
/// real onboarding visual language (dark glow + 5-segment progress + pink accent).
///
/// Also supports [isEditMode] when pushed from Meet via `/edit-interests` so
/// hardware Back returns cleanly to Meet instead of closing the app.
class InterestOnboardingScreen extends StatelessWidget {
  const InterestOnboardingScreen({this.isEditMode = false, super.key});

  final bool isEditMode;

  static const int _totalSteps = 5;
  static const int _activeStepIndex = 3; // Segment 4 of 5 (after "Looking for")

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final meet = context.read<MeetProvider>();
    final selectedIds = onboarding.selectedInterestIds;
    final totalActive = meet.countActiveNearby();
    final matchingCount = meet.countMatchingActiveProfiles(selectedIds);
    final previewProfiles = meet.matchingActivePreview(selectedIds, limit: 4);
    final remaining =
        OnboardingProvider.minRequiredInterests - selectedIds.length;

    final String ctaLabel;
    if (isEditMode) {
      ctaLabel = onboarding.hasMinimumInterests
          ? 'Save & Update Feed'
          : 'Pick $remaining more interest${remaining == 1 ? '' : 's'}';
    } else {
      ctaLabel = onboarding.hasMinimumInterests
          ? 'See $totalActive Active People Nearby'
          : 'Pick $remaining more interest${remaining == 1 ? '' : 's'}';
    }

    return Scaffold(
      body: VmpBackgroundGlow(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.s),
                if (isEditMode)
                  Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Back to Meet',
                        child: IconButton(
                          onPressed: () => context.pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          tooltip: 'Back',
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(
                        'Edit your vibe',
                        style: AppTypography.titleM.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  )
                else
                  const _OnboardingProgressBar(
                    totalSteps: _totalSteps,
                    filledSteps: _activeStepIndex + 1,
                  ),
                SizedBox(height: isEditMode ? AppSpacing.m : AppSpacing.xl),
                Text.rich(
                  TextSpan(
                    style: AppTypography.display,
                    children: [
                      TextSpan(
                        text: isEditMode ? 'Update your ' : 'What are you ',
                      ),
                      TextSpan(
                        text: isEditMode ? 'interests' : 'into?',
                        style: const TextStyle(color: AppColors.brandPink),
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
                  totalActive: totalActive,
                ),
                const SizedBox(height: AppSpacing.m),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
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
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      onboarding.toggleInterest(
                                        InterestCatalog.items[i].id,
                                      );
                                    },
                                  )
                                  .animate()
                                  .fadeIn(
                                    delay: Duration(milliseconds: 80 + i * 28),
                                    duration: 240.ms,
                                  )
                                  .scale(
                                    begin: const Offset(0.95, 0.95),
                                    end: const Offset(1, 1),
                                  ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.l),
                        _LiveMatchPreviewCard(
                          profiles: previewProfiles,
                          selectedIds: selectedIds,
                          matchingCount: matchingCount,
                          totalActive: totalActive,
                        ).animate().fadeIn(delay: 180.ms, duration: 280.ms),
                        const SizedBox(height: AppSpacing.m),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s),
                VmpGradientButton(
                  key: const ValueKey('onboarding_continue_btn'),
                  label: ctaLabel,
                  trailingIcon: onboarding.hasMinimumInterests
                      ? (isEditMode
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded)
                      : null,
                  onPressed: onboarding.hasMinimumInterests
                      ? () async {
                          await onboarding.completeOnboarding();
                          if (!context.mounted) return;
                          if (isEditMode) {
                            context.pop();
                          } else {
                            context.go('/meet');
                          }
                        }
                      : null,
                ),
                if (!isEditMode) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Center(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      opacity: onboarding.hasMinimumInterests ? 0.45 : 1.0,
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
                  ),
                ] else
                  const SizedBox(height: AppSpacing.m),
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
    required this.totalActive,
  });

  final int selectedCount;
  final int matchingCount;
  final int totalActive;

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
                  ? '$matchingCount of $totalActive active nearby match your vibe'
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

class _LiveMatchPreviewCard extends StatelessWidget {
  const _LiveMatchPreviewCard({
    required this.profiles,
    required this.selectedIds,
    required this.matchingCount,
    required this.totalActive,
  });

  final List<UserProfile> profiles;
  final Set<String> selectedIds;
  final int matchingCount;
  final int totalActive;

  @override
  Widget build(BuildContext context) {
    final bool hasSelection = selectedIds.isNotEmpty;
    final topNames = profiles
        .take(2)
        .map((p) => p.firstName)
        .join(' & ');
    final summary = hasSelection
        ? '$topNames and others are online right now with shared topics.'
        : '$totalActive verified people within 20 km are active right now.';

    return VmpGlassCard(
      backgroundColor: AppColors.surface,
      borderColor: hasSelection
          ? AppColors.brandPinkBorder.withValues(alpha: 0.55)
          : AppColors.borderSubtle,
      borderRadius: AppRadii.l,
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bolt_rounded,
                size: AppSizes.iconS,
                color: AppColors.statusOnline,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(
                child: Text(
                  'LIVE NEARBY PREVIEW',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.statusOnline,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$matchingCount/$totalActive match',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          Row(
            children: [
              SizedBox(
                height: 44,
                width: profiles.isEmpty
                    ? 44
                    : 44 + (profiles.length - 1) * 28.0,
                child: Stack(
                  children: [
                    for (int i = 0; i < profiles.length; i++)
                      Positioned(
                        left: i * 28.0,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.surface,
                              width: 2,
                            ),
                          ),
                          child: VmpAvatar(
                            name: profiles[i].name,
                            avatarAsset: profiles[i].avatarAsset,
                            accentColors: profiles[i].accentColors,
                            size: 40,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  summary,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textPrimary.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
          if (selectedIds.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s),
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: AppSizes.iconXs,
                  color: AppColors.brandPink,
                ),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(
                    '1-tap icebreakers ready for ${selectedIds.take(3).map(InterestCatalog.labelFor).join(', ')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.brandPink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InterestChip extends StatefulWidget {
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
  State<_InterestChip> createState() => _InterestChipState();
}

class _InterestChipState extends State<_InterestChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;
    return Semantics(
      button: true,
      selected: isSelected,
      label: widget.item.label,
      child: ExcludeSemantics(
        child: AnimatedScale(
          duration: const Duration(milliseconds: 110),
          scale: _pressed ? 0.94 : 1.0,
          child: GestureDetector(
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: widget.onTap,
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
                    widget.item.icon,
                    size: AppSizes.iconS + 2,
                    color: isSelected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    widget.item.label,
                    style: AppTypography.label.copyWith(
                      color: isSelected
                          ? AppColors.textPrimary
                          : AppColors.textPrimary.withValues(alpha: 0.9),
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
