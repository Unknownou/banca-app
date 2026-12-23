import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/product.dart';
import '../theme/app_colors.dart';
import '../theme/design_tokens.dart';
import 'price_tag.dart';
import 'rating_stars.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/wishlist_provider.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  final String? heroTag;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onAddToCart,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      elevation: 0,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          boxShadow: AppShadows.card,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.lgAll,
          splashColor: AppColors.primary.withValues(alpha: 0.08),
          highlightColor: AppColors.primary.withValues(alpha: 0.04),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Hero(
                    tag: heroTag ?? 'product-image-${product.id}',
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.lg),
                      ),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          color: AppColors.surfaceVariant,
                          child: product.imageUrls.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: product.imageUrls.first,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => const Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => const Icon(
                                    Icons.image,
                                    size: 48,
                                    color: AppColors.textHint,
                                  ),
                                )
                              : const Icon(
                                  Icons.image,
                                  size: 48,
                                  color: AppColors.textHint,
                                ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: _FavoriteButton(productId: product.id),
                  ),
                  if (product.discountPercent != null)
                    Positioned(
                      top: AppSpacing.sm,
                      left: AppSpacing.sm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.discount,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: TrText(
                          '-${product.discountPercent}%',
                          style: AppText.smallStrong.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  if (onAddToCart != null)
                    Positioned(
                      bottom: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: Semantics(
                        button: true,
                        label: 'Adicionar ${product.name} ao carrinho',
                        child: Material(
                          color: AppColors.primary,
                          borderRadius: AppRadius.mdAll,
                          elevation: 2,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              onAddToCart?.call();
                            },
                            borderRadius: AppRadius.mdAll,
                            child: const Padding(
                              padding: EdgeInsets.all(AppSpacing.md),
                              child: Icon(
                                Icons.add_shopping_cart,
                                color: Colors.white,
                                size: AppSizes.iconMd,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (product.stock == 0)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.lg),
                        ),
                        child: Container(
                          color: AppColors.textPrimary.withValues(alpha: 0.55),
                          child: const Center(
                            child: TrText(
                              'ESGOTADO',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TrText(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.label.copyWith(height: 1.3),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      PriceTag(
                        price: product.price,
                        originalPrice: product.originalPrice,
                      ),
                      const Spacer(),
                      RatingStars(
                        rating: product.rating,
                        reviewCount: product.reviewCount,
                        size: AppFontSize.small,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteButton extends ConsumerWidget {
  final String productId;

  const _FavoriteButton({required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liked = ref.watch(isWishlistedProvider(productId));
    return IconButton(
      tooltip: tr(context, 'Favoritos'),
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(backgroundColor: Colors.white),
      icon: Icon(
        liked ? Icons.favorite : Icons.favorite_outline,
        size: 18,
        color: liked ? AppColors.error : AppColors.textSecondary,
      ),
      onPressed: () => ref.read(wishlistProvider.notifier).toggle(productId),
    );
  }
}
