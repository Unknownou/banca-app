import '../../core/models/order.dart';
import '../mock/mock_orders.dart';

class OrderRepository {
  final List<Order> _orders = List<Order>.from(mockOrders);
  int _counter = 12348;

  Future<List<Order>> getAll() async {
    await Future.delayed(const Duration(milliseconds: 300));
    final orders = List<Order>.from(_orders);
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<Order>.unmodifiable(orders);
  }

  Future<List<Order>> getByBuyer(String buyerId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final orders = _orders.where((order) => order.buyerId == buyerId).toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<Order>.unmodifiable(orders);
  }

  Future<List<Order>> getBySeller(String sellerId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final orders = _orders.where((order) =>
        order.items.any((item) => item.sellerId == sellerId)).toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<Order>.unmodifiable(orders);
  }

  Future<Order?> getById(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  Future<Order> create({
    required String buyerId,
    required List<OrderItem> items,
    required double totalAmount,
    double deliveryFee = 250,
    double discountAmount = 0,
    required String deliveryAddress,
    required String paymentMethod,
  }) async {
    _validateOrderInput(
      buyerId: buyerId,
      items: items,
      totalAmount: totalAmount,
      deliveryAddress: deliveryAddress,
      paymentMethod: paymentMethod,
      deliveryFee: deliveryFee,
      discountAmount: discountAmount,
    );
    await Future.delayed(const Duration(milliseconds: 500));

    final subtotal = items.fold<double>(
      0,
      (sum, item) => sum + item.totalPrice,
    );
    if ((subtotal - totalAmount).abs() > 0.01) {
      throw ArgumentError('O total da encomenda não corresponde à soma dos artigos.');
    }

    _counter++;
    final now = DateTime.now();
    final order = Order(
      id: 'o${now.microsecondsSinceEpoch}',
      orderNumber: 'BANCA$_counter',
      buyerId: buyerId,
      items: List<OrderItem>.unmodifiable(items),
      totalAmount: subtotal,
      deliveryFee: deliveryFee,
      discountAmount: discountAmount,
      status: OrderStatus.pending,
      deliveryAddress: deliveryAddress.trim(),
      paymentMethod: paymentMethod.trim(),
      createdAt: now,
      statusHistory: [
        OrderStatusUpdate(
          status: OrderStatus.pending,
          timestamp: now,
          description: 'Pedido recebido',
        ),
      ],
    );
    _orders.add(order);
    return order;
  }

  Future<Order> updateStatus(
    String orderId,
    OrderStatus newStatus, {
    String? description,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index < 0) throw StateError('Encomenda não encontrada: $orderId');

    final order = _orders[index];
    if (!_canTransition(order.status, newStatus)) {
      throw StateError(
        'Não é possível alterar o estado de "${order.status.label}" para "${newStatus.label}".',
      );
    }

    final now = DateTime.now();
    final updated = order.copyWith(
      status: newStatus,
      statusHistory: [
        ...order.statusHistory,
        OrderStatusUpdate(
          status: newStatus,
          timestamp: now,
          description: description?.trim().isEmpty == true ? null : description?.trim(),
        ),
      ],
    );
    _orders[index] = updated;
    return updated;
  }

  void _validateOrderInput({
    required String buyerId,
    required List<OrderItem> items,
    required double totalAmount,
    required String deliveryAddress,
    required String paymentMethod,
    required double deliveryFee,
    required double discountAmount,
  }) {
    if (buyerId.trim().isEmpty ||
        deliveryAddress.trim().isEmpty ||
        paymentMethod.trim().isEmpty) {
      throw ArgumentError('Comprador, endereço e método de pagamento são obrigatórios.');
    }
    if (items.isEmpty) throw ArgumentError('Não é possível criar uma encomenda sem artigos.');
    if (!totalAmount.isFinite || totalAmount <= 0) {
      throw ArgumentError.value(totalAmount, 'totalAmount', 'O total deve ser superior a zero.');
    }
    if (!deliveryFee.isFinite || deliveryFee < 0 ||
        !discountAmount.isFinite || discountAmount < 0 ||
        discountAmount > totalAmount + deliveryFee) {
      throw ArgumentError('Os portes ou o desconto são inválidos.');
    }
    for (final item in items) {
      if (item.productId.trim().isEmpty ||
          item.productName.trim().isEmpty ||
          item.sellerId.trim().isEmpty ||
          item.quantity <= 0 ||
          !item.price.isFinite ||
          item.price <= 0) {
        throw ArgumentError('A encomenda contém um artigo com dados inválidos.');
      }
    }
  }

  bool _canTransition(OrderStatus current, OrderStatus next) {
    if (current == next) return false;
    switch (current) {
      case OrderStatus.pending:
        return next == OrderStatus.confirmed || next == OrderStatus.cancelled;
      case OrderStatus.confirmed:
        return next == OrderStatus.preparing || next == OrderStatus.cancelled;
      case OrderStatus.preparing:
        return next == OrderStatus.inTransit || next == OrderStatus.cancelled;
      case OrderStatus.inTransit:
        return next == OrderStatus.delivered;
      case OrderStatus.delivered:
      case OrderStatus.cancelled:
        return false;
    }
  }
}
