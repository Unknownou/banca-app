import 'package:banca_app/core/providers/store_provider.dart';
import 'package:banca_app/features/seller/screens/seller_dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, {required bool verified}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mySellerVerifiedProvider.overrideWith((ref) async => verified),
      ],
      child: const MaterialApp(home: Scaffold(body: SellerVerifiedBadge())),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('a verified seller sees the badge', (tester) async {
    await _pump(tester, verified: true);
    // by icon: the label follows the test locale
    expect(find.byIcon(Icons.verified), findsOneWidget);
  });

  testWidgets('an unverified seller does not', (tester) async {
    await _pump(tester, verified: false);
    expect(find.byIcon(Icons.verified), findsNothing);
  });
}
