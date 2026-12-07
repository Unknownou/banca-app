import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/di/repositories_module.dart';
import '../models/user.dart';

enum AppMode { buyer, seller, admin }

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

class AuthState {
  final User? user;
  final bool isLoading;
  final bool hasCompletedOnboarding;
  final AppMode activeMode;
  final String? error;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.hasCompletedOnboarding = false,
    this.activeMode = AppMode.buyer,
    this.error,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    User? user,
    bool? isLoading,
    bool? hasCompletedOnboarding,
    AppMode? activeMode,
    String? error,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      activeMode: activeMode ?? this.activeMode,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthNotifier(this._ref) : super(const AuthState());

  void completeOnboarding() {
    state = state.copyWith(hasCompletedOnboarding: true);
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final user = await repo.login(email, password);
      state = AuthState(
        user: user,
        hasCompletedOnboarding: true,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String province,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final user = await repo.register(
        name: name,
        email: email,
        phone: phone,
        password: password,
        province: province,
      );
      state = AuthState(
        user: user,
        hasCompletedOnboarding: true,
      );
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
    state = const AuthState(hasCompletedOnboarding: true);
  }
}
