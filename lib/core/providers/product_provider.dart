import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../cache/product_cache.dart';
import '../models/product.dart';
import 'auth_provider.dart';

final productCacheProvider = Provider<ProductCache>((ref) => ProductCache());

/// A montra. Se a rede falhar, mostra a última lista guardada em vez de um
/// ecrã de erro; só falha de verdade quando não há nada guardado.
final productsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = ref.watch(productRepositoryProvider);
  final cache = ref.watch(productCacheProvider);
  try {
    final products = await repo.getAll();
    await cache.save(products);
    return products;
  } catch (_) {
    final saved = await cache.load();
    if (saved.isNotEmpty) return saved;
    rethrow;
  }
});

final productDetailProvider = FutureProvider.family<Product?, String>((
  ref,
  id,
) {
  final repo = ref.watch(productRepositoryProvider);
  return repo.getById(id);
});

final productSearchProvider =
    FutureProvider.family<List<Product>, ProductSearchParams>((
      ref,
      params,
    ) async {
      final repo = ref.watch(productRepositoryProvider);
      final found = await repo.search(
        query: params.query,
        categoryId: params.categoryId,
        minPrice: params.minPrice,
        maxPrice: params.maxPrice,
        minRating: params.minRating,
        sortBy: params.sortBy,
      );
      return params.refine(found);
    });

final sellerProductsProvider = FutureProvider.family<List<Product>, String>((
  ref,
  sellerId,
) {
  final repo = ref.watch(productRepositoryProvider);
  return repo.getBySeller(sellerId);
});

final mySellerProductsProvider = FutureProvider<List<Product>>((ref) {
  final repo = ref.watch(productRepositoryProvider);
  final user = ref.watch(authProvider).user;
  if (user == null) return Future.value([]);
  return repo.getBySeller(user.id);
});

class ProductActions {
  final Ref ref;

  ProductActions(this.ref);

  Future<Product> addProduct(Product product) async {
    final repo = ref.read(productRepositoryProvider);
    final user = ref.read(authProvider).user;
    if (user == null) throw StateError('Utilizador não autenticado');
    if (!user.isSeller) {
      throw StateError('Apenas vendedores podem criar produtos.');
    }

    final newProduct = product.copyWith(
      sellerId: user.id,
      sellerName: 'Loja do ${user.name.split(' ').first}',
      sellerVerified: user.isSeller,
    );
    final created = await repo.add(newProduct);
    ref.invalidate(productsProvider);
    ref.invalidate(mySellerProductsProvider);
    return created;
  }

  Future<Product> updateProduct(Product product) async {
    final repo = ref.read(productRepositoryProvider);
    final user = ref.read(authProvider).user;
    if (user == null) throw StateError('Utilizador não autenticado');
    final current = await repo.getById(product.id);
    if (current == null) throw StateError('Produto não encontrado');
    if (!user.isSeller || current.sellerId != user.id) {
      throw StateError('Não tem permissão para editar este produto.');
    }
    final updated = await repo.update(product);
    ref.invalidate(productsProvider);
    ref.invalidate(mySellerProductsProvider);
    ref.invalidate(productDetailProvider);
    return updated;
  }

  Future<void> toggleActive(String productId) async {
    final repo = ref.read(productRepositoryProvider);
    final user = ref.read(authProvider).user;
    if (user == null) throw StateError('Utilizador não autenticado');
    final product = await repo.getById(productId);
    if (product == null) throw StateError('Produto não encontrado');
    if (!user.isSeller || product.sellerId != user.id) {
      throw StateError('Não tem permissão para alterar este produto.');
    }

    await repo.update(product.copyWith(isActive: !product.isActive));
    ref.invalidate(productsProvider);
    ref.invalidate(mySellerProductsProvider);
  }

  Future<void> deleteProduct(String productId) async {
    final repo = ref.read(productRepositoryProvider);
    final user = ref.read(authProvider).user;
    if (user == null) throw StateError('Utilizador não autenticado');
    final product = await repo.getById(productId);
    if (product == null) throw StateError('Produto não encontrado');
    if (!user.isSeller || product.sellerId != user.id) {
      throw StateError('Não tem permissão para desactivar este produto.');
    }
    await repo.delete(productId);
    ref.invalidate(productsProvider);
    ref.invalidate(mySellerProductsProvider);
  }
}

final productActionsProvider = Provider((ref) => ProductActions(ref));

class ProductSearchParams {
  final String? query;
  final String? categoryId;
  final double? minPrice;
  final double? maxPrice;
  final double? minRating;
  final String? sortBy;

  /// Só produtos que se podem comprar agora.
  final bool inStockOnly;

  /// Só produtos com um preço antigo riscado (em desconto).
  final bool onSale;

  const ProductSearchParams({
    this.query,
    this.categoryId,
    this.minPrice,
    this.maxPrice,
    this.minRating,
    this.sortBy,
    this.inStockOnly = false,
    this.onSale = false,
  });

  /// Há algum filtro, para além do texto, a limitar a lista?
  bool get hasFilters =>
      categoryId != null ||
      minPrice != null ||
      maxPrice != null ||
      (minRating != null && minRating! > 0) ||
      inStockOnly ||
      onSale;

  /// Os dois filtros que o servidor não aplica. Fazem-se aqui, sobre a página
  /// que já veio, para não mexer no contrato do repositório.
  List<Product> refine(List<Product> products) => [
    for (final p in products)
      if ((!inStockOnly || p.stock > 0) &&
          (!onSale || (p.originalPrice != null && p.originalPrice! > p.price)))
        p,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductSearchParams &&
          query == other.query &&
          categoryId == other.categoryId &&
          minPrice == other.minPrice &&
          maxPrice == other.maxPrice &&
          minRating == other.minRating &&
          sortBy == other.sortBy &&
          inStockOnly == other.inStockOnly &&
          onSale == other.onSale;

  @override
  int get hashCode => Object.hash(
    query,
    categoryId,
    minPrice,
    maxPrice,
    minRating,
    sortBy,
    inStockOnly,
    onSale,
  );
}
