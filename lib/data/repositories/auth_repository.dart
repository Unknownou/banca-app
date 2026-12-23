import '../../core/models/user.dart';

abstract class AuthRepository {
  Future<void> requestOtp(String phone);
  Future<User> verifyOtpAndRegister({
    required String phone,
    required String code,
    required String password,
    String? name,
    String? province,
  });
  Future<User> login({
    required String phone,
    required String password,
  });
  Future<void> logout();
  Future<User?> getCurrentUser();
  Future<User> updateProfile(User user);
  Future<String> uploadAvatar({
    required String filePath,
    required String contentType,
    required String extension,
  });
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
