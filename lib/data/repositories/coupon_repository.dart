import '../../core/models/coupon.dart';

abstract class CouponRepository {
  Future<List<Coupon>> getAvailable();
  Future<Coupon?> getByCode(String code);
  Future<Coupon> validate(String code, double orderTotal, double deliveryFee);
}
