import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_background_glow.dart';
import '../../chat/providers/chat_provider.dart';
import '../../onboarding/models/interest_item.dart';
import '../../onboarding/providers/onboarding_provider.dart';
import '../providers/meet_provider.dart';
import '../widgets/daily_picks_footer_card.dart';
import '../widgets/match_profile_card.dart';

/// Screen 2: Clean, zero-blocker personalized Meet feed.
///
/// Drops straight into active, nearby, verified matches sorted by shared
/// interests — zero VIP paywall, zero `Stay safe` modal, zero 40s tour.
class MeetFeedScreen extends StatelessWidget {
  const MeetFeedScreen({super.key});

  Future<void> _resetDemo(BuildContext context) async {
    final onboarding = context.read<OnboardingProvider>();
    final meet = context.read<MeetProvider>();
    final chat = context.read<ChatProvider>();
    await chat.reset();
    meet.reset();
    await onboarding.reset();
    if (context.mounted) {
      context.go('/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final meet = context.watch<MeetProvider>();
    final chat = context.read<ChatProvider>();

    final userInterests = onboarding.selectedInterestIds;
    final profiles = meet.rankedProfiles(userInterests);

    return Scaffold(
      body: VmpBackgroundGlow(
        intensity: 0.45,
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.m,
                    AppSpacing.s,
                    AppSpacing.xs,
                    AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Meet', style: AppTypography.headline),
                          const Spacer(),
                          IconButton(
                            key: const ValueKey('reset_demo_btn'),
                            tooltip: 'Reset Demo',
                            onPressed: () => _resetDemo(context),
                            icon: const Icon(
                              Icons.restart_alt_rounded,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          _SubTabPill(
                            label: 'For you',
                            isSelected: meet.selectedSubTab == 0,
                            onTap: () => meet.setSelectedSubTab(0),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          _SubTabPill(
                            label: 'Daily Picks',
                            isSelected: meet.selectedSubTab == 1,
                            onTap: () => meet.setSelectedSubTab(1),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.m,
                    ),
                    children: [
                      _FilterChipButton(
                        icon: Icons.bolt_rounded,
                        label: 'Active · ≤${meet.maxDistanceKm} km · Verified',
                        isActive: meet.activeAndVerifiedOnly,
                        activeColor: AppColors.statusOnline,
                        onTap: meet.toggleActiveAndVerifiedOnly,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _FilterChipButton(
                        icon: Icons.tune_rounded,
                        label: userInterests.isEmpty
                            ? 'Add interests'
                            : 'Edit (${userInterests.length})',
                        isActive: false,
                        activeColor: AppColors.brandPink,
                        onTap: () => context.go('/onboarding'),
                      ),
                      for (final id in userInterests) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.brandPinkSoft,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            border: Border.all(
                              color: AppColors.brandPinkBorder,
                            ),
                          ),
                          child: Text(
                            InterestCatalog.labelFor(id),
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.m),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
                sliver: SliverList.separated(
                  itemCount: profiles.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.m),
                  itemBuilder: (context, index) {
                    final profile = profiles[index];
                    final sharedIds = meet.sharedInterestsFor(
                      profile,
                      userInterests,
                    );
                    final icebreaker = meet.primaryIcebreakerFor(
                      profile,
                      userInterests,
                    );

                    return MatchProfileCard(
                          key: ValueKey('profile_${profile.id}'),
                          profile: profile,
                          sharedInterestIds: sharedIds,
                          icebreakerText: icebreaker,
                          onOpenChat: () {
                            final threadId = chat.openOrCreateThreadForProfile(
                              profile,
                              userInterests,
                            );
                            context.push('/chat/$threadId');
                          },
                          onSendIcebreaker: () {
                            final threadId = chat.openOrCreateThreadForProfile(
                              profile,
                              userInterests,
                            );
                            chat.sendMessage(
                              threadId: threadId,
                              text: icebreaker,
                            );
                            context.push('/chat/$threadId');
                          },
                        )
                        .animate()
                        .fadeIn(
                          delay: Duration(milliseconds: 50 * index),
                          duration: 280.ms,
                        )
                        .slideY(begin: 0.06, end: 0);
                  },
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.m,
                    AppSpacing.l,
                    AppSpacing.m,
                    AppSpacing.xl,
                  ),
                  child: DailyPicksFooterCard(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubTabPill extends StatelessWidget {
  const _SubTabPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s + 2,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.textPrimary.withValues(alpha: 0.16)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: isSelected ? AppColors.borderStrong : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: isSelected
                ? AppColors.textPrimary
                : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
        decoration: BoxDecoration(
          color: isActive
              ? activeColor.withValues(alpha: 0.16)
              : AppColors.surfaceGlass,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: isActive
                ? activeColor.withValues(alpha: 0.55)
                : AppColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: AppSizes.iconXs + 1,
              color: isActive ? activeColor : AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xxs + 1),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: isActive ? activeColor : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
