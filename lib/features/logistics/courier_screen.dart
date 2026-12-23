import '../../core/widgets/preferences_tiles.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_snackbar.dart';
import 'code_entry.dart';
import 'logistics_api.dart';
import 'proof.dart';

/// Courier area: apply, wait for approval, then take and complete deliveries.
/// A way out when the screen was reached straight from sign-up.
Widget? _home(BuildContext context) => context.canPop()
    ? null
    : IconButton(
        tooltip: tr(context, 'Início'),
        icon: const Icon(Icons.home_outlined),
        onPressed: () => context.go('/'),
      );

/// Theme and language for couriers.
Widget _preferences(BuildContext context) => IconButton(
  tooltip: tr(context, 'Tema e idioma'),
  icon: const Icon(Icons.tune),
  onPressed: () => showModalBottomSheet<void>(
    context: context,
    builder: (_) => const SafeArea(child: PreferencesTiles()),
  ),
);

class CourierScreen extends ConsumerWidget {
  const CourierScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myCourierProvider);
    return me.when(
      skipLoadingOnReload: true,
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(
          leading: _home(context),
          title: const TrText('Fazer entregas'),
          actions: [_preferences(context)],
        ),
        body: Center(
          child: TextButton(
            onPressed: () => ref.invalidate(myCourierProvider),
            child: const TrText('Sem ligação. Tentar novamente'),
          ),
        ),
      ),
      data: (courier) {
        final status = courier?['status'] as String?;
        if (status == null || status == 'rejected') {
          return _ApplyForm(reason: courier?['rejection_reason'] as String?);
        }
        if (status == 'approved') return const _Jobs();
        return Scaffold(
          appBar: AppBar(
            leading: _home(context),
            title: const TrText('Fazer entregas'),
            actions: [_preferences(context)],
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.hourglass_top,
                    size: 56,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 16),
                  TrText(
                    status == 'pending'
                        ? 'O seu pedido está em análise. Avisamos quando for aprovado.'
                        : 'A sua conta de estafeta está suspensa. ${courier?['rejection_reason'] ?? ''}',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(myCourierProvider),
                    child: const TrText('Verificar estado'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ApplyForm extends ConsumerStatefulWidget {
  final String? reason;

  const _ApplyForm({this.reason});

  @override
  ConsumerState<_ApplyForm> createState() => _ApplyFormState();
}

class _ApplyFormState extends ConsumerState<_ApplyForm> {
  final _name = TextEditingController();
  final _kg = TextEditingController();
  final _items = TextEditingController();
  final _license = TextEditingController();
  final _plate = TextEditingController();
  String _kind = 'estafeta';
  String _vehicle = 'mota';
  String _province = 'Maputo';
  final Map<String, Uint8List> _photos = {};
  bool _busy = false;
  bool _acceptedTerms = false;

  static const _provinces = [
    'Maputo',
    'Maputo Cidade',
    'Gaza',
    'Inhambane',
    'Sofala',
    'Manica',
    'Tete',
    'Zambézia',
    'Nampula',
    'Cabo Delgado',
    'Niassa',
  ];
  bool get _motor => _vehicle != 'bicicleta';

  Map<String, String> get _documents => {
    'bi': 'Bilhete de Identidade',
    'selfie': 'Fotografia pessoal (rosto)',
    'vehicle': 'Fotografia do veículo',
    'rider': 'Veículo com o entregador',
    if (_motor) 'license': 'Carta de condução',
    if (_kind == 'empresa') 'company': 'Fotografia da empresa',
  };

  @override
  void dispose() {
    _name.dispose();
    _kg.dispose();
    _items.dispose();
    _license.dispose();
    _plate.dispose();
    super.dispose();
  }

  Future<void> _pick(String key) async {
    final file = await pickPhoto(context);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) setState(() => _photos[key] = bytes);
  }

  Future<void> _send() async {
    final kg = double.tryParse(_kg.text.replaceAll(',', '.'));
    final items = int.tryParse(_items.text);
    if (_name.text.trim().length < 3 ||
        kg == null ||
        kg <= 0 ||
        items == null ||
        items <= 0 ||
        (_motor &&
            (_license.text.trim().length < 4 ||
                _plate.text.trim().length < 5)) ||
        !_documents.keys.every(_photos.containsKey)) {
      AppSnackbar.error(context, 'Preencha tudo e junte todas as fotografias.');
      return;
    }
    if (!_acceptedTerms) {
      AppSnackbar.error(context, 'Deve aceitar os Termos e Condições');
      return;
    }
    setState(() => _busy = true);
    String? error;
    try {
      final paths = <String, String>{};
      for (final key in _documents.keys) {
        paths[key] = await uploadCourierDocument(key, _photos[key]!);
      }
      error = await logisticsCall('apply_courier', {
        'p_kind': _kind,
        'p_name': _name.text,
        'p_vehicle': _vehicle,
        'p_max_kg': kg,
        'p_max_items': items,
        'p_province': _province,
        'p_license': _license.text,
        'p_plate': _plate.text,
        'p_docs': {...paths, 'terms': 'yes'},
      });
    } catch (_) {
      error = 'Não foi possível enviar as fotografias.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) {
      ref.invalidate(myCourierProvider);
    } else {
      AppSnackbar.error(context, error);
    }
  }

  Widget _choice(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: value,
    decoration: InputDecoration(label: TrText(label)),
    items: [
      for (final o in options) DropdownMenuItem(value: o, child: TrText(o)),
    ],
    onChanged: (v) => setState(() => onChanged(v!)),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _home(context),
        title: const TrText('Fazer entregas'),
        actions: [_preferences(context)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (widget.reason != null)
            TrText(
              'Pedido recusado: ${widget.reason}',
              style: const TextStyle(color: AppColors.error),
            ),
          const TrText(
            'Entregue encomendas da BANCA como estafeta ou empresa. A equipa verifica os documentos antes de aprovar.',
          ),
          const SizedBox(height: 12),
          _choice('Tipo', _kind, const [
            'estafeta',
            'empresa',
          ], (v) => _kind = v),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(label: TrText('Nome ou empresa')),
          ),
          const SizedBox(height: 12),
          _choice('Veículo', _vehicle, const [
            'bicicleta',
            'mota',
            'carro',
            'carrinha',
            'camiao',
          ], (v) => _vehicle = v),
          const SizedBox(height: 12),
          if (_motor) ...[
            TextField(
              controller: _license,
              decoration: const InputDecoration(
                label: TrText('Número da carta de condução'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _plate,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(label: TrText('Matrícula')),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _kg,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              label: TrText('Peso máximo por entrega (kg)'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _items,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              label: TrText('Máximo de artigos por entrega'),
            ),
          ),
          const SizedBox(height: 12),
          _choice('Província', _province, _provinces, (v) => _province = v),
          const SizedBox(height: 12),
          for (final d in _documents.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _photos.containsKey(d.key)
                  ? const Icon(Icons.check_circle, color: AppColors.success)
                  : const Icon(Icons.upload_outlined),
              title: TrText(d.value),
              onTap: _busy ? null : () => _pick(d.key),
            ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _acceptedTerms,
            onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
            title: const TrText('Li e aceito os Termos e Condições'),
          ),
          TextButton(
            onPressed: () => context.push('/terms'),
            child: const TrText('Ver os Termos e Condições'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _busy ? null : _send,
            child: TrText(_busy ? 'A enviar...' : 'Enviar pedido'),
          ),
        ],
      ),
    );
  }
}

class _Jobs extends ConsumerStatefulWidget {
  const _Jobs();

  @override
  ConsumerState<_Jobs> createState() => _JobsState();
}

class _JobsState extends ConsumerState<_Jobs> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // another courier taking a job sends no event to the rest
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => ref.invalidate(courierJobsProvider),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _run(String fn, Map<String, dynamic> params, String done) async {
    final error = await logisticsCall(fn, params);
    ref.invalidate(courierJobsProvider);
    if (!mounted) return;
    if (error == null) {
      AppSnackbar.success(context, done);
    } else {
      AppSnackbar.error(context, error);
    }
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
  }

  Widget _card(List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget _summary(Map<String, dynamic> j) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TrText(
        'Ganha ${(j['pay'] as num).toStringAsFixed(2)} MT · ${j['total_kg']} kg · ${j['items']} artigo(s)',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      TrText('${j['store_name'] ?? ''} · ${j['store_address'] ?? ''}'),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final jobs = ref.watch(courierJobsProvider);
    final open = (jobs.value?['open'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    final mine = (jobs.value?['mine'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: _home(context),
          title: const TrText('Entregas'),
          actions: [
            _preferences(context),
            IconButton(
              tooltip: tr(context, 'Ajuda e reclamações'),
              icon: const Icon(Icons.support_agent),
              onPressed: () => context.push('/support'),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(child: TrText('Disponíveis (${open.length})')),
              Tab(child: TrText('As minhas')),
            ],
          ),
        ),
        body: jobs.hasError && !jobs.hasValue
            ? const Center(child: TrText('Sem ligação. Tente novamente.'))
            : TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (open.isEmpty)
                        const TrText('Sem entregas disponíveis de momento.'),
                      for (final j in open)
                        _card([
                          _summary(j),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () => _accept(j['id'] as String),
                            child: const TrText('Aceitar entrega'),
                          ),
                        ]),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (mine.isEmpty)
                        const TrText('Ainda não aceitou nenhuma entrega.'),
                      for (final j in mine) _mine(j),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _mine(Map<String, dynamic> j) {
    final id = j['id'] as String;
    final status = j['status'] as String;
    return _card([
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
      const SizedBox(height: 8),
      if (status == 'accepted') ...[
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
          onPressed: () =>
              _run('release_job', {'p_job': id}, 'Entrega devolvida à fila.'),
          child: const TrText('Desistir'),
        ),
      ],
      if (status == 'picked_up' || status == 'in_transit') ...[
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
    ]);
  }
}
