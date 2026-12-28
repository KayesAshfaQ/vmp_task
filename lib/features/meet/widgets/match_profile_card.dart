import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../onboarding/models/interest_item.dart';
import '../models/user_profile.dart';

/// VMP-style match card displaying online status, Face Verified badge,
/// local distance, highlighted shared interests, and a 1-tap icebreaker CTA.
class MatchProfileCard extends StatelessWidget {
  const MatchProfileCard({
    required this.profile,
    required this.sharedInterestIds,
    required this.icebreakerText,
    required this.onSendIcebreaker,
    required this.onOpenChat,
    super.key,
  });

  final UserProfile profile;
  final List<String> sharedInterestIds;
  final String icebreakerText;
  final VoidCallback onSendIcebreaker;
  final VoidCallback onOpenChat;

  @override
  Widget build(BuildContext context) {
    final sharedSet = sharedInterestIds.toSet();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.l),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: AppSizes.cardImageHeight,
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
                        _StylizedPortraitPlaceholder(profile: profile),
                  )
                else
                  _StylizedPortraitPlaceholder(profile: profile),
                const DecoratedBox(
                  decoration: BoxDecoration(gradient: AppColors.cardScrim),
                ),
                Positioned(
                  top: AppSpacing.s,
                  left: AppSpacing.s,
                  child: _StatusPill(
                    label: profile.lastActiveLabel,
                    dotColor: profile.isActiveNow
                        ? AppColors.statusOnline
                        : AppColors.warningAmber,
                    backgroundColor: const Color(0xBF0E0C10),
                  ),
                ),
                if (profile.isFaceVerified)
                  const Positioned(
                    top: AppSpacing.s,
                    right: AppSpacing.s,
                    child: _VerifiedBadge(),
                  ),
                Positioned(
                  left: AppSpacing.m,
                  right: AppSpacing.m,
                  bottom: AppSpacing.s,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${profile.name}, ${profile.age}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.headline,
                            ),
                          ),
                          if (sharedInterestIds.isNotEmpty) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: AppSpacing.xxs,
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
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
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
                    for (final interestId in profile.interests)
                      _InterestTag(
                        label: InterestCatalog.labelFor(interestId),
                        isShared: sharedSet.contains(interestId),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.m),
                _IcebreakerActionBox(
                  key: ValueKey('icebreaker_${profile.id}'),
                  icebreakerText: icebreakerText,
                  onTap: onSendIcebreaker,
                ),
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onOpenChat,
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: AppSizes.iconS,
                    ),
                    label: const Text('Open Chat'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StylizedPortraitPlaceholder extends StatelessWidget {
  const _StylizedPortraitPlaceholder({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.3),
          radius: 0.95,
          colors: profile.accentColors,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 48,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                profile.name
                    .split(' ')
                    .map((part) => part.isEmpty ? '' : part[0])
                    .take(2)
                    .join(),
                style: AppTypography.display.copyWith(
                  fontSize: 40,
                  color: AppColors.textPrimary.withValues(alpha: 0.92),
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.dotColor,
    required this.backgroundColor,
  });

  final String label;
  final Color dotColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s - 2,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSizes.dotS,
            height: AppSizes.dotS,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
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

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s - 2,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: const Color(0xBF0E0C10),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: AppColors.statusVerified.withValues(alpha: 0.55),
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
    );
  }
}

class _InterestTag extends StatelessWidget {
  const _InterestTag({required this.label, required this.isShared});

  final String label;
  final bool isShared;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s - 2,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: isShared ? AppColors.brandPinkSoft : AppColors.surfaceGlass,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: isShared ? AppColors.brandPinkBorder : AppColors.borderSubtle,
        ),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: isShared ? AppColors.textPrimary : AppColors.textSecondary,
          fontWeight: isShared ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _IcebreakerActionBox extends StatelessWidget {
  const _IcebreakerActionBox({
    required this.icebreakerText,
    required this.onTap,
    super.key,
  });

  final String icebreakerText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(AppRadii.m),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.m),
            border: Border.all(color: AppColors.brandPinkBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: AppSizes.iconXs,
                          color: AppColors.brandPink,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          '1-TAP ICEBREAKER',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.brandPink,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '"$icebreakerText"',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              Container(
                width: AppSizes.avatarS,
                height: AppSizes.avatarS,
                decoration: const BoxDecoration(
                  gradient: AppColors.brandGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.send_rounded,
                  size: AppSizes.iconS + 2,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
