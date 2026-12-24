import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/product_provider.dart';
import '../../../core/providers/wishlist_provider.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/product_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../../core/theme/design_tokens.dart';

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlistIds = ref.watch(wishlistProvider);
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const TrText('Favoritos'),
        actions: [
          if (wishlistIds.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(wishlistProvider.notifier).clear(),
              child: const TrText('Limpar'),
            ),
        ],
      ),
      body: productsAsync.when(
        loading: () => Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ProductGridShimmer(
            count: MediaQuery.of(context).size.width > 600 ? 6 : 4,
          ),
        ),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(productsProvider),
        ),
        data: (allProducts) {
          final wishlistProducts = allProducts
              .where((p) => wishlistIds.contains(p.id))
              .toList();

          if (wishlistProducts.isEmpty) {
            return EmptyState(
              icon: Icons.favorite_outline,
              title: 'Nenhum favorito ainda',
              subtitle: 'Toque no coração dos produtos que\nmais gostar para os guardar aqui',
              actionLabel: 'Explorar Produtos',
              onAction: () => context.go('/'),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
              childAspectRatio: 0.62,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: wishlistProducts.length,
            itemBuilder: (context, index) {
              final product = wishlistProducts[index];
              return ProductCard(
                product: product,
                heroTag: 'wishlist-${product.id}',
                onTap: () => context.push('/product/${product.id}'),
                onAddToCart: product.stock > 0
                    ? () {
                        ref.read(cartProvider.notifier).addItem(product);
                        AppSnackbar.success(
                          context,
                          '${product.name} adicionado ao carrinho',
                        );
                      }
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}
