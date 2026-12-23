import 'package:banca_app/core/theme/design_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

/// As invariantes do sistema de desenho: o que o torna um sistema e não uma
/// lista de números.
void main() {
  group('espaçamento', () {
    test('todos os degraus estão na grelha de 4, excepto o meio degrau', () {
      const degraus = [
        AppSpacing.xs, AppSpacing.sm, AppSpacing.md, AppSpacing.lg,
        AppSpacing.xl, AppSpacing.xxl, AppSpacing.huge,
      ];
      for (final d in degraus) {
        expect(d % 4, 0, reason: '$d fora da grelha de 4');
      }
      expect(AppSpacing.hair, 2);
    });

    test('crescem sem se repetir', () {
      const degraus = [
        AppSpacing.hair, AppSpacing.xs, AppSpacing.sm, AppSpacing.md,
        AppSpacing.lg, AppSpacing.xl, AppSpacing.xxl, AppSpacing.huge,
      ];
      for (var i = 1; i < degraus.length; i++) {
        expect(degraus[i], greaterThan(degraus[i - 1]));
      }
    });
  });

  group('raios', () {
    test('crescem sem se repetir, e a pílula é o maior', () {
      const degraus = [
        AppRadius.xs, AppRadius.sm, AppRadius.md, AppRadius.lg,
        AppRadius.xl, AppRadius.pill,
      ];
      for (var i = 1; i < degraus.length; i++) {
        expect(degraus[i], greaterThan(degraus[i - 1]));
      }
    });
  });

  group('tipografia', () {
    test('a escala tem oito degraus, por ordem crescente', () {
      expect(AppFontSize.scale, hasLength(8));
      for (var i = 1; i < AppFontSize.scale.length; i++) {
        expect(AppFontSize.scale[i], greaterThan(AppFontSize.scale[i - 1]));
      }
    });

    test('nenhum degrau é um dos tamanhos soltos que se eliminaram', () {
      // 10, 13, 15, 17, 19, 22 e 40 eram degraus de um só ecrã.
      for (final solto in [10.0, 13.0, 15.0, 17.0, 19.0, 22.0, 40.0]) {
        expect(AppFontSize.scale, isNot(contains(solto)));
      }
    });
  });

  group('tamanhos de controlos', () {
    test('um botão normal cabe no mínimo de toque', () {
      expect(AppSizes.button, greaterThanOrEqualTo(AppSizes.touch));
    });
  });
}
