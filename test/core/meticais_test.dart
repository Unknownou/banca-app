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
      expect(1500.mt.formatted, '1\u00A0500\u00A0MT');
      expect(99.6.mt.formatted, '100\u00A0MT');
    });

    test('formattedWithDecimals usa duas casas', () {
      expect(1500.mt.formattedWithDecimals, '1\u00A0500,00\u00A0MT');
      expect(12.5.mt.formattedWithDecimals, '12,50\u00A0MT');
    });

    test('0.1 + 0.2 apresenta-se como 0.30 MT apesar do erro binário', () {
      final sum = 0.1.mt + 0.2.mt;
      expect(sum.formattedWithDecimals, '0,30\u00A0MT');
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

  group('separador de milhares', () {
    test('agrupa de três em três, com espaço de não-quebra', () {
      expect(999.mt.formatted, '999\u00A0MT');
      expect(1000.mt.formatted, '1\u00A0000\u00A0MT');
      expect(12345.mt.formatted, '12\u00A0345\u00A0MT');
      expect(1234567.mt.formatted, '1\u00A0234\u00A0567\u00A0MT');
    });

    test('valores negativos mantêm o sinal à frente', () {
      expect((-1500).mt.formatted, '-1\u00A0500\u00A0MT');
      expect((-150).mt.formatted, '-150\u00A0MT');
    });

    test('zero', () {
      expect(0.mt.formatted, '0\u00A0MT');
    });

    test('o espaço é de não-quebra, para o preço não se partir em duas linhas', () {
      expect(1500.mt.formatted, isNot(contains(' ')));
    });
  });
}
