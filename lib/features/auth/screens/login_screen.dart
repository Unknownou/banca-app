import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/widgets/banca_logo.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/operator_detector.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/company_credits.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  OperatorInfo? _detectedOperator;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_onPhoneChanged);
  }

  @override
  void dispose() {
    _phoneController.removeListener(_onPhoneChanged);
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onPhoneChanged() {
    final phone = _phoneController.text;
    final op = OperatorDetector.isValidMzPhone(phone)
        ? OperatorDetector.detect(phone)
        : null;
    if (op?.operator_ != _detectedOperator?.operator_) {
      setState(() => _detectedOperator = op);
    }
  }

  void _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    if (!OperatorDetector.isValidMzPhone(phone)) {
      AppSnackbar.error(context, 'Número de telefone moçambicano inválido');
      return;
    }

    if (password.isEmpty) {
      AppSnackbar.error(context, 'Digite a sua senha');
      return;
    }

    final ok = await ref
        .read(authProvider.notifier)
        .login(phone: OperatorDetector.normalize(phone), password: password);

    if (!mounted) return;
    if (ok) {
      AppSnackbar.success(context, 'Bem-vindo ao BANCA!');
      context.go('/');
    } else {
      final error = ref.read(authProvider).error;
      AppSnackbar.error(context, error ?? 'Número ou senha incorrectos');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                Center(
                  child: Column(
                    children: [
                      const BancaLogoTile(size: 84, animate: true),
                      const SizedBox(height: 20),
                      TrText(
                        'Bem-vindo ao BANCA',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TrText(
                        'Entre com o seu número e senha',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: InputDecoration(
                    hint: TrText('Número de telefone (84/85/82/83/86/87)'),
                    prefixIcon: const Icon(Icons.phone_outlined),
                    prefixText: '+258 ',
                    suffixIcon:
                        _detectedOperator != null &&
                            _detectedOperator!.operator_ !=
                                MobileOperator.unknown
                        ? Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Chip(
                              label: TrText(
                                _detectedOperator!.shortName,
                                style: const TextStyle(fontSize: 11),
                              ),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                        : null,
                  ),
                  onFieldSubmitted: (_) {},
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Digite a sua senha' : null,
                  decoration: InputDecoration(
                    hint: TrText('Senha'),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  onFieldSubmitted: (_) => _handleLogin(),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: authState.isLoading ? null : _handleLogin,
                    child: authState.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const TrText('Entrar'),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TrText(
                        'ou',
                        style: TextStyle(
                          color: AppColors.textHint,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => context.push('/register'),
                    child: const TrText('Criar conta de comprador'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/register-seller'),
                    icon: const Icon(Icons.storefront_outlined),
                    label: const TrText('Abrir minha banca'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/register?as=courier'),
                    icon: const Icon(Icons.delivery_dining_outlined),
                    label: const TrText('Quero ser estafeta'),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () {
                      ref.read(authProvider.notifier).enterGuestMode();
                      context.go('/');
                    },
                    icon: const Icon(Icons.visibility_outlined),
                    label: const TrText('Explorar como visitante'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textHint,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const CompanyCredits(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
