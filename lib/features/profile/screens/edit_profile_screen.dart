import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/models/user.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _nameController;
  late final TextEditingController _provinceController;
  XFile? _selectedImage;
  bool _isSaving = false;
  bool _isPicking = false;

  static const _mimeByExtension = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  };

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _provinceController = TextEditingController(text: user?.province ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _provinceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_isPicking || _isSaving) return;
    setState(() => _isPicking = true);
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (image == null) return;

      final extension = image.name.contains('.')
          ? image.name.split('.').last.toLowerCase()
          : image.path.split('.').last.toLowerCase();
      if (!_mimeByExtension.containsKey(extension)) {
        throw Exception('Formato não suportado. Escolha JPG, PNG ou WEBP.');
      }
      final bytes = await image.length();
      if (bytes == 0 || bytes > 5 * 1024 * 1024) {
        throw Exception('A fotografia deve ter no máximo 5 MB.');
      }
      if (mounted) setState(() => _selectedImage = image);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  ImageProvider? _avatarProvider(User? user) {
    if (_selectedImage != null) return FileImage(File(_selectedImage!.path));
    final url = user?.avatarUrl;
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('http://') || url.startsWith('https://')) {
        return NetworkImage(url);
      }
      return FileImage(File(url));
    }
    return null;
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final user = ref.read(authProvider).user;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      var avatarUrl = user.avatarUrl;
      if (_selectedImage != null) {
        final image = _selectedImage!;
        final extension = image.name.contains('.')
            ? image.name.split('.').last.toLowerCase()
            : image.path.split('.').last.toLowerCase();
        final contentType = _mimeByExtension[extension];
        if (contentType == null) {
          throw Exception('Formato de fotografia inválido.');
        }
        avatarUrl = await ref.read(authProvider.notifier).uploadAvatar(
          filePath: image.path,
          contentType: contentType,
          extension: extension == 'jpeg' ? 'jpg' : extension,
        );
      }

      final updated = user.copyWith(
        name: _nameController.text.trim(),
        province: _provinceController.text.trim(),
        avatarUrl: avatarUrl,
      );
      final success = await ref.read(authProvider.notifier).updateProfile(updated);
      if (!success) {
        final error = ref.read(authProvider).error;
        throw Exception(error ?? 'Não foi possível guardar o perfil.');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perfil actualizado com sucesso.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final avatar = _avatarProvider(user);
    final initial = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()[0].toUpperCase()
        : 'U';

    return Scaffold(
      appBar: AppBar(title: const Text('Editar Perfil')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Column(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 54,
                          backgroundColor: AppColors.primarySurface,
                          backgroundImage: avatar,
                          child: avatar == null
                              ? Text(
                                  initial,
                                  style: const TextStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                )
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Material(
                            color: AppColors.primary,
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'Alterar fotografia',
                              onPressed: _isPicking || _isSaving ? null : _pickImage,
                              icon: _isPicking
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.camera_alt, color: Colors.white, size: 19),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: _isPicking || _isSaving ? null : _pickImage,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Escolher fotografia'),
                    ),
                    const Text(
                      'JPG, PNG ou WEBP · máximo 5 MB',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nome completo',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Introduza o seu nome.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _provinceController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Província',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: user?.email ?? '',
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  helperText: 'O email não pode ser alterado nesta página.',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: user?.phone ?? '',
                readOnly: true,
                enableInteractiveSelection: false,
                decoration: const InputDecoration(
                  labelText: 'Número de registo',
                  prefixIcon: Icon(Icons.phone_outlined),
                  helperText: 'O número usado no registo é permanente.',
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving || authState.isLoading ? null : _save,
                  child: _isSaving || authState.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Guardar Alterações'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
