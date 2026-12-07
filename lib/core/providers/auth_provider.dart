import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';

enum AppMode { buyer, seller, admin }

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

class AuthState {
  final User? user;
  final bool isLoading;
  final bool hasCompletedOnboarding;
  final AppMode activeMode;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.hasCompletedOnboarding = false,
    this.activeMode = AppMode.buyer,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    User? user,
    bool? isLoading,
    bool? hasCompletedOnboarding,
    AppMode? activeMode,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      activeMode: activeMode ?? this.activeMode,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  void completeOnboarding() {
    state = state.copyWith(hasCompletedOnboarding: true);
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true);
    await Future.delayed(const Duration(seconds: 1));
    state = AuthState(
      user: User(
        id: 'u1',
        name: 'João Silva',
        email: email,
        phone: '+258 84 123 4567',
        province: 'Maputo',
        isSeller: true,
        isAdmin: true,
        createdAt: DateTime(2026, 1, 1),
      ),
      hasCompletedOnboarding: true,
    );
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String province,
  }) async {
    state = state.copyWith(isLoading: true);
    await Future.delayed(const Duration(seconds: 1));
    state = AuthState(
      user: User(
        id: 'u_new',
        name: name,
        email: email,
        phone: phone,
        province: province,
        createdAt: DateTime.now(),
      ),
      hasCompletedOnboarding: true,
    );
  }

  void switchMode(AppMode mode) {
    final user = state.user;
    if (user == null) return;
    if (mode == AppMode.seller && !user.isSeller) return;
    if (mode == AppMode.admin && !user.isAdmin) return;
    state = state.copyWith(activeMode: mode);
  }

  void logout() {
    state = const AuthState(hasCompletedOnboarding: true);
  }
}
