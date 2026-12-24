import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../cache/account_scoped_list.dart';
import 'auth_provider.dart';

/// O que a conta pesquisou, guardado no telemóvel e separado por conta.
final searchHistoryProvider =
    StateNotifierProvider<SearchHistoryNotifier, List<String>>((ref) {
      final historico = SearchHistoryNotifier(
        userId: ref.read(currentUserIdProvider),
      );
      ref.listen<String?>(currentUserIdProvider, historico.mudouConta);
      return historico;
    });

class SearchHistoryNotifier extends AccountScopedList<String> {
  SearchHistoryNotifier({super.userId, super.prefs})
    : super(name: 'pesquisas', limit: 20);

  @override
  String encode(String item) => item;

  @override
  String? decode(String raw) => raw;

  @override
  Object identity(String item) => item;

  void addSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    colocarNoInicio(trimmed);
  }

  void removeSearch(String query) => tirar((s) => s == query);

  void clearHistory() => esvaziar();
}
