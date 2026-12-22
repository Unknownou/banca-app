import 'package:banca_app/core/models/order.dart';
import 'package:banca_app/core/models/user.dart';
import 'package:banca_app/core/providers/auth_provider.dart';
import 'package:banca_app/core/providers/cart_provider.dart';
import 'package:banca_app/core/providers/order_provider.dart';
import 'package:banca_app/data/di/repositories_module.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

class _FakeAuth extends AuthNotifier {
  _FakeAuth(super.ref, User? user) {
    state = AuthState(user: user);
  }
}

ProviderContainer _container(FakeOrderRepository repo, User? user) {
  final c = ProviderContainer(
    overrides: [
      orderRepositoryProvider.overrideWithValue(repo),
      authProvider.overrideWith((ref) => _FakeAuth(ref, user)),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  late FakeOrderRepository repo;

  setUp(() => repo = FakeOrderRepository());

  group('createOrder', () {
    test('falha sem utilizador autenticado', () {
      final c = _container(repo, null);
      c.read(cartProvider.notifier).addItem(makeProduct());

      expect(
        () => c.read(orderActionsProvider).createOrder(
          deliveryAddress: 'Maputo',
          paymentMethod: 'mpesa',
        ),
        throwsStateError,
      );
    });

    test('falha com carrinho vazio', () {
      final c = _container(repo, makeUser());

      expect(
        () => c.read(orderActionsProvider).createOrder(
          deliveryAddress: 'Maputo',
          paymentMethod: 'mpesa',
        ),
        throwsStateError,
      );
      expect(repo.orders, isEmpty);
    });

    test('um vendedor gera uma encomenda com a taxa de entrega completa', () async {
      final c = _container(repo, makeUser());
      final cart = c.read(cartProvider.notifier);
      cart.addItem(makeProduct(id: 'a', price: 100), quantity: 2);
      cart.addItem(makeProduct(id: 'b', price: 50), quantity: 1);

      await c.read(orderActionsProvider).createOrder(
        deliveryAddress: 'Av. 24 de Julho, Maputo',
        paymentMethod: 'mpesa',
      );

      expect(repo.orders, hasLength(1));
      final order = repo.orders.single;
      expect(order.buyerId, 'u1');
      expect(order.buyerName, 'Utilizador u1');
      expect(order.totalAmount, 250);
      expect(order.deliveryFee, 250);
      expect(order.discountAmount, 0);
      expect(order.items, hasLength(2));
      expect(order.deliveryAddress, 'Av. 24 de Julho, Maputo');
      expect(order.paymentMethod, 'mpesa');
      expect(order.status, OrderStatus.pending);
    });

    test('divide o carrinho em sub-encomendas por vendedor', () async {
      final c = _container(repo, makeUser());
      final cart = c.read(cartProvider.notifier);
      cart.addItem(makeProduct(id: 'a', price: 100, sellerId: 's1'), quantity: 2);
      cart.addItem(makeProduct(id: 'b', price: 300, sellerId: 's2'));

      await c.read(orderActionsProvider).createOrder(
        deliveryAddress: 'Maputo',
        paymentMethod: 'emola',
      );

      expect(repo.orders, hasLength(2));
      final bySeller = {
        for (final o in repo.orders) o.items.first.sellerId: o,
      };
      expect(bySeller['s1']!.totalAmount, 200);
      expect(bySeller['s2']!.totalAmount, 300);
      expect(bySeller['s1']!.items.every((i) => i.sellerId == 's1'), isTrue);
    });

    test('distribui a taxa de entrega igualmente entre vendedores', () async {
      final c = _container(repo, makeUser());
      final cart = c.read(cartProvider.notifier);
      cart.addItem(makeProduct(id: 'a', sellerId: 's1'));
      cart.addItem(makeProduct(id: 'b', sellerId: 's2'));

      await c.read(orderActionsProvider).createOrder(
        deliveryAddress: 'Maputo',
        paymentMethod: 'mpesa',
        deliveryFee: 250,
      );

      expect(repo.orders.map((o) => o.deliveryFee), [125, 125]);
      expect(repo.orders.fold<double>(0, (s, o) => s + o.deliveryFee), 250);
    });

    test('distribui o desconto proporcionalmente ao subtotal de cada vendedor', () async {
      final c = _container(repo, makeUser());
      final cart = c.read(cartProvider.notifier);
      cart.addItem(makeProduct(id: 'a', price: 100, sellerId: 's1'), quantity: 2);
      cart.addItem(makeProduct(id: 'b', price: 300, sellerId: 's2'));

      await c.read(orderActionsProvider).createOrder(
        deliveryAddress: 'Maputo',
        paymentMethod: 'mpesa',
        discountAmount: 50,
      );

      final bySeller = {
        for (final o in repo.orders) o.items.first.sellerId: o,
      };
      expect(bySeller['s1']!.discountAmount, closeTo(20, 1e-9));
      expect(bySeller['s2']!.discountAmount, closeTo(30, 1e-9));
      final totalDiscount = repo.orders.fold<double>(
        0,
        (s, o) => s + o.discountAmount,
      );
      expect(totalDiscount, closeTo(50, 1e-9));
    });

    test('a soma das sub-encomendas coincide com o total do carrinho', () async {
      final c = _container(repo, makeUser());
      final cart = c.read(cartProvider.notifier);
      cart.addItem(makeProduct(id: 'a', price: 19.99, sellerId: 's1'), quantity: 3);
      cart.addItem(makeProduct(id: 'b', price: 7.5, sellerId: 's2'), quantity: 2);
      cart.addItem(makeProduct(id: 'c', price: 1200, sellerId: 's3'));
      final cartTotal = c.read(cartTotalProvider);

      await c.read(orderActionsProvider).createOrder(
        deliveryAddress: 'Maputo',
        paymentMethod: 'mpesa',
      );

      final ordersTotal = repo.orders.fold<double>(
        0,
        (s, o) => s + o.totalAmount,
      );
      expect(ordersTotal, closeTo(cartTotal, 1e-9));
    });

    test('esvazia o carrinho e devolve a primeira encomenda criada', () async {
      final c = _container(repo, makeUser());
      final cart = c.read(cartProvider.notifier);
      cart.addItem(makeProduct(id: 'a', sellerId: 's1'));
      cart.addItem(makeProduct(id: 'b', sellerId: 's2'));

      final first = await c.read(orderActionsProvider).createOrder(
        deliveryAddress: 'Maputo',
        paymentMethod: 'mpesa',
      );

      expect(c.read(cartProvider), isEmpty);
      expect(first.id, repo.orders.first.id);
    });
  });

  group('updateOrderStatus', () {
    Future<Order> seed(ProviderContainer c) async {
      return repo.create(
        buyerId: 'u1',
        items: const [
          OrderItem(
            productId: 'p1',
            productName: 'Produto',
            productImageUrl: '',
            price: 100,
            quantity: 1,
            sellerName: 'Loja 1',
            sellerId: 's1',
          ),
        ],
        totalAmount: 100,
        deliveryAddress: 'Maputo',
        paymentMethod: 'mpesa',
      );
    }

    test('o vendedor da encomenda pode actualizar o estado', () async {
      final c = _container(repo, makeUser(id: 's1', isSeller: true));
      final order = await seed(c);

      final updated = await c
          .read(orderActionsProvider)
          .updateOrderStatus(order.id, OrderStatus.confirmed);

      expect(updated.status, OrderStatus.confirmed);
    });

    test('um admin não actualiza encomendas pela app', () async {
      final c = _container(repo, makeUser(id: 'adm', isAdmin: true));
      final order = await seed(c);

      await expectLater(
        c.read(orderActionsProvider).updateOrderStatus(
          order.id,
          OrderStatus.delivered,
        ),
        throwsStateError,
      );
      expect(repo.orders.single.status, OrderStatus.pending);
    });

    test('o comprador não pode actualizar o estado', () async {
      final c = _container(repo, makeUser(id: 'u1'));
      final order = await seed(c);

      await expectLater(
        c.read(orderActionsProvider).updateOrderStatus(
          order.id,
          OrderStatus.delivered,
        ),
        throwsStateError,
      );
      expect(repo.orders.single.status, OrderStatus.pending);
    });

    test('um vendedor de outra loja não pode actualizar', () async {
      final c = _container(repo, makeUser(id: 's2', isSeller: true));
      final order = await seed(c);

      await expectLater(
        c.read(orderActionsProvider).updateOrderStatus(
          order.id,
          OrderStatus.confirmed,
        ),
        throwsStateError,
      );
    });

    test('falha se a encomenda não existe', () async {
      final c = _container(repo, makeUser(id: 's1', isSeller: true));

      await expectLater(
        c.read(orderActionsProvider).updateOrderStatus(
          'inexistente',
          OrderStatus.confirmed,
        ),
        throwsStateError,
      );
    });

    test('falha sem utilizador autenticado', () async {
      final c = _container(repo, null);

      await expectLater(
        c.read(orderActionsProvider).updateOrderStatus(
          'o1',
          OrderStatus.confirmed,
        ),
        throwsStateError,
      );
    });
  });
}
