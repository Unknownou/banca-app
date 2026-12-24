import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../cache/account_scoped_list.dart';
import '../models/product.dart';
import 'auth_provider.dart';

/// Os produtos que a conta viu, guardados no telemóvel e separados por conta.
final recentlyViewedProvider =
    StateNotifierProvider<RecentlyViewedNotifier, List<Product>>((ref) {
      final vistos = RecentlyViewedNotifier(
        userId: ref.read(currentUserIdProvider),
      );
      ref.listen<String?>(currentUserIdProvider, vistos.mudouConta);
      return vistos;
    });

class RecentlyViewedNotifier extends AccountScopedList<Product> {
  RecentlyViewedNotifier({super.userId, super.prefs})
    : super(name: 'vistos', limit: _maxItems);

  static const _maxItems = 10;

  @override
  String encode(Product item) => jsonEncode(item.toJson());

  @override
  Product? decode(String raw) =>
      Product.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));

  @override
  Object identity(Product item) => item.id;

  void addProduct(Product product) => colocarNoInicio(product);

  void clear() => esvaziar();
}
