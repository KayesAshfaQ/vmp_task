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
}
