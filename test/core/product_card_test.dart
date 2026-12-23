import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/providers/wishlist_provider.dart';
import 'package:banca_app/core/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _produto = Product(
  id: 'p1',
  name: 'Ténis Esportivos',
  description: 'Ténis',
  price: 1499,
  originalPrice: 2499,
  imageUrls: const [],
  categoryId: 'moda',
  sellerId: 's1',
  sellerName: 'Loja',
  stock: 5,
  createdAt: DateTime(2026, 1, 1),
);

Future<void> _montar(WidgetTester tester) => tester.pumpWidget(
  ProviderScope(
    overrides: [isWishlistedProvider.overrideWith((ref, id) => false)],
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 180,
            height: 420, // folga: nos testes as fontes são "Ahem" e o preço parte em duas linhas
            child: ProductCard(product: _produto),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  group('ProductCard', () {
    testWidgets('o botão de favoritos tem pelo menos 48 px de toque', (
      tester,
    ) async {
      await _montar(tester);
      final tamanho = tester.getSize(find.byKey(const Key('favorite-button')));
      expect(tamanho.width, greaterThanOrEqualTo(48));
      expect(tamanho.height, greaterThanOrEqualTo(48));
    });

    testWidgets('o botão de favoritos fica dentro do cartão', (tester) async {
      await _montar(tester);
      final cartao = tester.getRect(find.byType(ProductCard));
      final botao = tester.getRect(find.byKey(const Key('favorite-button')));
      // O círculo visível (34 px) fica a 8 px do canto; a área de toque, de
      // 48, pode sair um pouco do cartão, mas o centro tem de estar dentro.
      expect(cartao.contains(botao.center), isTrue);
    });

    testWidgets('o preço aparece com separador de milhares', (tester) async {
      await _montar(tester);
      expect(find.text('1\u00A0499\u00A0MT'), findsOneWidget);
    });
  });
}
