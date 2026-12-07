class Order {
  final String id;
  final String orderNumber;
  final String buyerId;
  final List<OrderItem> items;
  final double totalAmount;
  final double deliveryFee;
  final double discountAmount;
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
    this.buyerId = 'u1',
    required this.items,
    required this.totalAmount,
    this.deliveryFee = 250,
    this.discountAmount = 0,
    required this.status,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.createdAt,
    this.statusHistory = const [],
    this.estimatedDeliveryDaysMin = 2,
    this.estimatedDeliveryDaysMax = 5,
  });

  String get formattedTotal => '${totalAmount.toStringAsFixed(0)} MT';
  String get formattedDeliveryFee => '${deliveryFee.toStringAsFixed(0)} MT';
  double get grandTotal => (totalAmount + deliveryFee - discountAmount).clamp(0, double.infinity).toDouble();
  String get formattedGrandTotal => '${grandTotal.toStringAsFixed(0)} MT';

  Order copyWith({
    String? id,
    String? orderNumber,
    String? buyerId,
    List<OrderItem>? items,
    double? totalAmount,
    double? deliveryFee,
    double? discountAmount,
    OrderStatus? status,
    String? deliveryAddress,
    String? paymentMethod,
    DateTime? createdAt,
    List<OrderStatusUpdate>? statusHistory,
    int? estimatedDeliveryDaysMin,
    int? estimatedDeliveryDaysMax,
  }) {
    return Order(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      buyerId: buyerId ?? this.buyerId,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      discountAmount: discountAmount ?? this.discountAmount,
      status: status ?? this.status,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt ?? this.createdAt,
      statusHistory: statusHistory ?? this.statusHistory,
      estimatedDeliveryDaysMin: estimatedDeliveryDaysMin ?? this.estimatedDeliveryDaysMin,
      estimatedDeliveryDaysMax: estimatedDeliveryDaysMax ?? this.estimatedDeliveryDaysMax,
    );
  }
}

class OrderItem {
  final String productId;
  final String productName;
  final String productImageUrl;
  final double price;
  final int quantity;
  final String sellerName;
  final String sellerId;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.productImageUrl,
    required this.price,
    required this.quantity,
    required this.sellerName,
    this.sellerId = 's1',
  });

  double get totalPrice => price * quantity;
  String get formattedPrice => '${price.toStringAsFixed(0)} MT';
  String get formattedTotal => '${totalPrice.toStringAsFixed(0)} MT';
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
