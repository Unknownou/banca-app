import '../../core/models/product.dart';
import '../mock/mock_products.dart';

class ProductRepository {
  final List<Product> _products = List<Product>.from(mockProducts);

  Future<List<Product>> getAll() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List<Product>.from(_products.where((product) => product.isActive));
  }

  Future<Product?> getById(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  Future<List<Product>> getBySeller(String sellerId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _products.where((product) => product.sellerId == sellerId).toList();
  }

  Future<List<Product>> search({
    String? query,
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    String? sortBy,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    var results = _products.where((product) => product.isActive).toList();

    final normalizedQuery = query?.trim().toLowerCase();
    if (normalizedQuery != null && normalizedQuery.isNotEmpty) {
      results = results.where((product) =>
          product.name.toLowerCase().contains(normalizedQuery) ||
          product.description.toLowerCase().contains(normalizedQuery) ||
          product.sellerName.toLowerCase().contains(normalizedQuery)).toList();
    }
    if (categoryId != null) {
      results = results.where((product) => product.categoryId == categoryId).toList();
    }
    if (minPrice != null) {
      results = results.where((product) => product.price >= minPrice).toList();
    }
    if (maxPrice != null) {
      results = results.where((product) => product.price <= maxPrice).toList();
    }
    if (minRating != null) {
      results = results.where((product) => product.rating >= minRating).toList();
    }

    switch (sortBy) {
      case 'price_asc':
        results.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_desc':
        results.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'rating':
        results.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'newest':
        results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      default:
        break;
    }

    return results;
  }

  Future<Product> add(Product product) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final now = DateTime.now();
    final newProduct = product.copyWith(
      id: 'p${now.microsecondsSinceEpoch}',
      createdAt: now,
    );
    _products.add(newProduct);
    return newProduct;
  }

  Future<Product> update(Product product) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _products.indexWhere((item) => item.id == product.id);
    if (index < 0) {
      throw StateError('Produto não encontrado: ${product.id}');
    }
    _products[index] = product;
    return product;
  }

  Future<void> delete(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _products.indexWhere((product) => product.id == id);
    if (index < 0) return;
    _products[index] = _products[index].copyWith(isActive: false);
  }
}
