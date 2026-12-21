import 'package:banca_app/core/providers/admin_provider.dart';
import 'package:banca_app/data/mock/mock_admin.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o painel admin conta os mesmos utilizadores e vendedores das listas', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final stats = await container.read(adminStatsProvider.future);

    expect(stats.totalUsers, mockAdminUsers.length);
    expect(stats.totalSellers, mockAdminSellers.length);
  });
}
