import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class SellerStatsScreen extends StatelessWidget {
  const SellerStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Estatísticas')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _KpiCard(label: 'Vendas do Mês', value: '45.800 MT', icon: Icons.monetization_on_outlined)),
                const SizedBox(width: 12),
                Expanded(child: _KpiCard(label: 'Pedidos', value: '32', icon: Icons.shopping_bag_outlined)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _KpiCard(label: 'Visitas', value: '1.2k', icon: Icons.visibility_outlined)),
                const SizedBox(width: 12),
                Expanded(child: _KpiCard(label: 'Conversão', value: '2.7%', icon: Icons.trending_up)),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Vendas dos Últimos 7 Dias',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Container(
              height: 200,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _Bar(height: 0.4, label: 'Seg'),
                  _Bar(height: 0.6, label: 'Ter'),
                  _Bar(height: 0.5, label: 'Qua'),
                  _Bar(height: 0.8, label: 'Qui'),
                  _Bar(height: 1.0, label: 'Sex'),
                  _Bar(height: 0.7, label: 'Sáb'),
                  _Bar(height: 0.3, label: 'Dom'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Produtos Mais Vendidos',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            _TopProduct(rank: 1, name: 'Ténis Esportivos', sales: 12, revenue: '17.988 MT'),
            _TopProduct(rank: 2, name: 'Mala Feminina', sales: 8, revenue: '15.992 MT'),
            _TopProduct(rank: 3, name: 'Fones Bluetooth', sales: 6, revenue: '14.994 MT'),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _KpiCard({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 24),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double height;
  final String label;

  const _Bar({required this.height, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 28,
          height: 120 * height,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.7 + (height * 0.3)),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
      ],
    );
  }
}

class _TopProduct extends StatelessWidget {
  final int rank;
  final String name;
  final int sales;
  final String revenue;

  const _TopProduct({
    required this.rank,
    required this.name,
    required this.sales,
    required this.revenue,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primarySurface,
              child: Text(
                '$rank',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  Text('$sales vendas', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                ],
              ),
            ),
            Text(revenue, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
