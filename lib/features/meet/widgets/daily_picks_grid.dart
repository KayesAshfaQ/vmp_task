import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_avatar.dart';
import '../models/user_profile.dart';
import 'daily_picks_footer_card.dart';

/// Balanced `Daily Picks` layout: Pick #1 as a full-width featured hero card,
/// followed by the remaining 4 picks in a clean 2x2 grid (no dangling tile).
class DailyPicksGrid extends StatelessWidget {
  const DailyPicksGrid({
    required this.profiles,
    required this.sharedInterestsBuilder,
    required this.isMatchedBuilder,
    required this.onTapProfile,
    super.key,
  });

  final List<UserProfile> profiles;
  final List<String> Function(UserProfile profile) sharedInterestsBuilder;
  final bool Function(UserProfile profile) isMatchedBuilder;
  final ValueChanged<UserProfile> onTapProfile;

  @override
  Widget build(BuildContext context) {
    final featured = profiles.isNotEmpty ? profiles.first : null;
    final gridProfiles = profiles.length > 1
        ? profiles.sublist(1)
        : const <UserProfile>[];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.m,
              AppSpacing.xs,
              AppSpacing.m,
              AppSpacing.s,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: AppSizes.iconS,
                  color: AppColors.brandPink,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Top ${profiles.length} active people matched to your vibe today',
                    style: AppTypography.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (featured != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.m,
                0,
                AppSpacing.m,
                AppSpacing.s,
              ),
              child: _FeaturedPickCard(
                key: ValueKey('daily_pick_${featured.id}'),
                profile: featured,
                sharedCount: sharedInterestsBuilder(featured).length,
                isMatched: isMatchedBuilder(featured),
                onTap: () => onTapProfile(featured),
              ),
            ),
          ),
        if (gridProfiles.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.s,
                mainAxisSpacing: AppSpacing.s,
                childAspectRatio: 0.74,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final profile = gridProfiles[index];
                  final shared = sharedInterestsBuilder(profile);
                  final matched = isMatchedBuilder(profile);
                  return _DailyPickTile(
                    key: ValueKey('daily_pick_${profile.id}'),
                    profile: profile,
                    sharedCount: shared.length,
                    isMatched: matched,
                    onTap: () => onTapProfile(profile),
                  );
                },
                childCount: gridProfiles.length,
              ),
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
    );
  }
}

class _FeaturedPickCard extends StatelessWidget {
  const _FeaturedPickCard({
    required this.profile,
    required this.sharedCount,
    required this.isMatched,
    required this.onTap,
    super.key,
  });

  final UserProfile profile;
  final int sharedCount;
  final bool isMatched;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Top Vibe Pick: ${profile.name}, ${profile.age}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 230,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.l),
            border: Border.all(
              color: isMatched
                  ? AppColors.brandPinkBorder
                  : AppColors.brandPinkBorder.withValues(alpha: 0.55),
              width: AppSizes.borderSelected,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (profile.avatarAsset != null)
                Image.asset(
                  profile.avatarAsset!,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.35),
                  errorBuilder: (context, error, stackTrace) => _TileFallback(
                    colors: profile.accentColors,
                    initials: initialsFromName(profile.name),
                  ),
                )
              else
                _TileFallback(
                  colors: profile.accentColors,
                  initials: initialsFromName(profile.name),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.cardTopScrim),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.cardScrim),
              ),
              Positioned(
                top: AppSpacing.s,
                left: AppSpacing.s,
                right: AppSpacing.s,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s,
                        vertical: AppSpacing.xxs + 1,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.brandGradient,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: AppSizes.iconXs - 1,
                            color: AppColors.textPrimary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Top Vibe Pick Today',
                            style: AppTypography.caption.copyWith(
                              fontSize: 10,
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (isMatched)
                      _PickBadge(label: 'Matched', filled: true)
                    else if (sharedCount > 0)
                      _PickBadge(label: '$sharedCount shared', filled: false),
                  ],
                ),
              ),
              Positioned(
                left: AppSpacing.m,
                right: AppSpacing.m,
                bottom: AppSpacing.m,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleL,
                          ),
                        ),
                        Text(
                          ', ${profile.age}',
                          style: AppTypography.titleL.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (profile.isFaceVerified) ...[
                          const SizedBox(width: AppSpacing.xxs),
                          const Icon(
                            Icons.verified_rounded,
                            size: AppSizes.iconS,
                            color: AppColors.statusVerified,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${profile.area} · ${profile.distanceKm} km · ${profile.lastActiveLabel}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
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

class _DailyPickTile extends StatelessWidget {
  const _DailyPickTile({
    required this.profile,
    required this.sharedCount,
    required this.isMatched,
    required this.onTap,
    super.key,
  });

  final UserProfile profile;
  final int sharedCount;
  final bool isMatched;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${profile.firstName}, ${profile.age}, ${profile.area}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.m),
            border: Border.all(
              color: isMatched
                  ? AppColors.brandPinkBorder
                  : AppColors.borderSubtle,
            ),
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
                  errorBuilder: (context, error, stackTrace) => _TileFallback(
                    colors: profile.accentColors,
                    initials: initialsFromName(profile.name),
                  ),
                )
              else
                _TileFallback(
                  colors: profile.accentColors,
                  initials: initialsFromName(profile.name),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.cardTopScrim),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.cardScrim),
              ),
              Positioned(
                top: AppSpacing.xs,
                left: AppSpacing.xs,
                right: AppSpacing.xs,
                child: Row(
                  children: [
                    Container(
                      width: AppSizes.dotS + 2,
                      height: AppSizes.dotS + 2,
                      decoration: BoxDecoration(
                        color: profile.isActiveNow
                            ? AppColors.statusOnline
                            : AppColors.warningAmber,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.background,
                          width: 1.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (isMatched)
                      const _PickBadge(label: 'Matched', filled: true)
                    else if (sharedCount > 0)
                      _PickBadge(label: '$sharedCount shared', filled: false),
                  ],
                ),
              ),
              Positioned(
                left: AppSpacing.s,
                right: AppSpacing.s,
                bottom: AppSpacing.s,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            profile.firstName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleM,
                          ),
                        ),
                        Text(
                          ', ${profile.age}',
                          style: AppTypography.titleM.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (profile.isFaceVerified) ...[
                          const SizedBox(width: AppSpacing.xxs),
                          const Icon(
                            Icons.verified_rounded,
                            size: AppSizes.iconXs,
                            color: AppColors.statusVerified,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${profile.area} · ${profile.distanceKm} km',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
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

class _PickBadge extends StatelessWidget {
  const _PickBadge({required this.label, required this.filled});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        gradient: filled ? AppColors.brandGradient : null,
        color: filled ? null : AppColors.background.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: filled ? null : Border.all(color: AppColors.brandPinkBorder),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          fontSize: 10,
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TileFallback extends StatelessWidget {
  const _TileFallback({required this.colors, required this.initials});

  final List<Color> colors;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 0.95,
          colors: colors,
        ),
      ),
      child: Center(
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            initials,
            style: AppTypography.headline.copyWith(
              color: AppColors.textPrimary.withValues(alpha: 0.92),
            ),
          ),
        ),
      ),
    );
  }
}
