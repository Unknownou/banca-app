import 'dart:io';

import 'package:banca_app/data/mock/mock_categories.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guardas entre as categorias, os ficheiros no disco e a base de dados.
///
/// Acrescentar uma categoria e esquecer a imagem, ou escrever o nome do
/// ficheiro com um erro, dá um buraco na fila que só se vê a correr a app.
/// Estes testes falham antes disso.
void main() {
  group('ilustrações das categorias', () {
    test('cada categoria tem uma ilustração', () {
      for (final c in mockCategories) {
        expect(c.assetPath, isNotNull, reason: '${c.id} ficou sem assetPath');
      }
    });

    test('cada ilustração existe mesmo no disco', () {
      for (final c in mockCategories) {
        expect(
          File(c.assetPath!).existsSync(),
          isTrue,
          reason: '${c.assetPath} não existe',
        );
      }
    });

    test('o nome do ficheiro é o id da categoria', () {
      // É o que impede o ficheiro e o id de divergirem sem se dar por isso.
      for (final c in mockCategories) {
        expect(c.assetPath, 'assets/categories/${c.id}.png');
      }
    });

    test('o pubspec empacota a pasta das ilustrações', () {
      // Sem isto, os ficheiros existem no repositório e faltam na app
      // instalada — e a falha só aparece no telemóvel.
      // Lido como texto, para não precisar de uma dependência de YAML só
      // para isto.
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- assets/categories/'));
    });

    test('cada id é aceite pela base de dados', () {
      for (final c in mockCategories) {
        expect(categoriasValidas, contains(c.id));
      }
    });

    test('não há ilustrações a mais nem a menos na pasta', () {
      // Uma imagem órfã quer dizer que uma categoria foi removida e o ficheiro
      // ficou para trás, a pesar na app sem nada a mostrar.
      final naPasta = Directory('assets/categories')
          .listSync()
          .whereType<File>()
          .map((f) => f.uri.pathSegments.last)
          .where((n) => n.endsWith('.png'))
          .toSet();
      final esperados = mockCategories.map((c) => '${c.id}.png').toSet();
      expect(naPasta, esperados);
    });
  });
}
