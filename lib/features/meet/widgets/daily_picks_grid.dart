import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../models/user_profile.dart';
import 'daily_picks_footer_card.dart';

/// Tinder Top Picks–style 2-column grid for the `Daily Picks` sub-tab.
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
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.s,
              mainAxisSpacing: AppSpacing.s,
              childAspectRatio: 0.72,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final profile = profiles[index];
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
              childCount: profiles.length,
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
    final initials = profile.name
        .split(' ')
        .map((part) => part.isEmpty ? '' : part[0])
        .take(2)
        .join();

    return GestureDetector(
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
                  initials: initials,
                ),
              )
            else
              _TileFallback(
                colors: profile.accentColors,
                initials: initials,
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.brandGradient,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        'Matched',
                        style: AppTypography.caption.copyWith(
                          fontSize: 10,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else if (sharedCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(color: AppColors.brandPinkBorder),
                      ),
                      child: Text(
                        '$sharedCount shared',
                        style: AppTypography.caption.copyWith(
                          fontSize: 10,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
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
                          '${profile.firstName}, ${profile.age}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleM,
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
