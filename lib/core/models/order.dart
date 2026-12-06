class Order {
  final String id;
  final String orderNumber;
  final List<OrderItem> items;
  final double totalAmount;
  final OrderStatus status;
  final String deliveryAddress;
  final String paymentMethod;
  final DateTime createdAt;
  final List<OrderStatusUpdate> statusHistory;
  final int estimatedDeliveryDaysMin;
  final int estimatedDeliveryDaysMax;

  const Order({
    required this.id,
    required this.orderNumber,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.createdAt,
    this.statusHistory = const [],
    this.estimatedDeliveryDaysMin = 2,
    this.estimatedDeliveryDaysMax = 5,
  });

  String get formattedTotal => '${totalAmount.toStringAsFixed(0)} MT';
}

class OrderItem {
  final String productId;
  final String productName;
  final String productImageUrl;
  final double price;
  final int quantity;
  final String sellerName;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.productImageUrl,
    required this.price,
    required this.quantity,
    required this.sellerName,
  });
}

enum OrderStatus {
  pending('Pendente'),
  confirmed('Pedido Confirmado'),
  preparing('Em Preparação'),
  inTransit('Em Trânsito'),
  delivered('Entregue'),
  cancelled('Cancelado');

  final String label;
  const OrderStatus(this.label);
}

class OrderStatusUpdate {
  final OrderStatus status;
  final DateTime timestamp;
  final String? description;

  const OrderStatusUpdate({
    required this.status,
    required this.timestamp,
    this.description,
  });
}
