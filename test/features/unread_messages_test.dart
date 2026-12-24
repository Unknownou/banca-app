import 'package:banca_app/core/models/order.dart';
import 'package:banca_app/features/chat/unread_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> msg(String order, String from, String at) => {
    'purchase_id': order,
    'sender_id': from,
    'created_at': at,
  };

  test('counts only messages from others sent after the last read', () {
    final counts = countUnread(
      [
        msg('a', 'loja', '2026-12-24T10:00:00+00:00'),
        msg('a', 'loja', '2026-12-24T12:00:00+00:00'),
        msg('a', 'eu', '2026-12-24T13:00:00+00:00'),
        msg('b', 'estafeta', '2026-12-24T09:00:00+00:00'),
      ],
      {'a': '2026-12-24T10:00:00+00:00'},
      'eu',
    );
    expect(counts, {'a': 1, 'b': 1});
  });

  test('active orders are the paid ones not yet finished', () {
    Order order(OrderStatus status) => Order(
      id: status.name,
      buyerId: 'b',
      orderNumber: status.name,
      items: const [],
      status: status,
      totalAmount: 0,
      deliveryFee: 0,
      paymentMethod: 'wallet',
      deliveryAddress: 'x',
      createdAt: DateTime(2026),
    );
    expect(activeOrders(OrderStatus.values.map(order).toList()), 3);
  });
}
