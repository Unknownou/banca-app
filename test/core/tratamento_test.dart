import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A app trata o utilizador por "você" ("o seu carrinho", "tem um cupão?").
/// Havia cinco frases em "tu" ("o teu carrinho", "tens um cupão?") no meio das
/// outras 200 e tal. Esta guarda impede que a mistura volte.
void main() {
  // Formas que só existem no tratamento por "tu".
  final tu = RegExp(
    r"'[^'\n]*\b(teu|tua|teus|tuas|tens|podes|queres|procuras|precisas)\b[^'\n]*'",
    caseSensitive: false,
  );

  // Áreas de outra secção: avisadas, não alteradas aqui.
  const deOutraArea = [
    'lib/features/seller/',
    'lib/features/support/',
    'lib/features/logistics/',
    'lib/core/l10n/strings_en.dart', // o inglês não tem "tu"
  ];

  test('nenhuma frase da app trata o utilizador por "tu"', () {
    final achadas = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (deOutraArea.any(f.path.contains)) continue;
      final linhas = f.readAsLinesSync();
      for (var i = 0; i < linhas.length; i++) {
        final l = linhas[i];
        if (l.trimLeft().startsWith('//') || l.trimLeft().startsWith('///'))
          continue;
        if (tu.hasMatch(l)) achadas.add('${f.path}:${i + 1}  ${l.trim()}');
      }
    }
    expect(achadas, isEmpty, reason: 'Use "você": "o seu", "tem", "pode"...');
  });
}
