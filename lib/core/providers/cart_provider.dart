import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart_item.dart';
import 'auth_provider.dart';
import '../models/product.dart';

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>((ref) {
  final carrinho = CartNotifier();
  // Sair de uma conta, ou entrar noutra, esvazia o carrinho: ele é de quem o
  // encheu. Um convidado que faz login a meio da compra (antes era `null`) fica
  // com o que já tinha.
  ref.listen<String?>(currentUserIdProvider, (antes, agora) {
    if (antes != null && antes != agora) carrinho.clear();
  });
  return carrinho;
});

final cartTotalProvider = Provider<double>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold(0, (sum, item) => sum + item.totalPrice);
});

final cartItemCountProvider = Provider<int>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold(0, (sum, item) => sum + item.quantity);
});

class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super(const []);

  void addItem(Product product, {int quantity = 1, String? variant}) {
    if (!product.isActive) {
      throw StateError('Este produto não está disponível.');
    }
    if (quantity <= 0) {
      throw ArgumentError.value(
        quantity,
        'quantity',
        'A quantidade deve ser superior a zero.',
      );
    }
    if (product.stock <= 0) {
      throw StateError('Este produto não tem stock disponível.');
    }

    final existingIndex = state.indexWhere(
      (item) =>
          item.product.id == product.id && item.selectedVariant == variant,
    );
    final currentQuantity = existingIndex < 0
        ? 0
        : state[existingIndex].quantity;
    final requestedQuantity = currentQuantity + quantity;

    if (requestedQuantity > product.stock) {
      throw StateError('Stock insuficiente. Disponível: ${product.stock}.');
    }

    final updatedItem = CartItem(
      product: product,
      quantity: requestedQuantity,
      selectedVariant: variant,
    );

    if (existingIndex >= 0) {
      state = [
        ...state.sublist(0, existingIndex),
        updatedItem,
        ...state.sublist(existingIndex + 1),
      ];
    } else {
      state = [...state, updatedItem];
    }
  }

  void removeItem(String productId, {String? variant}) {
    state = state
        .where(
          (item) =>
              item.product.id != productId ||
              (variant != null && item.selectedVariant != variant),
        )
        .toList();
  }

  void updateQuantity(String productId, int quantity, {String? variant}) {
    final index = state.indexWhere(
      (item) =>
          item.product.id == productId &&
          (variant == null || item.selectedVariant == variant),
    );
    if (index < 0) return;

    if (quantity <= 0) {
      state = [...state.sublist(0, index), ...state.sublist(index + 1)];
      return;
    }

    final item = state[index];
    if (quantity > item.product.stock) {
      throw StateError(
        'Stock insuficiente. Disponível: ${item.product.stock}.',
      );
    }

    state = [
      ...state.sublist(0, index),
      item.copyWith(quantity: quantity),
      ...state.sublist(index + 1),
    ];
  }

  void clear() {
    state = const [];
  }
}
