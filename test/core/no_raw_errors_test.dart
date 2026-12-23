import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nenhum ecrã pode mostrar a excepção crua a quem usa a app.
///
/// Havia 19 sítios com `Text('Erro: $e')`: o utilizador lia coisas como
/// "LateInitializationError: Field '' has not been initialized". Para mostrar
/// uma falha, usa-se `ErrorState` ou `mensagemDeErro(e)`.
final _padroes = [
  RegExp(r'''Erro:\s*\$\{?\s*(e|err|error|erro)\b'''),
  RegExp(r'''subtitle:\s*['"]\$\{?(e|err|error)\}?['"]'''),
];

/// Tira os comentários: o `ErrorState` documenta o padrão antigo por extenso
/// e isso não é uma violação.
String _semComentarios(String codigo) =>
    codigo.split('\n').where((l) => !l.trimLeft().startsWith('//')).join('\n');

List<String> violacoes(String codigo) {
  final limpo = _semComentarios(codigo);
  return [
    for (final p in _padroes)
      for (final m in p.allMatches(limpo)) m.group(0)!,
  ];
}

void main() {
  group('erros legíveis', () {
    test('nenhum ficheiro de lib/ mostra a excepção crua', () {
      final maus = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final v = violacoes(f.readAsStringSync());
        if (v.isNotEmpty) maus.add('${f.path}: $v');
      }
      expect(maus, isEmpty, reason: 'excepções cruas: $maus');
    });

    test('a guarda apanha o padrão antigo (verificação nos dois sentidos)', () {
      expect(violacoes(r"TrText('Erro: $e')"), isNotEmpty);
      // `e.message` também é texto técnico: conta como violação.
      expect(violacoes(r"TrText('Erro: ${e.message}')"), isNotEmpty);
      // Um comentário a descrever o padrão não conta.
      expect(violacoes(r"/// Antes: Text('Erro: $e')"), isEmpty);
      expect(violacoes(r"subtitle: '$e',"), isNotEmpty);
      expect(
        violacoes(r'AppSnackbar.error(context, mensagemDeErro(e));'),
        isEmpty,
      );
    });
  });
}
