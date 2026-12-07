import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';

final recentlyViewedProvider =
    StateNotifierProvider<RecentlyViewedNotifier, List<Product>>((ref) {
      return RecentlyViewedNotifier();
    });

class RecentlyViewedNotifier extends StateNotifier<List<Product>> {
  RecentlyViewedNotifier() : super([]);

  static const _maxItems = 10;

  void addProduct(Product product) {
    final filtered = state.where((p) => p.id != product.id).toList();
    state = [product, ...filtered].take(_maxItems).toList();
  }
}
