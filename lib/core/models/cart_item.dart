import 'product.dart';

class CartItem {
  final Product product;
  final int quantity;
  final String? selectedVariant;

  const CartItem({
    required this.product,
    this.quantity = 1,
    this.selectedVariant,
  });

  double get totalPrice => product.price * quantity;

  CartItem copyWith({int? quantity, String? selectedVariant}) {
    return CartItem(
      product: product,
      quantity: quantity ?? this.quantity,
      selectedVariant: selectedVariant ?? this.selectedVariant,
    );
  }
}
