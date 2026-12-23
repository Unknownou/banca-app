import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:banca_app/core/theme/design_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/operator_detector.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../widgets/otp_verification_sheet.dart';

class RegisterBuyerScreen extends ConsumerStatefulWidget {
  const RegisterBuyerScreen({super.key});

  @override
  ConsumerState<RegisterBuyerScreen> createState() =>
      _RegisterBuyerScreenState();
}

class _RegisterBuyerScreenState extends ConsumerState<RegisterBuyerScreen> {
  /// Opened from "Quero ser estafeta": the application follows the account.
  bool get _asCourier =>
      GoRouterState.of(context).uri.queryParameters['as'] == 'courier';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _selectedProvince = 'Maputo';
  bool _acceptedTerms = false;
  OperatorInfo? _detectedOperator;

  static const _provinces = [
    'Maputo',
    'Gaza',
    'Inhambane',
    'Sofala',
    'Manica',
    'Tete',
    'Zambezia',
    'Nampula',
    'Cabo Delgado',
    'Niassa',
  ];

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_onPhoneChanged);
  }

  @override
  void dispose() {
    _phoneController.removeListener(_onPhoneChanged);
    _nameController.dispose();
    _phoneController.dispose();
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

  void _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_acceptedTerms) {
      AppSnackbar.error(context, 'Deve aceitar os Termos e Condições');
      return;
    }

    final phone = _phoneController.text.trim();
    if (!OperatorDetector.isValidMzPhone(phone)) {
      AppSnackbar.error(context, 'Número moçambicano inválido');
      return;
    }

    await ref
        .read(authProvider.notifier)
        .requestOtp(
          phone: OperatorDetector.normalize(phone),
          name: _nameController.text.trim(),
          province: _selectedProvince,
        );

    if (!mounted) return;
    final authState = ref.read(authProvider);
    if (authState.error != null) {
      AppSnackbar.error(context, authState.error!);
      return;
    }

    if (authState.authStep == AuthStep.otpSent) {
      _showOtpSheet();
    }
  }

  void _showOtpSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => OtpVerificationSheet(
        phone: _phoneController.text.trim(),
        onVerified: () {
          Navigator.of(context).pop();
          AppSnackbar.success(context, 'Conta criada com sucesso!');
          context.go(_asCourier ? '/courier' : '/');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: TrText(_asCourier ? 'Conta de estafeta' : 'Criar Conta'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TrText(
                _asCourier ? 'Registo de Estafeta' : 'Registo de Comprador',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              TrText(
                _asCourier
                    ? 'Primeiro a conta; a seguir envia os documentos e o veículo'
                    : 'Preencha os dados para criar a sua conta',
                style: GoogleFonts.inter(
                  fontSize: AppFontSize.large,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 28),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  hint: TrText('Nome completo'),
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => Validators.minLength(v, 3, 'Nome'),
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  hint: TrText('Número de telefone'),
                  prefixIcon: const Icon(Icons.phone_outlined),
                  prefixText: '+258 ',
                  suffixIcon:
                      _detectedOperator != null &&
                          _detectedOperator!.operator_ != MobileOperator.unknown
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
                validator: Validators.phone,
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedProvince,
                decoration: const InputDecoration(
                  hint: TrText('Província'),
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                items: _provinces
                    .map((p) => DropdownMenuItem(value: p, child: TrText(p)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedProvince = v!),
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Checkbox(
                    value: _acceptedTerms,
                    onChanged: (v) =>
                        setState(() => _acceptedTerms = v ?? false),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => context.push('/terms'),
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.inter(
                            fontSize: AppFontSize.body,
                            color: AppColors.textSecondary,
                          ),
                          children: const [
                            TextSpan(text: 'Li e aceito os '),
                            TextSpan(
                              text: 'Termos e Condições',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: authState.isLoading ? null : _handleRegister,
                  child: authState.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const TrText('Criar Conta'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
