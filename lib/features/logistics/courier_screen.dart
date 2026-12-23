import '../../core/widgets/preferences_tiles.dart';

import 'dart:typed_data';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/providers/auth_provider.dart';
import 'courier_jobs.dart';
import 'logistics_api.dart';
import 'proof.dart';

/// Courier area: apply, wait for approval, then take and complete deliveries.
/// Before approval there are no tabs, so leaving happens from here.
List<Widget> _leave(BuildContext context, WidgetRef ref) => [
  IconButton(
    tooltip: tr(context, 'Tema e idioma'),
    icon: const Icon(Icons.tune),
    onPressed: () => showModalBottomSheet<void>(
      context: context,
      builder: (_) => const SafeArea(child: PreferencesTiles()),
    ),
  ),
  IconButton(
    tooltip: tr(context, 'Sair'),
    icon: const Icon(Icons.logout),
    onPressed: () => ref.read(authProvider.notifier).logout(),
  ),
];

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
          title: const TrText('Fazer entregas'),
          actions: _leave(context, ref),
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
        if (status == 'approved') return const CourierJobs();
        return Scaffold(
          appBar: AppBar(
            title: const TrText('Fazer entregas'),
            actions: _leave(context, ref),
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
  @override
  void initState() {
    super.initState();
    // whoever is applying now uses the app as a courier, not as a customer
    final user = ref.read(authProvider).user;
    if (user != null && !user.isCourier) {
      final auth = ref.read(authProvider.notifier);
      logisticsCall('set_courier_account', {'p_on': true}).then((error) {
        if (error == null) auth.restore();
      });
    }
  }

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
        title: const TrText('Fazer entregas'),
        actions: _leave(context, ref),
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
            'outro',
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
          if (widget.reason == null)
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      final error = await logisticsCall('set_courier_account', {
                        'p_on': false,
                      });
                      if (error == null) {
                        await ref.read(authProvider.notifier).restore();
                        if (context.mounted) context.go('/');
                      } else if (context.mounted) {
                        AppSnackbar.error(context, error);
                      }
                    },
              child: const TrText('Voltar a usar a conta como cliente'),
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
