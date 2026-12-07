import '../../../core/models/user.dart';
import '../../repositories/auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  User? _currentUser;

  @override
  Future<User> login(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));
    _currentUser = User(
      id: 'u1',
      name: 'João Silva',
      email: email,
      phone: '+258 84 123 4567',
      province: 'Maputo',
      isSeller: true,
      isAdmin: true,
      createdAt: DateTime(2026, 1, 1),
    );
    return _currentUser!;
  }

  @override
  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String province,
  }) async {
    await Future.delayed(const Duration(seconds: 1));
    _currentUser = User(
      id: 'u_new',
      name: name,
      email: email,
      phone: phone,
      province: province,
      createdAt: DateTime.now(),
    );
    return _currentUser!;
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
}
