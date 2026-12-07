import 'package:flutter_riverpod/flutter_riverpod.dart';

final searchHistoryProvider =
    StateNotifierProvider<SearchHistoryNotifier, List<String>>((ref) {
      return SearchHistoryNotifier();
    });

class SearchHistoryNotifier extends StateNotifier<List<String>> {
  SearchHistoryNotifier()
    : super([
        'Smartphone',
        'Sapatos Nike',
        'Creme hidratante',
        'Mochila',
        'Fones bluetooth',
      ]);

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
