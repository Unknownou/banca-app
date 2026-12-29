import 'package:banca_app/core/models/seller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('seller commission defaults to the approved 15 percent', () {
    final seller = Seller(
      id: 'seller-1',
      storeName: 'Loja',
      createdAt: DateTime.utc(2026),
    );

    expect(seller.commissionRate, 0.15);
  });

  test('missing commission_rate in JSON defaults to 15 percent', () {
    final seller = Seller.fromJson({
      'id': 'seller-1',
      'store_name': 'Loja',
      'created_at': '2026-01-01T00:00:00Z',
    });

    expect(seller.commissionRate, 0.15);
  });
}
