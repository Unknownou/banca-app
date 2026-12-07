import '../../core/models/chat.dart';

abstract class ChatRepository {
  Future<List<ChatConversation>> getConversations(String userId);
  Future<ChatConversation?> getConversation(String conversationId);
  Future<ChatConversation> startConversation({
    required String buyerId,
    required String buyerName,
    required String sellerId,
    required String sellerName,
    String? productId,
    String? productName,
  });
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String text,
  });
}
