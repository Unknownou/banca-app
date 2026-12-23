import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/models/order.dart';
import '../../../core/providers/order_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/price_tag.dart';

enum _StatsPeriod { days7, days30, days90, all }

class SellerStatsScreen extends ConsumerStatefulWidget {
  const SellerStatsScreen({super.key});

  @override
  ConsumerState<SellerStatsScreen> createState() => _SellerStatsScreenState();
}

class _SellerStatsScreenState extends ConsumerState<SellerStatsScreen> {
  _StatsPeriod _period = _StatsPeriod.days30;

  String get _periodLabel => switch (_period) {
    _StatsPeriod.days7 => '7 dias',
    _StatsPeriod.days30 => '30 dias',
    _StatsPeriod.days90 => '90 dias',
    _StatsPeriod.all => 'Todo o período',
  };

  DateTime? get _startDate {
    final now = DateTime.now();
    return switch (_period) {
      _StatsPeriod.days7 => DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6)),
      _StatsPeriod.days30 => DateTime(now.year, now.month, now.day).subtract(const Duration(days: 29)),
      _StatsPeriod.days90 => DateTime(now.year, now.month, now.day).subtract(const Duration(days: 89)),
      _StatsPeriod.all => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersProvider);
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estatísticas da loja'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () => ref.invalidate(sellerOrdersProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorState(message: e.toString(), onRetry: () => ref.invalidate(sellerOrdersProvider)),
        data: (allOrders) {
          final sellerId = user?.id;
          final sellerOrders = allOrders.where((o) => o.items.any((i) => i.sellerId == sellerId)).toList();
          final start = _startDate;
          final orders = sellerOrders.where((o) => start == null || !o.createdAt.isBefore(start)).toList();
          final revenueOrders = orders.where((o) => o.status != OrderStatus.cancelled).toList();
          final revenue = revenueOrders.fold<double>(0, (sum, o) => sum + _sellerSubtotal(o, sellerId));
          final delivered = orders.where((o) => o.status == OrderStatus.delivered).length;
          final cancelled = orders.where((o) => o.status == OrderStatus.cancelled).length;
          final pending = orders.where((o) => o.status == OrderStatus.pending).length;
          final units = revenueOrders.fold<int>(0, (sum, o) => sum + _sellerItems(o, sellerId).fold<int>(0, (s, i) => s + i.quantity));
          final average = revenueOrders.isEmpty ? 0.0 : revenue / revenueOrders.length;
          final completion = orders.isEmpty ? 0.0 : delivered * 100 / orders.length;
          final products = _productStats(revenueOrders, sellerId);
          final previousStart = start?.subtract(Duration(days: switch (_period) {
            _StatsPeriod.days7 => 7, _StatsPeriod.days30 => 30, _StatsPeriod.days90 => 90, _StatsPeriod.all => 0,
          }));
          final previousOrders = previousStart == null ? <Order>[] : sellerOrders.where((o) => !o.createdAt.isBefore(previousStart) && o.createdAt.isBefore(start!)).toList();
          final previousRevenue = previousOrders.where((o) => o.status != OrderStatus.cancelled).fold<double>(0, (s, o) => s + _sellerSubtotal(o, sellerId));
          final growth = previousRevenue == 0 ? null : ((revenue - previousRevenue) / previousRevenue) * 100;

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(sellerOrdersProvider),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Desempenho da sua loja', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800))),
                    IconButton(onPressed: () => _exportCsv(orders, sellerId), tooltip: 'Exportar relatório CSV', icon: const Icon(Icons.file_download_outlined)),
                  ],
                ),
                const SizedBox(height: 12),
                _periodSelector(),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: _KpiCard(label: 'Vendas', value: formatMt(revenue), icon: Icons.payments_outlined, foot: growth == null ? 'No período seleccionado' : '${growth >= 0 ? '+' : ''}${growth.toStringAsFixed(1)}% vs. período anterior', positive: growth == null || growth >= 0)),
                  const SizedBox(width: 10),
                  Expanded(child: _KpiCard(label: 'Encomendas', value: '${orders.length}', icon: Icons.shopping_bag_outlined, foot: '$pending pendentes')),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _KpiCard(label: 'Ticket médio', value: formatMt(average), icon: Icons.receipt_long_outlined, foot: 'Por encomenda não cancelada')),
                  const SizedBox(width: 10),
                  Expanded(child: _KpiCard(label: 'Unidades vendidas', value: '$units', icon: Icons.inventory_2_outlined, foot: '$delivered entregues')),
                ]),
                const SizedBox(height: 22),
                _SectionTitle(title: 'Evolução das vendas', subtitle: 'Valor dos produtos por dia · MZN'),
                const SizedBox(height: 12),
                _SalesChart(orders: revenueOrders, sellerId: sellerId),
                const SizedBox(height: 22),
                _SectionTitle(title: 'Estado das encomendas', subtitle: 'Distribuição no período seleccionado'),
                const SizedBox(height: 12),
                _StatusBreakdown(orders: orders),
                const SizedBox(height: 22),
                _SectionTitle(title: 'Produtos mais vendidos', subtitle: 'Ordenados pelo valor gerado'),
                const SizedBox(height: 12),
                if (products.isEmpty)
                  const _EmptyPanel(message: 'Ainda não existem vendas neste período.')
                else
                  ...products.take(5).toList().asMap().entries.map((entry) => _TopProduct(rank: entry.key + 1, product: entry.value)),
                const SizedBox(height: 22),
                _SectionTitle(title: 'Resumo operacional'),
                const SizedBox(height: 10),
                _SummaryRow(label: 'Taxa de entrega', value: '${completion.toStringAsFixed(1)}%'),
                _SummaryRow(label: 'Encomendas canceladas', value: '$cancelled'),
                _SummaryRow(label: 'Encomendas pendentes', value: '$pending'),
                _SummaryRow(label: 'Encomendas concluídas', value: '$delivered'),
                const SizedBox(height: 12),
                Text('Os valores apresentados referem-se apenas aos produtos desta loja. Taxas de entrega e comissões da plataforma não são contabilizadas como receita do vendedor.', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textHint, height: 1.5)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _periodSelector() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
    child: Row(children: _StatsPeriod.values.map((p) {
      final selected = p == _period;
      final label = switch (p) { _StatsPeriod.days7 => '7 dias', _StatsPeriod.days30 => '30 dias', _StatsPeriod.days90 => '90 dias', _StatsPeriod.all => 'Tudo' };
      return Expanded(child: GestureDetector(
        onTap: () => setState(() => _period = p),
        child: AnimatedContainer(duration: const Duration(milliseconds: 160), padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: selected ? AppColors.primary : Colors.transparent, borderRadius: BorderRadius.circular(9)),
          child: Text(label, textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: selected ? Colors.white : AppColors.textSecondary))),
      ));
    }).toList()),
  );

  List<OrderItem> _sellerItems(Order order, String? sellerId) => order.items.where((i) => i.sellerId == sellerId).toList();
  double _sellerSubtotal(Order order, String? sellerId) => _sellerItems(order, sellerId).fold<double>(0, (s, i) => s + i.totalPrice);

  List<({String id, String name, int units, double revenue})> _productStats(List<Order> orders, String? sellerId) {
    final map = <String, ({String id, String name, int units, double revenue})>{};
    for (final order in orders) {
      for (final item in _sellerItems(order, sellerId)) {
        final old = map[item.productId];
        map[item.productId] = (id: item.productId, name: item.productName, units: (old?.units ?? 0) + item.quantity, revenue: (old?.revenue ?? 0) + item.totalPrice);
      }
    }
    return map.values.toList()..sort((a, b) => b.revenue.compareTo(a.revenue));
  }

  Future<void> _exportCsv(List<Order> orders, String? sellerId) async {
    String cell(Object value) => '"${value.toString().replaceAll('"', '""')}"';
    final rows = <String>['Encomenda,Data,Estado,Produto,Quantidade,Valor (MZN),Pagamento'];
    for (final order in orders) {
      for (final item in _sellerItems(order, sellerId)) {
        rows.add([order.orderNumber, DateFormat('yyyy-MM-dd').format(order.createdAt), order.status.label, item.productName, item.quantity, item.totalPrice.toStringAsFixed(2), order.paymentMethod].map(cell).join(','));
      }
    }
    await Clipboard.setData(ClipboardData(text: rows.join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Relatório CSV copiado. Cole-o no Excel ou Google Sheets.')));
  }
}

class _KpiCard extends StatelessWidget {
  final String label, value, foot;
  final IconData icon;
  final bool positive;
  const _KpiCard({required this.label, required this.value, required this.icon, this.foot = '', this.positive = true});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .035), blurRadius: 9, offset: const Offset(0, 3))]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: AppColors.primary, size: 21), const SizedBox(height: 10),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 19, fontWeight: FontWeight.w800))),
      const SizedBox(height: 3), Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
      if (foot.isNotEmpty) ...[const SizedBox(height: 7), Text(foot, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: positive ? AppColors.textHint : Colors.red, fontWeight: FontWeight.w600))],
    ]),
  );
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const _SectionTitle({required this.title, this.subtitle});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w800)),
    if (subtitle != null) Text(subtitle!, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
  ]);
}

