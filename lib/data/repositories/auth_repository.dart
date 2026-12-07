import '../../core/models/user.dart';

abstract class AuthRepository {
  Future<User> login(String email, String password);
  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String province,
  });
  Future<void> logout();
  Future<User?> getCurrentUser();
  Future<User> updateProfile(User user);
}
