import 'dart:typed_data';

import 'package:banca_app/core/models/seller_application.dart';

import '../../../core/models/user.dart';
import '../../repositories/auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  User? _currentUser;

  @override
  Future<void> requestOtp(String phone) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<User> verifyOtpAndRegister({
    required String phone,
    required String code,
    required String password,
    String? name,
    String? province,
  }) async {
    await Future.delayed(const Duration(seconds: 1));
    _currentUser = User(
      id: 'u1',
      name: name ?? 'Comprador Demo',
      email: '',
      phone: phone,
      province: province ?? 'Maputo',
      isSeller: false,
      isAdmin: false,
      createdAt: DateTime.now(),
    );
    return _currentUser!;
  }

  @override
  Future<User> login({required String phone, required String password}) async {
    await Future.delayed(const Duration(seconds: 1));
    _currentUser = User(
      id: 'u1',
      name: 'Comprador Demo',
      email: '',
      phone: phone,
      province: 'Maputo',
      isSeller: false,
      isAdmin: false,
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

  @override
  Future<String> uploadAvatar(Uint8List bytes) async => throw UnsupportedError(
    'Upload de fotografia indisponível no modo de demonstração.',
  );

  @override
  Future<void> submitKyc(SellerApplication application) async {}

  @override
  Future<void> deleteAccount() async {
    await Future.delayed(const Duration(seconds: 1));
    _currentUser = null;
  }
}
