import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../models/chat.dart';

final chatListProvider = FutureProvider<List<ChatConversation>>((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  return repo.getConversations('u1');
});

final chatProvider =
    StateNotifierProvider<ChatNotifier, List<ChatConversation>>((ref) {
      return ChatNotifier(ref);
    });

class ChatNotifier extends StateNotifier<List<ChatConversation>> {
  final Ref _ref;

  ChatNotifier(this._ref) : super([]);

  Future<void> loadConversations(String userId) async {
    final repo = _ref.read(chatRepositoryProvider);
    state = await repo.getConversations(userId);
  }

  Future<void> sendMessage(
    String conversationId,
    String senderId,
    String senderName,
    String text,
  ) async {
    final repo = _ref.read(chatRepositoryProvider);
    await repo.sendMessage(
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      text: text,
    );

    final updated = await repo.getConversations(senderId);
    state = updated;

    _simulateReply(conversationId, senderId);
  }

  void _simulateReply(String conversationId, String userId) {
    Future.delayed(const Duration(seconds: 2), () {
      final conversation = state
          .where((c) => c.id == conversationId)
          .firstOrNull;
      if (conversation == null) return;

      final replies = [
        'Obrigado pela mensagem! Vou verificar e respondo já.',
        'Claro, sem problema! Pode contar connosco.',
        'Excelente escolha! Posso ajudar com mais alguma coisa?',
        'Sim, temos disponível. Faça o pedido quando quiser!',
      ];
      final reply = replies[DateTime.now().second % replies.length];

      final replyMessage = ChatMessage(
        id: 'mr${DateTime.now().millisecondsSinceEpoch}',
        senderId: conversation.sellerId,
        senderName: conversation.sellerName,
        text: reply,
        timestamp: DateTime.now(),
      );

      final index = state.indexWhere((c) => c.id == conversationId);
      if (index < 0) return;

      final updated = state[index].copyWith(
        messages: [...state[index].messages, replyMessage],
        lastMessageAt: DateTime.now(),
      );

      final newState = List<ChatConversation>.from(state);
      newState[index] = updated;
      state = newState;
    });
  }

  Future<ChatConversation> startConversation({
    required String buyerId,
    required String buyerName,
    required String sellerId,
    required String sellerName,
    String? productId,
    String? productName,
  }) async {
    final repo = _ref.read(chatRepositoryProvider);
    final conversation = await repo.startConversation(
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: sellerId,
      sellerName: sellerName,
      productId: productId,
      productName: productName,
    );

    if (!state.any((c) => c.id == conversation.id)) {
      state = [conversation, ...state];
    }
    return conversation;
  }
}

final unreadChatCountProvider = Provider<int>((ref) {
  final chats = ref.watch(chatProvider);
  return chats.where((c) => c.hasUnread).length;
});
