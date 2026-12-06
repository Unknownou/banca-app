import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class SellerOrdersScreen extends StatelessWidget {
  const SellerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pedidos Recebidos'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Novos (3)'),
              Tab(text: 'Preparação'),
              Tab(text: 'Enviados'),
              Tab(text: 'Concluídos'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OrdersList(orders: _mockSellerOrders.where((o) => o['status'] == 'new').toList()),
            _OrdersList(orders: _mockSellerOrders.where((o) => o['status'] == 'preparing').toList()),
            _OrdersList(orders: _mockSellerOrders.where((o) => o['status'] == 'shipped').toList()),
            _OrdersList(orders: _mockSellerOrders.where((o) => o['status'] == 'done').toList()),
          ],
        ),
      ),
    );
  }
}

final _mockSellerOrders = [
  {'id': '1', 'number': 'BANCA12345', 'customer': 'Maria Silva', 'product': 'Ténis Esportivos', 'total': '1.499 MT', 'status': 'new', 'time': 'Há 10 min'},
  {'id': '2', 'number': 'BANCA12346', 'customer': 'Pedro Nunes', 'product': 'Mala Feminina', 'total': '1.999 MT', 'status': 'new', 'time': 'Há 25 min'},
  {'id': '3', 'number': 'BANCA12347', 'customer': 'Ana Costa', 'product': 'Fones Bluetooth', 'total': '2.499 MT', 'status': 'new', 'time': 'Há 1 hora'},
  {'id': '4', 'number': 'BANCA12340', 'customer': 'Carlos Matos', 'product': 'Smartphone Galaxy A15', 'total': '12.999 MT', 'status': 'preparing', 'time': 'Ontem'},
  {'id': '5', 'number': 'BANCA12338', 'customer': 'Luísa Tembe', 'product': 'Conjunto de Panelas', 'total': '4.999 MT', 'status': 'shipped', 'time': '2 dias'},
  {'id': '6', 'number': 'BANCA12330', 'customer': 'João Macamo', 'product': 'Creme Hidratante', 'total': '599 MT', 'status': 'done', 'time': '5 dias'},
];

class _OrdersList extends StatelessWidget {
  final List<Map<String, String>> orders;

  const _OrdersList({required this.orders});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Center(
        child: Text('Nenhum pedido', style: TextStyle(color: AppColors.textHint)),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final order = orders[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '#${order['number']}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  Text(
                    order['time']!,
                    style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(order['customer']!, style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 4),
              Text(
                order['product']!,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    order['total']!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  if (order['status'] == 'new')
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        textStyle: const TextStyle(fontSize: 13),
                      ),
                      child: const Text('Aceitar'),
                    ),
                  if (order['status'] == 'preparing')
                    OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      child: const Text('Marcar Enviado'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
