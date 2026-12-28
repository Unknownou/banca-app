import 'dart:async';

import 'package:banca_app/core/models/user.dart';
import 'package:banca_app/core/providers/auth_provider.dart';
import 'package:banca_app/data/di/repositories_module.dart';
import 'package:banca_app/data/mock/repositories/mock_auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

class _SignedInRepo extends MockAuthRepository {
  @override
  Future<User?> getCurrentUser() async => makeUser();
}

void main() {
  test('an expired or revoked session signs the UI out', () async {
    final signedOut = StreamController<void>();
    final c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_SignedInRepo()),
        signedOutProvider.overrideWithValue(signedOut.stream),
      ],
    );
    addTearDown(c.dispose);
    addTearDown(signedOut.close);

    await c.read(authProvider.notifier).restore();
    expect(c.read(authProvider).isAuthenticated, isTrue);

    signedOut.add(null);
    await Future<void>.delayed(Duration.zero);

    expect(c.read(authProvider).isAuthenticated, isFalse);
    expect(c.read(authProvider).hasCompletedOnboarding, isTrue);
  });

  test('auth works without Supabase initialised', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(authProvider).isAuthenticated, isFalse);
  });
}
