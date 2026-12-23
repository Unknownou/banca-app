import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/user.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';

class KycPendingScreen extends ConsumerWidget {
  const KycPendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final kycStatus = authState.user?.kycStatus;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Spacer(),
              if (kycStatus == KycStatus.rejected)
                _buildRejected(context, ref, authState)
              else
                _buildPending(context),
              const Spacer(),
              TextButton.icon(
                icon: const Icon(Icons.refresh),
                label: const TrText('Verificar estado'),
                onPressed: () => ref.read(authProvider.notifier).restore(),
              ),
              _buildBottomActions(context, ref, kycStatus),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPending(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: AppColors.primarySurface,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.hourglass_top_rounded,
            size: 56,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 32),
        TrText(
          'A sua conta está em análise',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        TrText(
          'A equipa BANCA está a verificar os seus documentos. '
          'Este processo pode demorar até 48 horas.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 15,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 32),
        _InfoCard(
          icon: Icons.verified_user_outlined,
          title: 'Verificação de Identidade',
          description:
              'Estamos a confirmar os seus dados pessoais e documentos.',
        ),
        const SizedBox(height: 12),
        _InfoCard(
          icon: Icons.store_outlined,
          title: 'Aprovação da Loja',
          description: 'A sua banca será activada assim que a verificação estiver completa.',
        ),
        const SizedBox(height: 12),
        _InfoCard(
          icon: Icons.notifications_outlined,
          title: 'Notificação',
          description: 'Receberá uma notificação quando a sua conta for aprovada ou se faltar algum documento.',
        ),
      ],
    );
  }

  Widget _buildRejected(
    BuildContext context,
    WidgetRef ref,
    AuthState authState,
  ) {
    final reason =
        authState.user?.kycRejectionReason ?? 'Motivo não especificado';

    return Column(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.error_outline_rounded,
            size: 56,
            color: Colors.red,
          ),
        ),
        const SizedBox(height: 32),
        TrText(
          'Verificação não aprovada',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        TrText(
          'Infelizmente, a sua verificação não foi aprovada. '
          'Mas não se preocupe — pode corrigir e reenviar.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 15,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  TrText(
                    'Motivo da rejeição',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TrText(
                reason,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions(
    BuildContext context,
    WidgetRef ref,
    KycStatus? kycStatus,
  ) {
    return Column(
      children: [
        if (kycStatus == KycStatus.rejected)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.go('/register-seller'),
              icon: const Icon(Icons.refresh),
              label: const TrText('Reenviar Documentos'),
            ),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/');
            },
            child: const TrText('Sair da conta'),
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                TrText(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
