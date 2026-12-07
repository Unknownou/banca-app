import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:banca_app/app.dart';

void main() {
  testWidgets('BANCA app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: BancaApp()));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.byType(ProviderScope), findsOneWidget);
  });
}
