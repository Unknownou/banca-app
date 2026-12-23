import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/server_checkout.dart';
import '../models/order.dart';
import 'auth_provider.dart';
import 'cart_provider.dart';

final buyerOrdersProvider = FutureProvider<List<Order>>((ref) {
  final repo = ref.watch(orderRepositoryProvider);
  final user = ref.watch(authProvider).user;
  if (user == null) return Future.value([]);
  return repo.getByBuyer(user.id);
});

final sellerOrdersProvider = FutureProvider<List<Order>>((ref) {
  final repo = ref.watch(orderRepositoryProvider);
  final user = ref.watch(authProvider).user;
  if (user == null) return Future.value([]);
  return repo.getBySeller(user.id);
});

/// Live order feed for the seller. Supabase repositories stream Postgres
/// changes; mock repositories emit the current snapshot once.
final sellerOrdersRealtimeProvider = StreamProvider.autoDispose<List<Order>>((
  ref,
) {
  final repo = ref.watch(orderRepositoryProvider);
  final user = ref.watch(authProvider).user;
  if (user == null) return Stream.value(const <Order>[]);

  if (repo is SellerOrderStreamRepository) {
    return repo.watchBySeller(user.id);
  }
  return Stream.fromFuture(repo.getBySeller(user.id));
});

final orderDetailProvider = FutureProvider.family<Order?, String>((
  ref,
  id,
) async {
  final repo = ref.watch(orderRepositoryProvider);
  final user = ref.watch(authProvider).user;
  if (user == null) return null;

  final order = await repo.getById(id);
  if (order == null) return null;

  final isBuyer = order.buyerId == user.id;
  final isSeller = order.items.any((item) => item.sellerId == user.id);
  if (!isBuyer && !isSeller) return null;
  return order;
});

class OrderActions {
  final Ref ref;

  OrderActions(this.ref);

  Future<Order> createOrder({
    required String deliveryAddress,
    required String paymentMethod,
    double deliveryFee = 250,
    double discountAmount = 0,
  }) async {
    final repo = ref.read(orderRepositoryProvider);
    final user = ref.read(authProvider).user;
    final cartItems = ref.read(cartProvider);
    final total = ref.read(cartTotalProvider);

    if (user == null) throw StateError('Utilizador não autenticado');
    if (cartItems.isEmpty) throw StateError('Carrinho vazio');

    final orderItems = cartItems
        .map(
          (item) => OrderItem(
            productId: item.product.id,
            productName: item.product.name,
            productImageUrl: item.product.imageUrls.isEmpty
                ? ''
                : item.product.imageUrls.first,
            quantity: item.quantity,
            price: item.product.price,
            sellerName: item.product.sellerName,
            sellerId: item.product.sellerId,
          ),
        )
        .toList();

    final groupedItems = <String, List<OrderItem>>{};
    for (final item in orderItems) {
      groupedItems.putIfAbsent(item.sellerId, () => []).add(item);
    }
    final createdOrders = <Order>[];
    for (final sellerItems in groupedItems.values) {
      final sellerSubtotal = sellerItems.fold<double>(
        0,
        (sum, item) => sum + item.totalPrice,
      );
      final sellerDiscount = total > 0
          ? discountAmount * (sellerSubtotal / total)
          : 0.0;
      final order = await repo.create(
        buyerId: user.id,
        buyerName: user.name,
        items: sellerItems,
        totalAmount: sellerSubtotal,
        deliveryFee: deliveryFee / groupedItems.length,
        discountAmount: sellerDiscount,
        deliveryAddress: deliveryAddress,
        paymentMethod: paymentMethod,
      );
      createdOrders.add(order);
    }
    ref.read(cartProvider.notifier).clear();
    ref.invalidate(buyerOrdersProvider);
    ref.invalidate(sellerOrdersProvider);
    ref.invalidate(sellerOrdersRealtimeProvider);
    for (final order in createdOrders) {
      ref.invalidate(orderDetailProvider(order.id));
    }
    return createdOrders.first;
  }

  /// Prices and pays on the server; the client only says what it wants.
  Future<void> checkout({
    required String deliveryAddress,
    required String? couponCode,
    required double expectedTotal,
  }) async {
    final repo = ref.read(orderRepositoryProvider) as ServerCheckout;
    final lines = [
      for (final i in ref.read(cartProvider))
        (productId: i.product.id, quantity: i.quantity),
    ];
    await repo.placeOrder(lines, deliveryAddress, couponCode, expectedTotal);
    ref.read(cartProvider.notifier).clear();
    ref.invalidate(buyerOrdersProvider);
    ref.invalidate(sellerOrdersProvider);
    ref.invalidate(sellerOrdersRealtimeProvider);
  }

  Future<void> confirmDelivery(String orderId) async {
    final repo = ref.read(orderRepositoryProvider) as ServerCheckout;
    await repo.confirmDelivery(orderId);
    ref.invalidate(buyerOrdersProvider);
    ref.invalidate(orderDetailProvider(orderId));
  }

  Future<Order> updateOrderStatus(
    String orderId,
    OrderStatus status, {
    String? description,
  }) async {
    final repo = ref.read(orderRepositoryProvider);
    final user = ref.read(authProvider).user;
    if (user == null) throw StateError('Utilizador não autenticado');

    final currentOrder = await repo.getById(orderId);
    if (currentOrder == null) {
      throw StateError('Encomenda não encontrada');
    }
    final isSeller = currentOrder.items.any((item) => item.sellerId == user.id);
    if (!isSeller) {
      throw StateError('Não tem permissões para actualizar esta encomenda.');
    }

    final order = await repo.updateStatus(
      orderId,
      status,
      description: description,
    );
    ref.invalidate(buyerOrdersProvider);
    ref.invalidate(sellerOrdersProvider);
    ref.invalidate(sellerOrdersRealtimeProvider);
    ref.invalidate(orderDetailProvider(orderId));
    return order;
  }
}

final orderActionsProvider = Provider((ref) => OrderActions(ref));
