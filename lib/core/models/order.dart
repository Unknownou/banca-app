import '../extensions/meticais.dart';

class Order {
  final String id;
  final String orderNumber;
  final String buyerId;
  final String buyerName;
  final List<OrderItem> items;
  final double totalAmount;
  final double deliveryFee;
  final double discountAmount;
  final OrderStatus status;
  final String deliveryAddress;
  final String paymentMethod;
  final DateTime createdAt;
  final double? commissionAmount;
  final double? sellerNetAmount;
  final List<OrderStatusUpdate> statusHistory;
  final int estimatedDeliveryDaysMin;
  final int estimatedDeliveryDaysMax;

  const Order({
    required this.id,
    required this.orderNumber,
    this.buyerId = 'u1',
    this.buyerName = '',
    required this.items,
    required this.totalAmount,
    this.deliveryFee = 250,
    this.discountAmount = 0,
    required this.status,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.createdAt,
    this.commissionAmount,
    this.sellerNetAmount,
    this.statusHistory = const [],
    this.estimatedDeliveryDaysMin = 2,
    this.estimatedDeliveryDaysMax = 5,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      orderNumber: json['order_number'] as String,
      buyerId: json['buyer_id'] as String? ?? 'u1',
      buyerName: json['buyer_name'] as String? ?? '',
      items: (json['items'] as List)
          .map((i) => OrderItem.fromJson(i as Map<String, dynamic>))
          .toList(),
      totalAmount: (json['total_amount'] as num).toDouble(),
      deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ?? 250,
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0,
      status: OrderStatus.values.firstWhere((s) => s.name == json['status']),
      deliveryAddress: json['delivery_address'] as String,
      paymentMethod: json['payment_method'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      commissionAmount: (json['commission'] as num?)?.toDouble(),
      sellerNetAmount: (json['seller_net'] as num?)?.toDouble(),
      statusHistory: json['status_history'] != null
          ? (json['status_history'] as List)
                .map(
                  (s) => OrderStatusUpdate.fromJson(s as Map<String, dynamic>),
                )
                .toList()
          : const [],
      estimatedDeliveryDaysMin:
          json['estimated_delivery_days_min'] as int? ?? 2,
      estimatedDeliveryDaysMax:
          json['estimated_delivery_days_max'] as int? ?? 5,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_number': orderNumber,
      'buyer_id': buyerId,
      'buyer_name': buyerName,
      'items': items.map((i) => i.toJson()).toList(),
      'total_amount': totalAmount,
      'delivery_fee': deliveryFee,
      'discount_amount': discountAmount,
      'status': status.name,
      'delivery_address': deliveryAddress,
      'payment_method': paymentMethod,
      'created_at': createdAt.toIso8601String(),
      'commission': commissionAmount,
      'seller_net': sellerNetAmount,
      'status_history': statusHistory.map((s) => s.toJson()).toList(),
      'estimated_delivery_days_min': estimatedDeliveryDaysMin,
      'estimated_delivery_days_max': estimatedDeliveryDaysMax,
    };
  }

  Meticais get totalMT => Meticais(totalAmount);
  Meticais get deliveryFeeMT => Meticais(deliveryFee);
  Meticais get grandTotalMT =>
      (totalMT + deliveryFeeMT - Meticais(discountAmount)).clampPositive();

  String get formattedTotal => totalMT.formatted;
  String get formattedDeliveryFee => deliveryFeeMT.formatted;
  String get formattedDiscount => Meticais(discountAmount).formatted;
  double get grandTotal => grandTotalMT.value;
  String get formattedGrandTotal => grandTotalMT.formatted;

  Order copyWith({
    String? id,
    String? orderNumber,
    String? buyerId,
    String? buyerName,
    List<OrderItem>? items,
    double? totalAmount,
    double? deliveryFee,
    double? discountAmount,
    OrderStatus? status,
    String? deliveryAddress,
    String? paymentMethod,
    DateTime? createdAt,
    double? commissionAmount,
    double? sellerNetAmount,
    List<OrderStatusUpdate>? statusHistory,
    int? estimatedDeliveryDaysMin,
    int? estimatedDeliveryDaysMax,
  }) {
    return Order(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      buyerId: buyerId ?? this.buyerId,
      buyerName: buyerName ?? this.buyerName,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      discountAmount: discountAmount ?? this.discountAmount,
      status: status ?? this.status,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt ?? this.createdAt,
      commissionAmount: commissionAmount ?? this.commissionAmount,
      sellerNetAmount: sellerNetAmount ?? this.sellerNetAmount,
      statusHistory: statusHistory ?? this.statusHistory,
      estimatedDeliveryDaysMin:
          estimatedDeliveryDaysMin ?? this.estimatedDeliveryDaysMin,
      estimatedDeliveryDaysMax:
          estimatedDeliveryDaysMax ?? this.estimatedDeliveryDaysMax,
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

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      productId: json['product_id'] as String,
      productName: json['product_name'] as String,
      productImageUrl: json['product_image_url'] as String,
      price: (json['price'] as num).toDouble(),
      quantity: json['quantity'] as int,
      sellerName: json['seller_name'] as String,
      sellerId: json['seller_id'] as String? ?? 's1',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'product_id': productId,
      'product_name': productName,
      'product_image_url': productImageUrl,
      'price': price,
      'quantity': quantity,
      'seller_name': sellerName,
      'seller_id': sellerId,
    };
  }

  double get totalPrice => price * quantity;
  String get formattedPrice => Meticais(price).formatted;
  String get formattedTotal => Meticais(totalPrice).formatted;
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

  factory OrderStatusUpdate.fromJson(Map<String, dynamic> json) {
    return OrderStatusUpdate(
      status: OrderStatus.values.firstWhere((s) => s.name == json['status']),
      timestamp: DateTime.parse(json['timestamp'] as String),
      description: json['description'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status.name,
      'timestamp': timestamp.toIso8601String(),
      'description': description,
    };
  }
}
