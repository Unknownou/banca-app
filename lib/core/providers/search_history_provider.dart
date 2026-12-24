import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_provider.dart';

final searchHistoryProvider =
    StateNotifierProvider<SearchHistoryNotifier, List<String>>((ref) {
      final historico = SearchHistoryNotifier();
      // O que se pesquisou é de quem pesquisou: sair, ou entrar noutra conta,
      // limpa-o. Um convidado que faz login conserva o que já pesquisara.
      ref.listen<String?>(currentUserIdProvider, (antes, agora) {
        if (antes != null && antes != agora) historico.clearHistory();
      });
      return historico;
    });

class SearchHistoryNotifier extends StateNotifier<List<String>> {
  SearchHistoryNotifier() : super(const []);

  void addSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    state = [trimmed, ...state.where((s) => s != trimmed)].take(20).toList();
  }

  void removeSearch(String query) {
    state = state.where((s) => s != query).toList();
  }

  void clearHistory() {
    state = [];
  }
}
