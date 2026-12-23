/// Orders whose prices, discounts and payment are handled by the server.
abstract class ServerCheckout {
  /// Prices the cart. With no [code] the best eligible coupon is applied.
  Future<Quote> quote(List<CartLine> lines, String? code);

  /// Pays from the wallet and creates one order per seller.
  Future<void> placeOrder(
    List<CartLine> lines,
    String address,
    String? code,
    double expectedTotal,
  );

  Future<void> confirmDelivery(String orderId);
}

typedef CartLine = ({String productId, int quantity});

class Quote {
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;
  final String? code;

  const Quote({
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    this.code,
  });

  factory Quote.fromJson(Map<String, dynamic> j) => Quote(
        subtotal: (j['subtotal'] as num).toDouble(),
        deliveryFee: (j['delivery_fee'] as num).toDouble(),
        discount: (j['discount'] as num).toDouble(),
        total: (j['total'] as num).toDouble(),
        code: j['code'] as String?,
      );
}
