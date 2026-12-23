import 'package:banca_app/core/models/order.dart';
import 'package:flutter_test/flutter_test.dart';

Order _order({double total = 1499, double fee = 250, double discount = 0}) {
  return Order(
    id: 'o1',
    orderNumber: 'BANCA1',
    items: const [],
    totalAmount: total,
    deliveryFee: fee,
    discountAmount: discount,
    status: OrderStatus.pending,
    deliveryAddress: 'Maputo',
    paymentMethod: 'mpesa',
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  group('Order totais', () {
    test('total pago = subtotal + entrega - desconto', () {
      final order = _order(total: 1499, fee: 250, discount: 150);
      expect(order.grandTotal, 1599);
      expect(order.formattedGrandTotal, '1\u00A0599\u00A0MT');
      expect(order.formattedTotal, '1\u00A0499\u00A0MT');
      expect(order.formattedDiscount, '150\u00A0MT');
    });

    test('o total pago nunca é negativo', () {
      expect(_order(total: 100, fee: 0, discount: 500).grandTotal, 0);
    });
  });

  group('Order JSON', () {
    test('preserva o desconto no ciclo toJson / fromJson', () {
      final original = _order(total: 1499, fee: 250, discount: 149.9);
      final restored = Order.fromJson(original.toJson());

      expect(restored.discountAmount, 149.9);
      expect(restored.deliveryFee, 250);
      expect(restored.totalAmount, 1499);
    });

    test('preserva o nome do comprador', () {
      final json = _order().copyWith(buyerName: 'Ana').toJson();
      expect(Order.fromJson(json).buyerName, 'Ana');
    });

    test('desconto em falta no JSON assume zero', () {
      final json = _order().toJson()..remove('discount_amount');
      expect(Order.fromJson(json).discountAmount, 0);
    });
  });
}
