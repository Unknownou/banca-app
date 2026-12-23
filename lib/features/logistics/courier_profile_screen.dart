import 'courier_extras.dart';
import '../../core/widgets/notification_bell.dart';
import '../../core/widgets/account_tools.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/preferences_tiles.dart';
import '../../data/di/repositories_module.dart';
import 'logistics_api.dart';
import 'proof.dart';

/// The courier's own data, vehicle, documents, settings and support.
class CourierProfileScreen extends ConsumerWidget {
  const CourierProfileScreen({super.key});

  static const _states = {
    'pending': 'Pendente',
    'approved': 'Verificado',
    'suspended': 'Suspenso',
    'rejected': 'Rejeitado',
  };

  static const _documents = {
    'bi': ('id_photo', 'Bilhete de Identidade'),
    'selfie': ('selfie', 'Fotografia pessoal (rosto)'),
    'license': ('license_photo', 'Carta de condução'),
    'vehicle': ('vehicle_photo', 'Fotografia do veículo'),
    'rider': ('rider_vehicle_photo', 'Veículo com o entregador'),
    'company': ('company_photo', 'Fotografia da empresa'),
    'booklet': ('booklet_photo', 'Livrete do veículo'),
    'insurance': ('insurance_photo', 'Seguro do veículo'),
  };

  Future<void> _call(
    BuildContext context,
    WidgetRef ref,
    String fn,
    Map<String, dynamic> params,
    String done,
  ) async {
    final error = await logisticsCall(fn, params);
    ref.invalidate(myCourierProvider);
    if (!context.mounted) return;
    error == null
        ? AppSnackbar.success(context, done)
        : AppSnackbar.error(context, error);
  }

  Future<void> _photo(BuildContext context, WidgetRef ref) async {
    final user = ref.read(authProvider).user;
    final file = await pickPhoto(context);
    if (file == null || user == null) return;
    try {
      final url = await ref
          .read(authRepositoryProvider)
          .uploadAvatar(await file.readAsBytes());
      await ref
          .read(authProvider.notifier)
          .updateProfile(user.copyWith(avatarUrl: url));
    } catch (_) {
      if (context.mounted) {
        AppSnackbar.error(context, 'Não foi possível enviar a fotografia.');
      }
    }
  }

  /// A dialog with a few fields; null when cancelled.
  Future<List<String>?> _form(
    BuildContext context,
    String title,
    List<(String, String)> fields,
  ) async {
    final controllers = [
      for (final f in fields) TextEditingController(text: f.$2),
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: TrText(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < fields.length; i++)
                TextField(
                  controller: controllers[i],
                  obscureText: fields[i].$1.contains('senha'),
                  decoration: InputDecoration(label: TrText(fields[i].$1)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const TrText('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const TrText('Guardar'),
          ),
        ],
      ),
    );
    final values = [for (final c in controllers) c.text.trim()];
    for (final c in controllers) {
      c.dispose();
    }
    return ok == true ? values : null;
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> c,
  ) async {
    final v = await _form(context, 'Editar dados', [
      ('Nome completo', '${c['display_name'] ?? ''}'),
      ('Email (opcional)', '${c['email'] ?? ''}'),
      ('Marca e modelo', '${c['vehicle_model'] ?? ''}'),
      ('Cor do veículo', '${c['vehicle_color'] ?? ''}'),
      ('Número de chassi', '${c['chassis'] ?? ''}'),
    ]);
    if (v == null || !context.mounted) return;
    await _call(context, ref, 'update_courier_profile', {
      'p_name': v[0],
      'p_email': v[1],
      'p_model': v[2],
      'p_color': v[3],
      'p_chassis': v[4],
    }, 'Dados guardados.');
  }

