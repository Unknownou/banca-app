import '../../core/models/product.dart';

abstract class ProductRepository {
  Future<List<Product>> getAll();
  Future<Product?> getById(String id);
  Future<List<Product>> getBySeller(String sellerId);
  Future<List<Product>> search({
    String? query,
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    String? sortBy,
  });
  Future<Product> add(Product product);
  Future<Product> update(Product product);
  Future<void> delete(String id);
}
