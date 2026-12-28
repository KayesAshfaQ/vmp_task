import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Extracts up to 2 uppercase initials from a full name.
String initialsFromName(String name) {
  return name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase())
      .take(2)
      .join();
}

/// Shared circular avatar widget used across Meet, Inbox, Chat, and Onboarding.
///
/// Decodes local portrait assets with DPR-aware `cacheWidth` so small avatars
/// never waste memory decoding full-resolution bitmaps.
class VmpAvatar extends StatelessWidget {
  const VmpAvatar({
    required this.name,
    this.avatarAsset,
    this.accentColors = const [AppColors.brandPink, AppColors.surfaceElevated],
    this.size = AppSizes.avatarS,
    this.isSupport = false,
    this.isOnline = false,
    this.onlineBorderColor = AppColors.surface,
    this.showGradientRing = false,
    this.alignment = Alignment.topCenter,
    super.key,
  });

  final String name;
  final String? avatarAsset;
  final List<Color> accentColors;
  final double size;
  final bool isSupport;
  final bool isOnline;
  final Color onlineBorderColor;
  final bool showGradientRing;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final innerSize = showGradientRing ? (size - 9).clamp(16.0, size) : size;
    final cacheDim = (innerSize * dpr).round().clamp(32, 1024);
    final dotSize = size >= 56 ? 14.0 : 12.0;

    Widget core;
    if (isSupport) {
      core = Container(
        width: innerSize,
        height: innerSize,
        decoration: const BoxDecoration(
          gradient: AppColors.brandGradient,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.support_agent_rounded,
          color: AppColors.textPrimary,
          size: innerSize >= 48 ? AppSizes.iconL : AppSizes.iconM,
        ),
      );
    } else if (avatarAsset != null) {
      core = ClipOval(
        child: Image.asset(
          avatarAsset!,
          width: innerSize,
          height: innerSize,
          cacheWidth: cacheDim,
          fit: BoxFit.cover,
          alignment: alignment,
          errorBuilder: (context, error, stackTrace) => _InitialsCircle(
            name: name,
            accentColors: accentColors,
            size: innerSize,
          ),
        ),
      );
    } else {
      core = _InitialsCircle(
        name: name,
        accentColors: accentColors,
        size: innerSize,
      );
    }

    if (showGradientRing) {
      core = Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2.5),
        decoration: const BoxDecoration(
          gradient: AppColors.brandGradient,
          shape: BoxShape.circle,
        ),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: onlineBorderColor,
            shape: BoxShape.circle,
          ),
          child: core,
        ),
      );
    }

    if (!isOnline) return core;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        core,
        Positioned(
          right: showGradientRing ? 2 : 1,
          bottom: showGradientRing ? 2 : 1,
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: AppColors.statusOnline,
              shape: BoxShape.circle,
              border: Border.all(
                color: onlineBorderColor,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InitialsCircle extends StatelessWidget {
  const _InitialsCircle({
    required this.name,
    required this.accentColors,
    required this.size,
  });

  final String name;
  final List<Color> accentColors;
  final double size;

  @override
  Widget build(BuildContext context) {
    final textStyle = size <= 36
        ? AppTypography.caption.copyWith(
            fontSize: 10,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          )
        : AppTypography.label.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: accentColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.borderStrong),
      ),
      alignment: Alignment.center,
      child: Text(initialsFromName(name), style: textStyle),
    );
  }
}
