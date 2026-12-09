import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/loyalty_provider.dart';
import '../../../core/theme/app_colors.dart';

class LoyaltyScreen extends ConsumerWidget {
  const LoyaltyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loyalty = ref.watch(loyaltyProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Programa de Fidelidade')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PointsCard(loyalty: loyalty),
            const SizedBox(height: 20),
            _TierProgress(loyalty: loyalty),
            const SizedBox(height: 20),
            _RewardsSection(ref: ref),
            const SizedBox(height: 20),
            Text(
              'Histórico de Pontos',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ...loyalty.history.map((t) => _TransactionRow(transaction: t)),
          ],
        ),
      ),
    );
  }
}

class _PointsCard extends StatelessWidget {
  final LoyaltyState loyalty;

  const _PointsCard({required this.loyalty});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.stars, color: Colors.white, size: 40),
          const SizedBox(height: 12),
          Text(
            '${loyalty.points}',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 40,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            'pontos',
            style: GoogleFonts.inter(fontSize: 16, color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Nível ${loyalty.tier}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TierProgress extends StatelessWidget {
  final LoyaltyState loyalty;

  const _TierProgress({required this.loyalty});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Próximo nível: ${loyalty.nextTier}',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
              Text(
                '${loyalty.points}/${loyalty.nextTierPoints}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: loyalty.tierProgress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.border,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Faltam ${loyalty.nextTierPoints - loyalty.points} pontos',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardsSection extends StatelessWidget {
  final WidgetRef ref;

  const _RewardsSection({required this.ref});

  @override
  Widget build(BuildContext context) {
    final rewards = [
      {'name': '5% desconto', 'points': 200, 'icon': Icons.percent},
      {'name': '10% desconto', 'points': 500, 'icon': Icons.percent},
      {'name': 'Frete grátis', 'points': 300, 'icon': Icons.local_shipping},
      {'name': '500 MT desconto', 'points': 1000, 'icon': Icons.money_off},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Resgatar Recompensas',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: rewards.map((r) {
            final points = r['points'] as int;
            final loyalty = ref.watch(loyaltyProvider);
            final canRedeem = loyalty.points >= points;

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: canRedeem
                    ? AppColors.primarySurface
                    : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: canRedeem
                      ? AppColors.primary.withValues(alpha: 0.3)
                      : AppColors.border,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    r['icon'] as IconData,
                    color: canRedeem ? AppColors.primary : AppColors.textHint,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r['name'] as String,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: canRedeem
                          ? AppColors.textPrimary
                          : AppColors.textHint,
                    ),
                  ),
                  Text(
                    '$points pts',
                    style: TextStyle(
                      fontSize: 11,
                      color: canRedeem ? AppColors.primary : AppColors.textHint,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final LoyaltyTransaction transaction;

  const _TransactionRow({required this.transaction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: transaction.isEarned
                  ? AppColors.success.withValues(alpha: 0.1)
                  : AppColors.error.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              transaction.isEarned ? Icons.add : Icons.remove,
              size: 18,
              color: transaction.isEarned ? AppColors.success : AppColors.error,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.description,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${transaction.date.day}/${transaction.date.month}/${transaction.date.year}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${transaction.isEarned ? '+' : ''}${transaction.points} pts',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: transaction.isEarned ? AppColors.success : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
