import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Shared-interest starter chips replacing awkward blank-screen "hey".
///
/// Tapping a chip pre-fills the composer so the user can read/edit before
/// sending instead of triggering an accidental blind send.
class IcebreakerChipsBar extends StatelessWidget {
  const IcebreakerChipsBar({
    required this.starters,
    required this.onSelect,
    super.key,
  });

  final List<String> starters;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
          child: Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: AppSizes.iconXs,
                color: AppColors.brandPink,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Flexible(
                child: Text(
                  'Suggested starters (tap to fill)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.brandPink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 74,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
            itemCount: starters.length,
            separatorBuilder: (context, index) =>
                const SizedBox(width: AppSpacing.xs),
            itemBuilder: (context, index) {
              final text = starters[index];
              return ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Semantics(
                  button: true,
                  label: 'Use starter: $text',
                  child: Material(
                    color: AppColors.brandPinkSoft,
                    borderRadius: BorderRadius.circular(AppRadii.m),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelect(text),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadii.m),
                          border: Border.all(color: AppColors.brandPinkBorder),
                        ),
                        child: Center(
                          child: Text(
                            text,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