  Future<void> _changeVehicle(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> c,
  ) async {
    final kind = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const TrText('Novo veículo'),
        children: [
          for (final v in const [
            'bicicleta',
            'mota',
            'carro',
            'carrinha',
            'camiao',
            'outro',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, v),
              child: TrText(v),
            ),
        ],
      ),
    );
    if (kind == null || !context.mounted) return;
    final v = await _form(context, 'Dados do veículo', [
      ('Matrícula', ''),
      ('Marca e modelo', ''),
      ('Cor do veículo', ''),
    ]);
    if (v == null || !context.mounted) return;
    final file = await pickPhoto(context);
    if (file == null || !context.mounted) return;
    final path = await uploadCourierDocument(
      'veiculo',
      await file.readAsBytes(),
    );
    if (!context.mounted) return;
    await _call(context, ref, 'request_vehicle_change', {
      'p_vehicle': kind,
      'p_plate': v[0],
      'p_model': v[1],
      'p_color': v[2],
      'p_photo': path,
    }, 'Pedido enviado. A administração vai rever.');
  }

  Future<void> _resend(BuildContext context, WidgetRef ref, String doc) async {
    final file = await pickPhoto(context);
    if (file == null) return;
    final path = await uploadCourierDocument(doc, await file.readAsBytes());
    if (!context.mounted) return;
    await _call(context, ref, 'resend_courier_document', {
      'p_doc': doc,
      'p_path': path,
    }, 'Documento enviado.');
  }

  Future<void> _paper(BuildContext context, WidgetRef ref, String doc) async {
    final file = await pickPhoto(context);
    if (file == null) return;
    final path = await uploadCourierDocument(doc, await file.readAsBytes());
    if (!context.mounted) return;
    await _call(context, ref, 'send_vehicle_paper', {
      'p_doc': doc,
      'p_path': path,
    }, 'Documento enviado.');
  }

  Future<void> _password(BuildContext context) async {
    final v = await _form(context, 'Alterar palavra-passe', [
      ('Nova senha', ''),
      ('Confirmar senha', ''),
    ]);
    if (v == null || !context.mounted) return;
    if (v[0].length < 6 || v[0] != v[1]) {
      AppSnackbar.error(
        context,
        'As senhas têm de ser iguais e ter pelo menos 6 caracteres.',
      );
      return;
    }
    try {
      await ApiClient.auth.updateUser(UserAttributes(password: v[0]));
      if (context.mounted) AppSnackbar.success(context, 'Senha alterada.');
    } catch (_) {
      if (context.mounted) {
        AppSnackbar.error(context, 'Não foi possível alterar a senha.');
      }
    }
  }

  Widget _tile(
    IconData icon,
    String title, {
    String? value,
    VoidCallback? onTap,
  }) => ListTile(
    dense: true,
    leading: Icon(icon),
    title: TrText(title),
    subtitle: value == null ? null : TrText(value),
    trailing: onTap == null ? null : const Icon(Icons.chevron_right),
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(myCourierProvider).value;
    final user = ref.watch(authProvider).user;
    final d = ref.watch(courierDashboardProvider).value ?? const {};
    if (c == null || user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final review = (c['doc_review'] as Map?) ?? const {};
    final expiry = {'bi': c['id_expires'], 'license': c['license_expires']};
    return Scaffold(
      appBar: AppBar(
        title: const TrText('Meu perfil'),
        actions: const [NotificationBell()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Center(
            child: GestureDetector(
              onTap: () => _photo(context, ref),
              child: CircleAvatar(
                radius: 46,
                backgroundColor: AppColors.primarySurface,
                backgroundImage: user.avatarUrl == null
                    ? null
                    : NetworkImage(user.avatarUrl!),
                child: user.avatarUrl == null
                    ? const Icon(Icons.add_a_photo_outlined, size: 32)
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${c['display_name']}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          TrText(
            '${d['rating'] ?? '—'} ★ · ${d['completed'] ?? 0} entregas',
            textAlign: TextAlign.center,
          ),
          const CourierHeading('Dados pessoais'),
          CourierCard([
            _tile(Icons.badge_outlined, 'Código de estafeta', value: c['code']),
            _tile(
              Icons.verified_user_outlined,
              'Estado da conta',
              value: _states[c['status']],
            ),
            _tile(
              Icons.lock_outline,
              'Telefone de registo (não pode ser alterado)',
              value: '+258 ${user.phone}',
            ),
            _tile(
              Icons.email_outlined,
              'Email (opcional)',
              value: c['email'] ?? '—',
            ),
            _tile(
              Icons.event_outlined,
              'Na plataforma desde',
              value: formatWhen(c['created_at'] as String?),
            ),
            _tile(
              Icons.edit_outlined,
              'Editar dados',
              onTap: () => _edit(context, ref, c),
            ),
          ]),
          const CourierHeading('Meu veículo'),
          CourierCard([
            _tile(Icons.two_wheeler, 'Transporte', value: c['vehicle']),
            _tile(
              Icons.directions_car_outlined,
              'Marca e modelo',
              value: c['vehicle_model'] ?? '—',
            ),
            _tile(Icons.pin_outlined, 'Matrícula', value: c['plate'] ?? '—'),
            _tile(
              Icons.palette_outlined,
              'Cor do veículo',
              value: c['vehicle_color'] ?? '—',
            ),
            _tile(
              Icons.numbers,
              'Número de chassi',
              value: c['chassis'] ?? '—',
            ),
            _tile(
              Icons.swap_horiz,
              'Pedir alteração do veículo',
              onTap: () => _changeVehicle(context, ref, c),
            ),
          ]),
          const CourierHeading('Documentos'),
          CourierCard([
            for (final e in _documents.entries)
              if (c[e.value.$1] != null)
                _tile(
                  review[e.key] == 'requested'
                      ? Icons.error_outline
                      : review[e.key] == 'sent'
                      ? Icons.hourglass_top
                      : Icons.check_circle_outline,
                  e.value.$2,
                  value: review[e.key] == 'requested'
                      ? 'Pedido de novo: toque para enviar'
                      : review[e.key] == 'sent'
                      ? 'Em análise'
                      : expiry[e.key] != null
                      ? 'Válido até ${expiry[e.key]}'
                      : 'Aprovado',
                  onTap: review[e.key] == 'requested'
                      ? () => _resend(context, ref, e.key)
                      : null,
                ),
          ]),
          const CourierHeading('Documentos do veículo'),
          CourierCard([
            for (final (doc, column, label) in const [
              ('booklet', 'booklet_photo', 'Livrete do veículo'),
              ('insurance', 'insurance_photo', 'Seguro do veículo'),
            ])
              _tile(
                Icons.upload_file_outlined,
                label,
                value: c[column] == null
                    ? 'Toque para enviar'
                    : review[doc] == 'sent'
                    ? 'Em análise'
                    : 'Enviado',
                onTap: () => _paper(context, ref, doc),
              ),
          ]),
          const CourierHeading('Definições'),
          CourierCard([
            const PreferencesTiles(),
            const AccountSecurityTiles(),
            _tile(
              Icons.notifications_outlined,
              'Notificações',
              onTap: () => context.push('/notifications'),
            ),
            _tile(
              Icons.password,
              'Alterar palavra-passe',
              onTap: () => _password(context),
            ),
          ]),
          const CourierHeading('Segurança e suporte'),
          const EmergencyButton(),
          CourierCard([
            _tile(
              Icons.support_agent,
              'Falar com o suporte',
              onTap: () => context.push('/support'),
            ),
            for (final (icon, label) in const [
              (Icons.person_off_outlined, 'Reportar cliente'),
              (Icons.store_outlined, 'Reportar estabelecimento'),
              (Icons.car_crash_outlined, 'Reportar acidente ou incidente'),
              (Icons.no_accounts_outlined, 'Pedir encerramento da conta'),
            ])
              _tile(icon, label, onTap: () => context.pushSupport(label)),
            _tile(
              Icons.history,
              'Histórico de reclamações',
              onTap: () => context.push('/support'),
            ),
            _tile(
              Icons.description_outlined,
              'Termos e Condições',
              onTap: () => context.push('/terms'),
            ),
          ]),
          OutlinedButton.icon(
            onPressed: () => ref.read(authProvider.notifier).logout(),
            icon: const Icon(Icons.logout, color: AppColors.error),
            label: const TrText(
              'Sair',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
