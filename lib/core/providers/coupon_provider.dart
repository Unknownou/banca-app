import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/mock/mock_coupons.dart';
import '../models/coupon.dart';

final availableCouponsProvider = Provider<List<Coupon>>((ref) {
  return mockCoupons.where((c) => c.isValid).toList();
});

final appliedCouponProvider = StateNotifierProvider<AppliedCouponNotifier, Coupon?>((ref) {
  return AppliedCouponNotifier();
});

class AppliedCouponNotifier extends StateNotifier<Coupon?> {
  AppliedCouponNotifier() : super(null);

  String? applyCoupon(String code, double orderTotal, double deliveryFee) {
    final coupon = mockCoupons.where((c) => c.code.toUpperCase() == code.toUpperCase()).firstOrNull;

    if (coupon == null) return 'Cupão não encontrado';
    if (!coupon.isValid) return 'Cupão expirado ou inválido';
    if (coupon.minOrderAmount != null && orderTotal < coupon.minOrderAmount!) {
      return 'Pedido mínimo de ${coupon.minOrderAmount!.toStringAsFixed(0)} MT';
    }

    state = coupon;
    return null;
  }

  void removeCoupon() {
    state = null;
  }

  double getDiscount(double orderTotal, double deliveryFee) {
    if (state == null) return 0;
    return state!.calculateDiscount(orderTotal, deliveryFee);
  }
}
