import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/local_notification_service.dart';
import '../../../core/services/preferences_service.dart';
import '../../meet/data/mock_profiles.dart';
import '../../meet/models/user_profile.dart';
import '../../onboarding/models/interest_item.dart';
import '../models/chat_message.dart';
import '../models/chat_thread.dart';

/// Feature-first provider managing the clean unified inbox, unified chat UI,
/// persistence, multi-turn contextual replies, and Just-in-Time notifications.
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
    _restoreOrSeedThreads();
  }

  static const String supportThreadId = 'vmp_support';

  static const List<String> _supportReplies = <String>[
    'Thanks for reaching out! Our team got your note — and notice both Support and Match chats share this exact same unified VMP chat component.',
    'Got it! We\'ve logged your feedback. By keeping Support inside the same thread UI as matches, the app stays lighter and feels more consistent.',
    'Always happy to help! If you want to test Day-1 push alerts too, open any match thread and tap the bell icon in the header.',
  ];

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

  /// Per-thread gate so unmessaged match chats never display a premature
  /// "Don't miss their reply" prompt.
  bool shouldShowJitPromptFor(String threadId) {
    if (_promptState != NotificationPromptState.notAsked) return false;
    final thread = _threads[threadId];
    if (thread == null || thread.type != ThreadType.match) return false;
    return thread.hasUserMessage;
  }

  int get totalUnreadCount =>
      _threads.values.fold(0, (sum, thread) => sum + thread.unreadCount);

  List<ChatThread> get allThreads {
    final list = _threads.values.toList();
    list.sort((a, b) {
      final timeA =
          a.lastMessage?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final timeB =
          b.lastMessage?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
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
    _persistState();
    notifyListeners();
  }

  ChatThread? threadById(String threadId) => _threads[threadId];
  bool isTyping(String threadId) => _typingByThread[threadId] ?? false;

  UserProfile? _findMockProfile(String id) {
    for (final profile in MockProfiles.all) {
      if (profile.id == id) return profile;
    }
    return null;
  }

  void _restoreOrSeedThreads() {
    final data = _preferences?.chatStateJson;
    if (data == null) {
      _seedInitialThreads();
      return;
    }

    try {
      final rawThreads = data['threads'];
      if (rawThreads is List) {
        for (final entry in rawThreads) {
          if (entry is! Map) continue;
          final thread = ChatThread.fromJson(
            Map<String, dynamic>.from(entry),
            profileLookup: _findMockProfile,
          );
          if (thread.id.isNotEmpty) {
            _threads[thread.id] = thread;
          }
        }
      }
      _hasSentFirstMatchMessage =
          data['hasSentFirstMatchMessage'] as bool? ?? false;
      _lastActiveMatchThreadId = data['lastActiveMatchThreadId'] as String?;
      _messageSeq = (data['messageSeq'] as num?)?.toInt() ?? 0;
    } on Object {
      _threads.clear();
    }

    if (!_threads.containsKey(supportThreadId)) {
      _seedInitialThreads();
    }
  }

  void _persistState() {
    final prefs = _preferences;
    if (prefs == null) return;
    final payload = <String, dynamic>{
      'hasSentFirstMatchMessage': _hasSentFirstMatchMessage,
      'lastActiveMatchThreadId': _lastActiveMatchThreadId,
      'messageSeq': _messageSeq,
      'threads': _threads.values.map((t) => t.toJson()).toList(growable: false),
    };
    unawaited(prefs.setChatStateJson(payload));
  }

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
    _persistState();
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
      _persistState();
      notifyListeners();
      return profile.id;
    }

    _threads[profile.id] = ChatThread(
      id: profile.id,
      type: ThreadType.match,
      title: profile.name,
      subtitle:
          '${profile.area} · ${profile.distanceKm} km · ${profile.lastActiveLabel}',
      avatarAsset: profile.avatarAsset,
      isVerified: profile.isFaceVerified,
      isOnline: profile.isActiveNow,
      sharedInterestIds: sharedIds,
      profile: profile,
      messages: const <ChatMessage>[],
    );
    _persistState();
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

    final updatedThread = thread.copyWith(
      messages: [...thread.messages, msg],
      unreadCount: 0,
    );
    _threads[threadId] = updatedThread;

    if (thread.type == ThreadType.match) {
      _hasSentFirstMatchMessage = true;
      _lastActiveMatchThreadId = threadId;
    }

    _typingByThread[threadId] = true;
    _persistState();
    notifyListeners();

    final replyText = _generateContextualReply(updatedThread, trimmed);
    late final Timer timer;
    timer = Timer(const Duration(milliseconds: 1400), () {
      _activeTimers.remove(timer);
      _appendIncomingReply(
        threadId: threadId,
        replyText: replyText,
        scheduleNotificationIfGranted: thread.type == ThreadType.match,
      );
    });
    _activeTimers.add(timer);
  }

  String _generateContextualReply(ChatThread thread, String userText) {
    final alreadySent = thread.messages
        .where((m) => !m.isFromMe)
        .map((m) => m.text)
        .toSet();

    if (thread.isSupport) {
      for (final candidate in _supportReplies) {
        if (!alreadySent.contains(candidate)) return candidate;
      }
      final turn = thread.messages.where((m) => m.isFromMe).length;
      return 'Noted (msg #$turn)! Our demo support team is here whenever you want to compare this unified thread UI with match chats.';
    }

    final profile = thread.profile;
    if (profile == null) {
      const generic = <String>[
        'Hey! Nice to hear from you — how is your day going?',
        'Totally! What plans do you have for the weekend?',
        'Sounds fun! Tell me a little more about that.',
      ];
      for (final candidate in generic) {
        if (!alreadySent.contains(candidate)) return candidate;
      }
      return 'Haha love that energy — what should we chat about next?';
    }

    final lower = userText.toLowerCase();

    // 1. Keyword match on the user's latest message for natural multi-turn flow.
    const keywordMap = <String, List<String>>{
      'coffee': ['coffee', 'latte', 'espresso', 'cafe', 'brew', 'caffeine'],
      'travel': ['travel', 'trip', 'sylhet', 'sajek', 'cox', 'tour', 'road'],
      'tech': ['tech', 'app', 'code', 'flutter', 'android', 'ai', 'build'],
      'cricket': ['cricket', 't20', 'test', 'match', 'stadium', 'bd'],
      'music': ['music', 'song', 'playlist', 'band', 'coke studio', 'indie'],
      'photography': ['photo', 'camera', 'sunset', 'golden', 'shoot', 'lens'],
      'gaming': ['game', 'gaming', 'valorant', 'fifa', 'pc', 'console'],
      'movies': ['movie', 'film', 'watch', 'dune', 'interstellar', 'cinema'],
      'fitness': ['gym', 'workout', 'fitness', 'pilates', 'run', 'morning'],
      'foodie': ['food', 'eat', 'biryani', 'kacchi', 'fuchka', 'khichuri'],
    };

    for (final entry in keywordMap.entries) {
      if (entry.value.any(lower.contains)) {
        final reply = profile.simulatedReplies[entry.key];
        if (reply != null && !alreadySent.contains(reply)) return reply;
      }
    }

    // 2. Unused shared-interest reply.
    for (final interestId in thread.sharedInterestIds) {
      final contextual = profile.simulatedReplies[interestId];
      if (contextual != null && !alreadySent.contains(contextual)) {
        return contextual;
      }
    }

    // 3. Any other unused profile interest reply.
    for (final reply in profile.simulatedReplies.values) {
      if (!alreadySent.contains(reply)) return reply;
    }

    // 4. Fallback + multi-turn conversational follow-ups (never repeat verbatim).
    if (!alreadySent.contains(profile.fallbackReply)) {
      return profile.fallbackReply;
    }

    final followUps = <String>[
      'That actually sounds awesome! Usually free around ${profile.area} on weekends if you ever want to hang out.',
      'Haha fair point! What\'s been the highlight of your week so far?',
      'Love talking with someone who actually keeps the conversation going. What do you do to unwind after work?',
      'Good taste! I\'ll definitely keep that recommendation in mind next time I\'m around ${profile.area}.',
    ];
    for (final candidate in followUps) {
      if (!alreadySent.contains(candidate)) return candidate;
    }

    final turn = thread.messages.where((m) => m.isFromMe).length;
    return 'Sounds great! (#$turn) Always fun chatting with you — what\'s next on your list today?';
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
    _persistState();
    notifyListeners();

    // Only auto-fire background notifications when the user isn't actively
    // viewing the thread (demo 5s push on JIT enable still fires normally).
    if (scheduleNotificationIfGranted && notificationsEnabled && !isOpen) {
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
    final preview = thread.lastMessage != null && !thread.lastMessage!.isFromMe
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

    late final Timer timer;
    timer = Timer(delay, () {
      _activeTimers.remove(timer);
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
    _messageSeq = 0;
    _promptState = NotificationPromptState.notAsked;
    _seedInitialThreads();
    notifyListeners();
    await _preferences?.clearChatState();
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
