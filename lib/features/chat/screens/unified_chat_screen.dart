import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/services/local_notification_service.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/time_format.dart';
import '../../../core/widgets/vmp_avatar.dart';
import '../../../core/widgets/vmp_badges.dart';
import '../../../core/widgets/vmp_glass_card.dart';
import '../../meet/providers/meet_provider.dart';
import '../../meet/widgets/profile_detail_sheet.dart';
import '../../onboarding/models/interest_item.dart';
import '../../onboarding/providers/onboarding_provider.dart';
import '../models/chat_message.dart';
import '../models/chat_thread.dart';
import '../providers/chat_provider.dart';
import '../widgets/icebreaker_chips_bar.dart';
import '../widgets/jit_notification_card.dart';

/// Screen 4: One unified VMP dark chat screen shared by BOTH Match threads
/// and `VMP Support ✓` — eliminating the disjointed two-UI tech debt.
class UnifiedChatScreen extends StatefulWidget {
  const UnifiedChatScreen({
    required this.threadId,
    this.initialDraft,
    super.key,
  });

  final String threadId;
  final String? initialDraft;

  @override
  State<UnifiedChatScreen> createState() => _UnifiedChatScreenState();
}

class _UnifiedChatScreenState extends State<UnifiedChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    final draft = widget.initialDraft;
    if (draft != null && draft.trim().isNotEmpty) {
      _textController.text = draft;
      _textController.selection = TextSelection.collapsed(
        offset: draft.length,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ChatProvider>().setOpenThread(widget.threadId);
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _fillComposer(String text) {
    _textController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _sendText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _textController.clear();
    await context.read<ChatProvider>().sendMessage(
      threadId: widget.threadId,
      text: trimmed,
    );
    _scrollToBottom();
  }

  void _openMatchProfile(ChatThread thread) {
    final profile = thread.profile;
    if (profile == null) return;
    final meet = context.read<MeetProvider>();
    final onboarding = context.read<OnboardingProvider>();
    final starters = meet.starterIcebreakersFor(
      profile,
      onboarding.selectedInterestIds,
    );
    showProfileDetailSheet(
      context: context,
      profile: profile,
      sharedInterestIds: thread.sharedInterestIds,
      starterIcebreakers: starters,
      onSendIcebreaker: _fillComposer,
    );
  }

  Future<void> _handleEnableAlerts(String matchName) async {
    final result = await context.read<ChatProvider>().enableJustInTimeAlerts(
      widget.threadId,
    );
    if (!mounted) return;
    if (result == NotificationPermissionResult.granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Reply alerts on! A real Day-1 notification from $matchName arrives in 5s.',
          ),
        ),
      );
    } else if (result == NotificationPermissionResult.permanentlyDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Notifications blocked in Android Settings — tap to open.',
          ),
          action: SnackBarAction(
            label: 'Settings',
            textColor: AppColors.brandPink,
            onPressed: LocalNotificationService.instance.openSystemSettings,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No worries — you can turn on reply alerts anytime.'),
        ),
      );
    }
  }

  Future<void> _handleTestPushNow() async {
    final result = await context.read<ChatProvider>().triggerDay1PushDemoNow(
      widget.threadId,
    );
    if (!mounted) return;
    if (result == NotificationPermissionResult.granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sent a real Android notification — pull down the shade and tap it!',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Allow notification permission to test the Day-1 push.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final meet = context.read<MeetProvider>();
    final onboarding = context.read<OnboardingProvider>();
    final thread = chat.threadById(widget.threadId);

    if (thread == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: Center(
          child: Text('Conversation not found.', style: AppTypography.body),
        ),
      );
    }

    final isTyping = chat.isTyping(widget.threadId);
    if (thread.messages.length != _lastMessageCount) {
      _lastMessageCount = thread.messages.length;
      _scrollToBottom();
    }

    final starterSuggestions =
        !thread.isSupport && !thread.hasUserMessage && thread.profile != null
        ? meet.starterIcebreakersFor(
            thread.profile!,
            onboarding.selectedInterestIds,
          )
        : const <String>[];

    final showJitCard = chat.shouldShowJitPromptFor(widget.threadId);
    final hasMessages = thread.messages.isNotEmpty;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          context.read<ChatProvider>().setOpenThread(null);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
          titleSpacing: 0,
          title: Semantics(
            button: !thread.isSupport && thread.profile != null,
            label: thread.isSupport
                ? thread.title
                : 'View ${thread.title} profile',
            child: InkWell(
              onTap: !thread.isSupport && thread.profile != null
                  ? () => _openMatchProfile(thread)
                  : null,
              borderRadius: BorderRadius.circular(AppRadii.s),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    VmpAvatar(
                      name: thread.title,
                      avatarAsset: thread.avatarAsset,
                      accentColors: thread.profile?.accentColors ??
                          const [
                            AppColors.brandPink,
                            AppColors.surfaceElevated,
                          ],
                      size: AppSizes.avatarS,
                      isSupport: thread.isSupport,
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
                          Text(
                            isTyping
                                ? 'Typing...'
                                : (thread.isSupport
                                      ? 'Verified Support · Unified Chat UI'
                                      : thread.subtitle),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: isTyping || thread.isOnline
                                  ? AppColors.statusOnline
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            if (!thread.isSupport)
              IconButton(
                key: const ValueKey('test_day1_push_btn'),
                tooltip: 'Test Day-1 Push',
                onPressed: _handleTestPushNow,
                icon: Icon(
                  chat.notificationsEnabled
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: chat.notificationsEnabled
                      ? AppColors.statusOnline
                      : AppColors.textSecondary,
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              _ThreadContextBanner(thread: thread),
              if (!thread.isSupport &&
                  chat.promptState == NotificationPromptState.granted &&
                  chat.autoPushScheduled)
                const _AlertsActiveStrip(),
              Expanded(
                child: !hasMessages && !thread.isSupport
                    ? ListView(
                        padding: const EdgeInsets.all(AppSpacing.l),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        children: [_EmptyMatchIntroCard(thread: thread)],
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.all(AppSpacing.m),
                        itemCount:
                            1 + thread.messages.length + (isTyping ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _DayHeaderPill(
                              label: formatDayHeader(
                                thread.messages.first.sentAt,
                              ),
                            );
                          }
                          final msgIndex = index - 1;
                          if (msgIndex == thread.messages.length) {
                            return _TypingBubble(senderName: thread.title);
                          }
                          final message = thread.messages[msgIndex];
                          return _MessageBubble(
                            key: ValueKey(message.id),
                            message: message,
                            isSupport: thread.isSupport,
                          );
                        },
                      ),
              ),
              if (starterSuggestions.isNotEmpty) ...[
                IcebreakerChipsBar(
                  starters: starterSuggestions,
                  onSelect: _fillComposer,
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (showJitCard)
                JitNotificationCard(
                  matchFirstName: thread.profile?.firstName ?? thread.title,
                  hasReceivedReply: thread.hasIncomingReply,
                  onEnable: () => _handleEnableAlerts(
                    thread.profile?.firstName ?? thread.title,
                  ),
                  onDismiss: () =>
                      context.read<ChatProvider>().dismissJustInTimeAlerts(),
                ),
              _ChatComposer(
                controller: _textController,
                onSend: () => _sendText(_textController.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayHeaderPill extends StatelessWidget {
  const _DayHeaderPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.m),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyMatchIntroCard extends StatelessWidget {
  const _EmptyMatchIntroCard({required this.thread});

  final ChatThread thread;

  @override
  Widget build(BuildContext context) {
    final profile = thread.profile;
    final firstName = profile?.firstName ?? thread.title;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        children: [
          VmpAvatar(
            name: thread.title,
            avatarAsset: thread.avatarAsset,
            accentColors: profile?.accentColors ??
                const [AppColors.brandPink, AppColors.surfaceElevated],
            size: 88,
            showGradientRing: true,
            isOnline: thread.isOnline,
            onlineBorderColor: AppColors.background,
          ),
          const SizedBox(height: AppSpacing.m),
          Text(
            'You matched with $firstName',
            style: AppTypography.titleL,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            thread.subtitle,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          if (thread.sharedInterestIds.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.center,
              children: [
                for (final id in thread.sharedInterestIds)
                  VmpInterestPill(
                    label: InterestCatalog.labelFor(id),
                    isShared: true,
                    useSurfaceBackground: true,
                  ),
              ],
            ),
          ],
          if (profile != null) ...[
            const SizedBox(height: AppSpacing.m),
            VmpGlassCard(
              backgroundColor: AppColors.surface,
              borderColor: AppColors.borderSubtle,
              borderRadius: AppRadii.m,
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.promptQuestion.toUpperCase(),
                    style: AppTypography.caption.copyWith(
                      color: AppColors.brandPink,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    profile.promptAnswer,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThreadContextBanner extends StatelessWidget {
  const _ThreadContextBanner({required this.thread});

  final ChatThread thread;

  @override
  Widget build(BuildContext context) {
    if (thread.isSupport) {
      return Container(
        width: double.infinity,
        color: AppColors.brandPinkSoft,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.layers_rounded,
              size: AppSizes.iconS,
              color: AppColors.brandPink,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Unified UI: VMP Support & Match chats share one component.',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (thread.sharedInterestIds.isEmpty) {
      return const SizedBox.shrink();
    }

    final labels = thread.sharedInterestIds
        .map(InterestCatalog.labelFor)
        .join(' · ');

    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.m,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            size: AppSizes.iconXs,
            color: AppColors.brandPink,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'You both like: $labels',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertsActiveStrip extends StatelessWidget {
  const _AlertsActiveStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.statusOnlineSoft,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.m,
        vertical: AppSpacing.xxs + 2,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: AppSizes.iconXs,
            color: AppColors.statusOnline,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            'Reply alerts active — real notification arriving in 5s',
            style: AppTypography.caption.copyWith(
              color: AppColors.statusOnline,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isSupport,
    super.key,
  });

  final ChatMessage message;
  final bool isSupport;

  @override
  Widget build(BuildContext context) {
    final isMe = message.isFromMe;
    final timeLabel = formatMessageTime(message.sentAt);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.m,
          AppSpacing.s,
          AppSpacing.m,
          AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          gradient: isMe ? AppColors.brandGradient : null,
          color: isMe ? null : AppColors.surfaceElevated,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadii.m),
            topRight: const Radius.circular(AppRadii.m),
            bottomLeft: Radius.circular(isMe ? AppRadii.m : AppRadii.xs - 2),
            bottomRight: Radius.circular(isMe ? AppRadii.xs - 2 : AppRadii.m),
          ),
          border: isMe
              ? null
              : Border.all(
                  color: isSupport
                      ? AppColors.brandPinkBorder.withValues(alpha: 0.45)
                      : AppColors.borderSubtle,
                ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: Text(
                message.text,
                style: AppTypography.body.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  timeLabel,
                  style: AppTypography.caption.copyWith(
                    fontSize: 10,
                    color: isMe
                        ? AppColors.textPrimary.withValues(alpha: 0.82)
                        : AppColors.textMuted,
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.done_all_rounded,
                    size: 13,
                    color: AppColors.textPrimary.withValues(alpha: 0.9),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble({required this.senderName});

  final String senderName;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.xs),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadii.m),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Text(
          '$senderName is typing...',
          style: AppTypography.caption.copyWith(
            color: AppColors.textSecondary,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }
}

class _ChatComposer extends StatelessWidget {
  const _ChatComposer({required this.controller, required this.onSend});

  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.m,
        AppSpacing.xs,
        AppSpacing.m,
        AppSpacing.s,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('chat_composer_input'),
              controller: controller,
              style: AppTypography.body,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Write a message...',
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final hasText = value.text.trim().isNotEmpty;
              return Semantics(
                button: true,
                enabled: hasText,
                label: 'Send message',
                child: ExcludeSemantics(
                  child: InkWell(
                    key: const ValueKey('chat_send_btn'),
                    onTap: hasText ? onSend : null,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: AppSizes.buttonHeightM,
                      height: AppSizes.buttonHeightM,
                      decoration: BoxDecoration(
                        gradient: hasText ? AppColors.brandGradient : null,
                        color: hasText ? null : AppColors.surfaceElevated,
                        shape: BoxShape.circle,
                        border: hasText
                            ? null
                            : Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Icon(
                        Icons.send_rounded,
                        size: AppSizes.iconM,
                        color: hasText
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
