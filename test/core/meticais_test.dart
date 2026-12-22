import 'package:banca_app/core/extensions/meticais.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Meticais aritmética', () {
    test('soma, subtracção e multiplicação', () {
      expect((100.mt + 50.mt).value, 150);
      expect((100.mt - 30.mt).value, 70);
      expect((25.mt * 4).value, 100);
      expect((10.mt * 0.5).value, 5);
    });

    test('comparações', () {
      expect(100.mt > 50.mt, isTrue);
      expect(50.mt < 100.mt, isTrue);
      expect(100.mt >= 100.mt, isTrue);
      expect(100.mt <= 100.mt, isTrue);
      expect(50.mt > 100.mt, isFalse);
    });

    test('extensões .mt em int e double', () {
      expect(5.mt.value, 5.0);
      expect(5.5.mt.value, 5.5);
    });
  });

  group('Meticais formatação', () {
    test('formatted arredonda para inteiro', () {
      expect(1500.mt.formatted, '1500 MT');
      expect(99.6.mt.formatted, '100 MT');
    });

    test('formattedWithDecimals usa duas casas', () {
      expect(1500.mt.formattedWithDecimals, '1500.00 MT');
      expect(12.5.mt.formattedWithDecimals, '12.50 MT');
    });

    test('0.1 + 0.2 apresenta-se como 0.30 MT apesar do erro binário', () {
      final sum = 0.1.mt + 0.2.mt;
      expect(sum.formattedWithDecimals, '0.30 MT');
    });
  });

  group('Meticais utilitários', () {
    test('clampPositive limita valores negativos a zero', () {
      expect((-50).mt.clampPositive().value, 0);
      expect(50.mt.clampPositive().value, 50);
      expect(0.mt.clampPositive().value, 0);
    });

    test('discountPercentFrom calcula a percentagem de desconto', () {
      expect(75.mt.discountPercentFrom(100.mt), 25);
      expect(50.mt.discountPercentFrom(200.mt), 75);
    });

    test('discountPercentFrom devolve null sem desconto real', () {
      expect(100.mt.discountPercentFrom(100.mt), isNull);
      expect(120.mt.discountPercentFrom(100.mt), isNull);
    });
  });
}
