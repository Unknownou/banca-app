import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../models/user.dart';

enum AppMode { buyer, seller, admin }

enum AuthStep { idle, credentials, otpSent, otpVerified, authenticated }

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

class AuthState {
  final User? user;
  final bool isLoading;
  final bool hasCompletedOnboarding;
  final bool isGuest;
  final AppMode activeMode;
  final AuthStep authStep;
  final String? pendingPhone;
  final String? error;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.hasCompletedOnboarding = false,
    this.isGuest = false,
    this.activeMode = AppMode.buyer,
    this.authStep = AuthStep.idle,
    this.pendingPhone,
    this.error,
  });

  bool get isAuthenticated => user != null;
  bool get canBrowse => isAuthenticated || isGuest;

  AuthState copyWith({
    User? user,
    bool? isLoading,
    bool? hasCompletedOnboarding,
    bool? isGuest,
    AppMode? activeMode,
    AuthStep? authStep,
    String? pendingPhone,
    String? error,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isGuest: isGuest ?? this.isGuest,
      activeMode: activeMode ?? this.activeMode,
      authStep: authStep ?? this.authStep,
      pendingPhone: pendingPhone ?? this.pendingPhone,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthNotifier(this._ref) : super(const AuthState());

  void enterGuestMode() {
    state = state.copyWith(
      hasCompletedOnboarding: true,
      isGuest: true,
    );
  }

  void completeOnboarding() {
    state = state.copyWith(hasCompletedOnboarding: true);
  }

  Future<void> login(String phone, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final user = await repo.login(phone, password);
      state = state.copyWith(
        isLoading: false,
        pendingPhone: phone,
        authStep: AuthStep.credentials,
      );
      await repo.requestOtp(phone);
      state = state.copyWith(authStep: AuthStep.otpSent);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> verifyLoginOtp(String code) async {
    final phone = state.pendingPhone;
    if (phone == null) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final valid = await repo.verifyOtp(phone, code);
      if (!valid) {
        state = state.copyWith(isLoading: false, error: 'Código OTP inválido');
        return false;
      }
      final user = await repo.login(phone, '');
      state = AuthState(
        user: user,
        hasCompletedOnboarding: true,
        authStep: AuthStep.authenticated,
        activeMode: user.isAdmin
            ? AppMode.admin
            : (user.isSeller ? AppMode.seller : AppMode.buyer),
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> register({
    required String name,
    required String phone,
    required String password,
    required String province,
    String? email,
    bool isSeller = false,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      await repo.register(
        name: name,
        phone: phone,
        password: password,
        province: province,
        email: email,
        isSeller: isSeller,
      );
      await repo.requestOtp(phone);
      state = state.copyWith(
        isLoading: false,
        pendingPhone: phone,
        authStep: AuthStep.otpSent,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> verifyRegistrationOtp(String code) async {
    final phone = state.pendingPhone;
    if (phone == null) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final valid = await repo.verifyOtp(phone, code);
      if (!valid) {
        state = state.copyWith(isLoading: false, error: 'Código OTP inválido');
        return false;
      }
      final user = await repo.getCurrentUser();
      state = AuthState(
        user: user,
        hasCompletedOnboarding: true,
        authStep: AuthStep.authenticated,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> requestOtp(String phone) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      await repo.requestOtp(phone);
      state = state.copyWith(
        isLoading: false,
        pendingPhone: phone,
        authStep: AuthStep.otpSent,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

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
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      await repo.submitKyc(
        nuit: nuit,
        biNumber: biNumber,
        biPhotoFrontUrl: biPhotoFrontUrl,
        biPhotoBackUrl: biPhotoBackUrl,
        selfieUrl: selfieUrl,
        establishmentPhotoUrl: establishmentPhotoUrl,
        storeName: storeName,
        storeCategory: storeCategory,
      );
      final user = await repo.getCurrentUser();
      if (user != null) {
        state = state.copyWith(isLoading: false, user: user);
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void switchMode(AppMode mode) {
    final user = state.user;
    if (user == null) return;
    if (mode == AppMode.seller && !user.isSeller) return;
    if (mode == AppMode.admin && !user.isAdmin) return;
    state = state.copyWith(activeMode: mode);
  }

  Future<void> logout() async {
    final repo = _ref.read(authRepositoryProvider);
    await repo.logout();
    state = const AuthState(hasCompletedOnboarding: true, isGuest: false);
  }

  Future<void> requestPasswordResetOtp(String phone) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      await repo.requestPasswordResetOtp(phone);
      state = state.copyWith(
        isLoading: false,
        pendingPhone: phone,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<bool> verifyPasswordResetOtp(String phone, String code) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final valid = await repo.verifyPasswordResetOtp(phone, code);
      state = state.copyWith(isLoading: false);
      return valid;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> resetPassword(String newPassword) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      await repo.resetPassword(newPassword);
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> deleteAccount() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      await repo.deleteAccount();
      state = const AuthState(hasCompletedOnboarding: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void resetAuthStep() {
    state = state.copyWith(authStep: AuthStep.idle, pendingPhone: null);
  }
}
