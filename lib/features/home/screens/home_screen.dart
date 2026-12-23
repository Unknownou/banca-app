import '../../../core/errors/friendly_error.dart';
import '../widgets/banner_slot.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/widgets/banca_logo.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/notification_provider.dart';
import '../../../core/providers/product_provider.dart';
import '../../../core/providers/recently_viewed_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/login_required_dialog.dart';
import '../../../core/widgets/category_chip.dart';
import '../../../core/widgets/product_card.dart';
import '../../../core/widgets/product_carousel.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../../core/widgets/store_card.dart';

import 'package:banca_app/core/data/categories.dart';

import '../../../core/providers/store_provider.dart';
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
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const BancaLogoTile(size: 44, animate: true),
                          const SizedBox(width: 10),
                          TrText(
                            'BANCA',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () {
                              final isGuest =
                                  ref.read(authProvider).isGuest &&
                                  !ref.read(authProvider).isAuthenticated;
                              if (isGuest) {
                                LoginRequiredDialog.show(
                                  context,
                                  message:
                                      'Crie uma conta para ver notificações.',
                                );
                                return;
                              }
                              context.push('/notifications');
                            },
                            tooltip: tr(context, 'Notificações'),
                            icon: Badge(
                              label: unreadCount.when(
                                data: (c) => c > 0 ? TrText('$c') : null,
                                loading: () => null,
                                error: (_, __) => null,
                              ),
                              isLabelVisible:
                                  unreadCount.valueOrNull != null &&
                                  unreadCount.valueOrNull! > 0,
                              child: const Icon(Icons.notifications_outlined),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () => context.push('/search'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.search,
                                  color: AppColors.primary,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              TrText(
                                'O que procura hoje?',
                                style: GoogleFonts.inter(
                                  color: AppColors.textHint,
                                  fontSize: 15,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.tune,
                                  color: AppColors.textSecondary,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const BannerSlot(position: 'home', inset: 0),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 90,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: appCategories.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 16),
                          itemBuilder: (context, index) {
                            final categoria = appCategories[index];
                            return CategoryChip(
                              category: categoria,
                              onTap: () => context.go(
                                '/categories?categoria=${categoria.id}',
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF0756B8),
                              Color(0xFF0A3D7A),
                              Color(0xFF001F3F),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            stops: [0.0, 0.6, 1.0],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              right: -20,
                              top: -20,
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.06),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 20,
                              bottom: -30,
                              child: Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.04),
                                ),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.warmAccent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: TrText(
                                    'NOVO',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TrText(
                                  'Abra a sua banca\nonline hoje',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.2,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TrText(
                                  'Vende para todo Moçambique',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: Colors.white.withValues(alpha: 0.75),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () =>
                                      context.push('/register-seller'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: AppColors.primaryDark,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TrText(
                                        'Começar agora',
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(Icons.arrow_forward, size: 16),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              const SliverToBoxAdapter(child: SponsoredBanner()),

              // === Ofertas em Destaque ===
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Ofertas em Destaque',
                  onSeeAll: () => context.go('/categories'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
              productsAsync.when(
                loading: () => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ProductGridShimmer(count: crossAxisCount),
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: Center(child: TrText(friendlyError(e))),
                ),
                data: (products) => products.isEmpty
                    ? const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: TrText(
                              'Ainda não há produtos. Volte em breve.',
                            ),
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                childAspectRatio: 0.62,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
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
                const SliverToBoxAdapter(child: SizedBox(height: 36)),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Lojas',
                    onSeeAll: () => context.go('/categories'),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 180,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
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
              const SliverToBoxAdapter(child: SizedBox(height: 36)),
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Produtos Recomendados',
                  onSeeAll: () => context.go('/categories'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
              SliverToBoxAdapter(
                child: ProductCarousel(
                  productsAsync: productsAsync,
                  heroTagPrefix: 'recommended',
                ),
              ),

              // === Vistos Recentemente ===
              if (ref.watch(recentlyViewedProvider).isNotEmpty) ...[
                const SliverToBoxAdapter(child: SizedBox(height: 36)),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Vistos Recentemente',
                    onSeeAll: () {},
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 290,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: ref.watch(recentlyViewedProvider).length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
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
