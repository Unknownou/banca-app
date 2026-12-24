import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_provider.dart';

final searchHistoryProvider =
    StateNotifierProvider<SearchHistoryNotifier, List<String>>((ref) {
      // a new, empty list for each account on this phone
      ref.watch(authProvider.select((auth) => auth.user?.id));
      return SearchHistoryNotifier();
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
