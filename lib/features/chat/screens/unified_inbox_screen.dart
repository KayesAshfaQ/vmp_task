import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/vmp_background_glow.dart';
import '../../../core/widgets/vmp_glass_card.dart';
import '../../../core/widgets/vmp_gradient_button.dart';
import '../../onboarding/models/interest_item.dart';
import '../models/chat_thread.dart';
import '../providers/chat_provider.dart';

/// Screen 3: Clean Day-0/D7 Unified Chats Inbox.
///
/// Removes VMP's clutter (no E2E 6-digit PIN wall, no `VMP Pass` ad,
/// no aggressive upsell banner) and shows both Match chats and `VMP Support ✓`
/// opening into the exact same unified chat screen.
class UnifiedInboxScreen extends StatefulWidget {
  const UnifiedInboxScreen({super.key});

  @override
  State<UnifiedInboxScreen> createState() => _UnifiedInboxScreenState();
}

class _UnifiedInboxScreenState extends State<UnifiedInboxScreen> {
  int _filterIndex = 0; // 0 = All, 1 = Matches, 2 = Support

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final newMatches = chat.newMatchThreads;
    final conversations = chat.conversationThreads(_filterIndex);
    final hasMatches = chat.allThreads.any((t) => t.type == ThreadType.match);
    final showNewMatchesRail = newMatches.isNotEmpty && _filterIndex != 2;

