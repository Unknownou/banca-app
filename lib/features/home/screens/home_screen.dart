import '../../../core/errors/friendly_error.dart';
import '../widgets/banner_slot.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/notification_provider.dart';
import '../../../core/providers/product_provider.dart';
import '../../../core/providers/recently_viewed_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/login_required_dialog.dart';
import '../../../core/widgets/category_strip.dart';
import '../../../core/widgets/search_field_button.dart';
import '../../../core/widgets/product_card.dart';
import '../../../core/widgets/product_carousel.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../../core/widgets/store_card.dart';

import 'package:banca_app/core/data/categories.dart';

import '../../../core/providers/store_provider.dart';
import '../widgets/home_header.dart';
import '../widgets/seller_banner.dart';
import '../widgets/sponsored_banner.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 600 ? 3 : 2;
    final unreadCount = ref.watch(unreadCountProvider);
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(productsProvider);
            await Future.delayed(const Duration(milliseconds: 500));
          },
          color: AppColors.primary,
          child: CustomScrollView(
            slivers: [
              // Header + Search + Categories + Banner
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.gutter,
                    AppSpacing.lg,
                    AppSpacing.gutter,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HomeHeader(
                        unreadCount: unreadCount.valueOrNull ?? 0,
                        onNotifications: () {
                          final isGuest =
                              ref.read(authProvider).isGuest &&
                              !ref.read(authProvider).isAuthenticated;
                          if (isGuest) {
                            LoginRequiredDialog.show(
                              context,
                              message: 'Crie uma conta para ver notificações.',
                            );
                            return;
                          }
                          context.push('/notifications');
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SearchFieldButton(onTap: () => context.push('/search')),
                      const SizedBox(height: AppSpacing.lg),
                      CategoryStrip(
                        categories: appCategories,
                        padding: EdgeInsets.zero,
                        onSelected: (c) =>
                            context.go('/categories?categoria=${c.id}'),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SellerBanner(
                        onPressed: () => context.push('/register-seller'),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              const SliverToBoxAdapter(child: SponsoredBanner()),

              // === Ofertas em Destaque ===
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Ofertas em Destaque',
                  onSeeAll: () => context.go('/categories'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xs)),
              productsAsync.when(
                loading: () => SliverToBoxAdapter(
                  child: Padding(
                    padding: AppSpacing.screen,
                    child: ProductGridShimmer(count: crossAxisCount),
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: Center(child: TrText(friendlyError(e))),
                ),
                data: (products) => products.isEmpty
                    ? const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(AppSpacing.xl),
                          child: Center(
                            child: TrText(
                              'Ainda não há produtos. Volte em breve.',
                            ),
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: AppSpacing.screen,
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                childAspectRatio: 0.62,
                                crossAxisSpacing: AppSpacing.md,
                                mainAxisSpacing: AppSpacing.md,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final product = products[index];
                              return ProductCard(
                                product: product,
                                onTap: () =>
                                    context.push('/product/${product.id}'),
                                onAddToCart: product.stock > 0
                                    ? () {
                                        final isGuest =
                                            ref.read(authProvider).isGuest &&
                                            !ref
                                                .read(authProvider)
                                                .isAuthenticated;
                                        if (isGuest) {
                                          LoginRequiredDialog.show(
                                            context,
                                            message: 'Crie uma conta para adicionar produtos ao carrinho.',
                                          );
                                          return;
                                        }
                                        ref
                                            .read(cartProvider.notifier)
                                            .addItem(product);
                                        AppSnackbar.success(
                                          context,
                                          '${product.name} adicionado ao carrinho',
                                        );
                                      }
                                    : null,
                              );
                            },
                            childCount: products.length > 4
                                ? 4
                                : products.length,
                          ),
                        ),
                      ),
              ),

              const SliverToBoxAdapter(
                child: BannerSlot(position: 'home_mid', ratio: 16 / 6),
              ),

              // === Lojas ===
              if ((ref.watch(storesProvider).valueOrNull ?? const [])
                  .isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.xl),
                ),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Lojas',
                    onSeeAll: () => context.go('/categories'),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.xs),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 180,
                    child: ListView(
                      padding: AppSpacing.screen,
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final store in ref.watch(storesProvider).value!)
                          StoreCard(
                            store: store,
                            onTap: () => context.push('/store/${store.id}'),
                          ),
                      ],
                    ),
                  ),
                ),
              ],

              const SliverToBoxAdapter(child: SponsoredPopup()),
              const SliverToBoxAdapter(child: BannerPopup()),

              // === Produtos Recomendados ===
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Produtos Recomendados',
                  onSeeAll: () => context.go('/categories'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xs)),
              SliverToBoxAdapter(
                child: ProductCarousel(
                  productsAsync: productsAsync,
                  heroTagPrefix: 'recommended',
                ),
              ),

              // === Vistos Recentemente ===
              if (ref.watch(recentlyViewedProvider).isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.xl),
                ),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Vistos Recentemente',
                    onSeeAll: () {},
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.xs),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 290,
                    child: ListView.separated(
                      padding: AppSpacing.screen,
                      scrollDirection: Axis.horizontal,
                      itemCount: ref.watch(recentlyViewedProvider).length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final product = ref.watch(
                          recentlyViewedProvider,
                        )[index];
                        return SizedBox(
                          width: 160,
                          child: ProductCard(
                            product: product,
                            heroTag: 'recent-${product.id}',
                            onTap: () => context.push('/product/${product.id}'),
                            onAddToCart: product.stock > 0
                                ? () {
                                    final isGuest =
                                        ref.read(authProvider).isGuest &&
                                        !ref.read(authProvider).isAuthenticated;
                                    if (isGuest) {
                                      LoginRequiredDialog.show(
                                        context,
                                        message: 'Crie uma conta para adicionar produtos ao carrinho.',
                                      );
                                      return;
                                    }
                                    ref
                                        .read(cartProvider.notifier)
                                        .addItem(product);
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
                ),
              ],

              // Bottom padding for nav bar
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }
}
