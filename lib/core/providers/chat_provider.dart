import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/mock/mock_chats.dart';
import '../models/chat.dart';

final chatProvider = StateNotifierProvider<ChatNotifier, List<ChatConversation>>((ref) {
  return ChatNotifier();
});

class ChatNotifier extends StateNotifier<List<ChatConversation>> {
  ChatNotifier() : super(List.from(mockChats));

  void sendMessage(String conversationId, String senderId, String senderName, String text) {
    final index = state.indexWhere((c) => c.id == conversationId);
    if (index < 0) return;

    final conversation = state[index];
    final newMessage = ChatMessage(
      id: 'm${DateTime.now().millisecondsSinceEpoch}',
      senderId: senderId,
      senderName: senderName,
      text: text,
      timestamp: DateTime.now(),
      isRead: true,
    );

    final updated = conversation.copyWith(
      messages: [...conversation.messages, newMessage],
      lastMessageAt: DateTime.now(),
    );

    final newState = List<ChatConversation>.from(state);
    newState[index] = updated;
    newState.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    state = newState;

    _simulateReply(conversationId, conversation.sellerName);
  }

  void _simulateReply(String conversationId, String sellerName) {
    Future.delayed(const Duration(seconds: 2), () {
      final index = state.indexWhere((c) => c.id == conversationId);
      if (index < 0) return;

      final replies = [
        'Obrigado pela mensagem! Vou verificar e respondo já.',
        'Claro, sem problema! Pode contar connosco.',
        'Excelente escolha! Posso ajudar com mais alguma coisa?',
        'Sim, temos disponível. Faça o pedido quando quiser!',
      ];
      final reply = replies[DateTime.now().second % replies.length];

      final conversation = state[index];
      final replyMessage = ChatMessage(
        id: 'mr${DateTime.now().millisecondsSinceEpoch}',
        senderId: conversation.sellerId,
        senderName: sellerName,
        text: reply,
        timestamp: DateTime.now(),
      );

      final updated = conversation.copyWith(
        messages: [...conversation.messages, replyMessage],
        lastMessageAt: DateTime.now(),
      );

      final newState = List<ChatConversation>.from(state);
      newState[index] = updated;
      state = newState;
    });
  }

  ChatConversation startConversation({
    required String buyerId,
    required String buyerName,
    required String sellerId,
    required String sellerName,
    String? productId,
    String? productName,
  }) {
    final existing = state.where((c) => c.buyerId == buyerId && c.sellerId == sellerId).firstOrNull;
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

    state = [conversation, ...state];
    return conversation;
  }
}

final unreadChatCountProvider = Provider<int>((ref) {
  final chats = ref.watch(chatProvider);
  return chats.where((c) => c.hasUnread).length;
});