class _SalesChart extends StatelessWidget {
  final List<Order> orders;
  final String? sellerId;
  const _SalesChart({required this.orders, required this.sellerId});
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(7, (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i)));
    final values = days.map((d) => orders.where((o) => o.createdAt.year == d.year && o.createdAt.month == d.month && o.createdAt.day == d.day).fold<double>(0, (s, o) => s + o.items.where((i) => i.sellerId == sellerId).fold<double>(0, (v, i) => v + i.totalPrice))).toList();
    final maxValue = values.fold<double>(0, (a, b) => a > b ? a : b);
    return Container(
      height: 190, padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(15)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceAround, children: List.generate(7, (i) {
        final ratio = maxValue == 0 ? 0.0 : values[i] / maxValue;
        return Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text(values[i] == 0 ? '—' : NumberFormat.compact().format(values[i]), style: const TextStyle(fontSize: 9, color: AppColors.textSecondary)),
          const SizedBox(height: 5),
          Container(height: 105 * (ratio == 0 ? .025 : ratio), width: 18, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .45 + .55 * ratio), borderRadius: BorderRadius.circular(5))),
          const SizedBox(height: 7),
          Text(DateFormat('E', 'pt').format(days[i]), style: const TextStyle(fontSize: 9, color: AppColors.textHint)),
        ]));
      })),
    );
  }
}

