import '../../../core/widgets/account_tools.dart';
import '../../../core/widgets/notification_bell.dart';
import '../../../core/widgets/preferences_tiles.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/store_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/company_credits.dart';

class SellerProfileScreen extends ConsumerWidget {
  const SellerProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final verified = ref.watch(mySellerVerifiedProvider).valueOrNull ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const TrText('Perfil do Vendedor'),
        actions: const [NotificationBell()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: const Icon(
                    Icons.storefront,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TrText(
                        'Banca de ${user?.name ?? 'Vendedor'}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      if (verified) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.verified,
                              color: Colors.white70,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            TrText(
                              'Vendedor Verificado',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const TrText(
                          'Vendedor',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(label: 'A Minha Loja'),
          _MenuItem(
            icon: Icons.bar_chart,
            label: 'Estatísticas',
            onTap: () => context.push('/seller/stats'),
          ),
          _MenuItem(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Finanças',
            onTap: () => context.push('/seller/finance'),
          ),
          const SizedBox(height: 16),
          _SectionLabel(label: 'Gestão'),
          _MenuItem(
            icon: Icons.local_offer_outlined,
            label: 'Promoções',
            onTap: () => context.push('/seller/promotions'),
          ),
          _MenuItem(
            icon: Icons.assignment_return_outlined,
            label: 'Pedidos de Devolução',
            onTap: () => context.push('/seller/returns'),
          ),
          const SizedBox(height: 16),
          _SectionLabel(label: 'Conta'),
          _MenuItem(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Minha Carteira',
            onTap: () => context.push('/wallet'),
          ),
          _MenuItem(
            icon: Icons.notifications_outlined,
            label: 'Notificações',
            onTap: () => context.push('/notifications'),
          ),
          _MenuItem(
            icon: Icons.person_outline,
            label: 'Editar Perfil e Loja',
            onTap: () => context.push('/edit-profile'),
          ),
          const PreferencesTiles(),
          const AccountSecurityTiles(),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => context.push('/support'),
            icon: const Icon(Icons.support_agent),
            label: const TrText('Ajuda e reclamações'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => ref.read(authProvider.notifier).logout(),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.logout),
            label: const TrText('Sair'),
          ),
          const CompanyCredits(),
          const SizedBox(height: 20),
          Center(
            child: TrText(
              'BANCA v2.0.0',
              style: TextStyle(fontSize: 12, color: AppColors.textHint),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: TrText(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        leading: Icon(icon, color: AppColors.textSecondary),
        title: TrText(label),
        trailing: Icon(
          Icons.chevron_right,
          size: 20,
          color: AppColors.textHint,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
      ),
    );
  }
}
