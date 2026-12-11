import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/providers/cart_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Product _product({
  required String id,
  required String sellerId,
  String sellerName = 'Loja',
}) {
  return Product(
    id: id,
    name: 'Produto $id',
    description: '',
    price: 100,
    imageUrls: const [],
    categoryId: 'c1',
    sellerId: sellerId,
    sellerName: sellerName,
    stock: 5,
    createdAt: DateTime(2026),
  );
}

void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  test('returns 0 when the cart is empty', () {
    expect(container.read(deliveryFeeProvider), 0);
    expect(container.read(cartSellerCountProvider), 0);
  });

  test('charges one fee for two items from the same shop', () {
    final cart = container.read(cartProvider.notifier);
    cart.addItem(_product(id: 'p1', sellerId: 's1'));
    cart.addItem(_product(id: 'p2', sellerId: 's1'));

    expect(container.read(cartSellerCountProvider), 1);
    expect(container.read(deliveryFeeProvider), kDeliveryFeePerSeller);
  });

  test('charges one fee per shop across shops', () {
    final cart = container.read(cartProvider.notifier);
    cart.addItem(_product(id: 'p1', sellerId: 's1'));
    cart.addItem(_product(id: 'p2', sellerId: 's2'));

    expect(container.read(cartSellerCountProvider), 2);
    expect(container.read(deliveryFeeProvider), 2 * kDeliveryFeePerSeller);
  });

  test('counts two shops with the same name as two shops', () {
    final cart = container.read(cartProvider.notifier);
    cart.addItem(_product(id: 'p1', sellerId: 's1', sellerName: 'Loja X'));
    cart.addItem(_product(id: 'p2', sellerId: 's2', sellerName: 'Loja X'));

    expect(container.read(cartSellerCountProvider), 2);
    expect(container.read(deliveryFeeProvider), 2 * kDeliveryFeePerSeller);
  });
}
