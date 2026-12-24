import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import 'auth_provider.dart';

final recentlyViewedProvider =
    StateNotifierProvider<RecentlyViewedNotifier, List<Product>>((ref) {
      final vistos = RecentlyViewedNotifier();
      // O que se viu é de quem viu: sair, ou entrar noutra conta, limpa-o. Um
      // convidado que faz login (antes era null) conserva o que já vira.
      ref.listen<String?>(currentUserIdProvider, (antes, agora) {
        if (antes != null && antes != agora) vistos.clear();
      });
      return vistos;
    });

class RecentlyViewedNotifier extends StateNotifier<List<Product>> {
  RecentlyViewedNotifier() : super([]);

  static const _maxItems = 10;

  void clear() => state = [];

  void addProduct(Product product) {
    final filtered = state.where((p) => p.id != product.id).toList();
    state = [product, ...filtered].take(_maxItems).toList();
  }
}
