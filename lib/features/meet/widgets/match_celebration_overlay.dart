import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_glass_card.dart';
import '../../../core/widgets/vmp_gradient_button.dart';
import '../../onboarding/models/interest_item.dart';
import '../models/user_profile.dart';

enum MatchOverlayAction { sendIcebreaker, keepSwiping }

/// Full-screen Tinder-style "It's a Match!" celebration overlay paired with
/// VMP's 1-tap contextual icebreaker to prevent "hey" dead ends.
Future<MatchOverlayAction?> showMatchCelebrationOverlay({
  required BuildContext context,
  required UserProfile profile,
  required List<String> sharedInterestIds,
  required String icebreakerText,
}) {
  HapticFeedback.heavyImpact();
  return showGeneralDialog<MatchOverlayAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss match overlay',
    barrierColor: AppColors.background.withValues(alpha: 0.90),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return _MatchCelebrationDialog(
        profile: profile,
        sharedInterestIds: sharedInterestIds,
        icebreakerText: icebreakerText,
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _MatchCelebrationDialog extends StatelessWidget {
  const _MatchCelebrationDialog({
    required this.profile,
    required this.sharedInterestIds,
    required this.icebreakerText,
  });

  final UserProfile profile;
  final List<String> sharedInterestIds;
  final String icebreakerText;

  @override
  Widget build(BuildContext context) {
    final subtitle = sharedInterestIds.isNotEmpty
        ? 'You & ${profile.firstName} share ${sharedInterestIds.length} '
              'interest${sharedInterestIds.length == 1 ? '' : 's'} nearby.'
        : 'You & ${profile.firstName} are both active nearby right now!';

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DualMatchAvatars(profile: profile),
                const SizedBox(height: AppSpacing.l),
                Text(
                  "It's a Match!",
                  style: AppTypography.display.copyWith(fontSize: 34),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.14, end: 0),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (sharedInterestIds.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.m),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final id in sharedInterestIds)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s,
                            vertical: AppSpacing.xxs + 2,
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
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.l),
                VmpGlassCard(
                  backgroundColor: AppColors.surfaceElevated,
                  borderColor: AppColors.brandPinkBorder,
                  borderRadius: AppRadii.m,
                  padding: const EdgeInsets.all(AppSpacing.m),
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
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '"$icebreakerText"',
                        style: AppTypography.body.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.l),
                VmpGradientButton(
                  key: const ValueKey('match_send_icebreaker_btn'),
                  label: 'Send Icebreaker & Chat',
                  trailingIcon: Icons.send_rounded,
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(MatchOverlayAction.sendIcebreaker),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton(
                  key: const ValueKey('match_keep_swiping_btn'),
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(MatchOverlayAction.keepSwiping),
                  child: Text(
                    'Keep Swiping',
                    style: AppTypography.label.copyWith(
                      color: AppColors.textSecondary,
                    ),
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

class _DualMatchAvatars extends StatelessWidget {
  const _DualMatchAvatars({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final initials = profile.name
        .split(' ')
        .map((part) => part.isEmpty ? '' : part[0])
        .take(2)
        .join();

    return SizedBox(
      width: 220,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 16,
            child: Transform.rotate(
              angle: -0.10,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.brandGradient,
                  border: Border.all(
                    color: AppColors.textPrimary.withValues(alpha: 0.85),
                    width: 3,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55FF3B6B),
                      blurRadius: 20,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  'You',
                  style: AppTypography.titleL.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 16,
            child: Transform.rotate(
              angle: 0.10,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: profile.accentColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: AppColors.textPrimary.withValues(alpha: 0.85),
                    width: 3,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 20,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: profile.avatarAsset != null
                    ? Image.asset(
                        profile.avatarAsset!,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        errorBuilder: (context, error, stackTrace) => Center(
                          child: Text(
                            initials,
                            style: AppTypography.headline,
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          initials,
                          style: AppTypography.headline,
                        ),
                      ),
              ),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.background, width: 3),
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: AppColors.textPrimary,
              size: AppSizes.iconM + 2,
            ),
          ),
        ],
      ),
    );
  }
}
