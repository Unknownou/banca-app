import '../../../core/errors/friendly_error.dart';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/banca_button.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  int _step = 0; // 0 = phone, 1 = otp + new password
  bool _loading = false;
  String? _error;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 9) {
      setState(() => _error = 'Número de telefone inválido');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await ApiClient.client.functions.invoke(
        'send-otp',
        body: {'phone': phone, 'purpose': 'reset'},
      );

      if (response.status != 200) {
        final data = response.data as Map<String, dynamic>?;
        throw Exception(data?['error'] ?? 'Falha ao enviar OTP');
      }

      setState(() => _step = 1);
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final code = _otpController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (code.length < 4) {
      setState(() => _error = 'Introduza o código OTP');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'A senha deve ter pelo menos 6 caracteres');
      return;
    }
    if (password != confirm) {
      setState(() => _error = 'As senhas não coincidem');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await ApiClient.client.functions.invoke(
        'reset-password',
        body: {
          'phone': _phoneController.text.trim(),
          'code': code,
          'new_password': password,
        },
      );

      if (response.status != 200) {
        final data = response.data as Map<String, dynamic>?;
        throw Exception(data?['error'] ?? 'Falha ao redefinir senha');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TrText('Senha redefinida com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
      context.go('/login');
    } catch (e) {
      setState(() => _error = friendlyError(e));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TrText(_step == 0 ? 'Recuperar Senha' : 'Nova Senha'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            Icon(
              _step == 0 ? Icons.phone_android : Icons.lock_reset,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: 20),
            TrText(
              _step == 0
                  ? 'Introduza o seu número de telefone para receber o código de recuperação.'
                  : 'Introduza o código OTP e a sua nova senha.',
              style: GoogleFonts.inter(
                fontSize: 15,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            if (_step == 0) ...[
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  label: TrText('Número de Telefone'),
                  hint: TrText('84XXXXXXX'),
                  prefixIcon: Icon(Icons.phone),
                  prefixText: '+258 ',
                ),
              ),
            ] else ...[
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  label: TrText('Código OTP'),
                  hint: TrText('Introduza o código recebido por SMS'),
                  prefixIcon: Icon(Icons.sms),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  label: TrText('Nova Senha'),
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: tr(
                      context,
                      _obscurePassword
                          ? 'Mostrar palavra-passe'
                          : 'Esconder palavra-passe',
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _confirmController,
                obscureText: _obscureConfirm,
                decoration: InputDecoration(
                  label: TrText('Confirmar Senha'),
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: tr(
                      context,
                      _obscureConfirm
                          ? 'Mostrar palavra-passe'
                          : 'Esconder palavra-passe',
                    ),
                    icon: Icon(
                      _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: Colors.red.shade700,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TrText(
                        _error!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            BancaButton(
              label: _step == 0 ? 'Enviar Código OTP' : 'Redefinir Senha',
              onPressed: _loading
                  ? null
                  : (_step == 0 ? _sendOtp : _resetPassword),
              isLoading: _loading,
            ),
            if (_step == 1) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: _loading
                    ? null
                    : () {
                        setState(() {
                          _step = 0;
                          _otpController.clear();
                          _passwordController.clear();
                          _confirmController.clear();
                          _error = null;
                        });
                      },
                child: const TrText('Reenviar código'),
              ),
            ],
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.go('/login'),
              child: const TrText('Voltar ao Login'),
            ),
          ],
        ),
      ),
    );
  }
}