class _StatusBreakdown extends StatelessWidget {
  final List<Order> orders;
  const _StatusBreakdown({required this.orders});
  @override
  Widget build(BuildContext context) {
    final statuses = [
      (OrderStatus.pending, 'Pendente', const Color(0xFFF59E0B)),
      (OrderStatus.confirmed, 'Confirmado', const Color(0xFF3B82F6)),
      (OrderStatus.preparing, 'Preparação', const Color(0xFF8B5CF6)),
      (OrderStatus.inTransit, 'Em trânsito', const Color(0xFF06B6D4)),
      (OrderStatus.delivered, 'Entregue', const Color(0xFF10B981)),
      (OrderStatus.cancelled, 'Cancelado', const Color(0xFFEF4444)),
    ];
    return Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(15)), child: Column(children: statuses.map((s) {
      final count = orders.where((o) => o.status == s.$1).length;
      final ratio = orders.isEmpty ? 0.0 : count / orders.length;
      return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
        SizedBox(width: 92, child: Text(s.$2, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
        Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: ratio, minHeight: 8, backgroundColor: Colors.black.withValues(alpha: .05), color: s.$3))),
        const SizedBox(width: 10), SizedBox(width: 25, child: Text('$count', textAlign: TextAlign.end, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
      ]));
    }).toList()));
  }
}

class _TopProduct extends StatelessWidget {
  final int rank;
  final ({String id, String name, int units, double revenue}) product;
  const _TopProduct({required this.rank, required this.product});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
    child: Row(children: [
      CircleAvatar(radius: 15, backgroundColor: AppColors.primarySurface, child: Text('$rank', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800))),
      const SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        Text('${product.units} unidade(s) vendida(s)', style: const TextStyle(fontSize: 10, color: AppColors.textHint)),
      ])),
      Text(formatMt(product.revenue), style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
    ]),
  );
}

class _SummaryRow extends StatelessWidget {
  final String label, value;
  const _SummaryRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
    Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
    Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
  ]));
}

class _EmptyPanel extends StatelessWidget {
  final String message;
  const _EmptyPanel({required this.message});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)), child: Center(child: Text(message, style: const TextStyle(fontSize: 12, color: AppColors.textHint))));
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.cloud_off_outlined, size: 36, color: AppColors.textHint),
    const SizedBox(height: 12), const Text('Não foi possível carregar as estatísticas.'),
    const SizedBox(height: 6), Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
    TextButton(onPressed: onRetry, child: const Text('Tentar novamente')),
  ])));
}
