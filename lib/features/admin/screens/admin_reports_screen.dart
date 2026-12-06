import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatórios'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Resumo Mensal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            _ReportCard(
              title: 'Vendas',
              value: '3.2M MT',
              change: '+18%',
              isPositive: true,
              icon: Icons.trending_up,
            ),
            _ReportCard(
              title: 'Comissões Cobradas',
              value: '480K MT',
              change: '+18%',
              isPositive: true,
              icon: Icons.percent,
            ),
            _ReportCard(
              title: 'Novos Utilizadores',
              value: '1.240',
              change: '+5%',
              isPositive: true,
              icon: Icons.person_add,
            ),
            _ReportCard(
              title: 'Novos Vendedores',
              value: '28',
              change: '-3%',
              isPositive: false,
              icon: Icons.storefront,
            ),
            _ReportCard(
              title: 'Taxa de Conversão',
              value: '3.2%',
              change: '+0.4%',
              isPositive: true,
              icon: Icons.shopping_cart,
            ),
            const SizedBox(height: 24),
            const Text('Top Categorias', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _CategoryReport(name: 'Electrónica', percentage: 0.35, revenue: '1.12M MT'),
            _CategoryReport(name: 'Moda', percentage: 0.28, revenue: '896K MT'),
            _CategoryReport(name: 'Casa & Jardim', percentage: 0.18, revenue: '576K MT'),
            _CategoryReport(name: 'Beleza', percentage: 0.12, revenue: '384K MT'),
            _CategoryReport(name: 'Outros', percentage: 0.07, revenue: '224K MT'),
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final String title;
  final String value;
  final String change;
  final bool isPositive;
  final IconData icon;

  const _ReportCard({
    required this.title,
    required this.value,
    required this.change,
    required this.isPositive,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primarySurface,
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isPositive ? AppColors.success.withValues(alpha: 0.1) : AppColors.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              change,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isPositive ? AppColors.success : AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryReport extends StatelessWidget {
  final String name;
  final double percentage;
  final String revenue;

  const _CategoryReport({required this.name, required this.percentage, required this.revenue});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w500)),
              Text(revenue, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: AppColors.surfaceVariant,
              color: AppColors.primary,
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}
