class ChatConversation {
  final String id;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String? productId;
  final String? productName;
  final List<ChatMessage> messages;
  final DateTime lastMessageAt;

  const ChatConversation({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    this.productId,
    this.productName,
    required this.messages,
    required this.lastMessageAt,
  });

  String get lastMessageText => messages.isNotEmpty ? messages.last.text : '';
  bool get hasUnread => messages.any((m) => !m.isRead && m.senderId != 'u1');

  ChatConversation copyWith({
    List<ChatMessage>? messages,
    DateTime? lastMessageAt,
  }) {
    return ChatConversation(
      id: id,
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: sellerId,
      sellerName: sellerName,
      productId: productId,
      productName: productName,
      messages: messages ?? this.messages,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime timestamp;
  final bool isRead;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timestamp,
    this.isRead = false,
  });
}
