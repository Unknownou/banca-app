import 'dart:io';

import 'package:banca_app/core/widgets/product_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Acessibilidade: o que se vê com a letra aumentada e o que um leitor de ecrã
/// lê. Medido com a fonte verdadeira (captura a 100%, 150% e 200%): a 150% o
/// preço antigo ficava cortado e a 200% sumiam o nome, o preço e a avaliação,
/// porque a grelha tinha uma proporção fixa.

Future<SliverGridDelegateWithFixedCrossAxisCount> _grelha(
  WidgetTester t, {
  double escala = 1,
  double largura = 390,
}) async {
  late SliverGridDelegate delegado;
  t.view.physicalSize = Size(largura, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(largura, 800),
          textScaler: TextScaler.linear(escala),
        ),
        child: Builder(
          builder: (context) {
            delegado = productGridDelegate(context);
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return delegado as SliverGridDelegateWithFixedCrossAxisCount;
}

void main() {
  group('altura do cartão de produto', () {
    test('com a letra normal é a proporção de sempre (0,62)', () {
      expect(
        alturaDoCartao(larguraDoCartao: 173, escalaDaLetra: 1),
        closeTo(173 / 0.62, 0.001),
      );
    });

    test('cresce com a letra', () {
      final normal = alturaDoCartao(larguraDoCartao: 173, escalaDaLetra: 1);
      final grande = alturaDoCartao(larguraDoCartao: 173, escalaDaLetra: 1.5);
      final enorme = alturaDoCartao(larguraDoCartao: 173, escalaDaLetra: 2);
      expect(grande, greaterThan(normal));
      expect(enorme, greaterThan(grande));
    });

    test('letra mais pequena que o normal não encolhe o cartão', () {
      expect(
        alturaDoCartao(larguraDoCartao: 173, escalaDaLetra: 0.8),
        alturaDoCartao(larguraDoCartao: 173, escalaDaLetra: 1),
      );
    });

    test(
      'tem um limite, para uma letra absurda não criar cartões gigantes',
      () {
        expect(
          alturaDoCartao(larguraDoCartao: 173, escalaDaLetra: 9),
          alturaDoCartao(larguraDoCartao: 173, escalaDaLetra: 3),
        );
      },
    );
  });

  group('productGridDelegate', () {
    testWidgets('duas colunas num telemóvel, três num ecrã largo', (t) async {
      expect((await _grelha(t)).crossAxisCount, 2);
      expect((await _grelha(t, largura: 800)).crossAxisCount, 3);
    });

    testWidgets('com letra a 200% o cartão é mais alto do que a 100%', (
      t,
    ) async {
      final a100 = (await _grelha(t)).mainAxisExtent!;
      final a200 = (await _grelha(t, escala: 2)).mainAxisExtent!;
      expect(a200, greaterThan(a100 + 60));
    });
  });

  group('guardas', () {
    final ficheiros = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart')) f,
    ];

    // Ficheiros de outra área, comunicados à respectiva secção.
    const deOutraArea = [
      'lib/features/seller/',
      'lib/features/support/',
      'lib/features/product/screens/product_detail_screen.dart',
    ];
    bool ignorar(String caminho) => deOutraArea.any(caminho.contains);

    test('todo o botão só com ícone tem descrição (tooltip)', () {
      final sem = <String>[];
      for (final f in ficheiros.where((f) => !ignorar(f.path))) {
        final s = f.readAsStringSync();
        for (final m in RegExp(r'\bIconButton\(').allMatches(s)) {
          var i = m.end, d = 1;
          while (i < s.length && d > 0) {
            if (s[i] == '(') d++;
            if (s[i] == ')') d--;
            i++;
          }
          if (!s.substring(m.start, i).contains('tooltip:')) {
            sem.add('${f.path}:${s.substring(0, m.start).split('\n').length}');
          }
        }
      }
      expect(
        sem,
        isEmpty,
        reason: 'Um leitor de ecrã só diz "botão" nestes. Acrescente tooltip: tr(context, ...)',
      );
    });

    test('as grelhas de produtos usam productGridDelegate, não 0,62 fixo', () {
      final fixas = <String>[];
      for (final f in ficheiros.where((f) => !ignorar(f.path))) {
        if (f.path.endsWith('product_grid.dart')) continue;
        if (f.readAsStringSync().contains('childAspectRatio: 0.62')) {
          fixas.add(f.path);
        }
      }
      expect(
        fixas,
        isEmpty,
        reason: 'Com letra grande o cartão corta o preço. Use productGridDelegate(context)',
      );
    });
  });
}
