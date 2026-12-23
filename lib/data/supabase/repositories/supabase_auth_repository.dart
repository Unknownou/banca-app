import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import '../../../core/models/seller_application.dart';
import '../../../core/models/user.dart';
import '../../../core/network/api_client.dart';
import '../../../core/notifications/push_service.dart';
import '../../repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  supa.SupabaseClient get _client => ApiClient.client;
  supa.GoTrueClient get _auth => ApiClient.auth;

  @override
  Future<void> requestOtp(String phone) async {
    final response = await _client.functions.invoke(
      'send-otp',
      body: {'phone': phone, 'purpose': 'login'},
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

    // the account exists now; sign in the normal way to open the session
    return login(phone: phone, password: password);
  }

  @override
  Future<User> login({required String phone, required String password}) async {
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
    await PushService.unregister();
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
    await _client
        .from('profile')
        .update({
          'full_name': user.name,
          'province': user.province,
          'avatar_url': user.avatarUrl,
        })
        .eq('id', user.id);
    return _fetchProfile(user.id);
  }

  @override
  Future<String> uploadAvatar(Uint8List bytes) async {
    final userId = _auth.currentUser?.id;
    if (userId == null) throw Exception('Utilizador não autenticado');
    final type = _imageType(bytes);
    final ext = type.split('/').last;
    final path = '$userId/avatar-${DateTime.now().microsecondsSinceEpoch}.$ext';
    final bucket = _client.storage.from('profile-photos');
    await bucket.uploadBinary(
      path,
      bytes,
      fileOptions: supa.FileOptions(contentType: type),
    );
    return bucket.getPublicUrl(path);
  }

  @override
  Future<void> submitKyc(SellerApplication a) async {
    final userId = _auth.currentUser?.id;
    if (userId == null) throw Exception('Utilizador não autenticado');

    // private bucket: only the owner and administrators can read these
    final stamp = DateTime.now().millisecondsSinceEpoch;
    Future<String> upload(String name, Uint8List bytes) async {
      final type = _imageType(bytes);
      final path = '$userId/$stamp-$name.${type.split('/').last}';
      await _client.storage
          .from('kyc-documents')
          .uploadBinary(
            path,
            bytes,
            fileOptions: supa.FileOptions(contentType: type),
          );
      return path;
    }

    final row = {
      'user_id': userId,
      'nuit': a.nuit,
      'bi_number': a.biNumber,
      'bi_photo_front_url': await upload('bi-frente', a.biFront),
      'bi_photo_back_url': await upload('bi-verso', a.biBack),
      'selfie_url': await upload('selfie', a.selfie),
      'establishment_photo_url': await upload('loja', a.establishment),
      'store_name': a.storeName,
      'store_category': a.storeCategory,
      'status': 'pending',
    };
    await _client.from('seller_kyc').upsert(row, onConflict: 'user_id');
  }

  static String _imageType(Uint8List b) {
    if (b.length > 3 && b[0] == 0x89 && b[1] == 0x50) return 'image/png';
    if (b.length > 11 && b[0] == 0x52 && b[8] == 0x57) return 'image/webp';
    if (b.length > 2 && b[0] == 0xFF && b[1] == 0xD8) return 'image/jpeg';
    throw Exception('Use uma fotografia em JPG, PNG ou WebP.');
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

    // applicants are still buyers, so their application is always read
    {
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
      isCourier: profileData['courier_account'] as bool? ?? false,
      publicId: profileData['public_id'] as String? ?? '',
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
