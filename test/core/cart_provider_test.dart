import 'package:banca_app/core/providers/cart_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  late ProviderContainer container;
  late CartNotifier cart;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    cart = container.read(cartProvider.notifier);
  });

  group('addItem', () {
    test('adiciona um produto novo ao carrinho', () {
      cart.addItem(makeProduct(), quantity: 2);

      final items = container.read(cartProvider);
      expect(items, hasLength(1));
      expect(items.first.quantity, 2);
    });

    test('soma a quantidade do mesmo produto e variante', () {
      final p = makeProduct();
      cart.addItem(p, quantity: 2, variant: 'M');
      cart.addItem(p, quantity: 3, variant: 'M');

      final items = container.read(cartProvider);
      expect(items, hasLength(1));
      expect(items.first.quantity, 5);
    });

    test('variantes diferentes ficam em linhas separadas', () {
      final p = makeProduct();
      cart.addItem(p, variant: 'M');
      cart.addItem(p, variant: 'L');

      expect(container.read(cartProvider), hasLength(2));
    });

    test('rejeita produto inactivo', () {
      expect(
        () => cart.addItem(makeProduct(isActive: false)),
        throwsStateError,
      );
      expect(container.read(cartProvider), isEmpty);
    });

    test('rejeita quantidade zero ou negativa', () {
      expect(() => cart.addItem(makeProduct(), quantity: 0), throwsArgumentError);
      expect(
        () => cart.addItem(makeProduct(), quantity: -1),
        throwsArgumentError,
      );
    });

    test('rejeita produto sem stock', () {
      expect(() => cart.addItem(makeProduct(stock: 0)), throwsStateError);
    });

    test('rejeita quantidade acima do stock', () {
      expect(
        () => cart.addItem(makeProduct(stock: 3), quantity: 4),
        throwsStateError,
      );
    });

    test('rejeita quando a soma com o que já está no carrinho excede o stock', () {
      final p = makeProduct(stock: 5);
      cart.addItem(p, quantity: 3);

      expect(() => cart.addItem(p, quantity: 3), throwsStateError);
      expect(container.read(cartProvider).first.quantity, 3);
    });

    test('aceita exactamente o stock disponível', () {
      cart.addItem(makeProduct(stock: 5), quantity: 5);
      expect(container.read(cartProvider).first.quantity, 5);
    });
  });

  group('removeItem', () {
    test('remove o produto do carrinho', () {
      cart.addItem(makeProduct(id: 'a'));
      cart.addItem(makeProduct(id: 'b'));
      cart.removeItem('a');

      final items = container.read(cartProvider);
      expect(items.map((i) => i.product.id), ['b']);
    });

    test('sem variante remove todas as variantes do produto', () {
      final p = makeProduct();
      cart.addItem(p, variant: 'M');
      cart.addItem(p, variant: 'L');
      cart.removeItem(p.id);

      expect(container.read(cartProvider), isEmpty);
    });

    test('com variante remove apenas essa variante', () {
      final p = makeProduct();
      cart.addItem(p, variant: 'M');
      cart.addItem(p, variant: 'L');
      cart.removeItem(p.id, variant: 'M');

      final items = container.read(cartProvider);
      expect(items, hasLength(1));
      expect(items.first.selectedVariant, 'L');
    });
  });

  group('updateQuantity', () {
    test('altera a quantidade', () {
      final p = makeProduct();
      cart.addItem(p);
      cart.updateQuantity(p.id, 4);

      expect(container.read(cartProvider).first.quantity, 4);
    });

    test('quantidade zero remove o item', () {
      final p = makeProduct();
      cart.addItem(p);
      cart.updateQuantity(p.id, 0);

      expect(container.read(cartProvider), isEmpty);
    });

    test('rejeita quantidade acima do stock', () {
      final p = makeProduct(stock: 3);
      cart.addItem(p);

      expect(() => cart.updateQuantity(p.id, 4), throwsStateError);
      expect(container.read(cartProvider).first.quantity, 1);
    });

    test('produto inexistente não altera o carrinho', () {
      cart.addItem(makeProduct());
      cart.updateQuantity('inexistente', 3);

      expect(container.read(cartProvider).first.quantity, 1);
    });
  });

  group('totais', () {
    test('cartTotalProvider soma preço x quantidade', () {
      cart.addItem(makeProduct(id: 'a', price: 100), quantity: 2);
      cart.addItem(makeProduct(id: 'b', price: 50.5), quantity: 3);

      expect(container.read(cartTotalProvider), 351.5);
    });

    test('cartItemCountProvider soma as quantidades', () {
      cart.addItem(makeProduct(id: 'a'), quantity: 2);
      cart.addItem(makeProduct(id: 'b'), quantity: 3);

      expect(container.read(cartItemCountProvider), 5);
    });

    test('carrinho vazio tem total e contagem zero', () {
      expect(container.read(cartTotalProvider), 0);
      expect(container.read(cartItemCountProvider), 0);
    });

    test('clear esvazia o carrinho', () {
      cart.addItem(makeProduct());
      cart.clear();

      expect(container.read(cartProvider), isEmpty);
      expect(container.read(cartTotalProvider), 0);
    });
  });
}
