import 'dart:typed_data';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/data/categories.dart';
import '../../../core/models/seller_application.dart';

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

class RegisterSellerScreen extends ConsumerStatefulWidget {
  const RegisterSellerScreen({super.key});

  @override
  ConsumerState<RegisterSellerScreen> createState() =>
      _RegisterSellerScreenState();
}

class _RegisterSellerScreenState extends ConsumerState<RegisterSellerScreen> {
  int _currentStep = 0;
  final _formKeys = List.generate(3, (_) => GlobalKey<FormState>());

  // Step 1: Personal data (no password)
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _selectedProvince = 'Maputo';
  bool _acceptedTerms = false;
  OperatorInfo? _detectedOperator;

  // Step 2: KYC documents
  final _nuitController = TextEditingController();
  final _biNumberController = TextEditingController();
  Uint8List? _biPhotoFront;
  Uint8List? _biPhotoBack;
  Uint8List? _selfie;
  Uint8List? _establishmentPhoto;

  // Step 3: Store data
  final _storeNameController = TextEditingController();
  String _selectedCategory = 'moda';

  /// Someone already signed in only sends documents and store data.
  late final bool _signedIn = ref.read(authProvider).isAuthenticated;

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
    if (_signedIn) _currentStep = 1;
    _phoneController.addListener(_onPhoneChanged);
  }

  @override
  void dispose() {
    _phoneController.removeListener(_onPhoneChanged);
    _nameController.dispose();
    _phoneController.dispose();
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
      if (_biPhotoFront == null ||
          _biPhotoBack == null ||
          _selfie == null ||
          _establishmentPhoto == null) {
        AppSnackbar.error(context, 'Carregue todas as fotos obrigatórias');
        return;
      }
    }

    setState(() => _currentStep++);
  }

  void _prevStep() {
    if (_currentStep > (_signedIn ? 1 : 0)) {
      setState(() => _currentStep--);
    }
  }

  void _handleSubmit() async {
    if (!_formKeys[2].currentState!.validate()) return;

    if (!_acceptedTerms) {
      AppSnackbar.error(context, 'Deve aceitar os Termos e Condições');
      return;
    }

    if (_signedIn) {
      await _send();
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
      builder: (sheet) => OtpVerificationSheet(
        phone: _phoneController.text.trim(),
        onVerified: () {},
        onSubmit: (code, password) {
          Navigator.of(sheet).pop();
          _send(code: code, password: password);
        },
      ),
    );
  }

  Future<void> _send({String? code, String? password}) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final failure = await ref
        .read(authProvider.notifier)
        .applyAsSeller(
          SellerApplication(
            nuit: _nuitController.text.trim(),
            biNumber: _biNumberController.text.trim(),
            storeName: _storeNameController.text.trim(),
            storeCategory: _selectedCategory,
            biFront: _biPhotoFront!,
            biBack: _biPhotoBack!,
            selfie: _selfie!,
            establishment: _establishmentPhoto!,
          ),
          code: code,
          password: password,
        );
    if (failure == null) {
      router.go('/kyc-pending');
    } else {
      messenger.showSnackBar(
        SnackBar(content: TrText(failure), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _pickImage(void Function(Uint8List) onPicked) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const TrText('Escolher do telemóvel'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const TrText('Tirar fotografia'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      // resized so uploads stay small on mobile data
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => onPicked(bytes));
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(context, 'Não foi possível abrir a fotografia.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const TrText('Abrir Banca')),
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
          TrText(
            'Dados Pessoais',
            style: GoogleFonts.plusJakartaSans(
              fontSize: AppFontSize.headline,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TrText(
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
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
          TrText(
            'Verificação KYC',
            style: GoogleFonts.plusJakartaSans(
              fontSize: AppFontSize.headline,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TrText(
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
                  child: TrText(
                    'Comissão da BANCA: 10% sobre cada venda. A PaySuite cobra 3% nos depósitos.',
                    style: TextStyle(
                      fontSize: AppFontSize.body,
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
              hint: TrText('NUIT (Número Único de Identificação Tributária)'),
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            validator: (v) => Validators.required(v, 'NUIT'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _biNumberController,
            decoration: const InputDecoration(
              hint: TrText('Número do Bilhete de Identidade'),
              prefixIcon: Icon(Icons.credit_card_outlined),
            ),
            validator: (v) => Validators.required(v, 'Número do BI'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          const SizedBox(height: 24),
          TrText(
            'Fotos obrigatórias',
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
            isSelected: _biPhotoFront != null,
            onTap: () => _pickImage((b) => _biPhotoFront = b),
          ),
          const SizedBox(height: 12),
          _PhotoUploadCard(
            label: 'BI - Verso',
            icon: Icons.credit_card,
            isSelected: _biPhotoBack != null,
            onTap: () => _pickImage((b) => _biPhotoBack = b),
          ),
          const SizedBox(height: 12),
          _PhotoUploadCard(
            label: 'Selfie (foto do rosto)',
            icon: Icons.face,
            isSelected: _selfie != null,
            onTap: () => _pickImage((b) => _selfie = b),
          ),
          const SizedBox(height: 12),
          _PhotoUploadCard(
            label: 'Foto do Estabelecimento',
            icon: Icons.storefront,
            isSelected: _establishmentPhoto != null,
            onTap: () => _pickImage((b) => _establishmentPhoto = b),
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
          TrText(
            'Dados da Loja',
            style: GoogleFonts.plusJakartaSans(
              fontSize: AppFontSize.headline,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TrText(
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
              hint: TrText('Nome da loja'),
              prefixIcon: Icon(Icons.storefront_outlined),
            ),
            validator: (v) => Validators.minLength(v, 3, 'Nome da loja'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedCategory,
            decoration: const InputDecoration(
              hint: TrText('Categoria principal'),
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: appCategories
                .map(
                  (c) => DropdownMenuItem(value: c.id, child: TrText(c.name)),
                )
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_outlined, color: Colors.amber),
                    SizedBox(width: 8),
                    TrText(
                      'Processo de Verificação',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                TrText(
                  'Após submeter, a equipa BANCA irá verificar os seus documentos. Receberá uma notificação quando houver resposta.',
                  style: TextStyle(
                    fontSize: AppFontSize.body,
                    color: AppColors.textSecondary,
                  ),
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
                onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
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
        ],
      ),
    );
  }

  Widget _buildBottomButtons(AuthState authState) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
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
          if (_currentStep > (_signedIn ? 1 : 0))
            Expanded(
              child: OutlinedButton(
                onPressed: _prevStep,
                child: const TrText('Voltar'),
              ),
            ),
          if (_currentStep > (_signedIn ? 1 : 0)) const SizedBox(width: 16),
          Expanded(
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
                  : TrText(_currentStep < 2 ? 'Próximo' : 'Submeter Registo'),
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
                : TrText(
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
        TrText(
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
          color: isSelected ? AppColors.success.withValues(alpha: 0.05) : null,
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
                borderRadius: AppRadius.mdAll,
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
                  TrText(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  TrText(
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
