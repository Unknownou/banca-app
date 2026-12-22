import '../../core/models/user.dart';

abstract class AuthRepository {
  Future<void> requestOtp(String phone);
  Future<User> verifyOtpAndAuth({
    required String phone,
    required String code,
    String? name,
    String? province,
  });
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
  Future<void> deleteAccount();
}
