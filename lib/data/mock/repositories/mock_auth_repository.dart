import '../../../core/models/user.dart';
import '../../repositories/auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  User? _currentUser;
  String? _pendingOtp;

  @override
  Future<User> login(String phone, String password) async {
    await Future.delayed(const Duration(seconds: 1));
    _currentUser = User(
      id: 'u1',
      name: 'Comprador Demo',
      email: '',
      phone: phone,
      province: 'Maputo',
      isSeller: false,
      isAdmin: false,
      createdAt: DateTime(2026, 1, 1),
    );
    return _currentUser!;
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
    await Future.delayed(const Duration(seconds: 1));
    _currentUser = User(
      id: 'u_new',
      name: name,
      email: email ?? '',
      phone: phone,
      province: province,
      isSeller: isSeller,
      createdAt: DateTime.now(),
    );
    return _currentUser!;
  }

  @override
  Future<void> requestOtp(String phone) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _pendingOtp = '123456';
  }

  @override
  Future<bool> verifyOtp(String phone, String code) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return code == (_pendingOtp ?? '123456');
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _currentUser = null;
  }

  @override
  Future<User?> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _currentUser;
  }

  @override
  Future<User> updateProfile(User user) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _currentUser = user;
    return user;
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
    await Future.delayed(const Duration(seconds: 1));
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(
        kycStatus: KycStatus.pending,
        nuit: nuit,
        biNumber: biNumber,
        isSeller: true,
      );
    }
  }

  @override
  Future<void> requestPasswordResetOtp(String phone) async {
    await Future.delayed(const Duration(seconds: 1));
  }

  @override
  Future<bool> verifyPasswordResetOtp(String phone, String code) async {
    await Future.delayed(const Duration(seconds: 1));
    return code == '123456';
  }

  @override
  Future<void> resetPassword(String newPassword) async {
    await Future.delayed(const Duration(seconds: 1));
  }

  @override
  Future<void> deleteAccount() async {
    await Future.delayed(const Duration(seconds: 1));
    _currentUser = null;
  }
}
