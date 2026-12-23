import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/order.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/order_repository.dart';
import '../../repositories/server_checkout.dart';

class SupabaseOrderRepository
    implements OrderRepository, ServerCheckout, SellerOrderStreamRepository {
  SupabaseClient get _client => ApiClient.client;

  @override
  Stream<List<Order>> watchBySeller(String sellerId) {
    final controller = StreamController<List<Order>>();
    RealtimeChannel? channel;

    Future<void> publishLatest() async {
      try {
        final orders = await getBySeller(sellerId);
        if (!controller.isClosed) controller.add(orders);
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    // Load the joined purchase_item/product data first. Realtime events then
    // trigger a fresh joined query so the UI never loses order line details.
    unawaited(publishLatest());

    channel = _client
        .channel('seller-orders-$sellerId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'purchase',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'seller_id',
            value: sellerId,
          ),
          callback: (_) => unawaited(publishLatest()),
        )
        .subscribe();

    controller.onCancel = () {
      if (channel != null) unawaited(_client.removeChannel(channel!));
    };

    return controller.stream;
  }

  @override
  Future<List<Order>> getAll() async {
    final data = await _client
        .from('purchase')
        .select('*, purchase_item(*, product(photos))')
        .order('created_at', ascending: false);

    return (data as List).map((row) => _mapRow(row)).toList();
  }

  @override
  Future<List<Order>> getByBuyer(String buyerId) async {
    final data = await _client
        .from('purchase')
        .select('*, purchase_item(*, product(photos))')
        .eq('buyer_id', buyerId)
        .order('created_at', ascending: false);

    return (data as List).map((row) => _mapRow(row)).toList();
  }

  @override
  Future<List<Order>> getBySeller(String sellerId) async {
    final data = await _client
        .from('purchase')
        .select('*, purchase_item(*, product(photos))')
        .eq('seller_id', sellerId)
        .order('created_at', ascending: false);

    return (data as List).map((row) => _mapRow(row)).toList();
  }

  @override
  Future<Order?> getById(String id) async {
    final data = await _client
        .from('purchase')
        .select('*, purchase_item(*, product(photos))')
        .eq('id', id)
        .maybeSingle();

    if (data == null) return null;
    return _mapRow(data);
  }

  // Orders are only created by the server, through [placeOrder].
  @override
  Future<Order> create({
    required String buyerId,
    String buyerName = '',
    required List<OrderItem> items,
    required double totalAmount,
    double deliveryFee = 0,
    double discountAmount = 0,
    required String deliveryAddress,
    required String paymentMethod,
  }) => throw UnsupportedError('Use placeOrder');

  List<Map<String, dynamic>> _lines(List<CartLine> lines) => [
    for (final l in lines) {'product_id': l.productId, 'quantity': l.quantity},
  ];

  @override
  Future<Quote> quote(List<CartLine> lines, String? code) async {
    final data = await _client.rpc(
      'quote_order',
      params: {'p_items': _lines(lines), 'p_code': code},
    );
    return Quote.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<void> placeOrder(
    List<CartLine> lines,
    String address,
    String? code,
    double expectedTotal,
  ) async {
    await _client.rpc(
      'place_order',
      params: {
        'p_items': _lines(lines),
        'p_address': address,
        'p_code': code,
        'p_expected_total': expectedTotal,
      },
    );
  }

  @override
  Future<void> confirmDelivery(String orderId) async {
    await _client.rpc('confirm_delivery', params: {'p_id': orderId});
  }

  // A seller can only ship or cancel; delivery is confirmed by the buyer.
  @override
  Future<Order> updateStatus(
    String orderId,
    OrderStatus newStatus, {
    String? description,
  }) async {
    switch (newStatus) {
      case OrderStatus.inTransit:
        await _client.rpc('mark_shipped', params: {'p_id': orderId});
      case OrderStatus.cancelled:
        await _client.rpc('cancel_my_sale', params: {'p_id': orderId});
      default:
        throw Exception('Estado não permitido');
    }
    return (await getById(orderId))!;
  }

  OrderStatus _parseStatus(String? status) {
    switch (status) {
      case 'pending_payment':
      case 'payment_failed':
        return OrderStatus.pending;
      case 'paid':
      case 'confirmed':
        return OrderStatus.confirmed;
      case 'preparing':
        return OrderStatus.preparing;
      case 'shipped':
        return OrderStatus.inTransit;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.pending;
    }
  }

  Order _mapRow(Map<String, dynamic> row) {
    final purchaseItems = row['purchase_item'] as List? ?? [];
    final items = purchaseItems.map((item) {
      final pi = item as Map<String, dynamic>;
      return OrderItem(
        productId: pi['product_id'] as String? ?? '',
        productName: pi['name'] as String? ?? '',
        productImageUrl:
            ((pi['product'] as Map?)?['photos'] as List?)?.firstOrNull
                as String? ??
            '',
        price: (pi['unit_price'] as num?)?.toDouble() ?? 0,
        quantity: pi['quantity'] as int? ?? 1,
        sellerName: '',
        sellerId: row['seller_id'] as String? ?? '',
      );
    }).toList();

    final total = (row['total'] as num?)?.toDouble() ?? 0;
    final deliveryFee = (row['delivery_fee'] as num?)?.toDouble() ?? 0;
    final id = row['id'] as String;

    return Order(
      id: id,
      orderNumber: id.substring(0, 8).toUpperCase(),
      buyerId: row['buyer_id'] as String? ?? '',
      buyerName: row['buyer_name'] as String? ?? '',
      items: items,
      totalAmount: (row['items_subtotal'] as num?)?.toDouble() ?? total,
      deliveryFee: deliveryFee,
      discountAmount: (row['discount'] as num?)?.toDouble() ?? 0,
      status: _parseStatus(row['status'] as String?),
      deliveryAddress: row['delivery_address'] as String? ?? '',
      paymentMethod: 'wallet',
      createdAt: DateTime.parse(row['created_at'] as String),
      commissionAmount: (row['commission'] as num?)?.toDouble(),
      sellerNetAmount: (row['seller_net'] as num?)?.toDouble(),
    );
  }
}
