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

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      product: Product.fromJson(json['product'] as Map<String, dynamic>),
      quantity: json['quantity'] as int? ?? 1,
      selectedVariant: json['selected_variant'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'product': product.toJson(),
      'quantity': quantity,
      'selected_variant': selectedVariant,
    };
  }

  double get totalPrice => product.price * quantity;

  CartItem copyWith({int? quantity, String? selectedVariant}) {
    return CartItem(
      product: product,
      quantity: quantity ?? this.quantity,
      selectedVariant: selectedVariant ?? this.selectedVariant,
    );
  }
}
