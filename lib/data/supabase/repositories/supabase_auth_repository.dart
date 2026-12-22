import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import '../../../core/models/user.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  supa.SupabaseClient get _client => ApiClient.client;
  supa.GoTrueClient get _auth => ApiClient.auth;

  @override
  Future<User> login(String phone, String password) async {
    final fullPhone = _normalizePhone(phone);
    final response = await _auth.signInWithPassword(
      phone: fullPhone,
      password: password,
    );
    if (response.user == null) {
      throw Exception('Falha no login');
    }
    return _fetchProfile(response.user!.id);
  }

  @override
  Future<User> register({
    required String name,
    required String phone,
    required String password,
    required String province,
    String? email,
    bool isSeller = false,
  }) async {
    final fullPhone = _normalizePhone(phone);
    final response = await _auth.signUp(
      phone: fullPhone,
      password: password,
      data: {
        'full_name': name,
        'province': province,
        'role': isSeller ? 'seller' : 'buyer',
      },
    );
    if (response.user == null) {
      throw Exception('Falha no registo');
    }

    await _client.from('profile').upsert({
      'id': response.user!.id,
      'full_name': name,
      'phone': phone.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst('258', ''),
      'role': isSeller ? 'seller' : 'buyer',
      'province': province,
      'is_admin': false,
    });

    if (isSeller) {
      await _client.from('seller_profile').upsert({
        'profile_id': response.user!.id,
        'store_name': name,
        'slug': _generateSlug(name),
      });
      await _client.from('seller_private').upsert({
        'profile_id': response.user!.id,
        'payout_method': _detectPayoutMethod(phone),
        'payout_phone': phone.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst('258', ''),
        'kyc_status': 'none',
      });
    }

    return _fetchProfile(response.user!.id);
  }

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
  Future<bool> verifyOtp(String phone, String code) async {
    try {
      final response = await _client.functions.invoke(
        'verify-otp',
        body: {
          'phone': phone,
          'code': code,
        },
      );
      if (response.status != 200) return false;
      final data = response.data as Map<String, dynamic>?;
      return data?['verified'] == true;
    } catch (e) {
      return false;
    }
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
    await _client.from('profile').update({
      'full_name': user.name,
      'province': user.province,
      'avatar_url': user.avatarUrl,
    }).eq('id', user.id);
    return _fetchProfile(user.id);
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

    await _client.from('seller_private').update({
      'nif': nuit,
      'bi_number': biNumber,
      'bi_photo_front_url': biPhotoFrontUrl,
      'bi_photo_back_url': biPhotoBackUrl,
      'selfie_url': selfieUrl,
      'establishment_photo_url': establishmentPhotoUrl,
      'kyc_status': 'pending',
      'kyc_submitted_at': DateTime.now().toIso8601String(),
    }).eq('profile_id', userId);

    await _client.from('seller_profile').update({
      'store_name': storeName,
    }).eq('profile_id', userId);
  }

  Future<User> _fetchProfile(String userId) async {
    final profileData = await _client
        .from('profile')
        .select()
        .eq('id', userId)
        .single();

    Map<String, dynamic>? sellerPrivate;
    Map<String, dynamic>? wallet;

    final isSeller = profileData['role'] == 'seller';

    if (isSeller) {
      try {
        sellerPrivate = await _client
            .from('seller_private')
            .select()
            .eq('profile_id', userId)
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
      kycStatus: _parseKycStatus(sellerPrivate?['kyc_status'] as String?),
      nuit: sellerPrivate?['nif'] as String?,
      biNumber: sellerPrivate?['bi_number'] as String?,
      biPhotoFrontUrl: sellerPrivate?['bi_photo_front_url'] as String?,
      biPhotoBackUrl: sellerPrivate?['bi_photo_back_url'] as String?,
      selfieUrl: sellerPrivate?['selfie_url'] as String?,
      establishmentPhotoUrl: sellerPrivate?['establishment_photo_url'] as String?,
      kycRejectionReason: sellerPrivate?['kyc_rejection_reason'] as String?,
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
  Future<void> requestPasswordResetOtp(String phone) async {
    final response = await _client.functions.invoke(
      'send-otp',
      body: {
        'phone': phone,
        'purpose': 'password_reset',
      },
    );
    if (response.status != 200) {
      final data = response.data as Map<String, dynamic>?;
      throw Exception(data?['error'] ?? 'Falha ao enviar OTP');
    }
  }

  @override
  Future<bool> verifyPasswordResetOtp(String phone, String code) async {
    try {
      final response = await _client.functions.invoke(
        'verify-otp',
        body: {
          'phone': phone,
          'code': code,
        },
      );
      if (response.status != 200) return false;
      final data = response.data as Map<String, dynamic>?;
      return data?['verified'] == true;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<void> resetPassword(String newPassword) async {
    await _auth.updateUser(supa.UserAttributes(password: newPassword));
  }

  @override
  Future<void> deleteAccount() async {
    final userId = _auth.currentUser?.id;
    if (userId == null) throw Exception('Utilizador não autenticado');
    await _client.from('profile').delete().eq('id', userId);
    await _auth.signOut();
  }

  String _normalizePhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('258')) return '+$digits';
    if (digits.length == 9) return '+258$digits';
    return '+$digits';
  }

  String _detectPayoutMethod(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final local = digits.startsWith('258') ? digits.substring(3) : digits;
    if (local.startsWith('84') || local.startsWith('85')) return 'mpesa';
    if (local.startsWith('82') || local.startsWith('83')) return 'emola';
    if (local.startsWith('86') || local.startsWith('87')) return 'mkesh';
    return 'mpesa';
  }

  String _generateSlug(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '-');
  }
}
