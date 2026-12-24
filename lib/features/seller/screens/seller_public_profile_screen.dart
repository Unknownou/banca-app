import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/tr.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/product_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/product_card.dart';
import '../../../core/widgets/shimmer_loading.dart';

class SellerPublicProfileScreen extends ConsumerWidget {
  final String sellerId;
  const SellerPublicProfileScreen({super.key, required this.sellerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(sellerProductsProvider(sellerId));
    return FutureBuilder<Map<String, dynamic>>(
      future: ApiClient.client
          .from('seller_profile')
          .select()
          .eq('profile_id', sellerId)
          .single(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: TrText('Não foi possível carregar esta loja.'),
            ),
          );
        }
        final store = snapshot.data!;
        final name = store['store_name']?.toString() ?? 'Loja';
        final description = store['store_description']?.toString() ?? '';
        final logo = store['store_photo_url']?.toString();
        final cover = store['cover_photo_url']?.toString();
        final hours = store['opening_hours'];
        final hoursText = hours is Map
            ? (hours['display']?.toString() ?? '')
            : '';
        final openDays = hours is Map && hours['days'] is List
            ? (hours['days'] as List).join(', ')
            : '';
        final note = hours is Map ? (hours['note']?.toString() ?? '') : '';
        final returns = store['returns_accepted'] as bool? ?? true;
        final days = store['return_window_days'] as int? ?? 7;
        final policy = store['return_policy']?.toString() ?? '';
        final isOpen = store['is_open'] as bool? ?? true;
        final phone = store['contact_phone']?.toString() ?? '';
        final whatsapp = store['whatsapp_phone']?.toString() ?? '';
        final email = store['store_email']?.toString() ?? '';
        final address = store['store_address']?.toString() ?? '';
        final category = store['store_category']?.toString() ?? '';

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                foregroundColor: Colors.white,
                backgroundColor: AppColors.primary,
                // opened from a shared link there is nothing to go back to
                leading: Navigator.canPop(context)
                    ? null
                    : IconButton(
                        onPressed: () => context.go('/'),
                        icon: const Icon(Icons.home_outlined),
                      ),
                expandedHeight: 230,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (cover != null && cover.isNotEmpty)
                        Image.network(
                          cover,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _coverFallback(),
                        )
                      else
                        _coverFallback(),
                      Container(color: Colors.black.withValues(alpha: .38)),
                      SafeArea(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 22),
                            CircleAvatar(
                              radius: 42,
                              backgroundColor: Colors.white,
                              backgroundImage: logo != null && logo.isNotEmpty
                                  ? NetworkImage(logo)
                                  : null,
                              child: logo == null || logo.isEmpty
                                  ? const Icon(
                                      Icons.store,
                                      size: 40,
                                      color: AppColors.primary,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              name,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              children: [
                                if (category.isNotEmpty) _pill(category),
                                _pill(
                                  isOpen ? 'Aberta' : 'Fechada',
                                  color: isOpen
                                      ? AppColors.success
                                      : AppColors.error,
                                ),
                                if (store['verified'] == true)
                                  _pill('Verificada'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (description.isNotEmpty) ...[
                        TrText(
                          'Sobre a loja',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          description,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      _infoCard('Informações e contactos', [
                        if (address.isNotEmpty)
                          _infoRow(Icons.location_on_outlined, address),
                        if (openDays.isNotEmpty)
                          _infoRow(Icons.calendar_today_outlined, openDays),
                        if (hoursText.isNotEmpty)
                          _infoRow(Icons.access_time, hoursText),
                        if (note.isNotEmpty)
                          _infoRow(Icons.campaign_outlined, note),
                        if (phone.isNotEmpty)
                          _infoRow(Icons.phone_outlined, '+258 $phone'),
                        if (whatsapp.isNotEmpty)
                          _infoRow(Icons.chat_outlined, 'WhatsApp: $whatsapp'),
                        if (email.isNotEmpty)
                          _infoRow(Icons.email_outlined, email),
                        if (!isOpen)
                          _infoRow(
                            Icons.info_outline,
                            'A loja está temporariamente fechada.',
                          ),
                      ]),
                      const SizedBox(height: 14),
                      _infoCard('Política de devolução', [
                        _infoRow(
                          returns ? Icons.assignment_return : Icons.block,
                          returns
                              ? 'Aceita pedidos até $days dias após a entrega.'
                              : 'Esta loja não está a aceitar devoluções.',
                        ),
                        if (policy.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              policy,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: TrText(
                            'As condições aplicáveis a uma compra são as registadas na respectiva encomenda.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textHint,
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 22),
                      TrText(
                        'Produtos da loja',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              productsAsync.when(
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: ProductGridShimmer(count: 4),
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: Center(child: TrText(friendlyError(e))),
                ),
                data: (products) {
                  final visible = products.where((p) => p.isActive).toList();
                  if (visible.isEmpty)
                    return const SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: 'Sem produtos',
                        subtitle:
                            'Esta loja ainda não tem produtos disponíveis.',
                      ),
                    );
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final product = visible[index];
                        return ProductCard(
                          product: product,
                          onTap: () => context.push('/product/${product.id}'),
                          onAddToCart: product.stock > 0
                              ? () {
                                  ref
                                      .read(cartProvider.notifier)
                                      .addItem(product);
                                  AppSnackbar.success(
                                    context,
                                    '${product.name} adicionado',
                                  );
                                }
                              : null,
                        );
                      }, childCount: visible.length),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: MediaQuery.of(context).size.width > 600
                            ? 3
                            : 2,
                        childAspectRatio: 0.62,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                    ),
                  );
                },
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
            ],
          ),
        );
      },
    );
  }

  Widget _coverFallback() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.primary, AppColors.primaryDark],
      ),
    ),
  );

  Widget _pill(String label, {Color color = Colors.white}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .18),
      borderRadius: BorderRadius.circular(20),
    ),
    child: TrText(
      label,
      style: TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _infoCard(String title, List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TrText(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 9),
        ...children,
      ],
    ),
  );

  Widget _infoRow(IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.textHint),
        const SizedBox(width: 8),
        Expanded(
          child: TrText(
            text,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
      ],
    ),
  );
}
