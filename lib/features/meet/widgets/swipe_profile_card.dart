import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_avatar.dart';
import '../../../core/widgets/vmp_badges.dart';
import '../../onboarding/models/interest_item.dart';
import '../models/user_profile.dart';

/// Full-bleed Tinder-style portrait card with dynamic LIKE / NOPE / VIBE
/// stamps driven by `flutter_card_swiper`'s drag percentages.
class SwipeProfileCard extends StatelessWidget {
  const SwipeProfileCard({
    required this.profile,
    required this.sharedInterestIds,
    required this.horizontalOffsetPercent,
    required this.verticalOffsetPercent,
    required this.onOpenDetails,
    super.key,
  });

  final UserProfile profile;
  final List<String> sharedInterestIds;
  final int horizontalOffsetPercent;
  final int verticalOffsetPercent;
  final VoidCallback onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final sharedSet = sharedInterestIds.toSet();
    final orderedInterests = <String>[
      ...profile.interests.where(sharedSet.contains),
      ...profile.interests.where((id) => !sharedSet.contains(id)),
    ];
    final visibleInterests = orderedInterests.take(4).toList(growable: false);
    final overflowCount = orderedInterests.length - visibleInterests.length;

    final absX = horizontalOffsetPercent.abs();
    final absY = verticalOffsetPercent.abs();
    final showLike = horizontalOffsetPercent > 0 && absX >= absY;
    final showNope = horizontalOffsetPercent < 0 && absX >= absY;
    final showVibe = verticalOffsetPercent < 0 && absY > absX;

    final likeOpacity = showLike
        ? (horizontalOffsetPercent / 100.0).clamp(0.0, 1.0)
        : 0.0;
    final nopeOpacity = showNope
        ? (-horizontalOffsetPercent / 100.0).clamp(0.0, 1.0)
        : 0.0;
    final vibeOpacity = showVibe
        ? (-verticalOffsetPercent / 100.0).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.l),
        border: Border.all(
          color: likeOpacity > 0.15
              ? AppColors.swipeLike.withValues(alpha: 0.7)
              : (nopeOpacity > 0.15
                    ? AppColors.swipePass.withValues(alpha: 0.7)
                    : (vibeOpacity > 0.15
                          ? AppColors.brandPink.withValues(alpha: 0.8)
                          : AppColors.borderSubtle)),
          width: (likeOpacity > 0.15 || nopeOpacity > 0.15 || vibeOpacity > 0.15)
              ? AppSizes.borderSelected
              : AppSizes.borderThin,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (profile.avatarAsset != null)
            Image.asset(
              profile.avatarAsset!,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (context, error, stackTrace) =>
                  _StylizedPortraitArtwork(profile: profile),
            )
          else
            _StylizedPortraitArtwork(profile: profile),
          const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.cardTopScrim),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.cardScrim),
          ),
          // Status & verification badges
          Positioned(
            top: AppSpacing.m,
            left: AppSpacing.m,
            right: AppSpacing.m,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: VmpStatusPill(
                    label: profile.lastActiveLabel,
                    dotColor: profile.isActiveNow
                        ? AppColors.statusOnline
                        : AppColors.warningAmber,
                  ),
                ),
                if (profile.isFaceVerified) ...[
                  const SizedBox(width: AppSpacing.xs),
                  const Flexible(child: VmpVerifiedBadge()),
                ],
              ],
            ),
          ),
          // Directional swipe stamps
          if (likeOpacity > 0.04)
            Positioned(
              top: AppSpacing.xxl + AppSpacing.m,
              left: AppSpacing.l,
              child: Opacity(
                opacity: likeOpacity,
                child: Transform.rotate(
                  angle: -0.22,
                  child: const _SwipeStamp(
                    label: 'LIKE',
                    color: AppColors.swipeLike,
                  ),
                ),
              ),
            ),
          if (nopeOpacity > 0.04)
            Positioned(
              top: AppSpacing.xxl + AppSpacing.m,
              right: AppSpacing.l,
              child: Opacity(
                opacity: nopeOpacity,
                child: Transform.rotate(
                  angle: 0.22,
                  child: const _SwipeStamp(
                    label: 'NOPE',
                    color: AppColors.swipePass,
                  ),
                ),
              ),
            ),
          if (vibeOpacity > 0.04)
            Positioned(
              bottom: 196,
              left: 0,
              right: 0,
              child: Center(
                child: Opacity(
                  opacity: vibeOpacity,
                  child: const _SwipeStamp(
                    label: 'VIBE',
                    color: AppColors.brandPink,
                    icon: Icons.auto_awesome_rounded,
                  ),
                ),
              ),
            ),
          // Bottom info block (tappable to expand full profile sheet)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onOpenDetails,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.m,
                  AppSpacing.l,
                  AppSpacing.xs,
                  AppSpacing.m,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.headline.copyWith(
                              fontSize: 25,
                            ),
                          ),
                        ),
                        Text(
                          ', ${profile.age}',
                          style: AppTypography.headline.copyWith(
                            fontSize: 25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        _InfoIconButton(
                          key: ValueKey('info_${profile.id}'),
                          firstName: profile.firstName,
                          onTap: onOpenDetails,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: AppSizes.iconXs,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: AppSpacing.xxs),
                              Flexible(
                                child: Text(
                                  '${profile.area} · ${profile.distanceKm} km away',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textPrimary.withValues(
                                      alpha: 0.85,
                                    ),
                                  ),
                                ),
                              ),
                              if (sharedInterestIds.isNotEmpty) ...[
                                const SizedBox(width: AppSpacing.xs),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: AppColors.brandGradient,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: Text(
                                    '${sharedInterestIds.length} shared',
                                    style: AppTypography.caption.copyWith(
                                      fontSize: 11,
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            profile.bio,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final interestId in visibleInterests)
                                VmpInterestPill(
                                  label: InterestCatalog.labelFor(interestId),
                                  isShared: sharedSet.contains(interestId),
                                ),
                              if (overflowCount > 0)
                                VmpInterestPill(
                                  label: '+$overflowCount',
                                  isShared: false,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeStamp extends StatelessWidget {
  const _SwipeStamp({
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.m,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(AppRadii.s),
        border: Border.all(color: color, width: 3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: AppSizes.iconL),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Text(
            label,
            style: AppTypography.headline.copyWith(
              color: color,
              letterSpacing: 2.2,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoIconButton extends StatelessWidget {
  const _InfoIconButton({
    required this.firstName,
    required this.onTap,
    super.key,
  });

  final String firstName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: "View $firstName's profile",
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.surfaceGlassStrong,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  size: AppSizes.iconS + 2,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StylizedPortraitArtwork extends StatelessWidget {
  const _StylizedPortraitArtwork({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 1.0,
          colors: profile.accentColors,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 84,
            child: Container(
              width: 196,
              height: 196,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Positioned(
            top: 112,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.24),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                initialsFromName(profile.name),
                style: AppTypography.display.copyWith(
                  fontSize: 48,
                  color: AppColors.textPrimary.withValues(alpha: 0.94),
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
