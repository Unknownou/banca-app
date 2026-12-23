import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import '../../../core/models/user.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  supa.SupabaseClient get _client => ApiClient.client;
  supa.GoTrueClient get _auth => ApiClient.auth;

  @override
  Future<void> requestOtp(String phone) async {
    final response = await _client.functions.invoke(
      'send-otp',
      body: {
        'phone': phone,
        'purpose': 'login',
      },
    );
    if (response.status != 200) {
      final data = response.data as Map<String, dynamic>?;
      throw Exception(data?['error'] ?? 'Falha ao enviar OTP');
    }
  }

  @override
  Future<User> verifyOtpAndRegister({
    required String phone,
    required String code,
    required String password,
    String? name,
    String? province,
  }) async {
    final response = await _client.functions.invoke(
      'auth-otp',
      body: {
        'phone': phone,
        'code': code,
        'password': password,
        if (name != null) 'name': name,
        if (province != null) 'province': province,
      },
    );

    if (response.status != 200) {
      final data = response.data as Map<String, dynamic>?;
      throw Exception(data?['error'] ?? 'Falha na autenticação');
    }

    final data = response.data as Map<String, dynamic>;
    final accessToken = data['access_token'] as String;
    final refreshToken = data['refresh_token'] as String;
    final expiresIn = data['expires_in'] as int? ?? 3600;

    final sessionJson = jsonEncode({
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': 'bearer',
      'expires_in': expiresIn,
    });
    await _auth.recoverSession(sessionJson);

    final userId = data['user']?['id'] as String?;
    if (userId == null) {
      throw Exception('Falha ao obter dados do utilizador');
    }

    return _fetchProfile(userId);
  }

  @override
  Future<User> login({
    required String phone,
    required String password,
  }) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final localPhone = digits.startsWith('258') ? digits.substring(3) : digits;
    final fakeEmail = 'banca.$localPhone@banca.app';

    final response = await _auth.signInWithPassword(
      email: fakeEmail,
      password: password,
    );

    final userId = response.user?.id;
    if (userId == null) {
      throw Exception('Falha no login');
    }

    return _fetchProfile(userId);
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
  }

  @override
  Future<User?> getCurrentUser() async {
    final authUser = _auth.currentUser;
    if (authUser == null) return null;
    return _fetchProfile(authUser.id);
  }

  @override
  Future<User> updateProfile(User user) async {
    final currentUserId = _auth.currentUser?.id;
    if (currentUserId == null || currentUserId != user.id) {
      throw Exception('Não está autorizado a alterar este perfil.');
    }

    await _client.from('profile').update({
      'full_name': user.name.trim(),
      'province': user.province,
      'avatar_url': user.avatarUrl,
    }).eq('id', currentUserId);
    return _fetchProfile(currentUserId);
  }

  @override
  Future<String> uploadAvatar({
    required String filePath,
    required String contentType,
    required String extension,
  }) async {
    final userId = _auth.currentUser?.id;
    if (userId == null) throw Exception('Utilizador não autenticado');

    const allowedTypes = {
      'image/jpeg': 'jpg',
      'image/png': 'png',
      'image/webp': 'webp',
    };
    final normalizedType = contentType.toLowerCase();
    final normalizedExtension = extension.toLowerCase().replaceFirst('.', '');
    if (allowedTypes[normalizedType] != normalizedExtension) {
      throw Exception('Formato inválido. Use JPG, PNG ou WEBP.');
    }

    final file = File(filePath);
    if (!await file.exists()) throw Exception('A imagem seleccionada não existe.');
    final length = await file.length();
    if (length == 0 || length > 5 * 1024 * 1024) {
      throw Exception('A fotografia deve ter no máximo 5 MB.');
    }

    final objectPath = '$userId/avatar-${DateTime.now().microsecondsSinceEpoch}.$normalizedExtension';
    await _client.storage.from('profile-photos').upload(
      objectPath,
      file,
      fileOptions: supa.FileOptions(
        contentType: normalizedType,
        upsert: false,
      ),
    );

    return _client.storage.from('profile-photos').getPublicUrl(objectPath);
  }

  @override
  Future<void> submitKyc({
    required String nuit,
    required String biNumber,
    required String biPhotoFrontUrl,
    required String biPhotoBackUrl,
    required String selfieUrl,
    required String establishmentPhotoUrl,
    required String storeName,
    required String storeCategory,
  }) async {
    final userId = _auth.currentUser?.id;
    if (userId == null) throw Exception('Utilizador não autenticado');

    await _client.from('seller_kyc').upsert({
      'user_id': userId,
      'nuit': nuit,
      'bi_number': biNumber,
      'bi_photo_front_url': biPhotoFrontUrl,
      'bi_photo_back_url': biPhotoBackUrl,
      'selfie_url': selfieUrl,
      'establishment_photo_url': establishmentPhotoUrl,
      'store_name': storeName,
      'store_category': storeCategory,
      'status': 'pending',
      'rejection_reason': null,
      'reviewed_by': null,
      'reviewed_at': null,
    });
  }

  Future<User> _fetchProfile(String userId) async {
    final profileData = await _client
        .from('profile')
        .select()
        .eq('id', userId)
        .single();

    Map<String, dynamic>? wallet;
    final isSeller = profileData['role'] == 'seller';
    Map<String, dynamic>? sellerKyc;

    if (isSeller) {
      try {
        sellerKyc = await _client
            .from('seller_kyc')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
      } catch (_) {}
    }

    try {
      wallet = await _client
          .from('wallets')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
    } catch (_) {}

    return User(
      id: profileData['id'] as String,
      name: profileData['full_name'] as String,
      email: '',
      phone: profileData['phone'] as String,
      avatarUrl: profileData['avatar_url'] as String?,
      province: profileData['province'] as String? ?? 'Maputo',
      isSeller: isSeller,
      isAdmin: profileData['is_admin'] as bool? ?? false,
      createdAt: DateTime.parse(profileData['created_at'] as String),
      kycStatus: _parseKycStatus(sellerKyc?['status'] as String?),
      nuit: sellerKyc?['nuit'] as String?,
      biNumber: sellerKyc?['bi_number'] as String?,
      biPhotoFrontUrl: sellerKyc?['bi_photo_front_url'] as String?,
      biPhotoBackUrl: sellerKyc?['bi_photo_back_url'] as String?,
      selfieUrl: sellerKyc?['selfie_url'] as String?,
      establishmentPhotoUrl: sellerKyc?['establishment_photo_url'] as String?,
      kycRejectionReason: sellerKyc?['rejection_reason'] as String?,
      walletId: wallet?['id'] as String?,
    );
  }

  KycStatus _parseKycStatus(String? status) {
    if (status == null) return KycStatus.none;
    return KycStatus.values.firstWhere(
      (e) => e.name == status,
      orElse: () => KycStatus.none,
    );
  }

  @override
  Future<void> deleteAccount() async {
    final userId = _auth.currentUser?.id;
    if (userId == null) throw Exception('Utilizador não autenticado');
    await _client.from('profile').delete().eq('id', userId);
    await _auth.signOut();
  }
}
