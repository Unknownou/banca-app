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
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.trim().isEmpty) {
      throw ArgumentError('Informe o email e a password para continuar.');
    }
    state = state.copyWith(isLoading: true);
    await Future.delayed(const Duration(milliseconds: 350));
    final isAdmin = normalizedEmail == 'admin@banca.mz';
    final isSeller = normalizedEmail == 'vendedor@banca.mz' || normalizedEmail == 'seller@banca.mz';
    final user = User(
      id: isAdmin ? 'admin-demo' : (isSeller ? 's1' : 'u1'),
      name: isAdmin ? 'Administrador BANCA' : (isSeller ? 'Vendedor Demo' : 'Comprador Demo'),
      email: normalizedEmail,
      phone: '+258 84 000 0000',
      province: 'Maputo',
      isSeller: isSeller,
      isAdmin: isAdmin,
      createdAt: DateTime(2026, 1, 1),
    );
    state = AuthState(
      user: user,
      hasCompletedOnboarding: true,
      activeMode: isAdmin ? AppMode.admin : (isSeller ? AppMode.seller : AppMode.buyer),
    );
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String province,
    bool isSeller = false,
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
        isSeller: isSeller,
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
