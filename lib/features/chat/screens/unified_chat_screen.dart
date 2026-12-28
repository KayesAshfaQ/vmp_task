import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/services/local_notification_service.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../meet/providers/meet_provider.dart';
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
  const UnifiedChatScreen({required this.threadId, super.key});

  final String threadId;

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

    final showJitCard = !thread.isSupport && chat.shouldShowJitPrompt;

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
          title: Row(
            children: [
              _HeaderAvatar(thread: thread),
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
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(AppSpacing.m),
                  itemCount: thread.messages.length + (isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == thread.messages.length) {
                      return _TypingBubble(senderName: thread.title);
                    }
                    final message = thread.messages[index];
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
                  onSelect: _sendText,
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (showJitCard)
                JitNotificationCard(
                  matchFirstName: thread.profile?.firstName ?? thread.title,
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

class _HeaderAvatar extends StatelessWidget {
  const _HeaderAvatar({required this.thread});

  final ChatThread thread;

  @override
  Widget build(BuildContext context) {
    if (thread.isSupport) {
      return Container(
        width: AppSizes.avatarS,
        height: AppSizes.avatarS,
        decoration: const BoxDecoration(
          gradient: AppColors.brandGradient,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.support_agent_rounded,
          color: AppColors.textPrimary,
          size: AppSizes.iconM,
        ),
      );
    }
    if (thread.avatarAsset == null) {
      final colors = thread.profile?.accentColors ??
          const [AppColors.brandPink, AppColors.surfaceElevated];
      return Container(
        width: AppSizes.avatarS,
        height: AppSizes.avatarS,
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
          style: AppTypography.caption.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    return ClipOval(
      child: Image.asset(
        thread.avatarAsset!,
        width: AppSizes.avatarS,
        height: AppSizes.avatarS,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: AppSizes.avatarS,
          height: AppSizes.avatarS,
          color: AppColors.surfaceElevated,
          alignment: Alignment.center,
          child: Text(
            thread.title[0],
            style: AppTypography.label.copyWith(color: AppColors.brandPink),
          ),
        ),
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

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.s,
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
        child: Text(
          message.text,
          style: AppTypography.body.copyWith(
            color: AppColors.textPrimary,
          ),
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
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('chat_composer_input'),
              controller: controller,
              style: AppTypography.body,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Write a message...',
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          InkWell(
            key: const ValueKey('chat_send_btn'),
            onTap: onSend,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: Container(
              width: AppSizes.buttonHeightM,
              height: AppSizes.buttonHeightM,
              decoration: const BoxDecoration(
                gradient: AppColors.brandGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                size: AppSizes.iconM,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
