import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/providers/product_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

Product _com({
  String id = 'p',
  double price = 100,
  double? antes,
  int stock = 5,
}) => makeProduct(
  id: id,
  price: price,
  stock: stock,
).copyWith(originalPrice: antes);

void main() {
  final lista = [
    _com(id: 'normal'),
    _com(id: 'desconto', price: 80, antes: 100),
    _com(id: 'esgotado', stock: 0),
    _com(id: 'esgotado-desconto', price: 50, antes: 90, stock: 0),
    _com(
      id: 'preco-igual',
      antes: 100,
    ), // "antes" igual ao preço não é desconto
  ];
  List<String> ids(ProductSearchParams p) =>
      p.refine(lista).map((e) => e.id).toList();

  group('refine', () {
    test('sem filtros devolve tudo, pela mesma ordem', () {
      expect(ids(const ProductSearchParams()), [
        'normal',
        'desconto',
        'esgotado',
        'esgotado-desconto',
        'preco-igual',
      ]);
    });

    test('só com stock tira os esgotados', () {
      expect(ids(const ProductSearchParams(inStockOnly: true)), [
        'normal',
        'desconto',
        'preco-igual',
      ]);
    });

    test('só com desconto exige um preço antigo MAIOR que o actual', () {
      expect(ids(const ProductSearchParams(onSale: true)), [
        'desconto',
        'esgotado-desconto',
      ]);
    });

    test('os dois juntos: com desconto E com stock', () {
      expect(ids(const ProductSearchParams(inStockOnly: true, onSale: true)), [
        'desconto',
      ]);
    });
  });

  group('hasFilters', () {
    test('só o texto e a ordenação não contam como filtro', () {
      expect(const ProductSearchParams(query: 'sapatos').hasFilters, isFalse);
      expect(
        const ProductSearchParams(sortBy: 'price_asc').hasFilters,
        isFalse,
      );
    });

    test('cada filtro conta', () {
      expect(const ProductSearchParams(categoryId: 'moda').hasFilters, isTrue);
      expect(const ProductSearchParams(minPrice: 10).hasFilters, isTrue);
      expect(const ProductSearchParams(maxPrice: 10).hasFilters, isTrue);
      expect(const ProductSearchParams(minRating: 4).hasFilters, isTrue);
      expect(const ProductSearchParams(inStockOnly: true).hasFilters, isTrue);
      expect(const ProductSearchParams(onSale: true).hasFilters, isTrue);
    });

    test('avaliação mínima zero não é filtro', () {
      expect(const ProductSearchParams(minRating: 0).hasFilters, isFalse);
    });
  });

  test('os dois filtros novos distinguem pedidos (a cache do provider)', () {
    expect(
      const ProductSearchParams(inStockOnly: true),
      isNot(const ProductSearchParams()),
    );
    expect(
      const ProductSearchParams(onSale: true).hashCode,
      isNot(const ProductSearchParams().hashCode),
    );
    expect(
      const ProductSearchParams(onSale: true),
      const ProductSearchParams(onSale: true),
    );
  });
}
