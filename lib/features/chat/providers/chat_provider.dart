import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/local_notification_service.dart';
import '../../../core/services/preferences_service.dart';
import '../../meet/models/user_profile.dart';
import '../../onboarding/models/interest_item.dart';
import '../models/chat_message.dart';
import '../models/chat_thread.dart';

/// Feature-first provider managing the clean unified inbox, unified chat UI,
/// simulated contextual replies, and Just-in-Time Android local notifications.
class ChatProvider extends ChangeNotifier {
  ChatProvider({
    PreferencesService? preferences,
    LocalNotificationService? notificationService,
  }) : _preferences = preferences,
       _notifications =
           notificationService ?? LocalNotificationService.instance,
       _promptState =
           preferences?.notificationPromptState ??
           NotificationPromptState.notAsked {
    _seedInitialThreads();
  }

  static const String supportThreadId = 'vmp_support';

  final PreferencesService? _preferences;
  final LocalNotificationService _notifications;

  final Map<String, ChatThread> _threads = <String, ChatThread>{};
  final Map<String, bool> _typingByThread = <String, bool>{};
  final List<Timer> _activeTimers = <Timer>[];

  NotificationPromptState _promptState;
  bool _hasSentFirstMatchMessage = false;
  bool _autoPushScheduled = false;
  String? _currentlyOpenThreadId;
  String? _lastActiveMatchThreadId;
  int _messageSeq = 0;
  int _notificationIdSeq = 100;

  NotificationPromptState get promptState => _promptState;
  bool get hasSentFirstMatchMessage => _hasSentFirstMatchMessage;
  bool get autoPushScheduled => _autoPushScheduled;
  String? get lastActiveMatchThreadId => _lastActiveMatchThreadId;

  bool get notificationsEnabled =>
      _promptState == NotificationPromptState.granted;

  bool get shouldShowJitPrompt =>
      _hasSentFirstMatchMessage &&
      _promptState == NotificationPromptState.notAsked;

  int get totalUnreadCount =>
      _threads.values.fold(0, (sum, thread) => sum + thread.unreadCount);

  List<ChatThread> get allThreads {
    final list = _threads.values.toList();
    list.sort((a, b) {
      final timeA = a.lastMessage?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final timeB = b.lastMessage?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return timeB.compareTo(timeA);
    });
    return list;
  }

  List<ChatThread> filteredThreads(int filterIndex) {
    final sorted = allThreads;
    if (filterIndex == 1) {
      return sorted.where((t) => t.type == ThreadType.match).toList();
    }
    if (filterIndex == 2) {
      return sorted.where((t) => t.type == ThreadType.support).toList();
    }
    return sorted;
  }

  /// Unmessaged match threads displayed in the horizontal "New Matches" rail.
  List<ChatThread> get newMatchThreads {
    return _threads.values
        .where((t) => t.type == ThreadType.match && t.messages.isEmpty)
        .toList(growable: false);
  }

  /// Active conversation rows (Support + messaged match threads).
  List<ChatThread> conversationThreads(int filterIndex) {
    return filteredThreads(filterIndex)
        .where((t) => t.isSupport || t.messages.isNotEmpty)
        .toList(growable: false);
  }

  /// Removes a match thread only when it has no messages (used on Rewind).
  void removeUnmessagedMatchThread(String threadId) {
    final thread = _threads[threadId];
    if (thread == null ||
        thread.type != ThreadType.match ||
        thread.messages.isNotEmpty) {
      return;
    }
    _threads.remove(threadId);
    if (_lastActiveMatchThreadId == threadId) {
      _lastActiveMatchThreadId = null;
    }
    notifyListeners();
  }

  ChatThread? threadById(String threadId) => _threads[threadId];
  bool isTyping(String threadId) => _typingByThread[threadId] ?? false;

  void _seedInitialThreads() {
    _threads[supportThreadId] = ChatThread(
      id: supportThreadId,
      type: ThreadType.support,
      title: 'VMP Support',
      subtitle: 'Official Support · Unified Chat UI',
      isVerified: true,
      isOnline: true,
      unreadCount: 1,
      messages: [
        ChatMessage(
          id: 'support_welcome_1',
          threadId: supportThreadId,
          text:
              'Hey! Welcome to VMP. Need help with matches, verification, or safety? Reply right here — same clean chat experience as your matches.',
          isFromMe: false,
          sentAt: DateTime.now().subtract(const Duration(minutes: 12)),
        ),
      ],
    );
  }

