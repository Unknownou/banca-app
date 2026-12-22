import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/providers/locale_provider.dart';
import '../../../core/extensions/string_extensions.dart';
import '../../../core/theme/app_colors.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showDeleteAccountDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar Conta'),
        content: const Text(
          'Tem a certeza que deseja apagar a sua conta?\n\n'
          'Esta acção é irreversível. Todos os seus dados, '
          'incluindo saldo na carteira, serão eliminados permanentemente.\n\n'
          'Recomendamos que levante o seu saldo antes de apagar a conta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              try {
                await ref.read(authProvider.notifier).deleteAccount();
              } catch (_) {}
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Apagar Conta'),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.read(localeProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollController) {
            return SafeArea(
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Seleccionar Idioma',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: supportedLocales.length,
                      itemBuilder: (_, index) {
                        final locale = supportedLocales[index];
                        final isSelected =
                            locale.code == currentLocale.languageCode;
                        return ListTile(
                          leading: Text(
                            locale.flag,
                            style: const TextStyle(fontSize: 24),
                          ),
                          title: Text(
                            locale.name,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: isSelected ? AppColors.primary : null,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_circle,
                                  color: AppColors.primary,
                                )
                              : null,
                          onTap: () {
                            ref
                                .read(localeProvider.notifier)
                                .setLocale(locale.code);
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    if (!authState.isAuthenticated) {
      return _GuestProfileView(
        onShowLanguagePicker: () => _showLanguagePicker(context, ref),
      );
    }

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
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 32,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: Text(
                      (user != null && user.name.isNotEmpty)
                          ? user.name.initials
                          : 'U',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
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
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.phone != null
                            ? '+258 ${user!.phone}'
                            : '',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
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
                        child: const Text(
                          'Comprador',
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
                IconButton(
                  onPressed: () => context.push('/edit-profile'),
                  icon: const Icon(Icons.edit, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (user?.isSeller == true || user?.isAdmin == true) ...[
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
                if (user?.isSeller == true)
                  Expanded(
                    child: _ModeCard(
                      icon: Icons.storefront,
                      label: 'Vendedor',
                      subtitle: 'Gerir produtos',
                      gradient: [AppColors.secondary, AppColors.secondaryLight],
                      onTap: () {
                        ref
                            .read(authProvider.notifier)
                            .switchMode(AppMode.seller);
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
                      gradient: [
                        AppColors.error,
                        AppColors.error.withValues(alpha: 0.7),
                      ],
                      onTap: () {
                        ref
                            .read(authProvider.notifier)
                            .switchMode(AppMode.admin);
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
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Comece a vender hoje mesmo!',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          _SectionLabel(label: 'Carteira'),
          _MenuItem(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Minha Carteira',
            color: AppColors.primary,
            onTap: () => context.push('/wallet'),
          ),
          const SizedBox(height: 8),
          _SectionLabel(label: 'Compras'),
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
          const SizedBox(height: 8),
          _SectionLabel(label: 'Conta'),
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
          const SizedBox(height: 8),
          _SectionLabel(label: 'Preferências'),
          Builder(
            builder: (context) {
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
                    onChanged: (_) =>
                        ref.read(themeProvider.notifier).toggleTheme(),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
          ),
          Builder(
            builder: (context) {
              final currentLocale = ref.watch(localeProvider);
              final currentAppLocale = supportedLocales.firstWhere(
                (l) => l.code == currentLocale.languageCode,
                orElse: () => supportedLocales.first,
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: ListTile(
                  leading: const Icon(
                    Icons.language,
                    color: AppColors.textSecondary,
                  ),
                  title: const Text('Idioma'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${currentAppLocale.flag} ${currentAppLocale.name}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.textHint,
                      ),
                    ],
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () => _showLanguagePicker(context, ref),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          _SectionLabel(label: 'Suporte'),
          _MenuItem(
            icon: Icons.help_outline,
            label: 'Ajuda / FAQ',
            onTap: () {},
          ),
          _MenuItem(
            icon: Icons.description_outlined,
            label: 'Termos e Condições',
            onTap: () => context.push('/terms'),
          ),
          _MenuItem(
            icon: Icons.privacy_tip_outlined,
            label: 'Política de Privacidade',
            onTap: () => context.push('/terms'),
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
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: () => _showDeleteAccountDialog(context, ref),
              icon: const Icon(Icons.delete_forever, size: 18),
              label: const Text('Apagar minha conta'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red[400],
              ),
            ),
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
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.inter(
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

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _GuestProfileView extends ConsumerWidget {
  final VoidCallback onShowLanguagePicker;

  const _GuestProfileView({required this.onShowLanguagePicker});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: const Icon(
                    Icons.person_outline,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Visitante',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Entre ou crie uma conta para comprar,\ngerir pedidos e muito mais',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.go('/login'),
              icon: const Icon(Icons.login),
              label: const Text('Entrar'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/register'),
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Criar conta'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/register-seller'),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Abrir minha banca'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(label: 'Preferências'),
          Builder(
            builder: (context) {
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
                    onChanged: (_) =>
                        ref.read(themeProvider.notifier).toggleTheme(),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
          ),
          Builder(
            builder: (context) {
              final currentLocale = ref.watch(localeProvider);
              final currentAppLocale = supportedLocales.firstWhere(
                (l) => l.code == currentLocale.languageCode,
                orElse: () => supportedLocales.first,
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: ListTile(
                  leading: const Icon(
                    Icons.language,
                    color: AppColors.textSecondary,
                  ),
                  title: const Text('Idioma'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${currentAppLocale.flag} ${currentAppLocale.name}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.textHint,
                      ),
                    ],
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: onShowLanguagePicker,
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          _SectionLabel(label: 'Suporte'),
          _MenuItem(
            icon: Icons.help_outline,
            label: 'Ajuda / FAQ',
            onTap: () {},
          ),
          _MenuItem(
            icon: Icons.description_outlined,
            label: 'Termos e Condições',
            onTap: () => context.push('/terms'),
          ),
          _MenuItem(
            icon: Icons.privacy_tip_outlined,
            label: 'Política de Privacidade',
            onTap: () => context.push('/terms'),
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
