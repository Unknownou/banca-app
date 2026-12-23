import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/data/categories.dart';
import 'package:banca_app/data/supabase/mappers/product_mapper.dart';
import 'package:banca_app/data/supabase/repositories/supabase_product_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uma linha como a tabela `product` real a devolve.
Map<String, dynamic> linha({
  Object? compareAtPrice,
  Object? price = 250.0,
  Map<String, dynamic>? loja = const {
    'store_name': 'Banca do Zé',
    'verified': true,
  },
}) {
  return {
    'id': 'p1',
    'seller_id': 's1',
    'name': 'Capulana',
    'description': 'Tecido tradicional',
    'price': price,
    'compare_at_price': compareAtPrice,
    'stock': 7,
    'photos': ['https://exemplo.mz/1.jpg', 'https://exemplo.mz/2.jpg'],
    'active': true,
    'category': 'moda',
    'created_at': '2026-12-01T10:00:00Z',
    'seller_profile': ?loja,
  };
}

void main() {
  group('ProductMapper.fromRow', () {
    test('traduz os nomes das colunas que não coincidem com o modelo', () {
      final p = ProductMapper.fromRow(linha(compareAtPrice: 400.0));

      // O modelo diz image_urls, a tabela diz photos.
      expect(p.imageUrls, hasLength(2));
      // O modelo diz category_id, a tabela diz category.
      expect(p.categoryId, 'moda');
      // O modelo diz original_price, a tabela diz compare_at_price.
      expect(p.originalPrice, 400.0);
      // O modelo diz is_active, a tabela diz active.
      expect(p.isActive, isTrue);
    });

    test('o nome da loja vem de seller_profile', () {
      final p = ProductMapper.fromRow(linha());
      expect(p.sellerName, 'Banca do Zé');
      expect(p.sellerVerified, isTrue);
    });

    test('sem seller_profile no pedido, não rebenta', () {
      // Acontece numa escrita que devolva só a linha do produto.
      final p = ProductMapper.fromRow(linha(loja: null));
      expect(p.sellerName, '');
      expect(p.sellerVerified, isFalse);
    });

    test('sem desconto, originalPrice fica nulo', () {
      final p = ProductMapper.fromRow(linha());
      expect(p.originalPrice, isNull);
      expect(p.discountPercent, isNull);
    });

    test('um numeric que chegue como texto é lido como número', () {
      final p = ProductMapper.fromRow(
        linha(price: '1250.50', compareAtPrice: '1500'),
      );
      expect(p.price, 1250.50);
      expect(p.originalPrice, 1500.0);
    });

    test('não inventa avaliações que a base de dados não tem', () {
      final p = ProductMapper.fromRow(linha());
      expect(p.rating, 0);
      expect(p.reviewCount, 0);
    });
  });

  group('ProductMapper.toRow', () {
    final produto = Product(
      id: 'p1',
      name: 'Capulana',
      description: 'Tecido',
      price: 250,
      originalPrice: 400,
      imageUrls: const ['https://exemplo.mz/1.jpg'],
      categoryId: 'moda',
      sellerId: 's1',
      sellerName: 'Banca do Zé',
      stock: 7,
      createdAt: DateTime.utc(2026, 12, 1),
    );

    test('escreve nos nomes reais das colunas', () {
      final row = ProductMapper.toRow(produto);
      expect(row['photos'], ['https://exemplo.mz/1.jpg']);
      expect(row['category'], 'moda');
      expect(row['compare_at_price'], 400);
      expect(row['active'], isTrue);
    });

    test('deixa de fora o que a tabela não tem', () {
      final row = ProductMapper.toRow(produto);

      // Estes campos existem no modelo e em nenhuma coluna. Se fossem na
      // escrita, o insert falhava inteiro.
      for (final ausente in [
        'image_urls',
        'category_id',
        'is_active',
        'original_price',
        'seller_name',
        'seller_verified',
        'rating',
        'review_count',
        'delivery_days_min',
        'delivery_city',
        'variants',
        'id',
      ]) {
        expect(row.containsKey(ausente), isFalse, reason: ausente);
      }
    });
  });

  group('sanitizeSearchTerm', () {
    test('tira os caracteres especiais do like', () {
      expect(SupabaseProductRepository.sanitizeSearchTerm('100%'), '100');
      expect(SupabaseProductRepository.sanitizeSearchTerm('a_b'), 'a b');
    });

    test('tira o que partiria a sintaxe do or do PostgREST', () {
      // Uma vírgula separa condições; um parêntesis agrupa-as.
      expect(
        SupabaseProductRepository.sanitizeSearchTerm('arroz,active.eq.false'),
        'arroz active.eq.false',
      );
      expect(SupabaseProductRepository.sanitizeSearchTerm('(x)'), 'x');
    });

    test('texto vazio ou só espaços não vira filtro', () {
      expect(SupabaseProductRepository.sanitizeSearchTerm(''), isNull);
      expect(SupabaseProductRepository.sanitizeSearchTerm('   '), isNull);
      expect(SupabaseProductRepository.sanitizeSearchTerm(null), isNull);
      expect(SupabaseProductRepository.sanitizeSearchTerm('%%%'), isNull);
    });

    test('pontos e dois pontos ficam: com o valor aspado são só texto', () {
      expect(SupabaseProductRepository.sanitizeSearchTerm('arroz 3.5kg'), 'arroz 3.5kg');
      expect(SupabaseProductRepository.sanitizeSearchTerm('modelo: x'), 'modelo: x');
    });

    test('aspas e barra invertida saem: fecham o valor aspado', () {
      expect(SupabaseProductRepository.sanitizeSearchTerm('a" ,b'), 'a b');
      expect(SupabaseProductRepository.sanitizeSearchTerm(r'a\b'), 'a b');
    });

    test('espaços repetidos que a limpeza deixa são juntados', () {
      expect(SupabaseProductRepository.sanitizeSearchTerm('a,,,b'), 'a b');
    });

    test('o ataque medido contra a API fica sem estrutura de filtro', () {
      // `a,secret_col.gte.0` era lido como uma segunda condição e devolvia
      // "column does not exist", o que permitia enumerar colunas.
      final limpo = SupabaseProductRepository.sanitizeSearchTerm('a,secret_col.gte.0');
      expect(limpo, isNot(contains(',')));
    });

    test('uma pesquisa normal passa intacta', () {
      expect(
        SupabaseProductRepository.sanitizeSearchTerm('  capulana azul '),
        'capulana azul',
      );
    });
  });

  group('ProductMapper.validate', () {
    Product com({
      String name = 'Capulana',
      String description = 'Tecido',
      double price = 250,
      double? originalPrice,
      int stock = 7,
      List<String> imageUrls = const ['a'],
      String categoryId = 'moda',
    }) {
      return Product(
        id: 'p1',
        name: name,
        description: description,
        price: price,
        originalPrice: originalPrice,
        imageUrls: imageUrls,
        categoryId: categoryId,
        sellerId: 's1',
        sellerName: 'Banca',
        stock: stock,
        createdAt: DateTime.utc(2026),
      );
    }

    test('um produto bom passa', () {
      expect(ProductMapper.validate(com()), isNull);
    });

    test('nome curto ou comprido demais', () {
      expect(ProductMapper.validate(com(name: 'A')), contains('2 e 120'));
      expect(ProductMapper.validate(com(name: ' A ')), contains('2 e 120'));
      expect(ProductMapper.validate(com(name: 'x' * 121)), contains('2 e 120'));
    });

    test('preço fora do que a tabela aceita', () {
      // A restrição é price >= 1: um produto grátis é recusado.
      expect(ProductMapper.validate(com(price: 0)), contains('preço'));
      expect(ProductMapper.validate(com(price: 1000001)), contains('preço'));
      expect(ProductMapper.validate(com(price: 1)), isNull);
    });

    test('preço antigo tem de ser maior do que o actual', () {
      expect(
        ProductMapper.validate(com(price: 250, originalPrice: 200)),
        contains('preço antigo'),
      );
      expect(
        ProductMapper.validate(com(price: 250, originalPrice: 250)),
        contains('preço antigo'),
      );
      expect(
        ProductMapper.validate(com(price: 250, originalPrice: 400)),
        isNull,
      );
    });

    test('stock, descrição e número de fotografias', () {
      expect(ProductMapper.validate(com(stock: -1)), contains('stock'));
      expect(ProductMapper.validate(com(stock: 100001)), contains('stock'));
      expect(
        ProductMapper.validate(com(description: 'x' * 2001)),
        contains('descrição'),
      );
      expect(
        ProductMapper.validate(com(imageUrls: List.filled(9, 'a'))),
        contains('8 fotografias'),
      );
    });

    test('categoria que a base de dados não aceita', () {
      // Era este o problema: os ecrãs mandavam '1', e a restrição CHECK da
      // tabela só aceita os nomes.
      expect(
        ProductMapper.validate(com(categoryId: '1')),
        contains('Categoria'),
      );
      expect(
        ProductMapper.validate(com(categoryId: 'nao-existe')),
        contains('Categoria'),
      );
    });
  });

  group('categorias', () {
    // Os valores da restrição CHECK de `product.category`, confirmados na base
    // de dados. Este teste existe para que ninguém acrescente uma categoria na
    // aplicação sem a acrescentar também na base de dados — que foi exactamente
    // a divergência que partiu a publicação de produtos.
    const naBaseDeDados = {
      'moda', 'eletronicos', 'computadores', 'casa', 'beleza', 'saude',
      'alimentacao', 'desporto', 'brinquedos', 'livros', 'automoveis',
      'construcao', 'agricultura', 'animais', 'acessorios', 'artesanato',
      'servicos', 'outros',
    };

    test('as categorias mostradas são as que a base de dados aceita', () {
      final mostradas = appCategories.map((c) => c.id).toSet();
      expect(mostradas, naBaseDeDados);
    });

    test('a lista de validação acompanha as categorias mostradas', () {
      expect(categoriasValidas, naBaseDeDados);
    });

    test('nenhuma categoria repetida, senão o menu suspenso rebenta', () {
      final ids = appCategories.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
    });
  });
}