  void setOpenThread(String? threadId) {
    _currentlyOpenThreadId = threadId;
    if (threadId != null) {
      markThreadRead(threadId);
    }
  }

  void markThreadRead(String threadId) {
    final thread = _threads[threadId];
    if (thread == null || thread.unreadCount == 0) return;
    _threads[threadId] = thread.copyWith(unreadCount: 0);
    notifyListeners();
  }

  String openOrCreateThreadForProfile(
    UserProfile profile,
    Set<String> userInterests,
  ) {
    final sharedIds = profile.interests
        .where((id) => userInterests.contains(id))
        .toList(growable: false);

    final existing = _threads[profile.id];
    if (existing != null) {
      _threads[profile.id] = existing.copyWith(
        sharedInterestIds: sharedIds,
      );
      notifyListeners();
      return profile.id;
    }

    _threads[profile.id] = ChatThread(
      id: profile.id,
      type: ThreadType.match,
      title: profile.name,
      subtitle: '${profile.area} · ${profile.distanceKm} km · ${profile.lastActiveLabel}',
      avatarAsset: profile.avatarAsset,
      isVerified: profile.isFaceVerified,
      isOnline: profile.isActiveNow,
      sharedInterestIds: sharedIds,
      profile: profile,
      messages: const <ChatMessage>[],
    );
    notifyListeners();
    return profile.id;
  }

