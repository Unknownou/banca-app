import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/product.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/product_repository.dart';
import '../mappers/product_mapper.dart';

/// Os produtos na base de dados real.
///
/// Até aqui o catálogo inteiro vivia em `MockProductRepository`, numa lista em
/// memória: um vendedor publicava, o produto existia enquanto a aplicação
/// estivesse aberta, e mais ninguém o via.
class SupabaseProductRepository implements ProductRepository {
  SupabaseClient get _client => ApiClient.client;

  /// Quantos produtos trazer de uma vez. A ligação móvel em Moçambique é cara e
  /// instável: trazer o catálogo todo seria pago pelo utilizador.
  static const int pageSize = 50;

  @override
  Future<List<Product>> getAll() async {
    final data = await _client
        .from('product')
        .select(ProductMapper.selection)
        .eq('active', true)
        .order('created_at', ascending: false)
        .limit(pageSize);
    return _mapList(data);
  }

  @override
  Future<Product?> getById(String id) async {
    final data = await _client
        .from('product')
        .select(ProductMapper.selection)
        .eq('id', id)
        .maybeSingle();
    if (data == null) return null;
    return ProductMapper.fromRow(data);
  }

  @override
  Future<List<Product>> getBySeller(String sellerId) async {
    // Sem filtro por `active`: o vendedor tem de ver os seus produtos
    // desactivados, senão desaparecem sem explicação.
    final data = await _client
        .from('product')
        .select(ProductMapper.selection)
        .eq('seller_id', sellerId)
        .order('created_at', ascending: false);
    return _mapList(data);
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
    var builder = _client
        .from('product')
        .select(ProductMapper.selection)
        .eq('active', true);

    final termo = sanitizeSearchTerm(query);
    if (termo != null) {
      // Procura no nome e na descrição, como fazia o repositório simulado. O
      // nome da loja ainda não entra: exige filtrar pela tabela ligada.
      builder = builder.or('name.ilike.%$termo%,description.ilike.%$termo%');
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      builder = builder.eq('category', categoryId);
    }
    if (minPrice != null) builder = builder.gte('price', minPrice);
    if (maxPrice != null) builder = builder.lte('price', maxPrice);
    // minRating fica por aplicar: não há avaliações na base de dados. Filtrar
    // por uma nota que é sempre zero devolveria sempre nada.

    final data = await switch (sortBy) {
      'price_asc' => builder.order('price', ascending: true).limit(pageSize),
      'price_desc' => builder.order('price', ascending: false).limit(pageSize),
      _ => builder.order('created_at', ascending: false).limit(pageSize),
    };
    return _mapList(data);
  }

  @override
  Future<Product> add(Product product) async {
    final data = await _client
        .from('product')
        .insert(ProductMapper.toRow(product))
        .select(ProductMapper.selection)
        .single();
    return ProductMapper.fromRow(data);
  }

  @override
  Future<Product> update(Product product) async {
    final row = ProductMapper.toRow(product)
      ..remove('seller_id')
      ..['updated_at'] = DateTime.now().toUtc().toIso8601String();

    final data = await _client
        .from('product')
        .update(row)
        .eq('id', product.id)
        .select(ProductMapper.selection)
        .single();
    return ProductMapper.fromRow(data);
  }

  @override
  Future<void> delete(String id) async {
    // Apagamento suave, como no repositório simulado. Um produto que já consta
    // de encomendas passadas não pode desaparecer da base de dados.
    await _client
        .from('product')
        .update({
          'active': false,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id);
  }

  /// Tira do texto procurado os caracteres que partiriam o pedido.
  ///
  /// Dois perigos diferentes: `%` e `_` são caracteres especiais do `like`, e
  /// uma vírgula ou um parêntesis partem a sintaxe do `or` do PostgREST, que os
  /// usa para separar e agrupar condições. Procurar "100%" devolve o que tiver
  /// "100" — o utilizador vê resultados a mais, nunca um erro.
  static String? sanitizeSearchTerm(String? query) {
    if (query == null) return null;
    final limpo = query.replaceAll(RegExp(r'[%_,()\\"*]'), ' ').trim();
    return limpo.isEmpty ? null : limpo;
  }

  List<Product> _mapList(dynamic data) => (data as List)
      .map((e) => ProductMapper.fromRow(e as Map<String, dynamic>))
      .toList();
}
