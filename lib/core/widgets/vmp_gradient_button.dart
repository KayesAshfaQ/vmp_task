import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// VMP-style coral-pink pill CTA button driven by global design tokens.
class VmpGradientButton extends StatelessWidget {
  const VmpGradientButton({
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.height = AppSizes.buttonHeightL,
    this.isExpanded = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? trailingIcon;
  final double height;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onPressed != null;
    final Color foregroundColor = isEnabled
        ? AppColors.textPrimary
        : AppColors.textSecondary;

    final Widget buttonBody = Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
          decoration: BoxDecoration(
            gradient: isEnabled ? AppColors.brandGradient : null,
            color: isEnabled ? null : AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: isEnabled
                ? null
                : Border.all(color: AppColors.borderStrong),
            boxShadow: isEnabled
                ? const [
                    BoxShadow(
                      color: Color(0x4DFF3B6B),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: Center(
                child: Row(
                  mainAxisSize:
                      isExpanded ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(
                          color: foregroundColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        trailingIcon,
                        size: AppSizes.iconM,
                        color: foregroundColor,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return isExpanded
        ? SizedBox(width: double.infinity, child: buttonBody)
        : buttonBody;
  }
}
