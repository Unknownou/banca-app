import '../../../core/models/order.dart';
import '../../repositories/order_repository.dart';
import '../mock_orders.dart';

class MockOrderRepository implements OrderRepository {
  final List<Order> _orders = List.from(mockOrders);
  int _counter = 12348;

  @override
  Future<List<Order>> getAll() async {
    await Future.delayed(const Duration(milliseconds: 300));
    final orders = List<Order>.from(_orders);
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  @override
  Future<List<Order>> getByBuyer(String buyerId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final orders = _orders.where((o) => o.buyerId == buyerId).toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  @override
  Future<List<Order>> getBySeller(String sellerId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final orders = _orders
        .where((o) => o.items.any((item) => item.sellerId == sellerId))
        .toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  @override
  Future<Order?> getById(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Order> create({
    required String buyerId,
    String buyerName = '',
    required List<OrderItem> items,
    required double totalAmount,
    double deliveryFee = 250,
    double discountAmount = 0,
    required String deliveryAddress,
    required String paymentMethod,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _counter++;
    final order = Order(
      id: 'o${DateTime.now().millisecondsSinceEpoch}',
      orderNumber: 'BANCA$_counter',
      buyerId: buyerId,
      buyerName: buyerName,
      items: items,
      totalAmount: totalAmount,
      deliveryFee: deliveryFee,
      discountAmount: discountAmount,
      status: OrderStatus.pending,
      deliveryAddress: deliveryAddress,
      paymentMethod: paymentMethod,
      createdAt: DateTime.now(),
      statusHistory: [
        OrderStatusUpdate(
          status: OrderStatus.pending,
          timestamp: DateTime.now(),
          description: 'Pedido recebido',
        ),
      ],
    );
    _orders.add(order);
    return order;
  }

  @override
  Future<Order> updateStatus(
    String orderId,
    OrderStatus newStatus, {
    String? description,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) throw Exception('Pedido não encontrado');

    final order = _orders[index];
    final updatedHistory = [
      ...order.statusHistory,
      OrderStatusUpdate(
        status: newStatus,
        timestamp: DateTime.now(),
        description: description,
      ),
    ];
    final updated = order.copyWith(
      status: newStatus,
      statusHistory: updatedHistory,
    );
    _orders[index] = updated;
    return updated;
  }
}
