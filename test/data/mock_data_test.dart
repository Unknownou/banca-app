import 'package:banca_app/data/mock/mock_orders.dart';
import 'package:banca_app/data/mock/mock_products.dart';
import 'package:flutter_test/flutter_test.dart';

// Ids usados pelo login de demonstração em AuthNotifier.
const _demoBuyerId = 'u1';
const _demoSellerId = 's1';

void main() {
  group('dados simulados coerentes com o login de demonstração', () {
    test('o vendedor de demonstração tem produtos', () {
      expect(
        mockProducts.where((p) => p.sellerId == _demoSellerId),
        isNotEmpty,
      );
    });

    test('o vendedor de demonstração tem encomendas', () {
      final hasOrders = mockOrders.any(
        (o) => o.items.any((i) => i.sellerId == _demoSellerId),
      );
      expect(hasOrders, isTrue);
    });

    test('o comprador de demonstração não é dono de produtos nem vende', () {
      expect(mockProducts.any((p) => p.sellerId == _demoBuyerId), isFalse);
      expect(
        mockOrders.any((o) => o.items.any((i) => i.sellerId == _demoBuyerId)),
        isFalse,
      );
    });
  });
}
