import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';

class SellerSettingsScreen extends StatefulWidget {
  const SellerSettingsScreen({super.key});

  @override
  State<SellerSettingsScreen> createState() => _SellerSettingsScreenState();
}

class _SellerSettingsScreenState extends State<SellerSettingsScreen> {
  bool _notificationsEnabled = true;
  bool _autoAcceptOrders = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TrText('Definições da Loja')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TrText(
            'Perfil da Loja',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(
              label: TrText('Nome da Loja'),
              prefixIcon: Icon(Icons.store),
            ),
            controller: null,
          ),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(
              label: TrText('Descrição'),
              prefixIcon: Icon(Icons.description_outlined),
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(
              label: TrText('Telefone da Loja'),
              prefixIcon: Icon(Icons.phone_outlined),
              prefixText: '+258 ',
            ),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 24),
          TrText(
            'Preferências',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _notificationsEnabled,
            onChanged: (v) => setState(() => _notificationsEnabled = v),
            title: const TrText('Notificações de pedidos'),
            subtitle: const TrText('Receber alerta para novos pedidos'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          SwitchListTile(
            value: _autoAcceptOrders,
            onChanged: (v) => setState(() => _autoAcceptOrders = v),
            title: const TrText('Aceitar pedidos automaticamente'),
            subtitle: const TrText(
              'Pedidos são aceites sem confirmação manual',
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(height: 24),
          TrText(
            'Política de Devolução',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(
              label: TrText('Política de devolução'),
              hint: TrText('Descreva a sua política de devolução...'),
            ),
            maxLines: 4,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: TrText('Definições guardadas!'),
                    backgroundColor: AppColors.success,
                  ),
                );
              },
              child: const TrText('Guardar'),
            ),
          ),
        ],
      ),
    );
  }
}
