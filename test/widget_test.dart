import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:banca_app/app.dart';

void main() {
  testWidgets('BANCA app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: BancaApp()));
    // o logótipo anima sem parar, por isso pumpAndSettle nunca terminaria
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ProviderScope), findsOneWidget);
  });
}
