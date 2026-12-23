import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env_config.dart';
import '../network/api_client.dart';
import 'auth_provider.dart';

/// Favourite product ids, saved in the signed-in account. Without an account
/// they live only until the app closes.
class WishlistNotifier extends StateNotifier<Set<String>> {
  WishlistNotifier({this.userId}) : super({}) {
    _load();
  }

  final String? userId;

  Future<void> _load() async {
    if (userId == null) return;
    try {
      final rows = await ApiClient.client
          .from('favorites')
          .select('product_id')
          .eq('user_id', userId!);
      if (mounted) {
        state = {...state, for (final r in rows) r['product_id'] as String};
      }
    } catch (e) {
      debugPrint('Favoritos: $e');
    }
  }

  Future<void> toggle(String productId) async {
    final before = state;
    final adding = !state.contains(productId);
    state = adding ? {...state, productId} : ({...state}..remove(productId));
    if (userId == null) return;
    try {
      final table = ApiClient.client.from('favorites');
      if (adding) {
        await table.upsert({'user_id': userId, 'product_id': productId});
      } else {
        await table.delete().eq('user_id', userId!).eq('product_id', productId);
      }
    } catch (e) {
      debugPrint('Favoritos: $e');
      if (mounted) state = before;
    }
  }

  bool isWishlisted(String productId) => state.contains(productId);

  Future<void> clear() async {
    final before = state;
    state = {};
    if (userId == null) return;
    try {
      await ApiClient.client.from('favorites').delete().eq('user_id', userId!);
    } catch (e) {
      debugPrint('Favoritos: $e');
      if (mounted) state = before;
    }
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, Set<String>>((
  ref,
) {
  final userId = EnvConfig.current.useMockData
      ? null
      : ref.watch(authProvider.select((a) => a.user?.id));
  return WishlistNotifier(userId: userId);
});

final isWishlistedProvider = Provider.family<bool, String>((ref, productId) {
  return ref.watch(wishlistProvider).contains(productId);
});
