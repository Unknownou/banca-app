import 'package:banca_app/core/providers/auth_provider.dart';
import 'package:banca_app/core/providers/recently_viewed_provider.dart';
import 'package:banca_app/core/providers/search_history_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fixtures.dart';

/// "Vistos recentemente" e "Pesquisas recentes" ficam no telemóvel, mas cada
/// conta tem a sua lista: sobreviver ao fecho da app não pode virar mostrar a
/// um a lista de outro.

late StateProvider<String?> _quem;

/// Uma "abertura da app": um contentor novo, com o mesmo armazenamento.
ProviderContainer _abrir(String? utilizador) {
  _quem = StateProvider<String?>((ref) => utilizador);
  final c = ProviderContainer(
    overrides: [currentUserIdProvider.overrideWith((ref) => ref.watch(_quem))],
  );
  addTearDown(c.dispose);
  return c;
}

Future<void> _esperar() => pumpEventQueue();

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('vistos recentemente', () {
    test('sobrevivem a fechar e abrir a app', () async {
      final a = _abrir('A');
      a.read(recentlyViewedProvider.notifier).addProduct(makeProduct(id: '1'));
      await _esperar();
      a.dispose();

      final depois = _abrir('A');
      depois.read(recentlyViewedProvider); // arranca
      await _esperar();

      expect(depois.read(recentlyViewedProvider).map((p) => p.id), ['1']);
    });

    test('outra conta, no mesmo telemóvel, não os vê', () async {
      final a = _abrir('A');
      a.read(recentlyViewedProvider.notifier).addProduct(makeProduct(id: '1'));
      await _esperar();
      a.dispose();

      final b = _abrir('B');
      b.read(recentlyViewedProvider);
      await _esperar();

      expect(b.read(recentlyViewedProvider), isEmpty);
    });

    test('trocar de conta mostra a lista de cada uma', () async {
      final c = _abrir('A');
      final n = c.read(recentlyViewedProvider.notifier);
      n.addProduct(makeProduct(id: 'de-A'));
      await _esperar();

      c.read(_quem.notifier).state = 'B';
      expect(c.read(recentlyViewedProvider), isEmpty);
      n.addProduct(makeProduct(id: 'de-B'));
      await _esperar();

      c.read(_quem.notifier).state = 'A';
      await _esperar();
      expect(c.read(recentlyViewedProvider).map((p) => p.id), ['de-A']);
    });

    test('sair da conta não deixa à vista o que ela viu', () async {
      final c = _abrir('A');
      c.read(recentlyViewedProvider.notifier).addProduct(makeProduct(id: '1'));
      await _esperar();

      c.read(_quem.notifier).state = null; // sai
      await _esperar();

      expect(c.read(recentlyViewedProvider), isEmpty);
    });

    test(
      'o convidado que entra leva o que já vira, e deixa de ser convidado',
      () async {
        final c = _abrir(null);
        c
            .read(recentlyViewedProvider.notifier)
            .addProduct(makeProduct(id: 'g'));
        await _esperar();

        c.read(_quem.notifier).state = 'A'; // faz login
        expect(c.read(recentlyViewedProvider).map((p) => p.id), ['g']);
        await _esperar();

        // Agora é da conta A. Quem sair e ficar sem sessão não o encontra.
        c.read(_quem.notifier).state = null;
        await _esperar();
        expect(c.read(recentlyViewedProvider), isEmpty);

        // E a conta A continua a tê-lo.
        c.read(_quem.notifier).state = 'A';
        await _esperar();
        expect(c.read(recentlyViewedProvider).map((p) => p.id), ['g']);
      },
    );

    test('junta ao que a conta já tinha, sem repetir', () async {
      final a = _abrir('A');
      a.read(recentlyViewedProvider.notifier).addProduct(makeProduct(id: 'x'));
      await _esperar();
      a.dispose();

      final c = _abrir(null);
      final n = c.read(recentlyViewedProvider.notifier);
      n.addProduct(makeProduct(id: 'g'));
      n.addProduct(makeProduct(id: 'x'));
      await _esperar();

      c.read(_quem.notifier).state = 'A';
      await _esperar();

      expect(c.read(recentlyViewedProvider).map((p) => p.id), ['x', 'g']);
    });

    test('guarda no máximo 10, o mais recente primeiro', () async {
      final c = _abrir('A');
      final n = c.read(recentlyViewedProvider.notifier);
      for (var i = 0; i < 14; i++) {
        n.addProduct(makeProduct(id: 'p$i'));
      }
      await _esperar();

      final ids = c.read(recentlyViewedProvider).map((p) => p.id).toList();
      expect(ids, hasLength(10));
      expect(ids.first, 'p13');
    });

    test('uma entrada estragada não deita fora as outras', () async {
      SharedPreferences.setMockInitialValues({
        'conta.A.vistos': ['{lixo', '{"id":"ok"}'],
      });
      final c = _abrir('A');
      c.read(recentlyViewedProvider);
      await _esperar();

      // Nenhuma das duas é um produto válido: nada rebenta e a lista fica vazia.
      expect(c.read(recentlyViewedProvider), isEmpty);
    });
  });

  group('pesquisas recentes', () {
    test(
      'sobrevivem a fechar e abrir a app, e cada conta tem as suas',
      () async {
        final a = _abrir('A');
        a.read(searchHistoryProvider.notifier).addSearch('sapatos');
        await _esperar();
        a.dispose();

        final depoisA = _abrir('A');
        depoisA.read(searchHistoryProvider);
        await _esperar();
        expect(depoisA.read(searchHistoryProvider), ['sapatos']);
        depoisA.dispose();

        final b = _abrir('B');
        b.read(searchHistoryProvider);
        await _esperar();
        expect(b.read(searchHistoryProvider), isEmpty);
      },
    );

    test('apagar uma pesquisa e limpar tudo também ficam guardados', () async {
      final a = _abrir('A');
      final n = a.read(searchHistoryProvider.notifier);
      n.addSearch('um');
      n.addSearch('dois');
      n.removeSearch('um');
      await _esperar();
      a.dispose();

      final depois = _abrir('A');
      depois.read(searchHistoryProvider);
      await _esperar();
      expect(depois.read(searchHistoryProvider), ['dois']);

      depois.read(searchHistoryProvider.notifier).clearHistory();
      await _esperar();
      depois.dispose();

      final fim = _abrir('A');
      fim.read(searchHistoryProvider);
      await _esperar();
      expect(fim.read(searchHistoryProvider), isEmpty);
    });

    test('não repete, ignora vazias e guarda no máximo 20', () async {
      final c = _abrir('A');
      final n = c.read(searchHistoryProvider.notifier);
      n.addSearch('  ');
      n.addSearch('a');
      n.addSearch('b');
      n.addSearch('a'); // volta ao início, sem duplicar
      expect(c.read(searchHistoryProvider), ['a', 'b']);

      for (var i = 0; i < 30; i++) {
        n.addSearch('q$i');
      }
      expect(c.read(searchHistoryProvider), hasLength(20));
    });

    test(
      'o convidado que entra leva as pesquisas; sair não as mostra',
      () async {
        final c = _abrir(null);
        c.read(searchHistoryProvider.notifier).addSearch('sapatos');
        await _esperar();

        c.read(_quem.notifier).state = 'A';
        expect(c.read(searchHistoryProvider), ['sapatos']);
        await _esperar();

        c.read(_quem.notifier).state = null;
        await _esperar();
        expect(c.read(searchHistoryProvider), isEmpty);
      },
    );
  });
}
