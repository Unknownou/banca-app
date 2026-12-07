import '../../../core/models/chat.dart';
import '../../repositories/chat_repository.dart';
import '../mock_chats.dart';

class MockChatRepository implements ChatRepository {
  final List<ChatConversation> _conversations = List.from(mockChats);

  @override
  Future<List<ChatConversation>> getConversations(String userId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final list = List<ChatConversation>.from(_conversations);
    list.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    return list;
  }

  @override
  Future<ChatConversation?> getConversation(String conversationId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _conversations.firstWhere((c) => c.id == conversationId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ChatConversation> startConversation({
    required String buyerId,
    required String buyerName,
    required String sellerId,
    required String sellerName,
    String? productId,
    String? productName,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final existing = _conversations
        .where((c) => c.buyerId == buyerId && c.sellerId == sellerId)
        .firstOrNull;
    if (existing != null) return existing;

    final conversation = ChatConversation(
      id: 'chat_${DateTime.now().millisecondsSinceEpoch}',
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: sellerId,
      sellerName: sellerName,
      productId: productId,
      productName: productName,
      messages: [],
      lastMessageAt: DateTime.now(),
    );
    _conversations.insert(0, conversation);
    return conversation;
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index < 0) throw Exception('Conversa não encontrada');

    final message = ChatMessage(
      id: 'm${DateTime.now().millisecondsSinceEpoch}',
      senderId: senderId,
      senderName: senderName,
      text: text,
      timestamp: DateTime.now(),
      isRead: true,
    );

    final conversation = _conversations[index];
    _conversations[index] = conversation.copyWith(
      messages: [...conversation.messages, message],
      lastMessageAt: DateTime.now(),
    );

    return message;
  }
}
