import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';

class LoyaltyState {
  final int points;
  final String tier;
  final List<LoyaltyTransaction> history;

  const LoyaltyState({
    this.points = 0,
    this.tier = 'Bronze',
    this.history = const [],
  });

  int get nextTierPoints {
    switch (tier) {
      case 'Bronze':
        return 500;
      case 'Prata':
        return 2500;
      case 'Ouro':
        return 5000;
      default:
        return 10000;
    }
  }

  String get nextTier {
    switch (tier) {
      case 'Bronze':
        return 'Prata';
      case 'Prata':
        return 'Ouro';
      case 'Ouro':
        return 'Platina';
      default:
        return 'Máximo';
    }
  }

  double get tierProgress => nextTierPoints > 0 ? points / nextTierPoints : 1.0;
}

class LoyaltyTransaction {
  final String description;
  final int points;
  final DateTime date;
  final bool isEarned;

  const LoyaltyTransaction({
    required this.description,
    required this.points,
    required this.date,
    required this.isEarned,
  });
}

final loyaltyProvider = StateNotifierProvider<LoyaltyNotifier, LoyaltyState>((
  ref,
) {
  return LoyaltyNotifier(ref);
});

class LoyaltyNotifier extends StateNotifier<LoyaltyState> {
  final Ref _ref;

  LoyaltyNotifier(this._ref) : super(const LoyaltyState()) {
    loadLoyalty('u1');
  }

  Future<void> loadLoyalty(String userId) async {
    final repo = _ref.read(loyaltyRepositoryProvider);
    final data = await repo.getLoyaltyData(userId);
    state = LoyaltyState(
      points: data.points,
      tier: data.tier,
      history: data.history
          .map(
            (t) => LoyaltyTransaction(
              description: t.description,
              points: t.points,
              date: t.date,
              isEarned: t.isEarned,
            ),
          )
          .toList(),
    );
  }

  Future<void> addPoints(int points, String description) async {
    final repo = _ref.read(loyaltyRepositoryProvider);
    await repo.addPoints('u1', points, description);
    await loadLoyalty('u1');
  }

  Future<void> redeemPoints(int points, String description) async {
    if (state.points < points) return;
    final repo = _ref.read(loyaltyRepositoryProvider);
    await repo.redeemPoints('u1', points, description);
    await loadLoyalty('u1');
  }
}
