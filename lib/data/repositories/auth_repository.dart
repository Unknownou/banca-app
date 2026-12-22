import '../../core/models/user.dart';

abstract class AuthRepository {
  Future<User> login(String phone, String password);
  Future<User> register({
    required String name,
    required String phone,
    required String password,
    required String province,
    String? email,
    bool isSeller,
  });
  Future<void> requestOtp(String phone);
  Future<bool> verifyOtp(String phone, String code);
  Future<void> logout();
  Future<User?> getCurrentUser();
  Future<User> updateProfile(User user);
  Future<void> submitKyc({
    required String nuit,
    required String biNumber,
    required String biPhotoFrontUrl,
    required String biPhotoBackUrl,
    required String selfieUrl,
    required String establishmentPhotoUrl,
    required String storeName,
    required String storeCategory,
  });
  Future<void> requestPasswordResetOtp(String phone);
  Future<bool> verifyPasswordResetOtp(String phone, String code);
  Future<void> resetPassword(String newPassword);
  Future<void> deleteAccount();
}
