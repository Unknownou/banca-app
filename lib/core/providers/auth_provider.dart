import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../models/user.dart';

enum AppMode { buyer, seller, admin }

enum AuthStep { idle, otpSent, authenticated }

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
  final String? pendingName;
  final String? pendingProvince;
  final String? error;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.hasCompletedOnboarding = false,
    this.isGuest = false,
    this.activeMode = AppMode.buyer,
    this.authStep = AuthStep.idle,
    this.pendingPhone,
    this.pendingName,
    this.pendingProvince,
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
    String? pendingName,
    String? pendingProvince,
    String? error,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      hasCompletedOnboarding: hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isGuest: isGuest ?? this.isGuest,
      activeMode: activeMode ?? this.activeMode,
      authStep: authStep ?? this.authStep,
      pendingPhone: pendingPhone ?? this.pendingPhone,
      pendingName: pendingName ?? this.pendingName,
      pendingProvince: pendingProvince ?? this.pendingProvince,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthNotifier(this._ref) : super(const AuthState());

  void enterGuestMode() {
    state = state.copyWith(hasCompletedOnboarding: true, isGuest: true);
  }

  void completeOnboarding() {
    state = state.copyWith(hasCompletedOnboarding: true);
  }

  Future<void> requestOtp({
    required String phone,
    String? name,
    String? province,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      await repo.requestOtp(phone);
      state = state.copyWith(
        isLoading: false,
        pendingPhone: phone,
        pendingName: name,
        pendingProvince: province,
        authStep: AuthStep.otpSent,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> login({
    required String phone,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final user = await repo.login(phone: phone, password: password);
      state = AuthState(
        user: user,
        hasCompletedOnboarding: true,
        authStep: AuthStep.authenticated,
        activeMode: user.isAdmin ? AppMode.admin : (user.isSeller ? AppMode.seller : AppMode.buyer),
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> verifyOtpAndRegister({
    required String code,
    required String password,
  }) async {
    final phone = state.pendingPhone;
    if (phone == null) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final user = await repo.verifyOtpAndRegister(
        phone: phone,
        code: code,
        password: password,
        name: state.pendingName,
        province: state.pendingProvince,
      );
      state = AuthState(
        user: user,
        hasCompletedOnboarding: true,
        authStep: AuthStep.authenticated,
        activeMode: user.isAdmin ? AppMode.admin : (user.isSeller ? AppMode.seller : AppMode.buyer),
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> updateProfile(User updatedUser) async {
    final currentUser = state.user;
    if (currentUser == null || currentUser.id != updatedUser.id) return false;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final savedUser = await _ref.read(authRepositoryProvider).updateProfile(updatedUser);
      state = state.copyWith(user: savedUser, isLoading: false, error: null);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<String> uploadAvatar({
    required String filePath,
    required String contentType,
    required String extension,
  }) {
    return _ref.read(authRepositoryProvider).uploadAvatar(
      filePath: filePath,
      contentType: contentType,
      extension: extension,
    );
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
    state = state.copyWith(
      authStep: AuthStep.idle,
      pendingPhone: null,
      pendingName: null,
      pendingProvince: null,
    );
  }
}
