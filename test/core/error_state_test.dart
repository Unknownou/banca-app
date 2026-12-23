import 'package:banca_app/core/errors/friendly_error.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mensagemDeErro', () {
    // A tabela de mensagens é a do friendlyError (testada em
    // friendly_error_test); aqui só se garante que o ErrorState a usa.
    test('é o friendlyError', () {
      for (final e in [
        'SocketException: Failed host lookup',
        'permission denied for table x',
        "LateInitializationError: Field '' has not been initialized",
      ]) {
        expect(mensagemDeErro(e), friendlyError(e), reason: e);
      }
    });

    test('um erro nulo não rebenta', () {
      expect(mensagemDeErro(null), isNotEmpty);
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
