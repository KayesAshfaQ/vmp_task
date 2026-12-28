import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_background_glow.dart';
import '../../chat/providers/chat_provider.dart';
import '../../onboarding/models/interest_item.dart';
import '../../onboarding/providers/onboarding_provider.dart';
import '../data/mock_profiles.dart';
import '../models/user_profile.dart';
import '../providers/meet_provider.dart';
import '../widgets/daily_picks_grid.dart';
import '../widgets/empty_deck_view.dart';
import '../widgets/match_celebration_overlay.dart';
import '../widgets/profile_detail_sheet.dart';
import '../widgets/swipe_action_bar.dart';
import '../widgets/swipe_profile_card.dart';

/// Screen 2: Clean, zero-blocker Tinder-style Meet discovery screen.
///
/// `For you` hosts a swipeable card stack powered by `flutter_card_swiper`,
/// paired with Rewind / Pass / Vibe / Like controls and a celebration match
/// overlay. `Daily Picks` renders a featured hero + balanced 2x2 grid.
class MeetFeedScreen extends StatefulWidget {
  const MeetFeedScreen({super.key});

  @override
  State<MeetFeedScreen> createState() => _MeetFeedScreenState();
}

class _MeetFeedScreenState extends State<MeetFeedScreen> {
  final CardSwiperController _swiperController = CardSwiperController();
  bool _precached = false;
  int _trackedDeckGeneration = -1;
  int _topCardIndex = 0;
  String? _pendingIcebreakerOverride;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    for (final profile in MockProfiles.all) {
      final asset = profile.avatarAsset;
      if (asset != null) {
        precacheImage(AssetImage(asset), context);
      }
    }
  }

  @override
  void dispose() {
    _swiperController.dispose();
    super.dispose();
  }

  Future<void> _confirmAndResetDemo() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.l),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        title: Text('Reset Demo?', style: AppTypography.titleL),
        content: Text(
          'This clears all swipes, matches, messages, and saved interests back to Day 0.',
          style: AppTypography.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: AppTypography.label.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('confirm_reset_demo_btn'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Reset',
              style: AppTypography.label.copyWith(
                color: AppColors.brandPink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final onboarding = context.read<OnboardingProvider>();
    final meet = context.read<MeetProvider>();
    final chat = context.read<ChatProvider>();
    await chat.reset();
    await meet.reset();
    await onboarding.reset();
    if (mounted) {
      context.go('/onboarding');
    }
  }

  void _openChatWithIcebreaker(
    UserProfile profile,
    Set<String> userInterests,
    String icebreakerText, {
    required bool autoSend,
  }) {
    final chat = context.read<ChatProvider>();
    final threadId = chat.openOrCreateThreadForProfile(profile, userInterests);
    if (autoSend) {
      chat.sendMessage(threadId: threadId, text: icebreakerText);
      context.push('/chat/$threadId');
    } else {
      context.push('/chat/$threadId', extra: icebreakerText);
    }
  }

  Future<void> _handlePostSwipe({
    required UserProfile profile,
    required SwipeDecision decision,
    required SwipeRecord record,
    required Set<String> userInterests,
    String? icebreakerOverride,
  }) async {
    if (!mounted) return;
    final meet = context.read<MeetProvider>();
    final chat = context.read<ChatProvider>();
    final sharedIds = meet.sharedInterestsFor(profile, userInterests);
    final starters = meet.starterIcebreakersFor(profile, userInterests);

    if (decision == SwipeDecision.icebreaker) {
      if (icebreakerOverride != null) {
        _openChatWithIcebreaker(
          profile,
          userInterests,
          icebreakerOverride,
          autoSend: true,
        );
      } else {
        // Direct Vibe button / swipe up: pre-fill composer for review/edit.
        _openChatWithIcebreaker(
          profile,
          userInterests,
          starters.first,
          autoSend: false,
        );
      }
      return;
    }

    if (decision == SwipeDecision.like) {
      if (record.wasMatch) {
        chat.openOrCreateThreadForProfile(profile, userInterests);
        final result = await showMatchCelebrationOverlay(
          context: context,
          profile: profile,
          sharedInterestIds: sharedIds,
          starterIcebreakers: starters,
        );
        if (!mounted || result == null) return;
        if (result.action == MatchOverlayAction.sendIcebreaker) {
          _openChatWithIcebreaker(
            profile,
            userInterests,
            result.selectedIcebreaker,
            autoSend: true,
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Liked ${profile.firstName}! We'll let you know when they match.",
            ),
          ),
        );
      }
    }
  }

  void _openDetailsFor(
    UserProfile profile,
    Set<String> userInterests, {
    required bool allowDeckActions,
  }) {
    final meet = context.read<MeetProvider>();
    final sharedIds = meet.sharedInterestsFor(profile, userInterests);
    final starters = meet.starterIcebreakersFor(profile, userInterests);

    showProfileDetailSheet(
      context: context,
      profile: profile,
      sharedInterestIds: sharedIds,
      starterIcebreakers: starters,
      onSendIcebreaker: (starter) {
        if (allowDeckActions) {
          // Keep CardSwiper, MeetProvider, and Rewind state 100% synchronized.
          _pendingIcebreakerOverride = starter;
          _swiperController.swipe(CardSwiperDirection.top);
        } else {
          meet.recordExternalIcebreaker(profile);
          _openChatWithIcebreaker(
            profile,
            userInterests,
            starter,
            autoSend: true,
          );
        }
      },
      onPass: allowDeckActions
          ? () => _swiperController.swipe(CardSwiperDirection.left)
          : null,
      onLike: allowDeckActions
          ? () => _swiperController.swipe(CardSwiperDirection.right)
          : null,
    );
  }

  bool _onSwipe(
    List<UserProfile> queue,
    int previousIndex,
    int? currentIndex,
    CardSwiperDirection direction,
    Set<String> userInterests,
  ) {
    if (previousIndex < 0 || previousIndex >= queue.length) return false;

    final decision = switch (direction) {
      CardSwiperDirection.left => SwipeDecision.pass,
      CardSwiperDirection.right => SwipeDecision.like,
      CardSwiperDirection.top => SwipeDecision.icebreaker,
      _ => null,
    };
    if (decision == null) return false;

    final profile = queue[previousIndex];
    final override = decision == SwipeDecision.icebreaker
        ? _pendingIcebreakerOverride
        : null;
    _pendingIcebreakerOverride = null;

    HapticFeedback.mediumImpact();
    final record = context.read<MeetProvider>().recordSwipe(profile, decision);
    if (mounted) {
      setState(() {
        _topCardIndex = currentIndex ?? queue.length;
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handlePostSwipe(
        profile: profile,
        decision: decision,
        record: record,
        userInterests: userInterests,
        icebreakerOverride: override,
      );
    });
    return true;
  }

  bool _onUndo(
    int? previousIndex,
    int currentIndex,
    CardSwiperDirection direction,
  ) {
    HapticFeedback.selectionClick();
    final undone = context.read<MeetProvider>().rewindLastSwipe();
    if (undone != null && undone.wasMatch) {
      context.read<ChatProvider>().removeUnmessagedMatchThread(
        undone.profileId,
      );
    }
    if (mounted) {
      setState(() {
        _topCardIndex = currentIndex;
      });
    }
    return true;
  }

  Widget _buildForYouDeck({
    required MeetProvider meet,
    required Set<String> userInterests,
  }) {
    if (_trackedDeckGeneration != meet.deckGeneration) {
      _trackedDeckGeneration = meet.deckGeneration;
      _topCardIndex = 0;
    }

    final queue = meet.deckQueue(userInterests);
    final sortedInterestsKey = (userInterests.toList()..sort()).join(',');
    final deckKey = ValueKey(
      'deck_${meet.deckGeneration}_${meet.activeAndVerifiedOnly}_${meet.maxDistanceKm}_$sortedInterestsKey',
    );
    final showEmpty = queue.isEmpty || meet.isDeckExhausted;

    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (queue.isNotEmpty)
                Offstage(
                  offstage: meet.isDeckExhausted,
                  child: CardSwiper(
                    key: deckKey,
                    controller: _swiperController,
                    cardsCount: queue.length,
                    isLoop: false,
                    numberOfCardsDisplayed: math.min(3, queue.length),
                    allowedSwipeDirection: const AllowedSwipeDirection.only(
                      left: true,
                      right: true,
                      up: true,
                      down: false,
                    ),
                    maxAngle: 22,
                    scale: 0.92,
                    backCardOffset: const Offset(0, 26),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.m,
                      AppSpacing.xs,
                      AppSpacing.m,
                      AppSpacing.xs,
                    ),
                    onSwipe: (previousIndex, currentIndex, direction) =>
                        _onSwipe(
                          queue,
                          previousIndex,
                          currentIndex,
                          direction,
                          userInterests,
                        ),
                    onUndo: _onUndo,
                    onEnd: meet.markDeckExhausted,
                    cardBuilder:
                        (
                          context,
                          index,
                          horizontalOffsetPercentage,
                          verticalOffsetPercentage,
                        ) {
                          if (index < 0 || index >= queue.length) {
                            return const SizedBox.shrink();
                          }
                          final profile = queue[index];
                          final sharedIds = meet.sharedInterestsFor(
                            profile,
                            userInterests,
                          );
                          final isTopCard = index == _topCardIndex;
                          final card = SwipeProfileCard(
                            key: ValueKey('profile_${profile.id}'),
                            profile: profile,
                            sharedInterestIds: sharedIds,
                            horizontalOffsetPercent: horizontalOffsetPercentage,
                            verticalOffsetPercent: verticalOffsetPercentage,
                            onOpenDetails: () => _openDetailsFor(
                              profile,
                              userInterests,
                              allowDeckActions: true,
                            ),
                          );
                          // Only expose the visible front card to TalkBack.
                          return isTopCard
                              ? card
                              : ExcludeSemantics(child: card);
                        },
                  ),
                ),
              if (showEmpty)
                Positioned.fill(
                  child: EmptyDeckView(
                    matchedCount: meet.matchedCount,
                    passedCount: meet.passedCount,
                    onPrimaryAction: () {
                      if (meet.passedCount > 0) {
                        meet.reviewPassedProfiles();
                      } else {
                        meet.resetDeck();
                      }
                    },
                    onViewDailyPicks: () => meet.setSelectedSubTab(1),
                    onEditInterests: () => context.push('/edit-interests'),
                  ),
                ),
            ],
          ),
        ),
        SwipeActionBar(
          canRewind: meet.canRewind,
          hasActiveCard: !showEmpty,
          onRewind: _swiperController.undo,
          onPass: () => _swiperController.swipe(CardSwiperDirection.left),
          onIcebreaker: () => _swiperController.swipe(CardSwiperDirection.top),
          onLike: () => _swiperController.swipe(CardSwiperDirection.right),
        ),
      ],
    );
  }

  Widget _buildDailyPicks({
    required MeetProvider meet,
    required Set<String> userInterests,
  }) {
    final picks = meet.dailyPickProfiles(userInterests);
    return DailyPicksGrid(
      profiles: picks,
      sharedInterestsBuilder: (profile) =>
          meet.sharedInterestsFor(profile, userInterests),
      isMatchedBuilder: (profile) => meet.isMatched(profile.id),
      onTapProfile: (profile) => _openDetailsFor(
        profile,
        userInterests,
        allowDeckActions: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final meet = context.watch<MeetProvider>();
    final userInterests = onboarding.selectedInterestIds;

    return Scaffold(
      body: VmpBackgroundGlow(
        intensity: 0.45,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Compact header: Meet + segmented sub-tabs + Reset Demo
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.m,
                  AppSpacing.xs,
                  AppSpacing.xs,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Text('Meet', style: AppTypography.headline),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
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
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('reset_demo_btn'),
                      tooltip: 'Reset Demo',
                      onPressed: _confirmAndResetDemo,
                      icon: const Icon(
                        Icons.restart_alt_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              // Interactive horizontal filter strip with subtle right-edge fade
              SizedBox(
                height: 36,
                child: ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.9, 1.0],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ).createShader(bounds),
                  blendMode: BlendMode.dstIn,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.m,
                    ),
                    children: [
                      _FilterChipButton(
                        icon: Icons.bolt_rounded,
                        label: meet.activeAndVerifiedOnly
                            ? 'Active · Verified'
                            : 'All nearby',
                        isActive: meet.activeAndVerifiedOnly,
                        isToggle: true,
                        activeColor: AppColors.statusOnline,
                        onTap: meet.toggleActiveAndVerifiedOnly,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _FilterChipButton(
                        key: const ValueKey('distance_filter_chip'),
                        icon: Icons.location_on_rounded,
                        label: '≤${meet.maxDistanceKm} km',
                        isActive: true,
                        activeColor: AppColors.statusVerified,
                        onTap: meet.cycleMaxDistanceKm,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _FilterChipButton(
                        icon: Icons.tune_rounded,
                        label: userInterests.isEmpty
                            ? 'Add interests'
                            : 'Edit (${userInterests.length})',
                        isActive: false,
                        activeColor: AppColors.brandPink,
                        onTap: () => context.push('/edit-interests'),
                      ),
                      for (final id in userInterests) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Semantics(
                          button: true,
                          label: 'Edit ${InterestCatalog.labelFor(id)} interest',
                          child: InkWell(
                            onTap: () => context.push('/edit-interests'),
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.brandPinkSoft,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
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
                          ),
                        ),
                      ],
                      const SizedBox(width: AppSpacing.l),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Expanded(
                child: IndexedStack(
                  index: meet.selectedSubTab,
                  children: [
                    _buildForYouDeck(
                      meet: meet,
                      userInterests: userInterests,
                    ),
                    _buildDailyPicks(
                      meet: meet,
                      userInterests: userInterests,
                    ),
                  ],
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
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s,
              vertical: AppSpacing.xxs + 2,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.textPrimary.withValues(alpha: 0.16)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: isSelected
                    ? AppColors.borderStrong
                    : AppColors.borderSubtle,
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
    this.isToggle = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;
  final bool isToggle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: isToggle ? isActive : null,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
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
        ),
      ),
    );
  }
}
