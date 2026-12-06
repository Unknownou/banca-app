class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final double? originalPrice;
  final List<String> imageUrls;
  final String categoryId;
  final String sellerId;
  final String sellerName;
  final bool sellerVerified;
  final double rating;
  final int reviewCount;
  final int stock;
  final int deliveryDaysMin;
  final int deliveryDaysMax;
  final String deliveryCity;
  final List<ProductVariant> variants;
  final DateTime createdAt;
  final bool isActive;

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.originalPrice,
    required this.imageUrls,
    required this.categoryId,
    required this.sellerId,
    required this.sellerName,
    this.sellerVerified = false,
    this.rating = 0,
    this.reviewCount = 0,
    required this.stock,
    this.deliveryDaysMin = 2,
    this.deliveryDaysMax = 5,
    this.deliveryCity = 'Maputo',
    this.variants = const [],
    required this.createdAt,
    this.isActive = true,
  });

  int? get discountPercent {
    if (originalPrice == null || originalPrice! <= price) return null;
    return ((1 - price / originalPrice!) * 100).round();
  }

  String get formattedPrice => '${price.toStringAsFixed(0)} MT';
  String get formattedOriginalPrice =>
      originalPrice != null ? '${originalPrice!.toStringAsFixed(0)} MT' : '';

  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    double? originalPrice,
    List<String>? imageUrls,
    String? categoryId,
    String? sellerId,
    String? sellerName,
    bool? sellerVerified,
    double? rating,
    int? reviewCount,
    int? stock,
    int? deliveryDaysMin,
    int? deliveryDaysMax,
    String? deliveryCity,
    List<ProductVariant>? variants,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      imageUrls: imageUrls ?? this.imageUrls,
      categoryId: categoryId ?? this.categoryId,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      sellerVerified: sellerVerified ?? this.sellerVerified,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      stock: stock ?? this.stock,
      deliveryDaysMin: deliveryDaysMin ?? this.deliveryDaysMin,
      deliveryDaysMax: deliveryDaysMax ?? this.deliveryDaysMax,
      deliveryCity: deliveryCity ?? this.deliveryCity,
      variants: variants ?? this.variants,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }
}

class ProductVariant {
  final String name;
  final List<String> options;

  const ProductVariant({
    required this.name,
    required this.options,
  });
}
