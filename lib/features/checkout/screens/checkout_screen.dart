import '../../home/widgets/banner_slot.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/theme/design_tokens.dart';
import 'package:banca_app/core/widgets/error_state.dart';

import '../../../core/widgets/empty_state.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../logistics/logistics_api.dart';

import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/address.dart';
import '../../../core/providers/address_provider.dart';
import '../../../core/providers/cart_provider.dart';
import '../widgets/checkout_review.dart';
import '../../../core/providers/order_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/widgets/sponsored_banner.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  int _currentStep = 0;
  String? get _selectedAddressId => ref.read(checkoutAddressProvider);
  set _selectedAddressId(String? id) =>
      ref.read(checkoutAddressProvider.notifier).state = id;
  bool _isCreatingOrder = false;

  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(cartProvider);
    final addressesAsync = ref.watch(addressesProvider);

    if (cartItems.isEmpty && !_isCreatingOrder) {
      return Scaffold(
        appBar: AppBar(title: const TrText('Checkout')),
        body: EmptyState(
          icon: Icons.shopping_cart_outlined,
          title: 'O seu carrinho está vazio',
          subtitle: 'Explore os nossos produtos e adicione\nos que mais gostar ao carrinho',
          actionLabel: 'Explorar Produtos',
          onAction: () => context.go('/'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const TrText('Checkout')),
      body: Column(
        children: [
          const SponsoredBanner(placement: 'checkout'),
          const BannerSlot(position: 'checkout', ratio: 16 / 4),
          Expanded(
            child: Stepper(
              currentStep: _currentStep,
              onStepContinue: () async {
                if (_currentStep < 2) {
                  setState(() => _currentStep++);
                } else {
                  await _createOrder();
                }
              },
              onStepCancel: () {
                if (_currentStep > 0) setState(() => _currentStep--);
              },
              controlsBuilder: (context, details) {
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isCreatingOrder
                              ? null
                              : details.onStepContinue,
                          child: _isCreatingOrder
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : TrText(
                                  _currentStep == 2
                                      ? 'Confirmar Pedido'
                                      : 'Próximo',
                                ),
                        ),
                      ),
                      if (_currentStep > 0) ...[
                        const SizedBox(width: 12),
                        TextButton(
                          onPressed: details.onStepCancel,
                          child: const TrText('Voltar'),
                        ),
                      ],
                    ],
                  ),
                );
              },
              steps: [
                Step(
                  title: const TrText('Entrega ou Recolha'),
                  isActive: _currentStep >= 0,
                  state: _currentStep > 0
                      ? StepState.complete
                      : StepState.indexed,
                  content: ref.watch(fulfilmentProvider) == 'pickup'
                      ? const Column(
                          children: [
                            _FulfilmentChoice(),
                            TrText(
                              'Vai buscar à loja. Recebe um código na app; o vendedor só é pago quando o confirmar.',
                            ),
                          ],
                        )
                      : addressesAsync.when(
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (e, _) => ErrorState(
                            compact: true,
                            error: e,
                            onRetry: () => ref.invalidate(addressesProvider),
                          ),
                          data: (addresses) {
                            if (_selectedAddressId == null &&
                                addresses.isNotEmpty) {
                              final def = addresses.firstWhere(
                                (a) => a.isDefault,
                                orElse: () => addresses.first,
                              );
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted && _selectedAddressId == null) {
                                  setState(() => _selectedAddressId = def.id);
                                }
                              });
                            }
                            return Column(
                              children: [
                                const _FulfilmentChoice(),
                                ...addresses.map(
                                  (addr) => _AddressCard(
                                    address: addr,
                                    isSelected: _selectedAddressId == addr.id,
                                    onTap: () => setState(
                                      () => _selectedAddressId = addr.id,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: () => _showAddAddressDialog(),
                                  icon: const Icon(Icons.add),
                                  label: const TrText('Adicionar endereço'),
                                ),
                              ],
                            );
                          },
                        ),
                ),
                Step(
                  title: const TrText('Pagamento'),
                  isActive: _currentStep >= 1,
                  state: _currentStep > 1
                      ? StepState.complete
                      : StepState.indexed,
                  content: const WalletPaymentCard(),
                ),
                Step(
                  title: const TrText('Revisão do Pedido'),
                  isActive: _currentStep >= 2,
                  content: const CheckoutReview(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createOrder() async {
    setState(() => _isCreatingOrder = true);
    try {
      final fulfilment = ref.read(fulfilmentProvider);
      var address = '';
      if (fulfilment == 'delivery') {
        final addresses = ref.read(addressesProvider).value ?? [];
        if (addresses.isEmpty || _selectedAddressId == null) {
          throw StateError('Adicione e seleccione um endereço de entrega.');
        }
        final selectedAddr = addresses
            .where((a) => a.id == _selectedAddressId)
            .firstOrNull;
        if (selectedAddr == null) {
          throw StateError('Adicione e seleccione um endereço de entrega.');
        }
        if (selectedAddr.fullAddress.trim().isEmpty ||
            selectedAddr.city.trim().isEmpty) {
          throw StateError('O endereço seleccionado está incompleto.');
        }
        address = '${selectedAddr.fullAddress}, ${selectedAddr.city}';
      }
      final quote = await ref.read(quoteProvider.future);
      await ref
          .read(orderActionsProvider)
          .checkout(
            deliveryAddress: address,
            fulfilment: fulfilment,
            couponCode: ref.read(couponCodeProvider),
            expectedTotal: quote.total,
            addressId: fulfilment == 'delivery' ? _selectedAddressId : null,
          );

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: AppColors.success,
                  size: 64,
                ),
                const SizedBox(height: 16),
                TrText(
                  'Pedido Confirmado!',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: AppFontSize.display,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                TrText(
                  'O vendedor será notificado.',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.go('/orders');
                  },
                  child: const TrText('Ver Pedidos'),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.go('/');
                  },
                  child: const TrText('Voltar ao Início'),
                ),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        // Without a fresh quote, "os preços mudaram" repeats on every retry.
        ref.invalidate(quoteProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: TrText(serverMessage(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCreatingOrder = false);
    }
  }

  void _showAddAddressDialog() {
    final labelCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'Maputo');
    final phoneCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          20,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TrText(
              'Novo Endereço',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(
                label: TrText('Nome (ex: Casa, Trabalho)'),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: addressCtrl,
              decoration: const InputDecoration(
                label: TrText('Endereço completo'),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: cityCtrl,
              decoration: const InputDecoration(
                label: TrText('Cidade'),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                label: TrText('Telefone'),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (labelCtrl.text.isEmpty || addressCtrl.text.isEmpty)
                    return;
                  final addr = await ref
                      .read(addressActionsProvider)
                      .addAddress(
                        Address(
                          id: '',
                          label: labelCtrl.text,
                          fullAddress: addressCtrl.text,
                          city: cityCtrl.text,
                          province: cityCtrl.text,
                          phone: phoneCtrl.text,
                        ),
                      );
                  if (mounted) {
                    setState(() => _selectedAddressId = addr.id);
                    Navigator.pop(ctx);
                  }
                },
                child: const TrText('Guardar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FulfilmentChoice extends ConsumerWidget {
  const _FulfilmentChoice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SegmentedButton<String>(
        segments: const [
          ButtonSegment(
            value: 'delivery',
            icon: Icon(Icons.local_shipping_outlined),
            label: TrText('Entrega'),
          ),
          ButtonSegment(
            value: 'pickup',
            icon: Icon(Icons.storefront_outlined),
            label: TrText('Recolha no local'),
          ),
        ],
        selected: {ref.watch(fulfilmentProvider)},
        onSelectionChanged: (v) =>
            ref.read(fulfilmentProvider.notifier).state = v.first,
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final Address address;
  final bool isSelected;
  final VoidCallback onTap;

  const _AddressCard({
    required this.address,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.home,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      TrText(
                        address.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: AppFontSize.large,
                        ),
                      ),
                      if (address.isDefault) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySurface,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const TrText(
                            'Padrão',
                            style: TextStyle(
                              fontSize: AppFontSize.micro,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  TrText(
                    '${address.fullAddress}\n${address.city}',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (address.phone != null && address.phone!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    TrText(
                      address.phone!,
                      style: TextStyle(
                        fontSize: AppFontSize.small,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Radio<String>(
              value: address.id,
              groupValue: isSelected ? address.id : null,
              onChanged: (_) => onTap(),
            ),
          ],
        ),
      ),
    );
  }
}
