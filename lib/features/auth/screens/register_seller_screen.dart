import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/operator_detector.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../widgets/otp_verification_sheet.dart';

class RegisterSellerScreen extends ConsumerStatefulWidget {
  const RegisterSellerScreen({super.key});

  @override
  ConsumerState<RegisterSellerScreen> createState() =>
      _RegisterSellerScreenState();
}

class _RegisterSellerScreenState extends ConsumerState<RegisterSellerScreen> {
  int _currentStep = 0;
  final _formKeys = List.generate(3, (_) => GlobalKey<FormState>());

  // Step 1: Personal data
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _selectedProvince = 'Maputo';
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = false;
  OperatorInfo? _detectedOperator;

  // Step 2: KYC documents
  final _nuitController = TextEditingController();
  final _biNumberController = TextEditingController();
  String? _biPhotoFrontPath;
  String? _biPhotoBackPath;
  String? _selfiePath;
  String? _establishmentPhotoPath;

  // Step 3: Store data
  final _storeNameController = TextEditingController();
  String _selectedCategory = 'Moda';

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

  static const _categories = [
    'Moda',
    'Electronicos',
    'Casa',
    'Beleza',
    'Desporto',
    'Alimentacao',
    'Servicos',
    'Outros',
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
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nuitController.dispose();
    _biNumberController.dispose();
    _storeNameController.dispose();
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

  void _nextStep() {
    if (!_formKeys[_currentStep].currentState!.validate()) return;

    if (_currentStep == 1) {
      if (_biPhotoFrontPath == null ||
          _biPhotoBackPath == null ||
          _selfiePath == null ||
          _establishmentPhotoPath == null) {
        AppSnackbar.error(context, 'Carregue todas as fotos obrigatorias');
        return;
      }
    }

    setState(() => _currentStep++);
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  void _handleSubmit() async {
    if (!_formKeys[2].currentState!.validate()) return;

    if (!_acceptedTerms) {
      AppSnackbar.error(context, 'Deve aceitar os Termos e Condições');
      return;
    }

    final phone = _phoneController.text.trim();
    if (!OperatorDetector.isValidMzPhone(phone)) {
      AppSnackbar.error(context, 'Numero mocambicano invalido');
      return;
    }

    await ref.read(authProvider.notifier).register(
          name: _nameController.text.trim(),
          phone: OperatorDetector.normalize(phone),
          password: _passwordController.text,
          province: _selectedProvince,
          isSeller: true,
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
        isRegistration: true,
        onVerified: () async {
          Navigator.of(context).pop();

          await ref.read(authProvider.notifier).submitKyc(
                nuit: _nuitController.text.trim(),
                biNumber: _biNumberController.text.trim(),
                biPhotoFrontUrl: _biPhotoFrontPath ?? '',
                biPhotoBackUrl: _biPhotoBackPath ?? '',
                selfieUrl: _selfiePath ?? '',
                establishmentPhotoUrl: _establishmentPhotoPath ?? '',
                storeName: _storeNameController.text.trim(),
                storeCategory: _selectedCategory,
              );

          if (mounted) {
            AppSnackbar.success(
              context,
              'Registo enviado para verificacao! Sera notificado quando for aprovado.',
            );
            context.go('/');
          }
        },
      ),
    );
  }

  Future<void> _pickImage(String label, void Function(String) onPicked) async {
    // In production, use image_picker. For now, mock it.
    onPicked('mock_path_$label');
    setState(() {});
    AppSnackbar.info(context, 'Foto "$label" seleccionada (demo)');
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Abrir Banca')),
      body: Column(
        children: [
          _buildStepIndicator(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: _buildCurrentStep(),
            ),
          ),
          _buildBottomButtons(authState),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          _StepDot(index: 0, current: _currentStep, label: 'Dados'),
          Expanded(child: _StepLine(active: _currentStep >= 1)),
          _StepDot(index: 1, current: _currentStep, label: 'KYC'),
          Expanded(child: _StepLine(active: _currentStep >= 2)),
          _StepDot(index: 2, current: _currentStep, label: 'Loja'),
        ],
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildPersonalDataStep();
      case 1:
        return _buildKycStep();
      case 2:
        return _buildStoreStep();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPersonalDataStep() {
    return Form(
      key: _formKeys[0],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dados Pessoais',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Informacoes basicas da sua conta',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              hintText: 'Nome completo',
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
              hintText: 'Numero de telefone',
              prefixIcon: const Icon(Icons.phone_outlined),
              prefixText: '+258 ',
              suffixIcon: _detectedOperator != null &&
                      _detectedOperator!.operator_ != MobileOperator.unknown
                  ? Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Chip(
                        label: Text(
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
              hintText: 'Provincia',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            items: _provinces
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) => setState(() => _selectedProvince = v!),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              hintText: 'Senha',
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
            validator: Validators.password,
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirm,
            decoration: InputDecoration(
              hintText: 'Confirmar Senha',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (v) =>
                Validators.confirmPassword(v, _passwordController.text),
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
        ],
      ),
    );
  }

  Widget _buildKycStep() {
    return Form(
      key: _formKeys[1],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Verificacao KYC',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Documentos necessarios para vender no BANCA',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Comissao da plataforma: 15% sobre cada venda (12% BANCA + 3% Paysuite).',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.primary.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _nuitController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'NUIT (Numero Unico de Identificacao Tributaria)',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            validator: (v) => Validators.required(v, 'NUIT'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _biNumberController,
            decoration: const InputDecoration(
              hintText: 'Numero do Bilhete de Identidade',
              prefixIcon: Icon(Icons.credit_card_outlined),
            ),
            validator: (v) => Validators.required(v, 'Numero do BI'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          const SizedBox(height: 24),
          Text(
            'Fotos obrigatorias',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          _PhotoUploadCard(
            label: 'BI - Frente',
            icon: Icons.credit_card,
            isSelected: _biPhotoFrontPath != null,
            onTap: () =>
                _pickImage('bi_frente', (p) => _biPhotoFrontPath = p),
          ),
          const SizedBox(height: 12),
          _PhotoUploadCard(
            label: 'BI - Verso',
            icon: Icons.credit_card,
            isSelected: _biPhotoBackPath != null,
            onTap: () =>
                _pickImage('bi_verso', (p) => _biPhotoBackPath = p),
          ),
          const SizedBox(height: 12),
          _PhotoUploadCard(
            label: 'Selfie (foto do rosto)',
            icon: Icons.face,
            isSelected: _selfiePath != null,
            onTap: () => _pickImage('selfie', (p) => _selfiePath = p),
          ),
          const SizedBox(height: 12),
          _PhotoUploadCard(
            label: 'Foto do Estabelecimento',
            icon: Icons.storefront,
            isSelected: _establishmentPhotoPath != null,
            onTap: () => _pickImage(
                'estabelecimento', (p) => _establishmentPhotoPath = p),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreStep() {
    return Form(
      key: _formKeys[2],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dados da Loja',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Informacoes da sua banca no marketplace',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _storeNameController,
            decoration: const InputDecoration(
              hintText: 'Nome da loja',
              prefixIcon: Icon(Icons.storefront_outlined),
            ),
            validator: (v) => Validators.minLength(v, 3, 'Nome da loja'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedCategory,
            decoration: const InputDecoration(
              hintText: 'Categoria principal',
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: _categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _selectedCategory = v!),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_outlined, color: Colors.amber),
                    SizedBox(width: 8),
                    Text(
                      'Processo de Verificacao',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'Apos submeter, a equipa BANCA ira verificar os seus documentos. Sera notificado por SMS quando for aprovado.',
                  style: TextStyle(fontSize: 13, color: Colors.black87),
                ),
              ],
            ),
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
                        fontSize: 13,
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
        ],
      ),
    );
  }

  Widget _buildBottomButtons(AuthState authState) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _prevStep,
                child: const Text('Voltar'),
              ),
            ),
          if (_currentStep > 0) const SizedBox(width: 16),
          Expanded(
            flex: _currentStep == 0 ? 1 : 1,
            child: ElevatedButton(
              onPressed: authState.isLoading
                  ? null
                  : (_currentStep < 2 ? _nextStep : _handleSubmit),
              child: authState.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_currentStep < 2 ? 'Proximo' : 'Submeter Registo'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final int index;
  final int current;
  final String label;

  const _StepDot({
    required this.index,
    required this.current,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = index <= current;
    final isCurrent = index == current;

    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? AppColors.primary : Colors.grey[200],
            border: isCurrent
                ? Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    width: 3,
                  )
                : null,
          ),
          child: Center(
            child: isActive && index < current
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: isActive ? Colors.white : Colors.grey,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
            color: isActive ? AppColors.primary : AppColors.textHint,
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool active;

  const _StepLine({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 2,
      margin: const EdgeInsets.only(bottom: 20),
      color: active ? AppColors.primary : Colors.grey[200],
    );
  }
}

class _PhotoUploadCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _PhotoUploadCard({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? AppColors.success.withValues(alpha: 0.5)
                : AppColors.border,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? AppColors.success.withValues(alpha: 0.05)
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.success.withValues(alpha: 0.1)
                    : Colors.grey[100],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isSelected ? Icons.check_circle : icon,
                color: isSelected ? AppColors.success : AppColors.textHint,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isSelected ? 'Foto seleccionada' : 'Toque para carregar',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.check_circle : Icons.upload_outlined,
              color: isSelected ? AppColors.success : AppColors.textHint,
            ),
          ],
        ),
      ),
    );
  }
}
