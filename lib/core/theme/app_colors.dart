import 'package:material_ui/material_ui.dart';

/// Global color tokens matching VMP Messenger's real dark + pink-coral UI.
abstract final class AppColors {
  static const Color background = Color(0xFF0E0C10);
  static const Color surface = Color(0xFF19161D);
  static const Color surfaceElevated = Color(0xFF231F29);
  static const Color surfaceGlass = Color(0x14FFFFFF); // 8% white
  static const Color surfaceGlassStrong = Color(0x21FFFFFF); // 13% white
  static const Color borderSubtle = Color(0x1FFFFFFF); // 12% white
  static const Color borderStrong = Color(0x33FFFFFF); // 20% white

  static const Color brandPink = Color(0xFFFF3B6B);
  static const Color brandCoral = Color(0xFFFF5722);
  static const Color brandPinkSoft = Color(0x29FF3B6B); // 16% pink
  static const Color brandPinkBorder = Color(0x80FF3B6B); // 50% pink
  static const Color glowCrimson = Color(0xFF5C1624);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [brandPink, brandCoral],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient cardScrim = LinearGradient(
    colors: [
      Color(0x00000000),
      Color(0x550E0C10),
      Color(0xF00E0C10),
    ],
    stops: [0.35, 0.62, 1.0],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardTopScrim = LinearGradient(
    colors: [
      Color(0x990E0C10),
      Color(0x00000000),
    ],
    stops: [0.0, 0.28],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const Color swipePass = Color(0xFFFF4D6D);
  static const Color swipePassSoft = Color(0x24FF4D6D);
  static const Color swipeLike = Color(0xFF22C55E);
  static const Color swipeLikeSoft = Color(0x2422C55E);
  static const Color swipeRewind = Color(0xFFF59E0B);
  static const Color swipeRewindSoft = Color(0x24F59E0B);
  static const Color swipeVibe = Color(0xFF38BDF8);
  static const Color swipeVibeSoft = Color(0x2438BDF8);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB8B3C0);
  static const Color textMuted = Color(0xFF7B7585);

  static const Color statusOnline = Color(0xFF22C55E);
  static const Color statusOnlineSoft = Color(0x2422C55E);
  static const Color statusVerified = Color(0xFF38BDF8);
  static const Color statusVerifiedSoft = Color(0x2438BDF8);
  static const Color accentPurple = Color(0xFF7C3AED);
  static const Color accentPurpleSoft = Color(0x297C3AED);
  static const Color warningAmber = Color(0xFFF59E0B);
}
