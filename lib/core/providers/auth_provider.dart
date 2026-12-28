import '../errors/friendly_error.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

import '../../data/di/repositories_module.dart';
import '../config/env_config.dart';
import '../models/seller_application.dart';
import '../models/user.dart';
import '../network/api_client.dart';

enum AppMode { buyer, seller }

enum AuthStep { idle, otpSent, authenticated }

/// Fires when Supabase drops the session: sign-out, expiry or revocation.
/// Empty with mock data or without a backend (tests).
final signedOutProvider = Provider<Stream<void>>((ref) {
  if (EnvConfig.current.useMockData) return const Stream.empty();
  try {
    return ApiClient.auth.onAuthStateChange
        .where((change) => change.event == AuthChangeEvent.signedOut)
        .map((_) {});
  } catch (_) {
    return const Stream.empty();
  }
});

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
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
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
  late final StreamSubscription<void> _signedOut;

  AuthNotifier(this._ref) : super(const AuthState()) {
    _signedOut = _ref
        .read(signedOutProvider)
        .listen(
          (_) => _onSignedOut(),
          // a failed token refresh arrives as a stream error; signedOut follows
          // if the session is really gone
          onError: (Object _) {},
        );
  }

  void _onSignedOut() {
    // nothing to drop for guests, or while an account is still being created
    if (!mounted || state.user == null) return;
    state = const AuthState(hasCompletedOnboarding: true);
  }

  @override
  void dispose() {
    _signedOut.cancel();
    super.dispose();
  }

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
      state = state.copyWith(isLoading: false, error: friendlyError(e));
    }
  }

  Future<bool> login({required String phone, required String password}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final user = await repo.login(phone: phone, password: password);
      state = AuthState(
        user: user,
        hasCompletedOnboarding: true,
        authStep: AuthStep.authenticated,
        activeMode: user.isSeller ? AppMode.seller : AppMode.buyer,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: friendlyError(e));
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
        activeMode: user.isSeller ? AppMode.seller : AppMode.buyer,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: friendlyError(e));
      return false;
    }
  }

  /// Reloads the account: on start-up, and to see a review decision.
  Future<void> restore() async {
    try {
      final user = await _ref.read(authRepositoryProvider).getCurrentUser();
      if (user == null || !mounted) return;
      state = AuthState(
        user: user,
        hasCompletedOnboarding: true,
        authStep: AuthStep.authenticated,
        activeMode: user.isSeller ? AppMode.seller : AppMode.buyer,
      );
    } catch (_) {
      // no network or no session: stay signed out
    }
  }

  /// Creates the account (when a code is given) and sends the application.
  /// The state changes only at the end, so the router does not move away
  /// while documents are still uploading.
  Future<String?> applyAsSeller(
    SellerApplication application, {
    String? code,
    String? password,
  }) async {
    final repo = _ref.read(authRepositoryProvider);
    final phone = state.pendingPhone;
    final name = state.pendingName;
    final province = state.pendingProvince;
    state = state.copyWith(isLoading: true, error: null);
    String? failure;
    try {
      if (code != null) {
        await repo.verifyOtpAndRegister(
          phone: phone!,
          code: code,
          password: password!,
          name: name,
          province: province,
        );
      }
      await repo.submitKyc(application);
    } catch (e) {
      failure = e.toString().replaceFirst('Exception: ', '');
    }
    state = state.copyWith(isLoading: false);
    await restore();
    return failure;
  }

  Future<void> updateProfile(User updatedUser) async {
    final current = state.user;
    if (current == null || current.id != updatedUser.id)
      throw StateError('Sessão inválida.');
    state = state.copyWith(isLoading: true, error: null);
    try {
      final saved = await _ref
          .read(authRepositoryProvider)
          .updateProfile(
            updatedUser.copyWith(id: current.id, phone: current.phone),
          );
      state = state.copyWith(user: saved, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: friendlyError(e));
      rethrow;
    }
  }

  void switchMode(AppMode mode) {
    final user = state.user;
    if (user == null) return;
    if (mode == AppMode.seller && !user.isSeller) return;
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
      state = state.copyWith(isLoading: false, error: friendlyError(e));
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

/// O id de quem está autenticado, ou `null` sem sessão.
///
/// Tudo o que é de uma pessoa (notificações, carrinho, encomendas...) tem de
/// depender disto, para se refazer quando a conta muda. Um provider que guarda o
/// resultado em memória sem olhar para quem está autenticado mostra a conta
/// seguinte o que era da anterior, até alguém o invalidar.
final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(authProvider.select((a) => a.user?.id)),
);
