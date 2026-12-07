import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/theme/app_colors.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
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
                  child: Text(
                    (user != null && user.name.isNotEmpty) ? user.name.substring(0, 1).toUpperCase() : 'U',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Utilizador',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Comprador',
                          style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => context.push('/edit-profile'),
                  icon: const Icon(Icons.edit, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (user?.isSeller == true || user?.isAdmin == true) ...[
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'Mudar de Ambiente',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
              ),
            ),
            Row(
              children: [
                if (user?.isSeller == true)
                  Expanded(
                    child: _ModeCard(
                      icon: Icons.storefront,
                      label: 'Vendedor',
                      subtitle: 'Gerir produtos',
                      gradient: [AppColors.secondary, AppColors.secondaryLight],
                      onTap: () {
                        ref.read(authProvider.notifier).switchMode(AppMode.seller);
                        context.go('/seller');
                      },
                    ),
                  ),
                if (user?.isSeller == true && user?.isAdmin == true)
                  const SizedBox(width: 12),
                if (user?.isAdmin == true)
                  Expanded(
                    child: _ModeCard(
                      icon: Icons.admin_panel_settings,
                      label: 'Admin',
                      subtitle: 'Gerir plataforma',
                      gradient: [AppColors.error, AppColors.error.withValues(alpha: 0.7)],
                      onTap: () {
                        ref.read(authProvider.notifier).switchMode(AppMode.admin);
                        context.go('/admin');
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (user?.isSeller != true)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.secondary, AppColors.secondaryLight],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: InkWell(
                onTap: () => context.push('/register-seller'),
                child: const Row(
                  children: [
                    Icon(Icons.store, color: Colors.white, size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Abrir minha banca',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                          Text(
                            'Comece a vender hoje mesmo!',
                            style: TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
          _MenuItem(
            icon: Icons.receipt_long_outlined,
            label: 'Meus Pedidos',
            onTap: () => context.push('/orders'),
          ),
          _MenuItem(
            icon: Icons.favorite_outline,
            label: 'Favoritos',
            onTap: () => context.push('/wishlist'),
          ),
          _MenuItem(
            icon: Icons.chat_outlined,
            label: 'Mensagens',
            onTap: () => context.push('/chats'),
          ),
          _MenuItem(
            icon: Icons.local_offer_outlined,
            label: 'Meus Cupões',
            onTap: () => context.push('/coupons'),
          ),
          _MenuItem(
            icon: Icons.stars_outlined,
            label: 'Programa de Fidelidade',
            color: AppColors.warning,
            onTap: () => context.push('/loyalty'),
          ),
          _MenuItem(
            icon: Icons.location_on_outlined,
            label: 'Endereços',
            onTap: () => context.push('/addresses'),
          ),
          _MenuItem(
            icon: Icons.payment_outlined,
            label: 'Métodos de Pagamento',
            onTap: () {},
          ),
          _MenuItem(
            icon: Icons.notifications_outlined,
            label: 'Notificações',
            onTap: () => context.push('/notifications'),
          ),
          const Divider(height: 32),
          Builder(builder: (context) {
            final isDark = ref.watch(themeProvider) == ThemeMode.dark;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: ListTile(
                leading: Icon(
                  isDark ? Icons.dark_mode : Icons.light_mode,
                  color: AppColors.textSecondary,
                ),
                title: const Text('Modo Escuro'),
                trailing: Switch(
                  value: isDark,
                  onChanged: (_) => ref.read(themeProvider.notifier).toggleTheme(),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          }),
          _MenuItem(
            icon: Icons.help_outline,
            label: 'Ajuda / FAQ',
            onTap: () {},
          ),
          _MenuItem(
            icon: Icons.description_outlined,
            label: 'Termos e Condições',
            onTap: () {},
          ),
          _MenuItem(
            icon: Icons.privacy_tip_outlined,
            label: 'Política de Privacidade',
            onTap: () {},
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
            label: const Text('Sair'),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'BANCA v2.0.0',
              style: TextStyle(fontSize: 12, color: AppColors.textHint),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final List<Color> gradient;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        leading: Icon(icon, color: color ?? AppColors.textSecondary),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textHint),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
      ),
    );
  }
}
