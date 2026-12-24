import 'package:banca_app/core/models/order.dart';
import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/providers/cart_provider.dart';
import 'package:banca_app/features/orders/receipt.dart';
import 'package:banca_app/features/seller/screens/add_edit_product_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('variants are read from text and written back', () {
    final v = parseVariants('40:2, Azul escuro:5')!;
    expect(v.map((e) => e.stock), [2, 5]);
    expect(formatVariants(v), '40:2, Azul escuro:5');
    expect(parseVariants(''), isEmpty);
    expect(parseVariants('40'), isNull);
    expect(parseVariants('40:1, 40:2'), isNull);
    expect(parseVariants('40:-1'), isNull);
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
