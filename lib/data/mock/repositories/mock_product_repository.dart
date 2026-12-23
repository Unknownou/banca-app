import 'dart:typed_data';

import '../../../core/models/product.dart';
import '../../repositories/product_repository.dart';
import '../mock_products.dart';

class MockProductRepository implements ProductRepository {
  List<Product> _products = List.from(mockProducts);

  @override
  Future<List<Product>> getAll() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.from(_products.where((p) => p.isActive));
  }

  @override
  Future<Product?> getById(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Product>> getBySeller(String sellerId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _products.where((p) => p.sellerId == sellerId).toList();
  }

  @override
  Future<List<Product>> search({
    String? query,
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    String? sortBy,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    var results = _products.where((p) => p.isActive).toList();

    if (query != null && query.isNotEmpty) {
      final q = query.toLowerCase();
      results = results
          .where(
            (p) =>
                p.name.toLowerCase().contains(q) ||
                p.description.toLowerCase().contains(q) ||
                p.sellerName.toLowerCase().contains(q),
          )
          .toList();
    }
    if (categoryId != null) {
      results = results.where((p) => p.categoryId == categoryId).toList();
    }
    if (minPrice != null) {
      results = results.where((p) => p.price >= minPrice).toList();
    }
    if (maxPrice != null) {
      results = results.where((p) => p.price <= maxPrice).toList();
    }
    if (minRating != null) {
      results = results.where((p) => p.rating >= minRating).toList();
    }

    switch (sortBy) {
      case 'price_asc':
        results.sort((a, b) => a.price.compareTo(b.price));
      case 'price_desc':
        results.sort((a, b) => b.price.compareTo(a.price));
      case 'rating':
        results.sort((a, b) => b.rating.compareTo(a.rating));
      case 'newest':
        results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      default:
        break;
    }

    return results;
  }

  @override
  Future<Product> add(Product product) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final newProduct = product.copyWith(
      id: 'p${DateTime.now().millisecondsSinceEpoch}',
      createdAt: DateTime.now(),
    );
    _products.add(newProduct);
    return newProduct;
  }

  @override
  Future<Product> update(Product product) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index >= 0) {
      _products[index] = product;
    }
    return product;
  }

  @override
  Future<void> delete(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _products.indexWhere((p) => p.id == id);
    if (index >= 0) {
      _products[index] = _products[index].copyWith(isActive: false);
    }
  }

  @override
  Future<String> uploadPhoto(Uint8List bytes) async =>
      'mock://photo/${bytes.length}';
}
