/// Orders whose prices, discounts and payment are handled by the server.
abstract class ServerCheckout {
  /// Prices the cart. With no [code] the best eligible coupon is applied.
  Future<Quote> quote(
    List<CartLine> lines,
    String? code,
    String fulfilment, {
    String? addressId,
  });

  /// Pays from the wallet and creates one order per seller.
  Future<void> placeOrder(
    List<CartLine> lines,
    String address,
    String? code,
    double expectedTotal,
    String fulfilment, {
    String? addressId,
  });
}

typedef CartLine = ({String productId, int quantity, String? variant});

class Quote {
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;
  final String? code;

  /// Road distance, when both places have a location, and why the price rose.
  final double? deliveryKm;
  final List<String> surcharges;

  const Quote({
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    this.code,
    this.deliveryKm,
    this.surcharges = const [],
  });

  factory Quote.fromJson(Map<String, dynamic> j) => Quote(
    subtotal: (j['subtotal'] as num).toDouble(),
    deliveryFee: (j['delivery_fee'] as num).toDouble(),
    discount: (j['discount'] as num).toDouble(),
    total: (j['total'] as num).toDouble(),
    code: j['code'] as String?,
    deliveryKm: (j['delivery_info']?['km'] as num?)?.toDouble(),
    surcharges: [
      for (final w in (j['delivery_info']?['why'] as List? ?? const [])) '$w',
    ],
  );
}
