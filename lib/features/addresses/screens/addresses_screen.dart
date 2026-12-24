import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/widgets/error_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/address_provider.dart';
import '../../../core/models/address.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/location/location_button.dart';
import '../../../core/widgets/shimmer_loading.dart';

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(addressesProvider);

    return Scaffold(
      appBar: AppBar(title: const TrText('Meus Endereços')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddressDialog(context, ref),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: addressesAsync.when(
        loading: () => const ListShimmer(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(addressesProvider),
        ),
        data: (addresses) {
          if (addresses.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off_outlined,
                    size: 64,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(height: 16),
                  TrText(
                    'Sem endereços',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TrText(
                    'Adicione um endereço de entrega',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: addresses.length,
            itemBuilder: (context, index) {
              final address = addresses[index];
              return _AddressCard(address: address);
            },
          );
        },
      ),
    );
  }

  void _showAddressDialog(
    BuildContext context,
    WidgetRef ref, [
    Address? existing,
  ]) {
    final labelController = TextEditingController(text: existing?.label ?? '');
    final addressController = TextEditingController(
      text: existing?.fullAddress ?? '',
    );
    final cityController = TextEditingController(
      text: existing?.city ?? 'Maputo',
    );
    final provinceController = TextEditingController(
      text: existing?.province ?? 'Maputo Cidade',
    );
    final refController = TextEditingController(
      text: existing?.reference ?? '',
    );
    final phoneController = TextEditingController(text: existing?.phone ?? '');

    var lat = existing?.lat;
    var lng = existing?.lng;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TrText(
                existing != null ? 'Editar Endereço' : 'Novo Endereço',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              _buildField('Nome (ex: Casa, Trabalho)', labelController),
              _buildField('Endereço completo', addressController),
              Row(
                children: [
                  Expanded(child: _buildField('Cidade', cityController)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildField('Província', provinceController)),
                ],
              ),
              _buildField('Referência (opcional)', refController),
              _buildField('Telefone', phoneController),
              LocationButton(
                recorded: lat != null,
                onLocation: (a, b) {
                  lat = a;
                  lng = b;
                },
              ),
              const TrText(
                'Carregue quando estiver no local de entrega. Serve para calcular o preço pela distância.',
                style: TextStyle(fontSize: 11),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (labelController.text.isEmpty ||
                        addressController.text.isEmpty)
                      return;

                    final newAddress = Address(
                      id:
                          existing?.id ??
                          'a${DateTime.now().millisecondsSinceEpoch}',
                      label: labelController.text,
                      fullAddress: addressController.text,
                      city: cityController.text,
                      province: provinceController.text,
                      reference: refController.text.isNotEmpty
                          ? refController.text
                          : null,
                      phone: phoneController.text.isNotEmpty
                          ? phoneController.text
                          : null,
                      isDefault: existing?.isDefault ?? false,
                      lat: lat,
                      lng: lng,
                    );

                    final actions = ref.read(addressActionsProvider);
                    if (existing != null) {
                      actions.updateAddress(newAddress);
                    } else {
                      actions.addAddress(newAddress);
                    }

                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: TrText(
                          existing != null
                              ? 'Endereço actualizado!'
                              : 'Endereço adicionado!',
                        ),
                      ),
                    );
                  },
                  child: TrText(existing != null ? 'Guardar' : 'Adicionar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
        ),
      ),
    );
  }
}

class _AddressCard extends ConsumerWidget {
  final Address address;

  const _AddressCard({required this.address});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: address.isDefault ? AppColors.primary : AppColors.border,
          width: address.isDefault ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                address.label == 'Casa'
                    ? Icons.home
                    : address.label == 'Trabalho'
                    ? Icons.work
                    : Icons.location_on,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              TrText(
                address.label,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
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
                      fontSize: 10,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              PopupMenuButton<String>(
                itemBuilder: (_) => [
                  if (!address.isDefault)
                    const PopupMenuItem(
                      value: 'default',
                      child: TrText('Tornar padrão'),
                    ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: TrText(
                      'Eliminar',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
                onSelected: (value) {
                  final actions = ref.read(addressActionsProvider);
                  if (value == 'default') {
                    actions.setDefault(address.id);
                  } else if (value == 'delete') {
                    actions.deleteAddress(address.id);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          TrText(address.fullAddress, style: const TextStyle(fontSize: 13)),
          TrText(
            '${address.city}, ${address.province}',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (address.reference != null)
            TrText(
              'Ref: ${address.reference}',
              style: TextStyle(fontSize: 11, color: AppColors.textHint),
            ),
          if (address.phone != null)
            TrText(
              address.phone!,
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}
