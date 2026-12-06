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

  bool get isValid => isActive && DateTime.now().isBefore(expiresAt) && usedCount < usageLimit;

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
        return maxDiscount != null ? (discount > maxDiscount! ? maxDiscount! : discount) : discount;
      case CouponType.fixed:
        return value > orderTotal ? orderTotal : value;
      case CouponType.freeDelivery:
        return deliveryFee;
    }
  }
}