    return Scaffold(
      body: VmpBackgroundGlow(
        intensity: 0.32,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.m,
                  AppSpacing.s,
                  AppSpacing.m,
                  AppSpacing.s,
                ),
                child: Row(
                  children: [
                    Text('Chats', style: AppTypography.headline),
                    const Spacer(),
                    if (chat.notificationsEnabled)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s - 2,
                          vertical: AppSpacing.xxs + 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusOnlineSoft,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          border: Border.all(
                            color: AppColors.statusOnline.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.notifications_active_rounded,
                              size: AppSizes.iconXs,
                              color: AppColors.statusOnline,
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            Text(
                              'Alerts on',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.statusOnline,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
                child: Row(
                  children: [
                    _InboxFilterPill(
                      label: 'All',
                      selected: _filterIndex == 0,
                      onTap: () => setState(() => _filterIndex = 0),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _InboxFilterPill(
                      label: 'Matches',
                      selected: _filterIndex == 1,
                      onTap: () => setState(() => _filterIndex = 1),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _InboxFilterPill(
                      label: 'Support',
                      selected: _filterIndex == 2,
                      onTap: () => setState(() => _filterIndex = 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.m),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
                  children: [
                    if (showNewMatchesRail) ...[
                      _NewMatchesRail(
                        matches: newMatches,
                        onOpenMatch: (threadId) =>
                            context.push('/chat/$threadId'),
                      ),
                      const SizedBox(height: AppSpacing.m),
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Text(
                          'Messages',
                          style: AppTypography.label.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                    if (!hasMatches && newMatches.isEmpty && _filterIndex != 2) ...[
                      VmpGlassCard(
                        backgroundColor: AppColors.surface,
                        borderRadius: AppRadii.l,
                        padding: const EdgeInsets.all(AppSpacing.m),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: AppColors.brandPink,
                                  size: AppSizes.iconM,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  'Start your first real chat',
                                  style: AppTypography.titleM,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Active, verified people nearby are waiting in Meet with 1-tap icebreakers ready to go.',
                              style: AppTypography.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.m),
                            VmpGradientButton(
                              label: 'Explore Active Matches',
                              height: AppSizes.buttonHeightM,
                              trailingIcon: Icons.arrow_forward_rounded,
                              onPressed: () => context.go('/meet'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.m),
                    ],
                    for (final thread in conversations) ...[
                      _ThreadRow(
                        key: ValueKey('thread_${thread.id}'),
                        thread: thread,
                        onTap: () => context.push('/chat/${thread.id}'),
                      ),
                      const SizedBox(height: AppSpacing.s),
                    ],
                    const SizedBox(height: AppSpacing.l),
                    Center(
                      child: Text(
                        'Matches & Support share one unified chat UI · Zero Day-0 ads',
                        style: AppTypography.caption,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.l),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewMatchesRail extends StatelessWidget {
  const _NewMatchesRail({
    required this.matches,
    required this.onOpenMatch,
  });

  final List<ChatThread> matches;
  final ValueChanged<String> onOpenMatch;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'New Matches',
              style: AppTypography.label.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Container(
              constraints: const BoxConstraints(
                minWidth: AppSizes.badgeMin,
                minHeight: AppSizes.badgeMin,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: const BoxDecoration(
                gradient: AppColors.brandGradient,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '${matches.length}',
                style: AppTypography.caption.copyWith(
                  fontSize: 11,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: matches.length,
            separatorBuilder: (context, index) =>
                const SizedBox(width: AppSpacing.s),
            itemBuilder: (context, index) {
              final thread = matches[index];
              final firstName = thread.profile?.firstName ?? thread.title;
              return GestureDetector(
                key: ValueKey('new_match_${thread.id}'),
                onTap: () => onOpenMatch(thread.id),
                child: SizedBox(
                  width: 68,
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            padding: const EdgeInsets.all(2.5),
                            decoration: const BoxDecoration(
                              gradient: AppColors.brandGradient,
                              shape: BoxShape.circle,
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: AppColors.background,
                                shape: BoxShape.circle,
                              ),
                              child: thread.avatarAsset != null
                                  ? ClipOval(
                                      child: Image.asset(
                                        thread.avatarAsset!,
                                        fit: BoxFit.cover,
                                        alignment: Alignment.topCenter,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                _InitialAvatar(
                                                  thread: thread,
                                                  size: 54,
                                                ),
                                      ),
                                    )
                                  : _InitialAvatar(thread: thread, size: 54),
                            ),
                          ),
                          if (thread.isOnline)
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: AppColors.statusOnline,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.background,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs + 1),
                      Text(
                        firstName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({required this.thread, required this.size});

  final ChatThread thread;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = thread.profile?.accentColors ??
        const [AppColors.brandPink, AppColors.surfaceElevated];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.borderStrong),
      ),
      alignment: Alignment.center,
      child: Text(
        thread.title
            .split(' ')
            .map((part) => part.isEmpty ? '' : part[0])
            .take(2)
            .join(),
        style: AppTypography.label.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InboxFilterPill extends StatelessWidget {
  const _InboxFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.brandGradient : null,
          color: selected ? null : AppColors.surfaceGlass,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({
    required this.thread,
    required this.onTap,
    super.key,
  });

  final ChatThread thread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lastMsg = thread.lastMessage;
    final sharedLabel = thread.sharedInterestIds
        .take(2)
        .map(InterestCatalog.labelFor)
        .join(' · ');

    return VmpGlassCard(
      backgroundColor: AppColors.surface,
      borderRadius: AppRadii.m,
      padding: const EdgeInsets.all(AppSpacing.s),
      onTap: onTap,
      child: Row(
        children: [
          Stack(
            children: [
              if (thread.isSupport)
                Container(
                  width: AppSizes.avatarM,
                  height: AppSizes.avatarM,
                  decoration: const BoxDecoration(
                    gradient: AppColors.brandGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    color: AppColors.textPrimary,
                    size: AppSizes.iconL,
                  ),
                )
              else if (thread.avatarAsset != null)
                ClipOval(
                  child: Image.asset(
                    thread.avatarAsset!,
                    width: AppSizes.avatarM,
                    height: AppSizes.avatarM,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _InitialAvatar(thread: thread, size: AppSizes.avatarM),
                  ),
                )
              else
                _InitialAvatar(thread: thread, size: AppSizes.avatarM),
              if (thread.isOnline)
                Positioned(
                  right: 1,
                  bottom: 1,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppColors.statusOnline,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.surface,
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        thread.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleM,
                      ),
                    ),
                    if (thread.isVerified) ...[
                      const SizedBox(width: AppSpacing.xxs),
                      Icon(
                        Icons.verified_rounded,
                        size: AppSizes.iconS,
                        color: thread.isSupport
                            ? AppColors.brandPink
                            : AppColors.statusVerified,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs - 1),
                Text(
                  lastMsg?.text ?? 'Tap to send a tailored icebreaker',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: thread.unreadCount > 0
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: thread.unreadCount > 0
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  thread.isSupport
                      ? 'Verified Support · Unified Chat'
                      : (sharedLabel.isNotEmpty
                            ? 'Shared: $sharedLabel'
                            : thread.subtitle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: thread.isSupport
                        ? AppColors.brandPink
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (thread.unreadCount > 0) ...[
            const SizedBox(width: AppSpacing.xs),
            Container(
              constraints: const BoxConstraints(
                minWidth: AppSizes.badgeMin + 2,
                minHeight: AppSizes.badgeMin + 2,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: const BoxDecoration(
                gradient: AppColors.brandGradient,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '${thread.unreadCount}',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