  Future<void> sendMessage({
    required String threadId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final thread = _threads[threadId];
    if (thread == null) return;

    final msg = ChatMessage(
      id: 'm_${++_messageSeq}',
      threadId: threadId,
      text: trimmed,
      isFromMe: true,
      sentAt: DateTime.now(),
    );

    _threads[threadId] = thread.copyWith(
      messages: [...thread.messages, msg],
      unreadCount: 0,
    );

    if (thread.type == ThreadType.match) {
      _hasSentFirstMatchMessage = true;
      _lastActiveMatchThreadId = threadId;
    }

    _typingByThread[threadId] = true;
    notifyListeners();

    final replyText = _generateContextualReply(thread);
    final timer = Timer(const Duration(milliseconds: 1400), () {
      _appendIncomingReply(
        threadId: threadId,
        replyText: replyText,
        scheduleNotificationIfGranted: thread.type == ThreadType.match,
      );
    });
    _activeTimers.add(timer);
  }

  String _generateContextualReply(ChatThread thread) {
    if (thread.isSupport) {
      return 'Thanks for reaching out! Our team got your note — and notice both Support and Match chats now use this exact same unified VMP chat component.';
    }
    final profile = thread.profile;
    if (profile == null) {
      return 'Hey! Nice to hear from you — how is your day going?';
    }
    for (final interestId in thread.sharedInterestIds) {
      final contextual = profile.simulatedReplies[interestId];
      if (contextual != null) return contextual;
    }
    return profile.fallbackReply;
  }

  void _appendIncomingReply({
    required String threadId,
    required String replyText,
    required bool scheduleNotificationIfGranted,
  }) {
    final thread = _threads[threadId];
    if (thread == null) return;

    final incoming = ChatMessage(
      id: 'r_${++_messageSeq}',
      threadId: threadId,
      text: replyText,
      isFromMe: false,
      sentAt: DateTime.now(),
    );

    final isOpen = _currentlyOpenThreadId == threadId;
    _typingByThread[threadId] = false;
    _threads[threadId] = thread.copyWith(
      messages: [...thread.messages, incoming],
      unreadCount: isOpen ? 0 : thread.unreadCount + 1,
    );
    notifyListeners();

    if (scheduleNotificationIfGranted && notificationsEnabled) {
      _scheduleRealLocalNotification(
        threadId: threadId,
        delay: const Duration(seconds: 5),
        bodyOverride: replyText,
      );
    }
  }

  Future<NotificationPermissionResult> enableJustInTimeAlerts(
    String threadId,
  ) async {
    final result = await _notifications.requestPermission();
    switch (result) {
      case NotificationPermissionResult.granted:
        _promptState = NotificationPromptState.granted;
        await _preferences?.setNotificationPromptState(_promptState);
        notifyListeners();
        _scheduleRealLocalNotification(
          threadId: threadId,
          delay: const Duration(seconds: 5),
        );
      case NotificationPermissionResult.denied:
        _promptState = NotificationPromptState.denied;
        await _preferences?.setNotificationPromptState(_promptState);
        notifyListeners();
      case NotificationPermissionResult.permanentlyDenied:
        _promptState = NotificationPromptState.permanentlyDenied;
        await _preferences?.setNotificationPromptState(_promptState);
        notifyListeners();
    }
    return result;
  }

  Future<void> dismissJustInTimeAlerts() async {
    _promptState = NotificationPromptState.dismissed;
    notifyListeners();
    await _preferences?.setNotificationPromptState(_promptState);
  }

  Future<NotificationPermissionResult> triggerDay1PushDemoNow(
    String threadId,
  ) async {
    var status = await _notifications.checkPermissionStatus();
    if (status != NotificationPermissionResult.granted) {
      status = await _notifications.requestPermission();
      _promptState = switch (status) {
        NotificationPermissionResult.granted => NotificationPromptState.granted,
        NotificationPermissionResult.denied => NotificationPromptState.denied,
        NotificationPermissionResult.permanentlyDenied =>
          NotificationPromptState.permanentlyDenied,
      };
      await _preferences?.setNotificationPromptState(_promptState);
      notifyListeners();
    } else if (_promptState != NotificationPromptState.granted) {
      _promptState = NotificationPromptState.granted;
      await _preferences?.setNotificationPromptState(_promptState);
      notifyListeners();
    }

    if (status != NotificationPermissionResult.granted) {
      return status;
    }

    final thread = _threads[threadId];
    if (thread == null) return status;

    final sharedLabels = thread.sharedInterestIds
        .map(InterestCatalog.labelFor)
        .toList(growable: false);
    final preview =
        thread.lastMessage != null && !thread.lastMessage!.isFromMe
        ? thread.lastMessage!.text
        : 'Still around ${thread.profile?.area ?? 'nearby'}? Would love to continue our chat!';

    await _notifications.showMatchReplyNotification(
      id: ++_notificationIdSeq,
      threadId: thread.id,
      senderName: thread.profile?.firstName ?? thread.title,
      sharedInterests: sharedLabels,
      messageBody: preview,
    );
    return status;
  }

  void _scheduleRealLocalNotification({
    required String threadId,
    required Duration delay,
    String? bodyOverride,
  }) {
    final thread = _threads[threadId];
    if (thread == null) return;

    _autoPushScheduled = true;
    notifyListeners();

    final timer = Timer(delay, () {
      _autoPushScheduled = false;
      final latest = _threads[threadId];
      if (latest == null) {
        notifyListeners();
        return;
      }
      final sharedLabels = latest.sharedInterestIds
          .map(InterestCatalog.labelFor)
          .toList(growable: false);
      final body =
          bodyOverride ??
          (latest.lastMessage != null && !latest.lastMessage!.isFromMe
              ? latest.lastMessage!.text
              : 'Replied to your icebreaker — tap to open the chat!');
      _notifications.showMatchReplyNotification(
        id: ++_notificationIdSeq,
        threadId: latest.id,
        senderName: latest.profile?.firstName ?? latest.title,
        sharedInterests: sharedLabels,
        messageBody: body,
      );
      notifyListeners();
    });
    _activeTimers.add(timer);
  }

  Future<void> reset() async {
    for (final timer in _activeTimers) {
      timer.cancel();
    }
    _activeTimers.clear();
    _threads.clear();
    _typingByThread.clear();
    _hasSentFirstMatchMessage = false;
    _autoPushScheduled = false;
    _currentlyOpenThreadId = null;
    _lastActiveMatchThreadId = null;
    _promptState = NotificationPromptState.notAsked;
    _seedInitialThreads();
    notifyListeners();
    await _preferences?.setNotificationPromptState(
      NotificationPromptState.notAsked,
    );
  }

  @override
  void dispose() {
    for (final timer in _activeTimers) {
      timer.cancel();
    }
    _activeTimers.clear();
    super.dispose();
  }
}
