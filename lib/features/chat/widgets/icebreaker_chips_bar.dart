import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Shared-interest 1-tap starter chips replacing awkward blank-screen "hey".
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
              Text(
                'Suggested starters (tap to send)',
                style: AppTypography.caption.copyWith(
                  color: AppColors.brandPink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 54,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
            itemCount: starters.length,
            separatorBuilder: (context, index) =>
                const SizedBox(width: AppSpacing.xs),
            itemBuilder: (context, index) {
              final text = starters[index];
              return ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 250),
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
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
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
