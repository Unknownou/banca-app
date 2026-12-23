import 'dart:typed_data';

import '../../core/models/seller_application.dart';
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
  Future<User> login({required String phone, required String password});
  Future<void> logout();
  Future<User?> getCurrentUser();
  Future<User> updateProfile(User user);
  Future<String> uploadAvatar(Uint8List bytes);
  Future<void> submitKyc(SellerApplication application);
  Future<void> deleteAccount();
}
