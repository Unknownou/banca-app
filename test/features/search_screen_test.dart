import 'package:banca_app/core/models/product.dart';
import 'package:banca_app/core/providers/wishlist_provider.dart';
import 'package:banca_app/core/widgets/product_card.dart';
import 'package:banca_app/data/di/repositories_module.dart';
import 'package:banca_app/data/mock/repositories/mock_product_repository.dart';
import 'package:banca_app/features/home/screens/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fixtures.dart';

/// O ecrã de pesquisa a funcionar de ponta a ponta, com produtos escolhidos.
class _Repo extends MockProductRepository {
  final List<Product> produtos;
  _Repo(this.produtos);

  @override
  Future<List<Product>> search({
    String? query,
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    String? sortBy,
  }) async => [
    for (final p in produtos)
      if (categoryId == null || p.categoryId == categoryId) p,
  ];
}

Product _p(
  String id, {
  required String categoria,
  int stock = 5,
  double? antes,
}) => makeProduct(
  id: id,
  price: 100,
  stock: stock,
).copyWith(categoryId: categoria, originalPrice: antes);

Future<void> _abrir(WidgetTester t) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = _Repo([
    _p('moda-normal', categoria: 'moda'),
    _p('moda-promo', categoria: 'moda', antes: 200),
    _p('moda-esgotado', categoria: 'moda', stock: 0),
    _p('eletro', categoria: 'eletronicos'),
  ]);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        productRepositoryProvider.overrideWithValue(repo),
        isWishlistedProvider.overrideWith((ref, id) => false),
      ],
      child: MaterialApp(
        // Nos testes a letra é a Ahem, bem mais larga que a verdadeira, e o
        // texto do cartão transbordava. A 60% cabe, sem esconder erro nenhum.
        // O layout com a fonte real está verificado por captura (100%, 150%
        // e 200%); aqui interessa o comportamento dos filtros.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(0.6)),
          child: child!,
        ),
        home: const SearchScreen(),
      ),
    ),
  );
  await t.pump();
}

Future<void> _filtros(WidgetTester t) async {
  await t.tap(find.byIcon(Icons.tune));
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _aplicar(WidgetTester t) async {
  await t.ensureVisible(find.byType(ElevatedButton));
  await t.tap(find.byType(ElevatedButton));
  // Passos curtos em vez de pumpAndSettle: o esqueleto de carregamento anima
  // em ciclo e nunca "assenta".
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

List<String> _ids(WidgetTester t) => [
  for (final c in t.widgetList<ProductCard>(find.byType(ProductCard)))
    c.product.id,
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('sem texto nem filtros mostra o histórico, não produtos', (
    t,
  ) async {
    await _abrir(t);
    expect(find.byType(ProductCard), findsNothing);
  });

  testWidgets(
    'escolher uma categoria, sem escrever nada, mostra os produtos dela',
    (t) async {
      await _abrir(t);

      await _filtros(t);
      await t.tap(find.byType(FilterChip).at(1)); // a primeira categoria: moda
      await _aplicar(t);

      expect(_ids(t), ['moda-normal', 'moda-promo', 'moda-esgotado']);
    },
  );

  testWidgets('"só com stock" tira os esgotados', (t) async {
    await _abrir(t);
    await _filtros(t);
    await t.tap(find.byType(FilterChip).at(1));
    await t.ensureVisible(find.byType(SwitchListTile).at(0));
    await t.tap(find.byType(SwitchListTile).at(0));
    await _aplicar(t);

    expect(_ids(t), ['moda-normal', 'moda-promo']);
  });

  testWidgets('"só com desconto" deixa só o que tem preço antigo maior', (
    t,
  ) async {
    await _abrir(t);
    await _filtros(t);
    await t.tap(find.byType(FilterChip).at(1));
    await t.ensureVisible(find.byType(SwitchListTile).at(1));
    await t.tap(find.byType(SwitchListTile).at(1));
    await _aplicar(t);

    expect(_ids(t), ['moda-promo']);
  });

  testWidgets('os dois filtros juntos', (t) async {
    await _abrir(t);
    await _filtros(t);
    await t.tap(find.byType(FilterChip).at(1));
    for (final i in [0, 1]) {
      await t.ensureVisible(find.byType(SwitchListTile).at(i));
      await t.tap(find.byType(SwitchListTile).at(i));
    }
    await _aplicar(t);

    expect(_ids(t), ['moda-promo']);
  });

  testWidgets('"Limpar" desfaz os filtros e volta ao histórico', (t) async {
    await _abrir(t);
    await _filtros(t);
    await t.tap(find.byType(FilterChip).at(1));
    await _aplicar(t);
    expect(_ids(t), isNotEmpty);

    await _filtros(t);
    await t.tap(find.byType(TextButton).first); // Limpar
    await _aplicar(t);

    expect(find.byType(ProductCard), findsNothing);
  });

  testWidgets('o botão de filtros mostra a marca quando há filtros activos', (
    t,
  ) async {
    await _abrir(t);
    expect(find.byType(Badge), findsOneWidget);
    expect(t.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);

    await _filtros(t);
    await t.ensureVisible(find.byType(SwitchListTile).at(0));
    await t.tap(find.byType(SwitchListTile).at(0));
    await _aplicar(t);

    expect(t.widget<Badge>(find.byType(Badge)).isLabelVisible, isTrue);
  });
}
