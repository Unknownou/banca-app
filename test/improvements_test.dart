import 'package:banca_app/core/models/variant_options.dart';
import 'package:banca_app/core/models/order.dart';
import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/providers/cart_provider.dart';
import 'package:banca_app/features/orders/receipt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('size and colour are kept in one variant name', () {
    final v = buildVariants([
      (size: '40', colour: 'Preto', quantity: '2'),
      (size: '41', colour: 'Azul', quantity: '5'),
    ])!;
    expect(v.map((x) => x.name), ['40 · Preto', '41 · Azul']);
    expect(splitVariant('40 · Preto'), (size: '40', colour: 'Preto'));
    expect(splitVariant('Azul'), (size: '', colour: 'Azul'));
    expect(splitVariant('40'), (size: '40', colour: ''));
    expect(buildVariants([(size: '40', colour: '', quantity: '')]), isNull);
    expect(
      buildVariants([
        (size: '40', colour: '', quantity: '1'),
        (size: '', colour: 'Azul', quantity: '1'),
      ]),
      isNull,
    );
    expect(buildVariants([(size: '', colour: '', quantity: '1')]), isNull);
  });

  test('the cart respects the stock of the chosen variant', () {
    final product = Product(
      id: 'p',
      name: 'Sapato',
      description: '',
      price: 100,
      imageUrls: const [],
      categoryId: 'moda',
      sellerId: 's',
      sellerName: 'Loja',
      stock: 3,
      variants: const [
        ProductVariant(name: '40', stock: 2),
        ProductVariant(name: '41', stock: 1),
      ],
      createdAt: DateTime(2026),
    );
    final cart = CartNotifier()..addItem(product, variant: '41');
    expect(() => cart.addItem(product, variant: '41'), throwsStateError);
    cart.addItem(product, quantity: 2, variant: '40');
    expect(cart.state.length, 2);
    expect(() => cart.addItem(product), throwsStateError);
    expect(() => cart.updateQuantity('p', 2, variant: '41'), throwsStateError);
  });

  test('a receipt is a PDF', () async {
    final order = Order(
      id: 'abcdefgh-1',
      orderNumber: 'ABCDEFGH',
      buyerId: 'b',
      buyerName: 'Jéssica Conceição',
      items: List.filled(
        60,
        const OrderItem(
          productId: 'p',
          productName:
              'Capa “Ana’s” — edição especial 📱 com um nome comprido (Azul)',
          productImageUrl: '',
          price: 100,
          quantity: 1,
          sellerName: '',
        ),
      ),
      totalAmount: 100,
      deliveryFee: 100,
      discountAmount: 0,
      status: OrderStatus.confirmed,
      deliveryAddress: 'Maputo',
      paymentMethod: 'wallet',
      createdAt: DateTime(2026, 12, 24),
    );
    final bytes = await buildReceipt(order);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
