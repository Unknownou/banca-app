import 'package:banca_app/core/models/order.dart';
import 'package:banca_app/core/providers/order_provider.dart';
import 'package:banca_app/core/providers/product_provider.dart';
import 'package:banca_app/features/seller/screens/seller_dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Order _order(OrderStatus status) => Order(
  id: status.name,
  orderNumber: status.name,
  paymentMethod: 'wallet',
  buyerId: 'b',
  items: const [],
  totalAmount: 100,
  status: status,
  createdAt: DateTime(2026),
  deliveryAddress: 'x',
);

void main() {
  testWidgets(
    'a paid order shows as active and new ones arrive by themselves',
    (tester) async {
      var orders = [_order(OrderStatus.delivered), _order(OrderStatus.pending)];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sellerOrdersProvider.overrideWith((ref) async => orders),
            mySellerProductsProvider.overrideWith((ref) async => []),
          ],
          child: const MaterialApp(home: SellerDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Active orders'), findsNothing);

      orders = [...orders, _order(OrderStatus.confirmed)];
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(find.text('Active orders'), findsOneWidget);
    },
  );
}
