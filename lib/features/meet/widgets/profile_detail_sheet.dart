import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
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
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        initialChildSize: 0.82,
        minChildSize: 0.55,
        maxChildSize: 0.94,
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
    final initials = profile.name
        .split(' ')
        .map((part) => part.isEmpty ? '' : part[0])
        .take(2)
        .join();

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
                  height: 260,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (profile.avatarAsset != null)
                        Image.asset(
                          profile.avatarAsset!,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (context, error, stackTrace) =>
                              _FallbackBanner(
                                colors: profile.accentColors,
                                initials: initials,
                              ),
                        )
                      else
                        _FallbackBanner(
                          colors: profile.accentColors,
                          initials: initials,
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(gradient: AppColors.cardScrim),
                      ),
                      Positioned(
                        top: AppSpacing.s,
                        left: AppSpacing.m,
                        right: AppSpacing.m,
                        child: Row(
                          children: [
                            _MiniStatusBadge(
                              label: profile.lastActiveLabel,
                              dotColor: profile.isActiveNow
                                  ? AppColors.statusOnline
                                  : AppColors.warningAmber,
                            ),
                            const Spacer(),
                            if (profile.isFaceVerified)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.s - 2,
                                  vertical: AppSpacing.xxs + 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background.withValues(
                                    alpha: 0.72,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                  border: Border.all(
                                    color: AppColors.statusVerified.withValues(
                                      alpha: 0.55,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: AppSizes.iconXs,
                                      color: AppColors.statusVerified,
                                    ),
                                    const SizedBox(width: AppSpacing.xxs),
                                    Text(
                                      'Face Verified',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.statusVerified,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: AppSpacing.m,
                        right: AppSpacing.m,
                        bottom: AppSpacing.m,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${profile.name}, ${profile.age}',
                              style: AppTypography.headline,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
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
                  padding: const EdgeInsets.all(AppSpacing.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('About', style: AppTypography.titleM),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        profile.bio,
                        style: AppTypography.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.m),
                      VmpGlassCard(
                        backgroundColor: AppColors.surfaceElevated,
                        borderColor: AppColors.brandPinkBorder.withValues(
                          alpha: 0.55,
                        ),
                        borderRadius: AppRadii.m,
                        padding: const EdgeInsets.all(AppSpacing.m),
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
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              profile.promptAnswer,
                              style: AppTypography.body.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.m),
                      Text('Interests', style: AppTypography.titleM),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final id in profile.interests)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s,
                                vertical: AppSpacing.xxs + 2,
                              ),
                              decoration: BoxDecoration(
                                color: sharedSet.contains(id)
                                    ? AppColors.brandPinkSoft
                                    : AppColors.surfaceGlass,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                                border: Border.all(
                                  color: sharedSet.contains(id)
                                      ? AppColors.brandPinkBorder
                                      : AppColors.borderSubtle,
                                ),
                              ),
                              child: Text(
                                InterestCatalog.labelFor(id),
                                style: AppTypography.caption.copyWith(
                                  color: sharedSet.contains(id)
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontWeight: sharedSet.contains(id)
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.l),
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
                      const SizedBox(height: AppSpacing.m),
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

class _MiniStatusBadge extends StatelessWidget {
  const _MiniStatusBadge({required this.label, required this.dotColor});

  final String label;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s - 2,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSizes.dotS,
            height: AppSizes.dotS,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.xs - 2),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
