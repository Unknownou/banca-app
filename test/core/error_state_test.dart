import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mensagemDeErro', () {
    test('sem rede: diz para verificar a ligação', () {
      for (final e in [
        'SocketException: Failed host lookup',
        'ClientException: Failed to fetch',
        'TimeoutException after 0:00:30',
        'XMLHttpRequest error.',
      ]) {
        expect(mensagemDeErro(e), contains('ligação à internet'), reason: e);
      }
    });

    test('sessão ou permissão: diz para entrar de novo', () {
      for (final e in [
        'PostgrestException(message: JWT expired, code: PGRST301)',
        'permission denied for table seller_kyc',
        'Not authenticated',
      ]) {
        expect(mensagemDeErro(e), contains('Entre de novo'), reason: e);
      }
    });

    test('o resto: a culpa não é de quem usa', () {
      expect(
        mensagemDeErro(
          "LateInitializationError: Field '' has not been initialized",
        ),
        contains('do nosso lado'),
      );
      expect(mensagemDeErro(null), contains('do nosso lado'));
    });

    test('nunca repete o texto da excepção', () {
      const crua =
          "LateInitializationError: Field 'x' has not been initialized";
      expect(mensagemDeErro(crua), isNot(contains('LateInitialization')));
      expect(mensagemDeErro(crua), isNot(contains('Field')));
    });
  });

  group('ErrorState', () {
    testWidgets('não mostra a excepção ao utilizador', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ErrorState(
              error: 'PostgrestException: relation "x" does not exist',
            ),
          ),
        ),
      );
      expect(find.textContaining('PostgrestException'), findsNothing);
      expect(find.textContaining('relation'), findsNothing);
      expect(find.textContaining('Erro:'), findsNothing);
    });

    testWidgets('sem onRetry não mostra o botão', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ErrorState(error: 'x')),
        ),
      );
      expect(find.byType(ElevatedButton), findsNothing);
    });

    testWidgets('com onRetry, tocar no botão volta a tentar', (tester) async {
      var tentativas = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ErrorState(error: 'x', onRetry: () => tentativas++),
          ),
        ),
      );
      await tester.tap(find.byType(ElevatedButton));
      expect(tentativas, 1);
    });

    testWidgets('a variante compacta também tem "tentar de novo"', (
      tester,
    ) async {
      var tentativas = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ErrorState(
              error: 'x',
              compact: true,
              onRetry: () => tentativas++,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextButton));
      expect(tentativas, 1);
    });
  });
}
