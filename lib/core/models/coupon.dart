enum CouponType { percentage, fixed, freeDelivery }

class Coupon {
  final String id;
  final String code;
  final String description;
  final CouponType type;
  final double value;
  final double? minOrderAmount;
  final double? maxDiscount;
  final DateTime expiresAt;
  final int usageLimit;
  final int usedCount;
  final bool isActive;

  const Coupon({
    required this.id,
    required this.code,
    required this.description,
    required this.type,
    required this.value,
    this.minOrderAmount,
    this.maxDiscount,
    required this.expiresAt,
    this.usageLimit = 100,
    this.usedCount = 0,
    this.isActive = true,
  });

  factory Coupon.fromJson(Map<String, dynamic> json) {
    return Coupon(
      id: json['id'] as String,
      code: json['code'] as String,
      description: json['description'] as String,
      type: CouponType.values.firstWhere((t) => t.name == json['type']),
      value: (json['value'] as num).toDouble(),
      minOrderAmount: json['min_order_amount'] != null
          ? (json['min_order_amount'] as num).toDouble()
          : null,
      maxDiscount: json['max_discount'] != null
          ? (json['max_discount'] as num).toDouble()
          : null,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      usageLimit: json['usage_limit'] as int? ?? 100,
      usedCount: json['used_count'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'description': description,
      'type': type.name,
      'value': value,
      'min_order_amount': minOrderAmount,
      'max_discount': maxDiscount,
      'expires_at': expiresAt.toIso8601String(),
      'usage_limit': usageLimit,
      'used_count': usedCount,
      'is_active': isActive,
    };
  }

  bool get isValid =>
      isActive && DateTime.now().isBefore(expiresAt) && usedCount < usageLimit;

  String get formattedValue {
    switch (type) {
      case CouponType.percentage:
        return '-${value.toInt()}%';
      case CouponType.fixed:
        return '-${value.toStringAsFixed(0)} MT';
      case CouponType.freeDelivery:
        return 'Entrega Grátis';
    }
  }

  double calculateDiscount(double orderTotal, double deliveryFee) {
    if (!isValid) return 0;
    if (minOrderAmount != null && orderTotal < minOrderAmount!) return 0;

    switch (type) {
      case CouponType.percentage:
        final discount = orderTotal * (value / 100);
        return maxDiscount != null
            ? (discount > maxDiscount! ? maxDiscount! : discount)
            : discount;
      case CouponType.fixed:
        return value > orderTotal ? orderTotal : value;
      case CouponType.freeDelivery:
        return deliveryFee;
    }
  }
}
