import '../../../core/models/product.dart';
import '../../../core/data/categories.dart';

/// Traduz entre a tabela `product` real e o modelo `Product` da aplicação.
///
/// Os dois não coincidem. O modelo foi escrito contra um esquema imaginado:
/// espera `image_urls`, `category_id`, `original_price` e `is_active`, e a
/// tabela tem `photos`, `category`, `compare_at_price` e `active`. Há ainda
/// campos no modelo que não existem em lado nenhum da base de dados
/// (avaliações, prazos de entrega, variantes). Em vez de alterar o modelo, que
/// os 38 ecrãs já usam, a tradução vive aqui, num só sítio.
///
/// Sem dependências do Supabase de propósito: assim pode ser testado sem rede.
class ProductMapper {
  const ProductMapper._();

  /// As colunas a pedir ao PostgREST, com o nome da loja vindo de
  /// `seller_profile` (product.seller_id -> seller_profile.profile_id).
  static const String selection = '*, seller_profile(store_name, verified)';

  static Product fromRow(Map<String, dynamic> row) {
    final seller = row['seller_profile'] as Map<String, dynamic>?;

    return Product(
      id: row['id'] as String,
      name: row['name'] as String,
      description: (row['description'] as String?) ?? '',
      price: _toDouble(row['price'])!,
      originalPrice: _toDouble(row['compare_at_price']),
      imageUrls: _toStringList(row['photos']),
      categoryId: (row['category'] as String?) ?? 'outros',
      sellerId: row['seller_id'] as String,
      // A loja pode não vir no pedido (por exemplo numa escrita que devolve só
      // a linha do produto). Nesse caso fica vazio em vez de rebentar.
      sellerName: (seller?['store_name'] as String?) ?? '',
      sellerVerified: (seller?['verified'] as bool?) ?? false,
      // Calculados pela base de dados a partir das avaliações.
      rating: _toDouble(row['rating']) ?? 0,
      reviewCount: (row['review_count'] as int?) ?? 0,
      stock: (row['stock'] as int?) ?? 0,
      variants: [
        for (final v in row['variants'] as List? ?? const [])
          ProductVariant.fromJson(Map<String, dynamic>.from(v as Map)),
      ],
      weightKg: _toDouble(row['weight_kg']) ?? 1,
      // Prazos, cidade e variantes não têm coluna. Ficam com o valor por
      // omissão do modelo, para não aparecerem como dados verdadeiros.
      createdAt: DateTime.parse(row['created_at'] as String),
      isActive: (row['active'] as bool?) ?? true,
    );
  }

  /// Confere o produto contra as restrições que a tabela impõe.
  ///
  /// A tabela `product` tem sete CHECK. Sem isto, um nome com uma letra ou um
  /// preço a zero chegavam à base de dados e voltavam como um erro do Postgres
  /// em inglês, que o vendedor não percebe. Devolve a mensagem do primeiro
  /// problema, ou nulo se estiver tudo bem.
  static String? validate(Product p) {
    final nome = p.name.trim();
    if (nome.length < 2 || nome.length > 120) {
      return 'O nome do produto tem de ter entre 2 e 120 caracteres.';
    }
    if (p.description.length > 2000) {
      return 'A descrição não pode passar dos 2000 caracteres.';
    }
    if (p.price < 1 || p.price > 1000000) {
      return 'O preço tem de estar entre 1 MT e 1 000 000 MT.';
    }
    final antigo = p.originalPrice;
    if (antigo != null && (antigo <= p.price || antigo > 1000000)) {
      return 'O preço antigo tem de ser maior do que o preço actual '
          'e não pode passar de 1 000 000 MT.';
    }
    if (p.stock < 0 || p.stock > 100000) {
      return 'A quantidade em stock tem de estar entre 0 e 100 000.';
    }
    if (p.imageUrls.length > 8) {
      return 'Um produto pode ter no máximo 8 fotografias.';
    }
    if (!categoriasValidas.contains(p.categoryId)) {
      return 'Categoria inválida. Escolha uma das categorias disponíveis.';
    }
    return null;
  }

  /// As colunas que a tabela aceita. O que o modelo tem a mais fica de fora, em
  /// vez de ir numa coluna que não existe e fazer a escrita falhar.
  static Map<String, dynamic> toRow(Product product) {
    return {
      'seller_id': product.sellerId,
      'name': product.name,
      'description': product.description,
      'price': product.price,
      'compare_at_price': product.originalPrice,
      'stock': product.stock,
      'variants': [for (final v in product.variants) v.toJson()],
      'weight_kg': product.weightKg,
      'photos': product.imageUrls,
      'category': product.categoryId,
      'active': product.isActive,
    };
  }

  static double? _toDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    // `numeric` chega como texto em alguns casos.
    return double.tryParse(value.toString());
  }

  static List<String> _toStringList(Object? value) {
    if (value is List) return value.map((e) => e.toString()).toList();
    return const [];
  }
}
