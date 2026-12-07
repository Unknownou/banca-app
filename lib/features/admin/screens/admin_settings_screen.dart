import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';

class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Definições'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SettingsSection(
            title: 'Plataforma',
            items: [
              _SettingsItem(
                icon: Icons.percent,
                label: 'Taxa de Comissão',
                value: '15%',
              ),
              _SettingsItem(
                icon: Icons.local_shipping,
                label: 'Logística',
                value: 'Configurar',
              ),
              _SettingsItem(
                icon: Icons.payment,
                label: 'Métodos de Pagamento',
                value: 'M-Pesa, e-Mola',
              ),
              _SettingsItem(
                icon: Icons.notifications,
                label: 'Notificações Push',
                value: 'Activo',
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SettingsSection(
            title: 'Segurança',
            items: [
              _SettingsItem(
                icon: Icons.verified_user,
                label: 'Verificação de Vendedores',
                value: 'Manual',
              ),
              _SettingsItem(
                icon: Icons.shield,
                label: 'Moderação de Conteúdo',
                value: 'Activo',
              ),
              _SettingsItem(
                icon: Icons.block,
                label: 'Lista de Bloqueados',
                value: '3 itens',
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SettingsSection(
            title: 'Sistema',
            items: [
              _SettingsItem(
                icon: Icons.language,
                label: 'Idioma',
                value: 'Português',
              ),
              _SettingsItem(
                icon: Icons.attach_money,
                label: 'Moeda',
                value: 'MT (Meticais)',
              ),
              _SettingsItem(
                icon: Icons.info_outline,
                label: 'Versão',
                value: 'BANCA v2.0.0',
              ),
            ],
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Mudar de Ambiente',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    ref.read(authProvider.notifier).switchMode(AppMode.buyer);
                    context.go('/');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                  label: const Text('Comprador'),
                ),
              ),
              if (user?.isSeller == true) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ref
                          .read(authProvider.notifier)
                          .switchMode(AppMode.seller);
                      context.go('/seller');
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.secondary,
                      side: const BorderSide(color: AppColors.secondary),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.storefront, size: 20),
                    label: const Text('Vendedor'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => ref.read(authProvider.notifier).logout(),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Sair'),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<_SettingsItem> items;

  const _SettingsSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
              ),
            ],
          ),
          child: Column(
            children: items
                .map(
                  (item) => ListTile(
                    leading: Icon(
                      item.icon,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    title: Text(
                      item.label,
                      style: const TextStyle(fontSize: 14),
                    ),
                    trailing: Text(
                      item.value,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String label;
  final String value;

  const _SettingsItem({
    required this.icon,
    required this.label,
    required this.value,
  });
}
