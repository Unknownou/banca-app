import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/tr.dart';
import '../network/api_client.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import 'app_snackbar.dart';

/// The account's public identifier; tap to copy it for support.
class UserIdTile extends ConsumerWidget {
  const UserIdTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(authProvider).user?.publicId ?? '';
    if (id.isEmpty) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.badge_outlined),
      title: const TrText('ID de utilizador'),
      subtitle: Text(id),
      trailing: const Icon(Icons.copy, size: 18),
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: id));
        if (context.mounted) AppSnackbar.success(context, 'ID copiado.');
      },
    );
  }
}

/// Security PIN, notification choices and privacy, the same for everyone.
class AccountSecurityTiles extends ConsumerStatefulWidget {
  const AccountSecurityTiles({super.key});

  @override
  ConsumerState<AccountSecurityTiles> createState() =>
      _AccountSecurityTilesState();
}

class _AccountSecurityTilesState extends ConsumerState<AccountSecurityTiles> {
  Map<String, dynamic> _prefs = {};
  bool _hasPin = false;

  static const _kinds = {
    'order': 'Alertas de encomendas e pagamentos',
    'chat': 'Alertas de mensagens do suporte',
    'system': 'Outros avisos',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final uid = ApiClient.auth.currentUser?.id;
      if (uid == null) return;
      final row = await ApiClient.client
          .from('profile')
          .select('push_prefs')
          .eq('id', uid)
          .single();
      final has = await ApiClient.client.rpc('has_security_pin');
      if (!mounted) return;
      setState(() {
        _prefs = Map<String, dynamic>.from(row['push_prefs'] as Map? ?? {});
        _hasPin = has == true;
      });
    } catch (_) {
      // without a server (guest or test) the defaults stay
    }
  }

  Future<void> _toggle(String kind, bool on) async {
    setState(() => _prefs[kind] = on);
    try {
      await ApiClient.client.rpc(
        'set_push_preference',
        params: {'p_kind': kind, 'p_on': on},
      );
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(context, 'Sem ligação. Tente novamente.');
      }
      _load();
    }
  }

  Future<void> _pin() async {
    final current = TextEditingController();
    final next = TextEditingController();
    Widget field(TextEditingController c, String label) => TextField(
      controller: c,
      obscureText: true,
      keyboardType: TextInputType.number,
      maxLength: 6,
      decoration: InputDecoration(label: TrText(label)),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const TrText('PIN de segurança'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TrText('O PIN é pedido antes de levantar dinheiro.'),
            if (_hasPin) field(current, 'PIN actual'),
            field(next, 'Novo PIN (4 a 6 dígitos)'),
          ],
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
    final values = (current.text, next.text);
    current.dispose();
    next.dispose();
    if (ok != true) return;
    try {
      await ApiClient.client.rpc(
        'set_security_pin',
        params: {'p_new': values.$2, 'p_current': values.$1},
      );
      if (mounted) AppSnackbar.success(context, 'PIN guardado.');
    } catch (e) {
      final message = RegExp(r'message: (.*?), code:').firstMatch('$e')?[1];
      if (mounted) {
        AppSnackbar.error(context, message ?? 'Sem ligação. Tente novamente.');
      }
    }
    _load();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const UserIdTile(),
      ListTile(
        leading: const Icon(Icons.pin_outlined),
        title: const TrText('PIN de segurança'),
        subtitle: TrText(_hasPin ? 'Activo' : 'Por definir'),
        trailing: const Icon(Icons.chevron_right),
        onTap: _pin,
      ),
      for (final k in _kinds.entries)
        SwitchListTile(
          dense: true,
          activeThumbColor: AppColors.primary,
          title: TrText(k.value),
          value: _prefs[k.key] != false,
          onChanged: (on) => _toggle(k.key, on),
        ),
      ListTile(
        leading: const Icon(Icons.shield_outlined),
        title: const TrText('Política de Privacidade'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/privacy'),
      ),
    ],
  );
}
