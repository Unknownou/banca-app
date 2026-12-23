import 'package:banca_app/core/errors/friendly_error.dart';
import 'package:flutter_test/flutter_test.dart';

/// O que `friendlyError` garante a quem usa a app: nunca ver texto técnico.
void main() {
  group('friendlyError', () {
    test('sem rede', () {
      for (final e in [
        'SocketException: Failed host lookup',
        'ClientException: Failed to fetch',
        'XMLHttpRequest error.',
      ]) {
        expect(friendlyError(e), contains('ligação à internet'), reason: e);
      }
    });

    test('sessão expirada ou sem sessão', () {
      for (final e in [
        'PostgrestException(message: JWT expired, code: PGRST301)',
        'Not authenticated',
      ]) {
        expect(friendlyError(e), contains('Sessão expirada'), reason: e);
      }
    });

    test('permissões da base de dados não aparecem em inglês', () {
      for (final e in [
        'permission denied for table seller_kyc',
        'new row violates row-level security policy for table "profile"',
        'PostgrestException(message: x, code: 42501)',
      ]) {
        final m = friendlyError(e);
        expect(m, contains('permissão'), reason: e);
        expect(m, isNot(contains('table')), reason: e);
      }
    });

    test('erros do próprio Dart não aparecem (o caso do checkout)', () {
      for (final e in [
        "LateInitializationError: Field '' has not been initialized.",
        'TypeError: null is not a subtype of type String',
        'RangeError (index): Invalid value',
      ]) {
        expect(
          friendlyError(e),
          'Algo correu mal. Tente novamente.',
          reason: e,
        );
      }
    });

    test('as mensagens do nosso servidor passam (são para as pessoas)', () {
      expect(
        friendlyError(
          'PostgrestException(message: Saldo insuficiente, code: P0001)',
        ),
        'Saldo insuficiente',
      );
    });

    test('uma frase normal em português passa intacta', () {
      expect(
        friendlyError(Exception('Número ou senha incorrectos')),
        'Número ou senha incorrectos',
      );
    });
  });
}
