import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_avatar.dart';
import '../../../core/widgets/vmp_badges.dart';
import '../../../core/widgets/vmp_glass_card.dart';
import '../../onboarding/models/interest_item.dart';
import '../models/user_profile.dart';

/// Draggable profile detail sheet revealing full bio, dating prompt,
/// all shared interests, 3 starter icebreakers, and Pass / Like actions.
Future<void> showProfileDetailSheet({
  required BuildContext context,
  required UserProfile profile,
  required List<String> sharedInterestIds,
  required List<String> starterIcebreakers,
  required ValueChanged<String> onSendIcebreaker,
  VoidCallback? onPass,
  VoidCallback? onLike,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return _ProfileDetailContent(
            profile: profile,
            sharedInterestIds: sharedInterestIds,
            starterIcebreakers: starterIcebreakers,
            scrollController: scrollController,
            onSendIcebreaker: (text) {
              Navigator.of(sheetContext).pop();
              onSendIcebreaker(text);
            },
            onPass: onPass == null
                ? null
                : () {
                    Navigator.of(sheetContext).pop();
                    onPass();
                  },
            onLike: onLike == null
                ? null
                : () {
                    Navigator.of(sheetContext).pop();
                    onLike();
                  },
          );
        },
      );
    },
  );
}

class _ProfileDetailContent extends StatelessWidget {
  const _ProfileDetailContent({
    required this.profile,
    required this.sharedInterestIds,
    required this.starterIcebreakers,
    required this.scrollController,
    required this.onSendIcebreaker,
    this.onPass,
    this.onLike,
  });

  final UserProfile profile;
  final List<String> sharedInterestIds;
  final List<String> starterIcebreakers;
  final ScrollController scrollController;
  final ValueChanged<String> onSendIcebreaker;
  final VoidCallback? onPass;
  final VoidCallback? onLike;

  @override
  Widget build(BuildContext context) {
    final sharedSet = sharedInterestIds.toSet();

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.l)),
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.xs),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: EdgeInsets.zero,
              children: [
                SizedBox(
                  height: 300,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (profile.avatarAsset != null)
                        Image.asset(
                          profile.avatarAsset!,
                          fit: BoxFit.cover,
                          alignment: const Alignment(0, -0.35),
                          errorBuilder: (context, error, stackTrace) =>
                              _FallbackBanner(
                                colors: profile.accentColors,
                                initials: initialsFromName(profile.name),
                              ),
                        )
                      else
                        _FallbackBanner(
                          colors: profile.accentColors,
                          initials: initialsFromName(profile.name),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppColors.cardTopScrim,
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0x00000000),
                              Color(0x660E0C10),
                              Color(0xF519161D),
                            ],
                            stops: [0.45, 0.72, 1.0],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      Positioned(
                        top: AppSpacing.s,
                        left: AppSpacing.m,
                        right: AppSpacing.m,
                        child: Row(
                          children: [
                            VmpStatusPill(
                              label: profile.lastActiveLabel,
                              dotColor: profile.isActiveNow
                                  ? AppColors.statusOnline
                                  : AppColors.warningAmber,
                            ),
                            const Spacer(),
                            if (profile.isFaceVerified)
                              const VmpVerifiedBadge(),
                          ],
                        ),
                      ),
                      Positioned(
                        left: AppSpacing.m,
                        right: AppSpacing.m,
                        bottom: AppSpacing.s,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${profile.name}, ${profile.age}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.headline,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  size: AppSizes.iconXs,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: AppSpacing.xxs),
                                Text(
                                  '${profile.area} · ${profile.distanceKm} km away',
                                  style: AppTypography.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.m,
                    AppSpacing.s,
                    AppSpacing.m,
                    AppSpacing.m,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('About', style: AppTypography.titleM),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        profile.bio,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s),
                      VmpGlassCard(
                        backgroundColor: AppColors.surfaceElevated,
                        borderColor: AppColors.brandPinkBorder.withValues(
                          alpha: 0.55,
                        ),
                        borderRadius: AppRadii.m,
                        padding: const EdgeInsets.all(AppSpacing.s),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.promptQuestion.toUpperCase(),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.brandPink,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              profile.promptAnswer,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s),
                      Text('Interests', style: AppTypography.titleM),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final id in profile.interests)
                            VmpInterestPill(
                              label: InterestCatalog.labelFor(id),
                              isShared: sharedSet.contains(id),
                              useSurfaceBackground: true,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.m),
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: AppSizes.iconS,
                            color: AppColors.brandPink,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '1-Tap Icebreakers',
                            style: AppTypography.titleM,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final starter in starterIcebreakers) ...[
                        VmpGlassCard(
                          backgroundColor: AppColors.surfaceElevated,
                          borderColor: AppColors.borderSubtle,
                          borderRadius: AppRadii.m,
                          padding: const EdgeInsets.all(AppSpacing.s),
                          onTap: () => onSendIcebreaker(starter),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '"$starter"',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.s),
                              Container(
                                width: 34,
                                height: 34,
                                decoration: const BoxDecoration(
                                  gradient: AppColors.brandGradient,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.send_rounded,
                                  size: AppSizes.iconS,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                      const SizedBox(height: AppSpacing.s),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (onPass != null || onLike != null)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.l,
                  AppSpacing.s,
                  AppSpacing.l,
                  AppSpacing.s,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                child: Row(
                  children: [
                    if (onPass != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onPass,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.swipePass,
                          ),
                          label: Text(
                            'Pass',
                            style: AppTypography.label.copyWith(
                              color: AppColors.swipePass,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(
                              AppSizes.buttonHeightM,
                            ),
                            side: BorderSide(
                              color: AppColors.swipePass.withValues(alpha: 0.5),
                            ),
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                    if (onPass != null && onLike != null)
                      const SizedBox(width: AppSpacing.s),
                    if (onLike != null)
                      Expanded(
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            gradient: AppColors.brandGradient,
                            borderRadius: BorderRadius.all(
                              Radius.circular(AppRadii.pill),
                            ),
                          ),
                          child: TextButton.icon(
                            onPressed: onLike,
                            icon: const Icon(
                              Icons.favorite_rounded,
                              color: AppColors.textPrimary,
                            ),
                            label: Text(
                              'Like',
                              style: AppTypography.label.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              minimumSize: const Size.fromHeight(
                                AppSizes.buttonHeightM,
                              ),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FallbackBanner extends StatelessWidget {
  const _FallbackBanner({required this.colors, required this.initials});

  final List<Color> colors;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 0.95,
          colors: colors,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: AppTypography.display.copyWith(fontSize: 44),
        ),
      ),
    );
  }
}
