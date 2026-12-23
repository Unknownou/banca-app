import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/tr.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/location/location_button.dart';
import '../../../data/di/repositories_module.dart';

class SellerSettingsScreen extends ConsumerStatefulWidget {
  const SellerSettingsScreen({super.key});

  @override
  ConsumerState<SellerSettingsScreen> createState() =>
      _SellerSettingsScreenState();
}

class _SellerSettingsScreenState extends ConsumerState<SellerSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _category = TextEditingController();
  final _hours = TextEditingController();
  final _returnPolicy = TextEditingController();
  final _returnDays = TextEditingController(text: '7');
  final _picker = ImagePicker();
  static const _weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
  final Set<String> _days = {};
  final _note = TextEditingController();
  double? _lat;
  double? _lng;

  // the seller's own data, saved together with the store
  final _ownName = TextEditingController();
  String _ownProvince = 'Maputo';
  Uint8List? _ownPhoto;
  static const _provinces = [
    'Maputo',
    'Maputo Cidade',
    'Gaza',
    'Inhambane',
    'Sofala',
    'Manica',
    'Tete',
    'Zambézia',
    'Nampula',
    'Cabo Delgado',
    'Niassa',
  ];

  Future<void> _pickOwnPhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1200,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) setState(() => _ownPhoto = bytes);
  }

  List<Widget> _personalFields() {
    final user = ref.watch(authProvider).user;
    final ImageProvider? image = _ownPhoto != null
        ? MemoryImage(_ownPhoto!)
        : user?.avatarUrl != null
        ? NetworkImage(user!.avatarUrl!) as ImageProvider
        : null;
    return [
      _section('Os seus dados'),
      Center(
        child: GestureDetector(
          onTap: _pickOwnPhoto,
          child: Stack(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: AppColors.primarySurface,
                backgroundImage: image,
                child: image == null
                    ? const Icon(
                        Icons.person,
                        size: 44,
                        color: AppColors.primary,
                      )
                    : null,
              ),
              const Positioned(
                right: 0,
                bottom: 0,
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.camera_alt, size: 16, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _ownName,
        maxLength: 120,
        decoration: InputDecoration(labelText: tr(context, 'O seu nome')),
        validator: (v) => (v == null || v.trim().length < 2)
            ? tr(context, 'Introduza um nome válido.')
            : null,
      ),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        initialValue: _ownProvince,
        decoration: InputDecoration(labelText: tr(context, 'Província')),
        items: [
          // keeps a province typed before the list existed
          for (final p in {..._provinces, _ownProvince})
            DropdownMenuItem(value: p, child: TrText(p)),
        ],
        onChanged: (v) => setState(() => _ownProvince = v!),
      ),
      const SizedBox(height: 8),
      TrText(
        'Número da conta: +258 ${user?.phone ?? ''} (não pode ser alterado)',
        style: TextStyle(fontSize: 12, color: AppColors.textHint),
      ),
      const SizedBox(height: 24),
    ];
  }

  bool _isOpen = true;
  bool _returnsAccepted = true;
  bool _loading = true;
  bool _saving = false;
  String? _logoUrl;
  String? _coverUrl;
  Uint8List? _logoBytes;
  Uint8List? _coverBytes;
  String? _logoName;
  String? _coverName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _description,
      _phone,
      _whatsapp,
      _email,
      _address,
      _category,
      _hours,
      _returnPolicy,
      _returnDays,
      _note,
      _ownName,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final user = ref.read(authProvider).user;
      if (user == null) throw StateError('Sessão não encontrada.');
      _ownName.text = user.name;
      final province = user.province.trim();
      if (province.isNotEmpty) _ownProvince = province;
      final row = await ApiClient.client
          .from('seller_profile')
          .select()
          .eq('profile_id', user.id)
          .single();
      _name.text = row['store_name']?.toString() ?? '';
      _description.text = row['store_description']?.toString() ?? '';
      _phone.text = row['contact_phone']?.toString() ?? '';
      _whatsapp.text = row['whatsapp_phone']?.toString() ?? '';
      _email.text = row['store_email']?.toString() ?? '';
      _address.text = row['store_address']?.toString() ?? '';
      _category.text = row['store_category']?.toString() ?? '';
      final hours = row['opening_hours'];
      _hours.text = hours is Map ? (hours['display']?.toString() ?? '') : '';
      _note.text = hours is Map ? (hours['note']?.toString() ?? '') : '';
      _lat = (row['lat'] as num?)?.toDouble();
      _lng = (row['lng'] as num?)?.toDouble();
      _days
        ..clear()
        ..addAll(
          hours is Map && hours['days'] is List
              ? (hours['days'] as List).map((d) => '$d')
              : const <String>[],
        );
      _returnPolicy.text = row['return_policy']?.toString() ?? '';
      _returnDays.text = (row['return_window_days'] ?? 7).toString();
      _isOpen = row['is_open'] as bool? ?? true;
      _returnsAccepted = row['returns_accepted'] as bool? ?? true;
      _logoUrl = row['store_photo_url']?.toString();
      _coverUrl = row['cover_photo_url']?.toString();
    } catch (e) {
      _message(
        'Não foi possível carregar as definições. ${friendlyError(e)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickImage({required bool cover}) async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 86,
      maxWidth: 1800,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      _message('A imagem deve ter no máximo 5 MB.', error: true);
      return;
    }
    setState(() {
      if (cover) {
        _coverBytes = bytes;
        _coverName = file.name;
      } else {
        _logoBytes = bytes;
        _logoName = file.name;
      }
    });
  }

  Future<String?> _upload(
    Uint8List? bytes,
    String? filename,
    String kind,
  ) async {
    if (bytes == null) return kind == 'logo' ? _logoUrl : _coverUrl;
    final user = ref.read(authProvider).user!;
    final ext = (filename ?? 'jpg').split('.').last.toLowerCase();
    final safeExt = ['jpg', 'jpeg', 'png', 'webp'].contains(ext) ? ext : 'jpg';
    final contentType = safeExt == 'png'
        ? 'image/png'
        : safeExt == 'webp'
        ? 'image/webp'
        : 'image/jpeg';
    final path =
        '${user.id}/$kind-${DateTime.now().microsecondsSinceEpoch}.$safeExt';
    await ApiClient.storage
        .from('store-media')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return ApiClient.storage.from('store-media').getPublicUrl(path);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final user = ref.read(authProvider).user;
      if (user == null || !user.isSeller) {
        throw StateError(
          'Apenas o titular da loja pode alterar estas definições.',
        );
      }
      final logo = await _upload(_logoBytes, _logoName, 'logo');
      final cover = await _upload(_coverBytes, _coverName, 'cover');
      final days = int.parse(_returnDays.text);
      await ApiClient.client
          .from('seller_profile')
          .update({
            'store_name': _name.text.trim(),
            'store_description': _description.text.trim(),
            'store_photo_url': logo,
            'cover_photo_url': cover,
            'contact_phone': _phone.text.trim().isEmpty
                ? null
                : _phone.text.trim(),
            'whatsapp_phone': _whatsapp.text.trim().isEmpty
                ? null
                : _whatsapp.text.trim(),
            'store_email': _email.text.trim(),
            'store_address': _address.text.trim(),
            'store_category': _category.text.trim(),
            if (_lat != null) 'lat': _lat,
            if (_lng != null) 'lng': _lng,
            'opening_hours': {
              'display': _hours.text.trim(),
              'days': _weekdays.where(_days.contains).toList(),
              'note': _note.text.trim(),
            },
            'is_open': _isOpen,
            'returns_accepted': _returnsAccepted,
            'return_window_days': days,
            'return_policy': _returnPolicy.text.trim(),
          })
          .eq('profile_id', user.id);
      var avatar = user.avatarUrl;
      if (_ownPhoto != null) {
        avatar = await ref
            .read(authRepositoryProvider)
            .uploadAvatar(_ownPhoto!);
      }
      await ref
          .read(authProvider.notifier)
          .updateProfile(
            user.copyWith(
              name: _ownName.text.trim(),
              province: _ownProvince,
              avatarUrl: avatar,
            ),
          );
      if (!mounted) return;
      setState(() {
        _ownPhoto = null;
        _logoUrl = logo;
        _coverUrl = cover;
        _logoBytes = null;
        _coverBytes = null;
      });
      _message('Perfil e loja guardados com sucesso.');
    } catch (e) {
      _message('Não foi possível guardar. ${friendlyError(e)}', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String value, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: TrText(value),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const TrText('Editar Perfil'),
        actions: [
          // shows what is already saved, exactly as buyers see it
          IconButton(
            tooltip: tr(context, 'Pré-visualizar loja'),
            icon: const Icon(Icons.visibility_outlined),
            onPressed: () {
              final id = ref.read(authProvider).user?.id;
              if (id != null) context.push('/store/$id');
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ..._personalFields(),
                  _section('Identidade da loja'),
                  _imagePicker(
                    'Fotografia / logótipo',
                    _logoBytes,
                    _logoUrl,
                    () => _pickImage(cover: false),
                    height: 110,
                  ),
                  const SizedBox(height: 12),
                  _imagePicker(
                    'Imagem de capa',
                    _coverBytes,
                    _coverUrl,
                    () => _pickImage(cover: true),
                    height: 150,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _name,
                    maxLength: 80,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Nome da loja'),
                    ),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? tr(context, 'Introduza pelo menos 2 caracteres.')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    maxLength: 1500,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Descrição da loja'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _category,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Categoria da loja'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _section('Contactos comerciais'),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    maxLength: 9,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Telefone comercial'),
                      prefixText: '+258 ',
                      helperText: tr(
                        context,
                        'Contacto da loja, independente do número de registo.',
                      ),
                    ),
                    validator: (v) =>
                        v != null &&
                            v.isNotEmpty &&
                            !RegExp(r'^8[2-7][0-9]{7}$').hasMatch(v)
                        ? tr(context, 'Use 9 dígitos, começando por 82–87.')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _whatsapp,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: tr(
                        context,
                        'WhatsApp comercial (+258 opcional)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Email comercial'),
                    ),
                    validator: (v) =>
                        v != null &&
                            v.isNotEmpty &&
                            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)
                        ? tr(context, 'Email inválido.')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _address,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Endereço / localização'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  LocationButton(
                    recorded: _lat != null,
                    onLocation: (a, b) {
                      _lat = a;
                      _lng = b;
                    },
                  ),
                  const TrText(
                    'Carregue quando estiver na loja. Sem isto, a distância das entregas não é calculada.',
                    style: TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 24),
                  _section('Funcionamento'),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _isOpen,
                    onChanged: (v) => setState(() => _isOpen = v),
                    title: const TrText('Loja aberta'),
                    subtitle: TrText(
                      _isOpen
                          ? 'A loja apresenta-se como aberta'
                          : 'A loja apresenta-se temporariamente fechada',
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final day in _weekdays)
                        FilterChip(
                          label: TrText(day),
                          selected: _days.contains(day),
                          onSelected: (on) => setState(
                            () => on ? _days.add(day) : _days.remove(day),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    maxLength: 150,
                    controller: _hours,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Horário de funcionamento'),
                      hintText: tr(
                        context,
                        'Seg–Sex: 08:00–17:00; Sáb: 08:00–13:00',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _note,
                    maxLength: 250,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: tr(
                        context,
                        'Informação adicional para clientes',
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _section('Política de devolução'),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _returnsAccepted,
                    onChanged: (v) => setState(() => _returnsAccepted = v),
                    title: const TrText('Aceitar pedidos de devolução'),
                    subtitle: const TrText(
                      'Quando desligado, não serão aceites novos pedidos pela plataforma.',
                    ),
                  ),
                  TextFormField(
                    controller: _returnDays,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Prazo para solicitar devolução'),
                      suffixText: tr(context, 'dias após entrega'),
                    ),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return n == null || n < 0 || n > 30
                          ? tr(context, 'Indique um prazo entre 0 e 30 dias.')
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _returnPolicy,
                    minLines: 4,
                    maxLines: 7,
                    maxLength: 3000,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Condições de devolução'),
                      hintText: tr(
                        context,
                        'Explique as condições, artigos elegíveis, estado do produto e processo de contacto.',
                      ),
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => (v == null || v.trim().length < 10)
                        ? tr(
                            context,
                            'Explique a política com pelo menos 10 caracteres.',
                          )
                        : null,
                  ),
                  const SizedBox(height: 8),
                  TrText(
                    'A política em vigor no momento da compra fica registada na encomenda para evitar alterações retroactivas.',
                    style: TextStyle(fontSize: 12, color: AppColors.textHint),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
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
                          : const TrText('Guardar'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TrText(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
    ),
  );

  Widget _imagePicker(
    String title,
    Uint8List? bytes,
    String? url,
    VoidCallback onTap, {
    required double height,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TrText(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: height,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
              image: bytes != null
                  ? DecorationImage(
                      image: MemoryImage(bytes),
                      fit: BoxFit.cover,
                    )
                  : url != null && url.isNotEmpty
                  ? DecorationImage(image: NetworkImage(url), fit: BoxFit.cover)
                  : null,
            ),
            child: bytes == null && (url == null || url.isEmpty)
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined, size: 30),
                        SizedBox(height: 4),
                        TrText('Escolher imagem'),
                      ],
                    ),
                  )
                : Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      margin: const EdgeInsets.all(8),
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
