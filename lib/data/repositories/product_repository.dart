import '../../core/models/product.dart';
import '../mock/mock_products.dart';

class ProductRepository {
  final List<Product> _products = List<Product>.from(mockProducts);

  Future<List<Product>> getAll() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List<Product>.unmodifiable(
      _products.where((product) => product.isActive),
    );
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
    return List<Product>.unmodifiable(
      _products.where((product) => product.sellerId == sellerId),
    );
  }

  Future<List<Product>> search({
    String? query,
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    String? sortBy,
  }) async {
    _validateSearchFilters(
      minPrice: minPrice,
      maxPrice: maxPrice,
      minRating: minRating,
    );
    await Future.delayed(const Duration(milliseconds: 200));
    var results = _products.where((product) => product.isActive).toList();

    final normalizedQuery = query?.trim().toLowerCase();
    if (normalizedQuery != null && normalizedQuery.isNotEmpty) {
      results = results.where((product) =>
          product.name.toLowerCase().contains(normalizedQuery) ||
          product.description.toLowerCase().contains(normalizedQuery) ||
          product.sellerName.toLowerCase().contains(normalizedQuery)).toList();
    }
    if (categoryId != null && categoryId.trim().isNotEmpty) {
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

    return List<Product>.unmodifiable(results);
  }

  Future<Product> add(Product product) async {
    _validateProduct(product, requireId: false);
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
    _validateProduct(product);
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

  void _validateSearchFilters({
    double? minPrice,
    double? maxPrice,
    double? minRating,
  }) {
    if (minPrice != null && (!minPrice.isFinite || minPrice < 0)) {
      throw ArgumentError.value(minPrice, 'minPrice', 'Deve ser um valor positivo.');
    }
    if (maxPrice != null && (!maxPrice.isFinite || maxPrice < 0)) {
      throw ArgumentError.value(maxPrice, 'maxPrice', 'Deve ser um valor positivo.');
    }
    if (minPrice != null && maxPrice != null && minPrice > maxPrice) {
      throw ArgumentError('O preço mínimo não pode ser superior ao preço máximo.');
    }
    if (minRating != null &&
        (!minRating.isFinite || minRating < 0 || minRating > 5)) {
      throw ArgumentError.value(minRating, 'minRating', 'A classificação deve estar entre 0 e 5.');
    }
  }

  void _validateProduct(Product product, {bool requireId = true}) {
    if ((requireId && product.id.trim().isEmpty) ||
        product.name.trim().isEmpty ||
        product.description.trim().isEmpty ||
        product.categoryId.trim().isEmpty ||
        product.sellerId.trim().isEmpty ||
        product.sellerName.trim().isEmpty) {
      throw ArgumentError('Os dados obrigatórios do produto não podem estar vazios.');
    }
    if (!product.price.isFinite || product.price <= 0) {
      throw ArgumentError.value(product.price, 'price', 'O preço deve ser superior a zero.');
    }
    if (product.originalPrice != null &&
        (!product.originalPrice!.isFinite || product.originalPrice! <= product.price)) {
      throw ArgumentError.value(product.originalPrice, 'originalPrice',
          'O preço original deve ser superior ao preço actual.');
    }
    if (product.stock < 0) {
      throw ArgumentError.value(product.stock, 'stock', 'O stock não pode ser negativo.');
    }
    if (!product.rating.isFinite || product.rating < 0 || product.rating > 5) {
      throw ArgumentError.value(product.rating, 'rating', 'A classificação deve estar entre 0 e 5.');
    }
    if (product.reviewCount < 0 ||
        product.deliveryDaysMin < 0 ||
        product.deliveryDaysMax < product.deliveryDaysMin) {
      throw ArgumentError('Os valores de avaliações ou prazo de entrega são inválidos.');
    }
    if (product.imageUrls.any((url) => url.trim().isEmpty)) {
      throw ArgumentError('Os endereços das imagens não podem estar vazios.');
    }
  }
}
