import 'package:banca_app/core/l10n/tr.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/operator_detector.dart';
import '../../../core/widgets/app_snackbar.dart';

class OtpVerificationSheet extends ConsumerStatefulWidget {
  final String phone;
  final VoidCallback onVerified;

  const OtpVerificationSheet({
    super.key,
    required this.phone,
    required this.onVerified,
    this.onSubmit,
  });

  /// When set, it receives the code and password instead of the sheet
  /// creating the account itself.
  final void Function(String code, String password)? onSubmit;

  @override
  ConsumerState<OtpVerificationSheet> createState() =>
      _OtpVerificationSheetState();
}

class _OtpVerificationSheetState extends ConsumerState<OtpVerificationSheet> {
  final _otpControllers = List.generate(6, (_) => TextEditingController());
  final _focusNodes = List.generate(6, (_) => FocusNode());
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _passwordFocusNode = FocusNode();
  Timer? _resendTimer;
  int _resendSeconds = 60;
  bool _canResend = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  @override
  void dispose() {
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _passwordFocusNode.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _resendSeconds = 60;
    _canResend = false;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendSeconds--;
        if (_resendSeconds <= 0) {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  String get _otpCode => _otpControllers.map((c) => c.text).join();

  void _onOtpDigitChanged(int index, String value) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    if (_otpCode.length == 6) {
      _passwordFocusNode.requestFocus();
    }
  }

  bool _isSubmitting = false;

  void _verifyAndRegister() async {
    if (_isSubmitting) return;

    final code = _otpCode;
    if (code.length != 6) {
      AppSnackbar.error(context, 'Digite o código OTP de 6 dígitos');
      return;
    }

    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (password.length < 6) {
      AppSnackbar.error(context, 'A senha deve ter no mínimo 6 caracteres');
      return;
    }

    if (password != confirmPassword) {
      AppSnackbar.error(context, 'As senhas não coincidem');
      return;
    }

    if (widget.onSubmit != null) {
      widget.onSubmit!(code, password);
      return;
    }

    setState(() => _isSubmitting = true);

    final ok = await ref
        .read(authProvider.notifier)
        .verifyOtpAndRegister(code: code, password: password);

    if (mounted) setState(() => _isSubmitting = false);

    if (!mounted) return;
    if (ok) {
      widget.onVerified();
    } else {
      final error = ref.read(authProvider).error;
      AppSnackbar.error(context, error ?? 'Código OTP inválido');
      for (final c in _otpControllers) {
        c.clear();
      }
      _focusNodes[0].requestFocus();
    }
  }

  void _resendOtp() async {
    await ref.read(authProvider.notifier).requestOtp(phone: widget.phone);
    if (mounted) {
      _startResendTimer();
      AppSnackbar.success(context, 'Novo código enviado');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final operatorInfo = OperatorDetector.detect(widget.phone);
    final formattedPhone = OperatorDetector.formatDisplay(widget.phone);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.sms_outlined,
                size: 32,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            TrText(
              'Verificação e Senha',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TrText(
              'Enviámos um código para',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TrText(
                  formattedPhone,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (operatorInfo.operator_ != MobileOperator.unknown) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TrText(
                      operatorInfo.shortName,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(6, (i) {
                return Container(
                  width: 46,
                  height: 52,
                  margin: EdgeInsets.only(right: i < 5 ? 6 : 0),
                  child: TextField(
                    controller: _otpControllers[i],
                    focusNode: _focusNodes[i],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 1,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 2,
                        ),
                      ),
                    ),
                    onChanged: (v) => _onOtpDigitChanged(i, v),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _passwordController,
              focusNode: _passwordFocusNode,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hint: TrText('Criar senha (mín. 6 caracteres)'),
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
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmPasswordController,
              obscureText: _obscureConfirm,
              decoration: InputDecoration(
                hint: TrText('Confirmar senha'),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: tr(
                    context,
                    _obscureConfirm
                        ? 'Mostrar palavra-passe'
                        : 'Esconder palavra-passe',
                  ),
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
              onSubmitted: (_) => _verifyAndRegister(),
            ),
            const SizedBox(height: 20),
            if (authState.isLoading || _isSubmitting)
              const CircularProgressIndicator()
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _verifyAndRegister,
                  child: const TrText('Criar Conta'),
                ),
              ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _canResend ? _resendOtp : null,
              child: TrText(
                _canResend
                    ? 'Reenviar código'
                    : 'Reenviar em $_resendSeconds s',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
