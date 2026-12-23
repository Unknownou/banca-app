import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/order.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/order_repository.dart';

class SupabaseOrderRepository implements OrderRepository {
  SupabaseClient get _client => ApiClient.client;
  String get _userId => ApiClient.auth.currentUser!.id;

  @override
  Future<List<Order>> getAll() async {
    final data = await _client
        .from('purchase')
        .select('*, purchase_item(*)')
        .order('created_at', ascending: false);

    return (data as List).map((row) => _mapRow(row)).toList();
  }

  @override
  Future<List<Order>> getByBuyer(String buyerId) async {
    final data = await _client
        .from('purchase')
        .select('*, purchase_item(*)')
        .eq('buyer_id', buyerId)
        .order('created_at', ascending: false);

    return (data as List).map((row) => _mapRow(row)).toList();
  }

  @override
  Future<List<Order>> getBySeller(String sellerId) async {
    final data = await _client
        .from('purchase')
        .select('*, purchase_item(*)')
        .eq('seller_id', sellerId)
        .order('created_at', ascending: false);

    return (data as List).map((row) => _mapRow(row)).toList();
  }

  @override
  Future<Order?> getById(String id) async {
    final data = await _client
        .from('purchase')
        .select('*, purchase_item(*)')
        .eq('id', id)
        .maybeSingle();

    if (data == null) return null;
    return _mapRow(data);
  }

  @override
  Future<Order> create({
    required String buyerId,
    String buyerName = '',
    required List<OrderItem> items,
    required double totalAmount,
    double deliveryFee = 250,
    double discountAmount = 0,
    required String deliveryAddress,
    required String paymentMethod,
  }) async {
    final sellerId = items.first.sellerId;
    final commission = totalAmount * 0.15;
    final sellerNet = totalAmount - commission;

    final orderData = await _client
        .from('purchase')
        .insert({
          'seller_id': sellerId,
          'buyer_id': _userId,
          'buyer_name': buyerName,
          'buyer_phone': '',
          'delivery_address': deliveryAddress,
          'items_subtotal': totalAmount,
          'delivery_fee': deliveryFee,
          'total': totalAmount + deliveryFee - discountAmount,
          'commission': commission,
          'seller_net': sellerNet,
          'status': 'pending_payment',
        })
        .select()
        .single();

    final orderId = orderData['id'] as String;

    for (final item in items) {
      await _client.from('purchase_item').insert({
        'purchase_id': orderId,
        'product_id': item.productId,
        'product_name': item.productName,
        'quantity': item.quantity,
        'unit_price': item.price,
        'subtotal': item.price * item.quantity,
      });
    }

    final fullData = await _client
        .from('purchase')
        .select('*, purchase_item(*)')
        .eq('id', orderId)
        .single();

    return _mapRow(fullData);
  }

  @override
  Future<Order> updateStatus(
    String orderId,
    OrderStatus newStatus, {
    String? description,
  }) async {
    final updates = <String, dynamic>{
      'status': _statusToDb(newStatus),
    };

    final now = DateTime.now().toUtc().toIso8601String();
    switch (newStatus) {
      case OrderStatus.confirmed:
        updates['paid_at'] = now;
        break;
      case OrderStatus.inTransit:
        updates['shipped_at'] = now;
        break;
      case OrderStatus.delivered:
        updates['delivered_at'] = now;
        break;
      case OrderStatus.cancelled:
        updates['cancelled_at'] = now;
        break;
      default:
        break;
    }

    await _client.from('purchase').update(updates).eq('id', orderId);

    final data = await _client
        .from('purchase')
        .select('*, purchase_item(*)')
        .eq('id', orderId)
        .single();

    return _mapRow(data);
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

  String _statusToDb(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'pending_payment';
      case OrderStatus.confirmed:
        return 'paid';
      case OrderStatus.preparing:
        return 'paid';
      case OrderStatus.inTransit:
        return 'shipped';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  Order _mapRow(Map<String, dynamic> row) {
    final purchaseItems = row['purchase_item'] as List? ?? [];
    final items = purchaseItems.map((item) {
      final pi = item as Map<String, dynamic>;
      return OrderItem(
        productId: pi['product_id'] as String? ?? '',
        productName: pi['product_name'] as String? ?? '',
        productImageUrl: '',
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
      totalAmount: total,
      deliveryFee: deliveryFee,
      discountAmount: 0,
      status: _parseStatus(row['status'] as String?),
      deliveryAddress: row['delivery_address'] as String? ?? '',
      paymentMethod: 'wallet',
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}
