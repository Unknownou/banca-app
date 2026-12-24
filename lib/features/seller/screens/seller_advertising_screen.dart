import '../../../core/errors/friendly_error.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/ad.dart';
import '../../../core/models/product.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/di/repositories_module.dart';

final myAdRequestsProvider = FutureProvider.autoDispose<List<AdRequest>>((
  ref,
) async {
  ref.watch(currentUserIdProvider);
  return ref.watch(adsRepositoryProvider).myRequests();
});

final _mySellerProductsProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) async {
  final sellerId = ref.watch(authProvider).user?.id;
  if (sellerId == null) return [];
  return ref.watch(productRepositoryProvider).getBySeller(sellerId);
});

class SellerAdvertisingScreen extends ConsumerWidget {
  const SellerAdvertisingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(myAdRequestsProvider);

    return Scaffold(
      appBar: AppBar(title: const TrText('Marketing e publicidade')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myAdRequestsProvider);
          await ref.read(myAdRequestsProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            _PitchCard(onRequest: () => _openRequestSheet(context, ref)),
            const SizedBox(height: 24),
            TrText(
              'Formatos disponíveis',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ...AdType.values.map((t) => _FormatCard(adType: t)),
            const SizedBox(height: 24),
            TrText(
              'Os meus pedidos',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            requests.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => _InfoBox(
                icon: Icons.error_outline,
                colour: AppColors.error,
                text: e.toString().replaceFirst('Exception: ', ''),
              ),
              data: (list) => list.isEmpty
                  ? _InfoBox(
                      icon: Icons.campaign_outlined,
                      colour: AppColors.textSecondary,
                      text: 'Ainda não fez nenhum pedido. Fale com a nossa equipa comercial para conhecer os planos.',
                    )
                  : Column(
                      children: list
                          .map((r) => _RequestCard(request: r))
                          .toList(),
                    ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Future<void> _openRequestSheet(BuildContext context, WidgetRef ref) async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _RequestSheet(),
    );
    if (sent == true) {
      ref.invalidate(myAdRequestsProvider);
    }
  }
}

class _PitchCard extends StatelessWidget {
  final VoidCallback onRequest;

  const _PitchCard({required this.onRequest});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.campaign, color: Color(0xFFFACC15), size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: TrText(
                  'Promova os seus produtos',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TrText(
            'Aumente a visibilidade dos seus produtos e da sua loja na BANCA e alcance mais clientes.',
            style: GoogleFonts.inter(
              fontSize: 14,
              height: 1.5,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onRequest,
              icon: const Icon(Icons.support_agent, size: 18),
              label: const TrText('Solicitar anúncio patrocinado'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFACC15),
                foregroundColor: AppColors.primaryDark,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 14,
                color: Colors.white.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TrText(
                  'O pedido segue para a nossa equipa pelo suporte. O anúncio só é publicado após aprovação e confirmação do pagamento.',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormatCard extends StatelessWidget {
  final AdType adType;

  const _FormatCard({required this.adType});

  @override
  Widget build(BuildContext context) {
    final icon = switch (adType) {
      AdType.product => Icons.local_offer_outlined,
      AdType.store => Icons.storefront_outlined,
      AdType.banner => Icons.image_outlined,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(
                  adType.label,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                TrText(
                  adType.description,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final AdRequest request;

  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final (colour, bg) = switch (request.status) {
      AdRequestStatus.published || AdRequestStatus.paid => (
        AppColors.success,
        AppColors.success.withValues(alpha: 0.1),
      ),
      AdRequestStatus.rejected || AdRequestStatus.cancelled => (
        AppColors.error,
        AppColors.error.withValues(alpha: 0.1),
      ),
      _ => (AppColors.warning, AppColors.warning.withValues(alpha: 0.12)),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TrText(
                  request.productName ?? request.adType.label,
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: TrText(
                  request.status.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colour,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TrText(
            request.adType.label,
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.textHint),
          ),
          const SizedBox(height: 10),
          TrText(
            request.status.hint,
            style: GoogleFonts.inter(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          if (request.quotedPrice != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.sell_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TrText(
                      '${request.formattedQuote} por ${request.quotedDays} dia(s)'
                      '${request.quoteNote != null && request.quoteNote!.isNotEmpty ? '\n${request.quoteNote}' : ''}',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (request.rejectionReason != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: TrText(
                request.rejectionReason!,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.error,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final Color colour;
  final String text;

  const _InfoBox({
    required this.icon,
    required this.colour,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: colour.withValues(alpha: 0.5)),
          const SizedBox(height: 10),
          TrText(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestSheet extends ConsumerStatefulWidget {
  const _RequestSheet();

  @override
  ConsumerState<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends ConsumerState<_RequestSheet> {
  AdType _adType = AdType.product;
  String? _productId;
  final _goalController = TextEditingController();
  final _notesController = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _goalController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final goal = _goalController.text.trim();
    if (goal.length < 10) {
      setState(
        () => _error =
            'Descreva o objectivo da campanha em pelo menos 10 caracteres',
      );
      return;
    }
    if (_adType == AdType.product && _productId == null) {
      setState(() => _error = 'Escolha o produto que quer destacar');
      return;
    }

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      await ref
          .read(adsRepositoryProvider)
          .requestPromotion(
            adType: _adType,
            productId: _adType == AdType.product ? _productId : null,
            goal: goal,
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      AppSnackbar.success(
        context,
        'Pedido enviado. A nossa equipa comercial entra em contacto pelo suporte.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(_mySellerProductsProvider);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            TrText(
              'Solicitar anúncio patrocinado',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            TrText(
              'O pedido vai para a nossa equipa comercial. Depois informamos o preço, a duração e o posicionamento.',
              style: GoogleFonts.inter(
                fontSize: 13,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            TrText(
              'Tipo de destaque',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...AdType.values.map(
              (t) => RadioListTile<AdType>(
                value: t,
                groupValue: _adType,
                onChanged: _sending
                    ? null
                    : (v) => setState(() => _adType = v!),
                title: TrText(t.label, style: GoogleFonts.inter(fontSize: 14)),
                contentPadding: EdgeInsets.zero,
                dense: true,
              ),
            ),
            if (_adType == AdType.product) ...[
              const SizedBox(height: 10),
              products.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => TrText(
                  'Não foi possível carregar os seus produtos.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.error,
                  ),
                ),
                data: (list) => list.isEmpty
                    ? TrText(
                        'Ainda não tem produtos publicados para destacar.',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : DropdownButtonFormField<String>(
                        initialValue: _productId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          label: TrText('Produto a destacar'),
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        items: list
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: TrText(
                                  p.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _sending
                            ? null
                            : (v) => setState(() => _productId = v),
                      ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _goalController,
              enabled: !_sending,
              maxLines: 3,
              decoration: const InputDecoration(
                label: TrText('Objectivo da campanha'),
                hint: TrText('Ex.: aumentar vendas do produto antes do Natal'),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              enabled: !_sending,
              maxLines: 2,
              decoration: const InputDecoration(
                label: TrText('Notas adicionais (opcional)'),
                alignLabelWithHint: true,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppColors.error,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TrText(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _sending ? null : _send,
                child: _sending
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const TrText('Enviar pedido ao suporte'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
