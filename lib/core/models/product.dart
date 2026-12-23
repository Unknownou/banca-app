import '../extensions/meticais.dart';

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
  final double weightKg;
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
    this.weightKg = 1,
    this.deliveryDaysMin = 2,
    this.deliveryDaysMax = 5,
    this.deliveryCity = 'Maputo',
    this.variants = const [],
    required this.createdAt,
    this.isActive = true,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      price: (json['price'] as num).toDouble(),
      originalPrice: json['original_price'] != null
          ? (json['original_price'] as num).toDouble()
          : null,
      imageUrls: List<String>.from(json['image_urls'] as List),
      categoryId: json['category_id'] as String,
      sellerId: json['seller_id'] as String,
      sellerName: json['seller_name'] as String,
      sellerVerified: json['seller_verified'] as bool? ?? false,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: json['review_count'] as int? ?? 0,
      stock: json['stock'] as int,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 1,
      deliveryDaysMin: json['delivery_days_min'] as int? ?? 2,
      deliveryDaysMax: json['delivery_days_max'] as int? ?? 5,
      deliveryCity: json['delivery_city'] as String? ?? 'Maputo',
      variants: json['variants'] != null
          ? (json['variants'] as List)
                .map((v) => ProductVariant.fromJson(v as Map<String, dynamic>))
                .toList()
          : const [],
      createdAt: DateTime.parse(json['created_at'] as String),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'original_price': originalPrice,
      'image_urls': imageUrls,
      'category_id': categoryId,
      'seller_id': sellerId,
      'seller_name': sellerName,
      'seller_verified': sellerVerified,
      'rating': rating,
      'review_count': reviewCount,
      'stock': stock,
      'weightKg': weightKg,
      'delivery_days_min': deliveryDaysMin,
      'delivery_days_max': deliveryDaysMax,
      'delivery_city': deliveryCity,
      'variants': variants.map((v) => v.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
      'is_active': isActive,
    };
  }

  Meticais get priceMT => Meticais(price);
  Meticais? get originalPriceMT =>
      originalPrice != null ? Meticais(originalPrice!) : null;

  int? get discountPercent => originalPriceMT != null
      ? priceMT.discountPercentFrom(originalPriceMT!)
      : null;

  String get formattedPrice => priceMT.formatted;
  String get formattedOriginalPrice => originalPriceMT?.formatted ?? '';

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
    double? weightKg,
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
      weightKg: weightKg ?? this.weightKg,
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

  const ProductVariant({required this.name, required this.options});

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      name: json['name'] as String,
      options: List<String>.from(json['options'] as List),
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'options': options};
  }
}
