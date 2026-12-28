import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Semantic typography tokens using Plus Jakarta Sans with graceful fallback.
///
/// Cached per `GoogleFonts.config.allowRuntimeFetching` mode so repeated
/// `build()` calls avoid re-allocating `TextStyle` objects every frame while
/// remaining compatible with widget tests that toggle runtime fetching.
abstract final class AppTypography {
  static bool? _cachedFetchingMode;
  static TextStyle? _display;
  static TextStyle? _headline;
  static TextStyle? _titleL;
  static TextStyle? _titleM;
  static TextStyle? _body;
  static TextStyle? _bodySmall;
  static TextStyle? _label;
  static TextStyle? _caption;

  static void _ensureCache() {
    final mode = GoogleFonts.config.allowRuntimeFetching;
    if (_cachedFetchingMode == mode) return;
    _cachedFetchingMode = mode;
    _display = null;
    _headline = null;
    _titleL = null;
    _titleM = null;
    _body = null;
    _bodySmall = null;
    _label = null;
    _caption = null;
  }

  static TextStyle _base({
    required double fontSize,
    required FontWeight fontWeight,
    required Color color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle get display {
    _ensureCache();
    return _display ??= _base(
      fontSize: 32,
      fontWeight: FontWeight.w800,
      color: AppColors.textPrimary,
      height: 1.15,
      letterSpacing: -0.6,
    );
  }

  static TextStyle get headline {
    _ensureCache();
    return _headline ??= _base(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      color: AppColors.textPrimary,
      height: 1.2,
      letterSpacing: -0.3,
    );
  }

  static TextStyle get titleL {
    _ensureCache();
    return _titleL ??= _base(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      height: 1.25,
    );
  }

  static TextStyle get titleM {
    _ensureCache();
    return _titleM ??= _base(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      height: 1.3,
    );
  }

  static TextStyle get body {
    _ensureCache();
    return _body ??= _base(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
      height: 1.4,
    );
  }

  static TextStyle get bodySmall {
    _ensureCache();
    return _bodySmall ??= _base(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      color: AppColors.textSecondary,
      height: 1.35,
    );
  }

  static TextStyle get label {
    _ensureCache();
    return _label ??= _base(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.2,
    );
  }

  static TextStyle get caption {
    _ensureCache();
    return _caption ??= _base(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: AppColors.textMuted,
      height: 1.25,
    );
  }
}
