import '../../core/models/order.dart';

abstract class OrderRepository {
  Future<List<Order>> getAll();
  Future<List<Order>> getByBuyer(String buyerId);
  Future<List<Order>> getBySeller(String sellerId);
  Future<Order?> getById(String id);
  Future<Order> create({
    required String buyerId,
    String buyerName = '',
    required List<OrderItem> items,
    required double totalAmount,
    double deliveryFee = 250,
    double discountAmount = 0,
    required String deliveryAddress,
    required String paymentMethod,
  });
  Future<Order> updateStatus(
    String orderId,
    OrderStatus newStatus, {
    String? description,
  });
}

/// Optional capability for repositories that can push live seller-order changes.
abstract interface class SellerOrderStreamRepository {
  Stream<List<Order>> watchBySeller(String sellerId);
}
