/// Immutable chat message used across both Match and Support threads.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.threadId,
    required this.text,
    required this.isFromMe,
    required this.sentAt,
  });

  final String id;
  final String threadId;
  final String text;
  final bool isFromMe;
  final DateTime sentAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'threadId': threadId,
    'text': text,
    'isFromMe': isFromMe,
    'sentAt': sentAt.toIso8601String(),
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawDate = json['sentAt'];
    final parsedDate = rawDate is String
        ? DateTime.tryParse(rawDate) ?? DateTime.now()
        : DateTime.now();
    return ChatMessage(
      id: json['id'] as String? ?? '',
      threadId: json['threadId'] as String? ?? '',
      text: json['text'] as String? ?? '',
      isFromMe: json['isFromMe'] as bool? ?? false,
      sentAt: parsedDate,
    );
  }
}
