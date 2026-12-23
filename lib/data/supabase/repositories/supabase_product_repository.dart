import 'dart:typed_data';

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

  /// O único estado de aprovação que o catálogo público mostra.
  ///
  /// `product.approval_status` nasce como 'pending': um produto novo só aparece
  /// aos compradores depois de um administrador o aprovar. Sem este filtro, o
  /// catálogo mostrava produtos por moderar. O vendedor continua a ver os seus
  /// em `getBySeller`, que não filtra, senão o produto que acabou de publicar
  /// desaparecia-lhe.
  static const String estadoPublico = 'approved';

  @override
  Future<List<Product>> getAll() async {
    final data = await _client
        .from('product')
        .select(ProductMapper.selection)
        .eq('active', true)
        .eq('approval_status', estadoPublico)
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
        .eq('active', true)
        .eq('approval_status', estadoPublico);

    final termo = sanitizeSearchTerm(query);
    if (termo != null) {
      // Procura no nome e na descrição, como fazia o repositório simulado. O
      // nome da loja ainda não entra: exige filtrar pela tabela ligada.
      //
      // O valor vai entre aspas. Medido contra a API: sem elas, um termo como
      // `a,secret_col.gte.0` era lido como estrutura do filtro e devolvia
      // "column does not exist", o que permitia enumerar as colunas da tabela
      // pela caixa de pesquisa. Limpar o texto e aspá-lo são defesas
      // independentes; fica-se com as duas.
      builder = builder.or(
        'name.ilike."%$termo%",description.ilike."%$termo%"',
      );
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      builder = builder.eq('category', categoryId);
    }
    if (minPrice != null) builder = builder.gte('price', minPrice);
    if (maxPrice != null) builder = builder.lte('price', maxPrice);

    // 'rating' cai no caso geral de propósito: ordenar por uma nota que é zero
    // em todas as linhas não muda nada, e o mais recente é a ordem útil.
    final data = await switch (sortBy) {
      'price_asc' => builder.order('price', ascending: true).limit(pageSize),
      'price_desc' => builder.order('price', ascending: false).limit(pageSize),
      _ => builder.order('created_at', ascending: false).limit(pageSize),
    };
    var produtos = _mapList(data);

    // As avaliações ainda não existem na base de dados, por isso toda a gente
    // tem nota zero. Aplicar o filtro mesmo assim é o comportamento honesto:
    // quem pede "4 estrelas ou mais" recebe uma lista vazia, em vez de receber
    // tudo e julgar que aqueles produtos têm 4 estrelas. O filtro deixa de
    // mentir sozinho quando as avaliações forem reais.
    if (minRating != null && minRating > 0) {
      produtos = produtos.where((p) => p.rating >= minRating).toList();
    }

    return produtos;
  }

  @override
  Future<String> uploadPhoto(Uint8List bytes) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception('Inicie sessão para continuar.');
    final png = bytes.length > 3 && bytes[0] == 0x89 && bytes[1] == 0x50;
    final webp = bytes.length > 11 && bytes[8] == 0x57 && bytes[9] == 0x45;
    final ext = png ? 'png' : (webp ? 'webp' : 'jpg');
    // the storage policy only accepts files inside the seller's own folder
    final path = '$uid/${DateTime.now().microsecondsSinceEpoch}.$ext';
    final bucket = _client.storage.from('product-photos');
    await bucket.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        contentType: 'image/${png || webp ? ext : 'jpeg'}',
      ),
    );
    return bucket.getPublicUrl(path);
  }

  @override
  Future<Product> add(Product product) async {
    _conferir(product);
    final data = await _client
        .from('product')
        .insert(ProductMapper.toRow(product))
        .select(ProductMapper.selection)
        .single();
    return ProductMapper.fromRow(data);
  }

  @override
  Future<Product> update(Product product) async {
    _conferir(product);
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
    //
    // O `select` não é decoração: sem ele, um id que não existe ou uma linha
    // barrada pelo RLS devolvem zero linhas sem erro nenhum, e a aplicação
    // anunciava "produto removido" sobre um produto que continua activo.
    final afectadas = await _client
        .from('product')
        .update({
          'active': false,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id)
        .select('id');

    if ((afectadas as List).isEmpty) {
      throw StateError('Não foi possível remover o produto.');
    }
  }

  void _conferir(Product product) {
    final problema = ProductMapper.validate(product);
    if (problema != null) throw StateError(problema);
  }

  /// Tira do texto procurado os caracteres que partiriam o pedido.
  ///
  /// `.` e `:` ficam de propósito: com o valor entre aspas no `or`, são texto,
  /// e retirá-los estragava pesquisas legítimas como "3.5 kg". Já `"` e `\`
  /// têm de sair: com eles dava para fechar as aspas e voltar a escrever o
  /// filtro (verificado contra a API: dá erro de sintaxe, mas não se arrisca).
  ///
  /// Dois perigos diferentes: `%` e `_` são caracteres especiais do `like`, e
  /// uma vírgula ou um parêntesis partem a sintaxe do `or` do PostgREST, que os
  /// usa para separar e agrupar condições. Procurar "100%" devolve o que tiver
  /// "100" — o utilizador vê resultados a mais, nunca um erro.
  static String? sanitizeSearchTerm(String? query) {
    if (query == null) return null;
    final limpo = query
        .replaceAll(RegExp(r'[%_,()\\"*]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return limpo.isEmpty ? null : limpo;
  }

  List<Product> _mapList(dynamic data) => (data as List)
      .map((e) => ProductMapper.fromRow(e as Map<String, dynamic>))
      .toList();
}
