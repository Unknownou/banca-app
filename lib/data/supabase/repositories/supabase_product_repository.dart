import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/product.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/product_repository.dart';

class SupabaseProductRepository implements ProductRepository {
  /// A search term is interpolated into a PostgREST `or=` expression, where
  /// `,` `.` `(` `)` `:` `"` are structural and `%` `_` `*` are pattern
  /// wildcards. Dropping them keeps a crafted term from rewriting the filter.
  static String _sanitizeSearch(String query) {
    return query
        .replaceAll(RegExp(r'[,.():"\\%_*]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  SupabaseClient get _client => ApiClient.client;

  @override
  Future<List<Product>> getAll() async {
    final data = await _client
        .from('product')
        .select('*, profile!seller_id(full_name)')
        .eq('active', true)
        .eq('approval_status', 'approved')
        .order('created_at', ascending: false);

    return (data as List).map((row) => _mapRow(row)).toList();
  }

  @override
  Future<Product?> getById(String id) async {
    final data = await _client
        .from('product')
        .select('*, profile!seller_id(full_name)')
        .eq('id', id)
        .maybeSingle();

    if (data == null) return null;
    return _mapRow(data);
  }

  @override
  Future<List<Product>> getBySeller(String sellerId) async {
    final data = await _client
        .from('product')
        .select('*, profile!seller_id(full_name)')
        .eq('seller_id', sellerId)
        .order('created_at', ascending: false);

    return (data as List).map((row) => _mapRow(row)).toList();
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
    var q = _client
        .from('product')
        .select('*, profile!seller_id(full_name)')
        .eq('active', true)
        .eq('approval_status', 'approved');

    final safeQuery = query == null ? '' : _sanitizeSearch(query);
    if (safeQuery.isNotEmpty) {
      q = q.or('name.ilike."%$safeQuery%",description.ilike."%$safeQuery%"');
    }
    if (categoryId != null) {
      q = q.eq('category', categoryId);
    }
    if (minPrice != null) {
      q = q.gte('price', minPrice);
    }
    if (maxPrice != null) {
      q = q.lte('price', maxPrice);
    }

    final String orderCol;
    final bool ascending;
    switch (sortBy) {
      case 'price_asc':
        orderCol = 'price';
        ascending = true;
        break;
      case 'price_desc':
        orderCol = 'price';
        ascending = false;
        break;
      default:
        orderCol = 'created_at';
        ascending = false;
    }

    final data = await q.order(orderCol, ascending: ascending);
    return (data as List).map((row) => _mapRow(row)).toList();
  }

  @override
  Future<Product> add(Product product) async {
    final userId = ApiClient.auth.currentUser?.id;
    if (userId == null) throw Exception('Utilizador não autenticado');

    final data = await _client
        .from('product')
        .insert({
          'seller_id': userId,
          'name': product.name,
          'description': product.description,
          'price': product.price,
          'compare_at_price': product.originalPrice,
          'photos': product.imageUrls,
          'category': product.categoryId,
          'stock': product.stock,
          'active': true,
          'approval_status': 'pending',
        })
        .select('*, profile!seller_id(full_name)')
        .single();

    return _mapRow(data);
  }

  @override
  Future<Product> update(Product product) async {
    final data = await _client
        .from('product')
        .update({
          'name': product.name,
          'description': product.description,
          'price': product.price,
          'compare_at_price': product.originalPrice,
          'photos': product.imageUrls,
          'category': product.categoryId,
          'stock': product.stock,
          'active': product.isActive,
        })
        .eq('id', product.id)
        .select('*, profile!seller_id(full_name)')
        .single();

    return _mapRow(data);
  }

  @override
  Future<void> delete(String id) async {
    await _client.from('product').update({'active': false}).eq('id', id);
  }

  Product _mapRow(Map<String, dynamic> row) {
    final profile = row['profile'] as Map<String, dynamic>?;
    final sellerName = profile?['full_name'] as String? ?? 'Vendedor';
    final photos = row['photos'];
    final imageUrls = photos is List
        ? List<String>.from(photos)
        : <String>[];

    return Product(
      id: row['id'] as String,
      name: row['name'] as String? ?? '',
      description: row['description'] as String? ?? '',
      price: (row['price'] as num?)?.toDouble() ?? 0,
      originalPrice: row['compare_at_price'] != null
          ? (row['compare_at_price'] as num).toDouble()
          : null,
      imageUrls: imageUrls,
      categoryId: row['category'] as String? ?? '',
      sellerId: row['seller_id'] as String? ?? '',
      sellerName: sellerName,
      sellerVerified: false,
      rating: 0,
      reviewCount: 0,
      stock: row['stock'] as int? ?? 0,
      createdAt: DateTime.parse(row['created_at'] as String),
      isActive: row['active'] as bool? ?? true,
    );
  }
}
