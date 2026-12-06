import 'package:flutter_riverpod/flutter_riverpod.dart';

class LoyaltyState {
  final int points;
  final String tier;
  final List<LoyaltyTransaction> history;

  const LoyaltyState({this.points = 1250, this.tier = 'Prata', this.history = const []});

  int get nextTierPoints {
    switch (tier) {
      case 'Bronze': return 500;
      case 'Prata': return 2500;
      case 'Ouro': return 5000;
      default: return 10000;
    }
  }

  String get nextTier {
    switch (tier) {
      case 'Bronze': return 'Prata';
      case 'Prata': return 'Ouro';
      case 'Ouro': return 'Platina';
      default: return 'Máximo';
    }
  }

  double get tierProgress => points / nextTierPoints;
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

final loyaltyProvider = StateNotifierProvider<LoyaltyNotifier, LoyaltyState>((ref) {
  return LoyaltyNotifier();
});

class LoyaltyNotifier extends StateNotifier<LoyaltyState> {
  LoyaltyNotifier() : super(LoyaltyState(
    points: 1250,
    tier: 'Prata',
    history: [
      LoyaltyTransaction(description: 'Compra #BNC-2026-0042', points: 350, date: DateTime.now().subtract(const Duration(days: 2)), isEarned: true),
      LoyaltyTransaction(description: 'Compra #BNC-2026-0038', points: 200, date: DateTime.now().subtract(const Duration(days: 7)), isEarned: true),
      LoyaltyTransaction(description: 'Avaliação de produto', points: 50, date: DateTime.now().subtract(const Duration(days: 10)), isEarned: true),
      LoyaltyTransaction(description: 'Compra #BNC-2026-0035', points: 450, date: DateTime.now().subtract(const Duration(days: 15)), isEarned: true),
      LoyaltyTransaction(description: 'Cupão resgatado: 10% DESC', points: -200, date: DateTime.now().subtract(const Duration(days: 20)), isEarned: false),
      LoyaltyTransaction(description: 'Registo na plataforma', points: 100, date: DateTime.now().subtract(const Duration(days: 30)), isEarned: true),
      LoyaltyTransaction(description: 'Primeira compra', points: 300, date: DateTime.now().subtract(const Duration(days: 28)), isEarned: true),
    ],
  ));

  void addPoints(int points, String description) {
    state = LoyaltyState(
      points: state.points + points,
      tier: _calculateTier(state.points + points),
      history: [
        LoyaltyTransaction(description: description, points: points, date: DateTime.now(), isEarned: true),
        ...state.history,
      ],
    );
  }

  void redeemPoints(int points, String description) {
    if (state.points < points) return;
    state = LoyaltyState(
      points: state.points - points,
      tier: _calculateTier(state.points - points),
      history: [
        LoyaltyTransaction(description: description, points: -points, date: DateTime.now(), isEarned: false),
        ...state.history,
      ],
    );
  }

  String _calculateTier(int points) {
    if (points >= 5000) return 'Ouro';
    if (points >= 2500) return 'Prata';
    return 'Bronze';
  }
}
