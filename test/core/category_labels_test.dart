import 'package:banca_app/core/data/categories.dart';
import 'package:banca_app/core/widgets/category_chip.dart';
import 'package:banca_app/core/widgets/category_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// As etiquetas das categorias têm todas o mesmo tamanho de letra.
///
/// Antes, um FittedBox encolhia só a mais comprida ("Computadores"), que ficava
/// mais pequena do que "Moda" ou "Casa", mais ainda com a letra aumentada.

Future<void> _montar(
  WidgetTester t, {
  required double escala,
  double largura = 390,
}) async {
  t.view.physicalSize = Size(largura, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(escala)),
        child: c!,
      ),
      home: Scaffold(
        body: CategoryStrip(categories: appCategories, onSelected: (_) {}),
      ),
    ),
  );
}

void main() {
  for (final escala in [1.0, 1.5, 2.0]) {
    testWidgets(
      'a ${(escala * 100).round()}% todas as etiquetas têm o mesmo tamanho',
      (t) async {
        await _montar(t, escala: escala);

        final rotulos = t.widgetList<Text>(
          find.descendant(
            of: find.byType(CategoryChip),
            matching: find.byType(Text),
          ),
        );
        final tamanhos = {for (final r in rotulos) r.style?.fontSize};

        expect(rotulos, isNotEmpty);
        expect(
          tamanhos,
          hasLength(1),
          reason: 'tamanhos diferentes: $tamanhos',
        );
      },
    );

    testWidgets(
      'a ${(escala * 100).round()}% nenhuma etiqueta é encolhida à força',
      (t) async {
        await _montar(t, escala: escala);

        expect(
          find.descendant(
            of: find.byType(CategoryChip),
            matching: find.byType(FittedBox),
          ),
          findsNothing,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
}
