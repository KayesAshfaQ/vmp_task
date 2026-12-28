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
  bool get hasIncomingReply => messages.any((m) => !m.isFromMe);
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

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'subtitle': subtitle,
    'avatarAsset': avatarAsset,
    'isVerified': isVerified,
    'isOnline': isOnline,
    'sharedInterestIds': sharedInterestIds,
    'unreadCount': unreadCount,
    'profileId': profile?.id,
    'messages': messages.map((m) => m.toJson()).toList(growable: false),
  };

  factory ChatThread.fromJson(
    Map<String, dynamic> json, {
    UserProfile? Function(String profileId)? profileLookup,
  }) {
    final typeName = json['type'] as String? ?? ThreadType.match.name;
    final threadType = ThreadType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => ThreadType.match,
    );
    final profileId = json['profileId'] as String?;
    final resolvedProfile = (profileId != null && profileLookup != null)
        ? profileLookup(profileId)
        : null;
    final rawInterests = json['sharedInterestIds'];
    final sharedInterestIds = rawInterests is List
        ? rawInterests.whereType<String>().toList(growable: false)
        : const <String>[];
    final rawMessages = json['messages'];
    final messages = rawMessages is List
        ? rawMessages
              .whereType<Map>()
              .map(
                (entry) => ChatMessage.fromJson(Map<String, dynamic>.from(entry)),
              )
              .toList(growable: false)
        : const <ChatMessage>[];

    return ChatThread(
      id: json['id'] as String? ?? '',
      type: threadType,
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      avatarAsset: resolvedProfile?.avatarAsset ?? json['avatarAsset'] as String?,
      isVerified: json['isVerified'] as bool? ?? false,
      isOnline: json['isOnline'] as bool? ?? false,
      sharedInterestIds: sharedInterestIds,
      messages: messages,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      profile: resolvedProfile,
    );
  }
}
