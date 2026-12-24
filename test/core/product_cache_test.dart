import 'package:banca_app/core/cache/product_cache.dart';
import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/providers/product_provider.dart';
import 'package:banca_app/data/di/repositories_module.dart';
import 'package:banca_app/data/mock/repositories/mock_product_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fixtures.dart';

class _SemRede extends MockProductRepository {
  @override
  Future<List<Product>> getAll() async => throw Exception('SocketException');
}

class _ComRede extends MockProductRepository {
  _ComRede(this.produtos);
  final List<Product> produtos;
  @override
  Future<List<Product>> getAll() async => produtos;
}

ProviderContainer _container(MockProductRepository repo) {
  final c = ProviderContainer(
    overrides: [productRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ProductCache', () {
    test('o que se guarda volta igual', () async {
      final cache = ProductCache();
      await cache.save([
        makeProduct(id: 'a', price: 1499),
        makeProduct(id: 'b'),
      ]);

      final lidos = await ProductCache().load();

      expect(lidos.map((p) => p.id), ['a', 'b']);
      expect(lidos.first.price, 1499);
    });

    test('sem nada guardado devolve lista vazia', () async {
      expect(await ProductCache().load(), isEmpty);
    });

    test('conteúdo estragado não rebenta: devolve lista vazia', () async {
      SharedPreferences.setMockInitialValues({'cache.produtos.v1': '{lixo'});
      expect(await ProductCache().load(), isEmpty);

      SharedPreferences.setMockInitialValues({'cache.produtos.v1': '[1,2]'});
      expect(await ProductCache().load(), isEmpty);
    });

    test('guarda no máximo ${ProductCache.maxItems} produtos', () async {
      final cache = ProductCache();
      await cache.save([
        for (var i = 0; i < ProductCache.maxItems + 25; i++)
          makeProduct(id: 'p$i'),
      ]);
      expect(await cache.load(), hasLength(ProductCache.maxItems));
    });

    test('uma lista vazia não apaga o que já estava guardado', () async {
      final cache = ProductCache();
      await cache.save([makeProduct(id: 'a')]);
      await cache.save(const []);
      expect(await cache.load(), hasLength(1));
    });
  });

  group('productsProvider com cache', () {
    test('com rede mostra a lista e guarda-a', () async {
      final c = _container(
        _ComRede([makeProduct(id: 'a'), makeProduct(id: 'b')]),
      );

      final lista = await c.read(productsProvider.future);

      expect(lista, hasLength(2));
      expect(await ProductCache().load(), hasLength(2));
    });

    test('sem rede mostra o que ficou guardado, em vez de erro', () async {
      await ProductCache().save([makeProduct(id: 'guardado')]);
      final c = _container(_SemRede());

      final lista = await c.read(productsProvider.future);

      expect(lista.map((p) => p.id), ['guardado']);
    });

    test('sem rede e sem nada guardado, o erro chega ao ecrã', () async {
      final c = _container(_SemRede());

      await expectLater(c.read(productsProvider.future), throwsException);
    });

    test(
      'uma resposta vazia do servidor não deixa a montra em branco à força',
      () async {
        // O servidor respondeu: a lista vazia é verdade e mostra-se. A cache só
        // entra quando há falha, nunca por a lista vir vazia.
        await ProductCache().save([makeProduct(id: 'velho')]);
        final c = _container(_ComRede(const []));

        expect(await c.read(productsProvider.future), isEmpty);
        expect(await ProductCache().load(), hasLength(1));
      },
    );
  });
}
