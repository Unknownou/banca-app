import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../theme/app_colors.dart';
import 'app_snackbar.dart';
import 'product_card.dart';
import 'shimmer_loading.dart';

class ProductCarousel extends ConsumerWidget {
  final AsyncValue<List<Product>> productsAsync;
  final String heroTagPrefix;
  final bool reversed;

  const ProductCarousel({
    super.key,
    required this.productsAsync,
    required this.heroTagPrefix,
    this.reversed = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return productsAsync.when(
      loading: () => const SizedBox(
        height: 270,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (products) => SizedBox(
        height: 270,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: products.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final product = reversed
                ? products[products.length - 1 - index]
                : products[index];
            return SizedBox(
              width: 160,
              child: ProductCard(
                product: product,
                heroTag: '$heroTagPrefix-${product.id}',
                onTap: () => context.push('/product/${product.id}'),
                onAddToCart: product.stock > 0
                    ? () {
                        ref.read(cartProvider.notifier).addItem(product);
                        AppSnackbar.success(
                          context,
                          '${product.name} adicionado',
                        );
                      }
                    : null,
              ),
            );
          },
        ),
      ),
    );
  }
}
