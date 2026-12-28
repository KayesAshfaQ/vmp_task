import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Classic 4-button Tinder-style deck control bar with micro-labels:
/// Rewind / Pass (X) / Vibe (Draft Icebreaker) / Like (Heart).
class SwipeActionBar extends StatelessWidget {
  const SwipeActionBar({
    required this.canRewind,
    required this.hasActiveCard,
    required this.onRewind,
    required this.onPass,
    required this.onIcebreaker,
    required this.onLike,
    super.key,
  });

  final bool canRewind;
  final bool hasActiveCard;
  final VoidCallback onRewind;
  final VoidCallback onPass;
  final VoidCallback onIcebreaker;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.l,
        AppSpacing.xs,
        AppSpacing.l,
        AppSpacing.xs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _ActionCircleButton(
            key: const ValueKey('swipe_rewind_btn'),
            tooltip: 'Rewind',
            label: 'Rewind',
            size: AppSizes.actionButtonS,
            icon: Icons.replay_rounded,
            iconSize: AppSizes.iconL - 2,
            color: AppColors.swipeRewind,
            backgroundColor: AppColors.surface,
            borderColor: AppColors.swipeRewind.withValues(alpha: 0.45),
            enabled: canRewind,
            onTap: onRewind,
          ),
          _ActionCircleButton(
            key: const ValueKey('swipe_pass_btn'),
            tooltip: 'Pass',
            label: 'Pass',
            size: AppSizes.actionButtonL,
            icon: Icons.close_rounded,
            iconSize: 30,
            color: AppColors.swipePass,
            backgroundColor: AppColors.surface,
            borderColor: AppColors.swipePass.withValues(alpha: 0.55),
            enabled: hasActiveCard,
            onTap: onPass,
          ),
          _ActionCircleButton(
            key: const ValueKey('swipe_vibe_btn'),
            tooltip: 'Draft Icebreaker',
            label: 'Vibe',
            size: AppSizes.actionButtonM,
            icon: Icons.auto_awesome_rounded,
            iconSize: AppSizes.iconL,
            color: AppColors.textPrimary,
            gradient: AppColors.brandGradient,
            glowColor: AppColors.brandPink,
            borderColor: Colors.transparent,
            enabled: hasActiveCard,
            onTap: onIcebreaker,
          ),
          _ActionCircleButton(
            key: const ValueKey('swipe_like_btn'),
            tooltip: 'Like',
            label: 'Like',
            size: AppSizes.actionButtonL,
            icon: Icons.favorite_rounded,
            iconSize: 28,
            color: AppColors.swipeLike,
            backgroundColor: AppColors.surface,
            borderColor: AppColors.swipeLike.withValues(alpha: 0.55),
            enabled: hasActiveCard,
            onTap: onLike,
          ),
        ],
      ),
    );
  }
}

class _ActionCircleButton extends StatefulWidget {
  const _ActionCircleButton({
    required this.tooltip,
    required this.label,
    required this.size,
    required this.icon,
    required this.iconSize,
    required this.color,
    required this.borderColor,
    required this.enabled,
    required this.onTap,
    this.backgroundColor,
    this.gradient,
    this.glowColor,
    super.key,
  });

  final String tooltip;
  final String label;
  final double size;
  final IconData icon;
  final double iconSize;
  final Color color;
  final Color borderColor;
  final Color? backgroundColor;
  final Gradient? gradient;
  final Color? glowColor;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_ActionCircleButton> createState() => _ActionCircleButtonState();
}

class _ActionCircleButtonState extends State<_ActionCircleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.tooltip,
      child: ExcludeSemantics(
        child: Tooltip(
          message: widget.tooltip,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: widget.enabled ? 1.0 : 0.36,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  duration: const Duration(milliseconds: 120),
                  scale: _pressed && widget.enabled ? 0.90 : 1.0,
                  child: GestureDetector(
                    onTapDown: widget.enabled
                        ? (_) => setState(() => _pressed = true)
                        : null,
                    onTapUp: widget.enabled
                        ? (_) => setState(() => _pressed = false)
                        : null,
                    onTapCancel: widget.enabled
                        ? () => setState(() => _pressed = false)
                        : null,
                    onTap: widget.enabled ? widget.onTap : null,
                    child: Container(
                      width: widget.size,
                      height: widget.size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.gradient == null
                            ? widget.backgroundColor
                            : null,
                        gradient: widget.gradient,
                        border: Border.all(
                          color: widget.borderColor,
                          width: AppSizes.borderSelected,
                        ),
                        boxShadow: widget.enabled
                            ? [
                                BoxShadow(
                                  color: (widget.glowColor ?? Colors.black)
                                      .withValues(
                                        alpha: widget.glowColor != null
                                            ? 0.38
                                            : 0.32,
                                      ),
                                  blurRadius:
                                      widget.glowColor != null ? 18 : 12,
                                  offset: const Offset(0, 6),
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        widget.icon,
                        size: widget.iconSize,
                        color: widget.color,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.label,
                  style: AppTypography.caption.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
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
