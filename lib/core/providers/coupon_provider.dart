import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../models/coupon.dart';

final availableCouponsProvider = FutureProvider<List<Coupon>>((ref) {
  final repo = ref.watch(couponRepositoryProvider);
  return repo.getAvailable();
});

final appliedCouponProvider =
    StateNotifierProvider<AppliedCouponNotifier, Coupon?>((ref) {
      return AppliedCouponNotifier(ref);
    });

class AppliedCouponNotifier extends StateNotifier<Coupon?> {
  final Ref _ref;

  AppliedCouponNotifier(this._ref) : super(null);

  Future<String?> applyCoupon(
    String code,
    double orderTotal,
    double deliveryFee,
  ) async {
    try {
      final repo = _ref.read(couponRepositoryProvider);
      final coupon = await repo.validate(code, orderTotal, deliveryFee);
      state = coupon;
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  void removeCoupon() {
    state = null;
  }

  double getDiscount(double orderTotal, double deliveryFee) {
    if (state == null) return 0;
    return state!.calculateDiscount(orderTotal, deliveryFee);
  }
}
