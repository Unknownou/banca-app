import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/errors/friendly_error.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/widgets/app_snackbar.dart';

/// Share an invite code; a friend's first delivered order earns a 10% coupon.
class ReferralScreen extends ConsumerStatefulWidget {
  const ReferralScreen({super.key});

  @override
  ConsumerState<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends ConsumerState<ReferralScreen> {
  final _codeController = TextEditingController();
  bool _sending = false;
  late Future<int> _invited = _loadInvited();

  Future<int> _loadInvited() async {
    final rows = await ApiClient.client.from('referral').select('invitee_id');
    return (rows as List).length;
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  String get _myCode => ref.read(authProvider).user?.publicId ?? '';

  String get _message =>
      'Junta-te à BANCA! Usa o meu código $_myCode e ganhamos os dois. '
      'Descarrega em https://banca-marketplace.ample.run';

  Future<void> _share() async {
    final ok = await launchUrl(
      Uri.https('wa.me', '/', {'text': _message}),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: _message));
      AppSnackbar.success(context, 'Convite copiado.');
    }
  }

  Future<void> _useCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final err = await ApiClient.client.rpc(
        'set_referrer',
        params: {'p_code': code},
      );
      if (!mounted) return;
      if (err == null) {
        AppSnackbar.success(
          context,
          'Convite registado! Ganha o desconto na primeira compra.',
        );
        _codeController.clear();
      } else {
        AppSnackbar.error(context, err.toString());
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TrText('Convidar amigos')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: AppRadius.xlAll,
            ),
            child: Column(
              children: [
                const Icon(Icons.card_giftcard, color: Colors.white, size: 44),
                const SizedBox(height: AppSpacing.md),
                const TrText(
                  'Partilhe o seu código',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: AppFontSize.title,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                const TrText(
                  'Quando um amigo fizer a primeira compra, recebe um cupão de 10%.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.lg),
                GestureDetector(
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: _myCode));
                    if (mounted)
                      AppSnackbar.success(context, 'Código copiado.');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: AppRadius.lgAll,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _myCode.isEmpty ? '—' : _myCode,
                          style: const TextStyle(
                            fontSize: AppFontSize.headline,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        const Icon(
                          Icons.copy,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                    ),
                    onPressed: _share,
                    icon: const Icon(Icons.share),
                    label: const TrText('Partilhar no WhatsApp'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FutureBuilder<int>(
            future: _invited,
            builder: (context, snap) => Text(
              'Amigos convidados: ${snap.data ?? 0}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const Divider(height: AppSpacing.xxl),
          const TrText(
            'Foi convidado?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.xs),
          TrText(
            'Escreva o código de quem o convidou, antes da sua primeira compra.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: tr(context, 'Código do amigo'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                onPressed: _sending ? null : _useCode,
                child: const TrText('Aplicar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
