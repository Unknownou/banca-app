import '../../../core/models/coupon.dart';
import '../../repositories/coupon_repository.dart';
import '../mock_coupons.dart';

class MockCouponRepository implements CouponRepository {
  @override
  Future<List<Coupon>> getAvailable() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return mockCoupons.where((c) => c.isValid).toList();
  }

  @override
  Future<Coupon?> getByCode(String code) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return mockCoupons
        .where((c) => c.code.toUpperCase() == code.toUpperCase())
        .firstOrNull;
  }

  @override
  Future<Coupon> validate(
    String code,
    double orderTotal,
    double deliveryFee,
  ) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final coupon = mockCoupons
        .where((c) => c.code.toUpperCase() == code.toUpperCase())
        .firstOrNull;

    if (coupon == null) throw Exception('Cupão não encontrado');
    if (!coupon.isValid) throw Exception('Cupão expirado ou inválido');
    if (coupon.minOrderAmount != null && orderTotal < coupon.minOrderAmount!) {
      throw Exception(
        'Pedido mínimo de ${coupon.minOrderAmount!.toStringAsFixed(0)} MT',
      );
    }

    return coupon;
  }
}
