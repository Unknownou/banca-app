import 'dart:io';

import 'package:banca_app/core/theme/design_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

/// Os ficheiros já passados ao sistema de desenho não podem voltar a ter
/// números soltos. Cada ecrã que se migra entra nesta lista.
///
/// Só apanha literais numéricos: `AppFontSize.body` não é um número solto, `14`
/// escrito à mão é. Um literal que coincide com um degrau da escala também
/// passa, porque o problema nunca foi o 14: foram o 13, o 15, o 17 e o 19.
const migrados = [
  'lib/features/chat/chat_screens.dart',
  'lib/core/theme/app_theme.dart',
  'lib/core/widgets/category_chip.dart',
  'lib/core/widgets/category_strip.dart',
  'lib/core/widgets/error_state.dart',
  'lib/core/widgets/price_tag.dart',
  'lib/core/widgets/product_card.dart',
  'lib/core/widgets/search_field_button.dart',
  'lib/core/widgets/section_header.dart',
  'lib/core/widgets/status_chip.dart',
  'lib/features/home/screens/category_screen.dart',
  'lib/features/home/screens/home_screen.dart',
  'lib/features/home/screens/search_screen.dart',
  'lib/features/auth/screens/login_screen.dart',
  'lib/features/home/widgets/home_header.dart',
  'lib/features/home/widgets/seller_banner.dart',
  'lib/features/cart/screens/cart_screen.dart',
  'lib/features/checkout/screens/checkout_screen.dart',
  'lib/features/product/screens/product_detail_screen.dart',
  'lib/features/profile/screens/profile_screen.dart',
  'lib/features/profile/screens/edit_profile_screen.dart',
  'lib/features/auth/screens/register_buyer_screen.dart',
  'lib/features/auth/screens/register_seller_screen.dart',
  'lib/features/orders/screens/my_orders_screen.dart',
];

final raios = <double>{
  AppRadius.xs, AppRadius.sm, AppRadius.md, AppRadius.lg, AppRadius.xl,
};

/// Devolve as violações de um texto de código-fonte.
List<String> violacoes(String codigo) {
  final out = <String>[];
  for (final m in RegExp(r'fontSize:\s*(\d+(?:\.\d+)?)').allMatches(codigo)) {
    final v = double.parse(m.group(1)!);
    if (!AppFontSize.scale.contains(v)) out.add('fontSize: ${m.group(1)}');
  }
  for (final m in RegExp(
    r'(?:BorderRadius|Radius)\.circular\((\d+(?:\.\d+)?)\)',
  ).allMatches(codigo)) {
    final v = double.parse(m.group(1)!);
    if (!raios.contains(v) && v != AppRadius.pill) {
      out.add('circular(${m.group(1)})');
    }
  }
  return out;
}

void main() {
  group('conformidade com o sistema de desenho', () {
    for (final caminho in migrados) {
      test(caminho, () {
        final codigo = File(caminho).readAsStringSync();
        expect(
          violacoes(codigo),
          isEmpty,
          reason: 'valores fora da escala em $caminho',
        );
      });
    }

    test('a guarda apanha um valor solto (verificação nos dois sentidos)', () {
      expect(violacoes('TextStyle(fontSize: 13)'), ['fontSize: 13']);
      expect(violacoes('BorderRadius.circular(18)'), ['circular(18)']);
      expect(violacoes('TextStyle(fontSize: 14)'), isEmpty);
      expect(violacoes('BorderRadius.circular(12)'), isEmpty);
    });
  });
}
