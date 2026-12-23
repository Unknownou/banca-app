import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/auth_provider.dart';

typedef DbRow = Map<String, dynamic>;

String? _uid(Ref ref) => ref.watch(authProvider.select((a) => a.user?.id));

/// Coupons anyone can use now.
final openCouponsProvider = FutureProvider.autoDispose<List<DbRow>>((
  ref,
) async {
  final now = DateTime.now().toUtc().toIso8601String();
  return ApiClient.client
      .from('coupons')
      .select('*, seller_profile:seller_id(full_name)')
      .eq('active', true)
      .eq('approval_status', 'approved')
      .or('valid_until.is.null,valid_until.gt.$now')
      .order('created_at', ascending: false);
});

final savedCouponsProvider = FutureProvider.autoDispose<Set<String>>((
  ref,
) async {
  final uid = _uid(ref);
  if (uid == null) return {};
  final rows = await ApiClient.client
      .from('saved_coupons')
      .select('coupon_id')
      .eq('user_id', uid);
  return {for (final r in rows) r['coupon_id'] as String};
});

final myStoreCouponsProvider = FutureProvider.autoDispose<List<DbRow>>((
  ref,
) async {
  final uid = _uid(ref);
  if (uid == null) return [];
  return ApiClient.client
      .from('coupons')
      .select()
      .eq('seller_id', uid)
      .order('created_at', ascending: false);
});

final myPromotionsProvider = FutureProvider.autoDispose<List<DbRow>>((
  ref,
) async {
  final uid = _uid(ref);
  if (uid == null) return [];
  return ApiClient.client
      .from('promotions')
      .select('*, product(name)')
      .eq('seller_id', uid)
      .order('created_at', ascending: false);
});

String couponHeadline(DbRow c) {
  final value = (c['discount_value'] as num).toDouble();
  final text = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);
  return switch (c['discount_type']) {
    'percentage' => '$text% OFF',
    'fixed' => '$text MT de desconto',
    _ => 'Entrega grátis',
  };
}

String couponTerms(DbRow c) {
  final min = (c['min_purchase'] as num?) ?? 0;
  final max = c['max_discount'] as num?;
  final until = DateTime.tryParse(c['valid_until'] as String? ?? '')?.toLocal();
  return [
    if (min > 0) 'Compra mínima: ${min.toStringAsFixed(0)} MT',
    if (max != null) 'Desconto máximo: ${max.toStringAsFixed(0)} MT',
    if (until != null) 'Válido até ${until.day}/${until.month}/${until.year}',
  ].join(' · ');
}
