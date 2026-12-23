import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/product_provider.dart';
import '../../../core/providers/store_provider.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/product_card.dart';

class SellerPublicProfileScreen extends ConsumerWidget {
  final String sellerId;

  const SellerPublicProfileScreen({super.key, required this.sellerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(storesProvider).valueOrNull ?? const [];
    final name =
        stores.where((s) => s.id == sellerId).firstOrNull?.name ?? 'Loja';
    final products = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(title: TrText(name)),
      body: products.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            const Center(child: TrText('Não foi possível carregar.')),
        data: (all) {
          final mine = all.where((p) => p.sellerId == sellerId).toList();
          if (mine.isEmpty) {
            return const EmptyState(
              icon: Icons.storefront_outlined,
              title: 'Sem produtos ainda',
              subtitle: 'Volte em breve.',
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              childAspectRatio: 0.62,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: mine.length,
            itemBuilder: (context, i) => ProductCard(
              product: mine[i],
              heroTag: 'store-${mine[i].id}',
              onTap: () => context.push('/product/${mine[i].id}'),
            ),
          );
        },
      ),
    );
  }
}
