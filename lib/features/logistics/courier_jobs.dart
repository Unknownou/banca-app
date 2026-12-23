import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/tr.dart';
import '../../core/location/current_location.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_snackbar.dart';
import 'code_entry.dart';
import 'logistics_api.dart';
import 'proof.dart';

/// Home of an approved courier: availability, offers and jobs in hand.
class CourierJobs extends ConsumerStatefulWidget {
  const CourierJobs({super.key});

  @override
  ConsumerState<CourierJobs> createState() => _CourierJobsState();
}

class _CourierJobsState extends ConsumerState<CourierJobs> {
  Timer? _timer;
  bool _hasActive = false;
  bool _locationRefused = false;

  @override
  void initState() {
    super.initState();
    // another courier taking a job sends no event to the rest
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      ref.invalidate(courierJobsProvider);
      _shareLocation();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Only while carrying a job, and only with the app open.
  Future<void> _shareLocation() async {
    if (!_hasActive) return;
    try {
      final at = await currentLocation();
      await logisticsCall('share_location', {'p_lat': at.lat, 'p_lng': at.lng});
      if (mounted && _locationRefused) {
        setState(() => _locationRefused = false);
      }
    } catch (_) {
      if (mounted && !_locationRefused) {
        setState(() => _locationRefused = true);
      }
    }
  }

  Future<void> _run(String fn, Map<String, dynamic> params, String done) async {
    final error = await logisticsCall(fn, params);
    ref.invalidate(courierJobsProvider);
    ref.invalidate(courierDashboardProvider);
    if (!mounted) return;
    if (error == null) {
      AppSnackbar.success(context, done);
    } else {
      AppSnackbar.error(context, error);
    }
  }

  Future<void> _setOnline(bool on) async {
    final error = await logisticsCall('set_courier_online', {'p_on': on});
    ref.invalidate(myCourierProvider);
    ref.invalidate(courierJobsProvider);
    if (error != null && mounted) AppSnackbar.error(context, error);
  }

  Future<void> _accept(String job) async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const TrText('Entrego dentro de'),
        children: [
          for (final (label, value) in const [
            ('1 hora', 60),
            ('3 horas', 180),
            ('Hoje (8 horas)', 480),
            ('Amanhã', 1440),
            ('3 dias', 4320),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, value),
              child: TrText(label),
            ),
        ],
      ),
    );
    if (minutes == null) return;
    await _run('accept_job', {
      'p_job': job,
      'p_eta_minutes': minutes,
    }, 'A entrega é sua.');
    _hasActive = true;
    _shareLocation();
  }

  Future<void> _giveUp(String job) async {
    final reason = await askText(context, 'Motivo da desistência');
    if (reason == null) return;
    await _run('release_job', {
      'p_job': job,
      'p_reason': reason,
    }, 'Entrega devolvida à fila.');
  }

  void _openMap(String destination) => launchUrl(
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destination,
    }),
    mode: LaunchMode.externalApplication,
  );

  Widget _summary(Map<String, dynamic> j) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TrText(
        'Ganha ${(j['pay'] as num).toStringAsFixed(2)} MT · ${j['total_kg']} kg · ${j['items']} artigo(s)',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      Text('${j['store_name'] ?? ''} · ${j['store_address'] ?? ''}'),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final jobs = ref.watch(courierJobsProvider);
    final online = ref.watch(myCourierProvider).value?['online'] == true;
    final open = (jobs.value?['open'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    final active = (jobs.value?['mine'] as List? ?? [])
        .cast<Map<String, dynamic>>()
        .where((j) => !const ['delivered', 'cancelled'].contains(j['status']))
        .toList();
    _hasActive = active.isNotEmpty;
    final state = !online
        ? 'Offline'
        : active.isEmpty
        ? 'Disponível'
        : active.any((j) => j['status'] != 'accepted')
        ? 'A caminho da entrega'
        : 'A caminho da recolha';
    return Scaffold(
      appBar: AppBar(title: const TrText('Entregas')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(courierJobsProvider),
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              child: SwitchListTile(
                value: online,
                onChanged: _setOnline,
                title: TrText(
                  online ? 'Online' : 'Offline',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: TrText(
                  online ? state : 'Fique online para receber pedidos.',
                ),
              ),
            ),
            if (_locationRefused)
              const Padding(
                padding: EdgeInsets.all(8),
                child: TrText(
                  'Ligue a localização para o cliente acompanhar a entrega.',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            if (jobs.hasError && !jobs.hasValue)
              const TrText('Sem ligação. Tente novamente.'),
            if (active.isNotEmpty) const CourierHeading('Em curso'),
            for (final j in active) _active(j),
            const CourierHeading('Pedidos disponíveis'),
            if (open.isEmpty)
              TrText(
                online
                    ? 'Sem entregas disponíveis de momento.'
                    : 'Está offline: não recebe pedidos.',
              ),
            for (final j in open)
              CourierCard([
                _summary(j),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _accept(j['id'] as String),
                        child: const TrText('Aceitar'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => _run('decline_job', {
                        'p_job': j['id'],
                      }, 'Pedido recusado.'),
                      child: const TrText('Rejeitar'),
                    ),
                  ],
                ),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _active(Map<String, dynamic> j) {
    final id = j['id'] as String;
    final status = j['status'] as String;
    final toStore = status == 'accepted';
    final destination = toStore
        ? (j['store_lat'] != null
              ? '${j['store_lat']},${j['store_lng']}'
              : '${j['store_address'] ?? j['store_name']}')
        : '${j['address']}';
    return CourierCard([
      TrText(
        deliveryStatusLabels[status] ?? status,
        style: const TextStyle(color: AppColors.primary),
      ),
      _summary(j),
      if (j['buyer_name'] != null) ...[
        TrText('Telefone da loja: ${j['store_phone'] ?? '-'}'),
        TrText('Cliente: ${j['buyer_name']} · ${j['buyer_phone']}'),
        TrText('Morada: ${j['address']}'),
      ],
      OutlinedButton.icon(
        onPressed: () => _openMap(destination),
        icon: const Icon(Icons.navigation_outlined),
        label: TrText(
          toStore ? 'Navegar até à loja' : 'Navegar até ao cliente',
        ),
      ),
      const SizedBox(height: 8),
      if (toStore) ...[
        CodeEntry(
          key: ValueKey('pick-$id'),
          label: 'Código do vendedor',
          button: 'Recebi a encomenda',
          onSubmit: (code) => _run('courier_pickup', {
            'p_job': id,
            'p_code': code,
          }, 'Recolha confirmada.'),
        ),
        TextButton(
          onPressed: () => _giveUp(id),
          child: const TrText('Desistir'),
        ),
      ] else ...[
        OutlinedButton(
          onPressed: () => _run('courier_update', {
            'p_job': id,
            'p_note': 'Estou a caminho',
          }, 'Cliente avisado.'),
          child: const TrText('Avisar que estou a caminho'),
        ),
        CodeEntry(
          key: ValueKey('done-$id'),
          label: 'Código do cliente',
          button: 'Concluir entrega',
          onSubmit: (code) => _run('complete_delivery', {
            'p_job': id,
            'p_code': code,
          }, 'Entrega concluída. O pagamento está na sua carteira.'),
        ),
        TextButton(
          onPressed: () => claimWithoutCode(
            context,
            j['purchase_id'] as String,
            () => ref.invalidate(courierJobsProvider),
          ),
          child: const TrText('O cliente não deu o código'),
        ),
      ],
      TextButton(
        onPressed: () => context.pushSupport('Problema com uma entrega'),
        child: const TrText('Reportar problema'),
      ),
    ]);
  }
}
