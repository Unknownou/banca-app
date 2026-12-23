import 'dart:math' as math;

import 'package:banca_app/core/widgets/status_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _lum(Color c) {
  double f(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double _contraste(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('StatusChip', () {
    test('todos os tons têm um par definido', () {
      for (final t in StatusTone.values) {
        expect(StatusChip.cores.containsKey(t), isTrue, reason: '$t sem cores');
      }
    });

    test('o texto passa 4,5:1 sobre o fundo, em todos os tons (WCAG AA)', () {
      for (final e in StatusChip.cores.entries) {
        final (fundo, texto) = e.value;
        expect(
          _contraste(texto, fundo),
          greaterThanOrEqualTo(4.5),
          reason: '${e.key}: ${_contraste(texto, fundo).toStringAsFixed(2)}:1',
        );
      }
    });

    test('a guarda reprova a cor antiga (laranja sobre o seu fundo a 10%)', () {
      // O que havia antes: AppColors.warning sobre ela própria a 10%.
      const antigoTexto = Color(0xFFF59E0B);
      final antigoFundo = Color.alphaBlend(
        antigoTexto.withValues(alpha: 0.1),
        Colors.white,
      );
      expect(_contraste(antigoTexto, antigoFundo), lessThan(4.5));
    });

    // `MaterialApp(locale:)` não serve: o de teste só suporta inglês e o
    // português cai no fallback. O TrText lê a língua do `Localizations`.
    Future<void> montar(WidgetTester tester, Locale locale) =>
        tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Localizations.override(
                context: context,
                locale: locale,
                child: const Scaffold(
                  body: StatusChip(label: 'Pendente', tone: StatusTone.warning),
                ),
              ),
            ),
          ),
        );

    testWidgets('mostra o texto em português', (tester) async {
      await montar(tester, const Locale('pt'));
      expect(find.text('Pendente'), findsOneWidget);
    });

    testWidgets('segue a língua da app: em inglês, "Pending"', (tester) async {
      await montar(tester, const Locale('en'));
      expect(find.text('Pending'), findsOneWidget);
    });
  });
}
