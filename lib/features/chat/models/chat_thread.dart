import '../../meet/models/user_profile.dart';
import 'chat_message.dart';

/// Unified thread type — both matches and VMP Support share one UI & model.
enum ThreadType { match, support }

/// Unified conversation thread model.
class ChatThread {
  const ChatThread({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.isVerified,
    required this.isOnline,
    required this.messages,
    this.avatarAsset,
    this.sharedInterestIds = const <String>[],
    this.unreadCount = 0,
    this.profile,
  });

  final String id;
  final ThreadType type;
  final String title;
  final String subtitle;
  final String? avatarAsset;
  final bool isVerified;
  final bool isOnline;
  final List<String> sharedInterestIds;
  final List<ChatMessage> messages;
  final int unreadCount;
  final UserProfile? profile;

  bool get isSupport => type == ThreadType.support;
  bool get hasUserMessage => messages.any((m) => m.isFromMe);
  ChatMessage? get lastMessage => messages.isEmpty ? null : messages.last;

  ChatThread copyWith({
    String? subtitle,
    List<String>? sharedInterestIds,
    List<ChatMessage>? messages,
    int? unreadCount,
  }) {
    return ChatThread(
      id: id,
      type: type,
      title: title,
      subtitle: subtitle ?? this.subtitle,
      avatarAsset: avatarAsset,
      isVerified: isVerified,
      isOnline: isOnline,
      sharedInterestIds: sharedInterestIds ?? this.sharedInterestIds,
      messages: messages ?? this.messages,
      unreadCount: unreadCount ?? this.unreadCount,
      profile: profile,
    );
  }
}
