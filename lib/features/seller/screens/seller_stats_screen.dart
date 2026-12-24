import '../../../core/l10n/tr.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/providers/order_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/price_tag.dart';

class SellerStatsScreen extends ConsumerStatefulWidget {
  const SellerStatsScreen({super.key});
  @override
  ConsumerState<SellerStatsScreen> createState() => _SellerStatsScreenState();
}

class _SellerStatsScreenState extends ConsumerState<SellerStatsScreen> {
  int _days = 30;

  String _money(dynamic value) {
    final n = (value as num?)?.toDouble() ?? 0;
    return formatMt(n);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final analytics = ref.watch(sellerAnalyticsProvider(_days));
    return Scaffold(
      appBar: AppBar(
        title: const TrText('Estatísticas da loja'),
        actions: [
          IconButton(
            tooltip: tr(context, 'Actualizar'),
            onPressed: () => ref.invalidate(sellerAnalyticsProvider(_days)),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: tr(context, 'Copiar relatório'),
            onPressed: () => analytics.whenData(_copyReport),
            icon: const Icon(Icons.file_download_outlined),
          ),
        ],
      ),
      body: analytics.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(sellerAnalyticsProvider(_days)),
        ),
        data: (data) {
          if (user == null || !user.isSeller)
            return const Center(
              child: TrText(
                'Apenas vendedores podem consultar estas estatísticas.',
              ),
            );
          final daily = (data['daily_sales'] as List? ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          final products = (data['top_products'] as List? ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          final statuses = Map<String, dynamic>.from(
            data['status_breakdown'] as Map? ?? const {},
          );
          final inventory = Map<String, dynamic>.from(
            data['inventory'] as Map? ?? const {},
          );
          final gross = (data['gross_sales'] as num?)?.toDouble() ?? 0;
          final net = (data['seller_net'] as num?)?.toDouble() ?? 0;
          final commission =
              (data['platform_commission'] as num?)?.toDouble() ?? 0;
          final orders = (data['orders_total'] as num?)?.toInt() ?? 0;
          final paid = (data['orders_paid'] as num?)?.toInt() ?? 0;
          final cancelled = (data['orders_cancelled'] as num?)?.toInt() ?? 0;
          final pending = (data['orders_pending'] as num?)?.toInt() ?? 0;
          final units = (data['units_sold'] as num?)?.toInt() ?? 0;
          final average =
              (data['average_order_value'] as num?)?.toDouble() ?? 0;
          final delivery = (data['delivery_fees'] as num?)?.toDouble() ?? 0;
          return RefreshIndicator(
            onRefresh: () async =>
                ref.invalidate(sellerAnalyticsProvider(_days)),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                TrText(
                  'Desempenho da sua loja',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _periodPicker(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _Metric(
                        label: 'Vendas brutas',
                        value: _money(gross),
                        icon: Icons.trending_up,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Metric(
                        label: 'Receita estimada',
                        value: _money(net),
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _Metric(
                        label: 'Encomendas',
                        value: '$orders',
                        icon: Icons.shopping_bag_outlined,
                        note: '$pending pendentes',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Metric(
                        label: 'Ticket médio',
                        value: _money(average),
                        icon: Icons.receipt_long_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _Metric(
                        label: 'Unidades vendidas',
                        value: '$units',
                        icon: Icons.inventory_2_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Metric(
                        label: 'Concluídas / pagas',
                        value: '$paid',
                        icon: Icons.check_circle_outline,
                        note: '$cancelled canceladas',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const _Heading(
                  'Evolução das vendas',
                  'Valores confirmados por dia · MZN',
                ),
                const SizedBox(height: 12),
                _DailyChart(items: daily),
                const SizedBox(height: 22),
                const _Heading(
                  'Estado das encomendas',
                  'Distribuição no período seleccionado',
                ),
                const SizedBox(height: 12),
                _StatusPanel(counts: statuses),
                const SizedBox(height: 22),
                const _Heading(
                  'Produtos mais vendidos',
                  'Até 10 produtos por receita gerada',
                ),
                const SizedBox(height: 12),
                if (products.isEmpty)
                  const _Empty(
                    'Ainda não existem vendas confirmadas neste período.',
                  )
                else
                  ...products.asMap().entries.map(
                    (e) => _ProductRow(rank: e.key + 1, item: e.value),
                  ),
                const SizedBox(height: 22),
                const _Heading(
                  'Produtos mais vistos',
                  'Quantas vezes cada produto foi aberto',
                ),
                const SizedBox(height: 12),
                ref
                    .watch(sellerTopViewedProvider)
                    .when(
                      loading: () => const _Empty('A carregar…'),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (viewed) => viewed.isEmpty
                          ? const _Empty('Ainda sem visitas registadas.')
                          : Column(
                              children: [
                                for (final v in viewed)
                                  ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(
                                      Icons.visibility_outlined,
                                      color: AppColors.primary,
                                    ),
                                    title: Text(
                                      '${v['name']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: TrText(
                                      '${v['views']} visitas · ${v['sold']} vendidos · ${v['stock']} em stock',
                                    ),
                                  ),
                              ],
                            ),
                    ),
                const SizedBox(height: 22),
                const _Heading('Resumo financeiro e stock'),
                const SizedBox(height: 10),
                _Summary(
                  'Valor destinado à plataforma (comissão)',
                  _money(commission),
                ),
                _Summary('Taxas de entrega cobradas', _money(delivery)),
                _Summary(
                  'Produtos activos',
                  '${inventory['active_products'] ?? 0} / ${inventory['total_products'] ?? 0}',
                ),
                _Summary(
                  'Produtos com stock baixo (≤ 5)',
                  '${inventory['low_stock_products'] ?? 0}',
                ),
                _Summary(
                  'Unidades actualmente em stock',
                  '${inventory['stock_units'] ?? 0}',
                ),
                const SizedBox(height: 12),
                TrText(
                  'As vendas brutas correspondem ao subtotal dos produtos em encomendas pagas, enviadas ou entregues. A receita estimada é o valor líquido do vendedor após comissão da plataforma. Taxas de entrega são apresentadas separadamente. Dados consultados directamente no Supabase e limitados à sua conta.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textHint,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _periodPicker() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [7, 30, 90, 365]
          .map(
            (d) => Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _days = d),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _days == d ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: TrText(
                    d == 365 ? '1 ano' : '$d dias',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _days == d
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          )
          .toList(),
    ),
  );

  Future<void> _copyReport(Map<String, dynamic> data) async {
    final lines = <String>[
      'Indicador,Valor',
      'Período (dias),${data['period_days'] ?? _days}',
      'Vendas brutas (MZN),${data['gross_sales'] ?? 0}',
      'Receita líquida vendedor (MZN),${data['seller_net'] ?? 0}',
      'Comissões (MZN),${data['platform_commission'] ?? 0}',
      'Encomendas,${data['orders_total'] ?? 0}',
      'Unidades vendidas,${data['units_sold'] ?? 0}',
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TrText('Resumo copiado para a área de transferência.'),
        ),
      );
  }
}

class _Metric extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final String? note;
  const _Metric({
    required this.label,
    required this.value,
    required this.icon,
    this.note,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(15),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: .035), blurRadius: 8),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 21),
        const SizedBox(height: 9),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: TrText(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 3),
        TrText(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (note != null)
          TrText(
            note!,
            style: TextStyle(fontSize: 10, color: AppColors.textHint),
          ),
      ],
    ),
  );
}

class _Heading extends StatelessWidget {
  final String title;
  final String? subtitle;
  const _Heading(this.title, [this.subtitle]);
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TrText(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      if (subtitle != null)
        TrText(
          subtitle!,
          style: TextStyle(fontSize: 11, color: AppColors.textHint),
        ),
    ],
  );
}

class _DailyChart extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _DailyChart({required this.items});
  @override
  Widget build(BuildContext context) {
    final max = items.fold<double>(0, (m, e) {
      final value = (e['gross_sales'] as num?)?.toDouble() ?? 0.0;
      return value > m ? value : m;
    });
    return Container(
      height: 185,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(15),
      ),
      child: items.isEmpty
          ? const _Empty('Sem vendas neste período.')
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: items.map((e) {
                final amount = (e['gross_sales'] as num?)?.toDouble() ?? 0;
                final date = DateTime.tryParse(e['day']?.toString() ?? '');
                final ratio = max <= 0 ? 0.0 : amount / max;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TrText(
                          amount == 0
                              ? '—'
                              : NumberFormat.compact().format(amount),
                          style: TextStyle(
                            fontSize: 8,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          height: 105 * (ratio == 0 ? .025 : ratio),
                          width: 18,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(
                              alpha: .4 + .6 * ratio,
                            ),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(height: 6),
                        TrText(
                          date == null ? '' : DateFormat('dd/MM').format(date),
                          style: TextStyle(
                            fontSize: 8,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  final Map<String, dynamic> counts;
  const _StatusPanel({required this.counts});
  @override
  Widget build(BuildContext context) {
    const statuses = [
      ('pending_payment', 'A aguardar pagamento', Color(0xFFF59E0B)),
      ('payment_failed', 'Pagamento falhado', Color(0xFFEF4444)),
      ('paid', 'Pago', Color(0xFF3B82F6)),
      ('shipped', 'Enviado', Color(0xFF8B5CF6)),
      ('delivered', 'Entregue', Color(0xFF10B981)),
      ('cancelled', 'Cancelado', Color(0xFFEF4444)),
    ];
    final total = counts.values.fold<int>(0, (s, v) => s + (v as num).toInt());
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: statuses.map((s) {
          final count = (counts[s.$1] as num?)?.toInt() ?? 0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 125,
                  child: TrText(
                    s.$2,
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : count / total,
                      minHeight: 8,
                      color: s.$3,
                      backgroundColor: Colors.black.withValues(alpha: .05),
                    ),
                  ),
                ),
                SizedBox(
                  width: 30,
                  child: TrText(
                    '$count',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  final int rank;
  final Map<String, dynamic> item;
  const _ProductRow({required this.rank, required this.item});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: AppColors.primarySurface,
          child: TrText(
            '$rank',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TrText(
                item['name']?.toString() ?? 'Produto',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TrText(
                '${item['units'] ?? 0} unidade(s)',
                style: TextStyle(fontSize: 10, color: AppColors.textHint),
              ),
            ],
          ),
        ),
        TrText(
          formatMt((item['gross_revenue'] as num?)?.toDouble() ?? 0),
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _Summary extends StatelessWidget {
  final String label, value;
  const _Summary(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: TrText(
            label,
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ),
        TrText(
          value,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Center(
      child: TrText(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, color: AppColors.textHint),
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_outlined, size: 36, color: AppColors.textHint),
          const SizedBox(height: 12),
          const TrText('Não foi possível carregar as estatísticas.'),
          const SizedBox(height: 6),
          TrText(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.textHint),
          ),
          TextButton(
            onPressed: onRetry,
            child: const TrText('Tentar novamente'),
          ),
        ],
      ),
    ),
  );
}
