import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/product_provider.dart';
import '../../../core/providers/store_provider.dart';
import '../../../core/theme/app_colors.dart';

class SellerSettingsScreen extends ConsumerStatefulWidget {
  const SellerSettingsScreen({super.key});

  @override
  ConsumerState<SellerSettingsScreen> createState() =>
      _SellerSettingsScreenState();
}

class _SellerSettingsScreenState extends ConsumerState<SellerSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storeName = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _verified = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadStore();
  }

  @override
  void dispose() {
    _storeName.dispose();
    super.dispose();
  }

  Future<void> _loadStore() async {
    final userId = ref.read(authProvider).user?.id;
    if (userId == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = 'Inicie sessão para consultar a sua loja.';
        });
      }
      return;
    }

    try {
      final row = await ApiClient.client
          .from('seller_profile')
          .select('store_name, verified')
          .eq('profile_id', userId)
          .maybeSingle();

      if (!mounted) return;
      if (row == null) {
        setState(() {
          _loading = false;
          _loadError = 'Não foi encontrado um registo para a sua loja.';
        });
        return;
      }

      setState(() {
        _storeName.text = row['store_name'] as String? ?? '';
        _verified = row['verified'] as bool? ?? false;
        _loading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = ref.read(authProvider).user?.id;
    if (userId == null) return;

    setState(() => _saving = true);
    try {
      final updated = await ApiClient.client
          .from('seller_profile')
          .update({'store_name': _storeName.text.trim()})
          .eq('profile_id', userId)
          .select('profile_id')
          .maybeSingle();

      if (updated == null) {
        throw StateError('A loja não foi actualizada. Verifique as permissões.');
      }

      ref.invalidate(storesProvider);
      ref.invalidate(mySellerProductsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TrText('Nome da loja actualizado com sucesso.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TrText('Definições da Loja')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.store_outlined, size: 40,
                        color: AppColors.textHint),
                    const SizedBox(height: 12),
                    Text(_loadError!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _loading = true;
                          _loadError = null;
                        });
                        _loadStore();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const TrText('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _verified ? Icons.verified : Icons.pending_outlined,
                          color: _verified
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TrText(
                                _verified ? 'Loja verificada' : 'Verificação pendente',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const TrText(
                                'O estado de verificação é gerido pela equipa BANCA.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const TrText(
                    'Informações da loja',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _storeName,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      label: TrText('Nome da loja'),
                      prefixIcon: Icon(Icons.storefront_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final name = value?.trim() ?? '';
                      if (name.length < 2) {
                        return 'Introduza um nome com pelo menos 2 caracteres.';
                      }
                      if (name.length > 80) {
                        return 'O nome não pode exceder 80 caracteres.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Nesta versão, apenas o nome da loja está disponível para edição. '
                    'Os restantes dados serão activados quando os respectivos campos '
                    'estiverem ligados à base de dados.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const TrText('Guardar alterações'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
