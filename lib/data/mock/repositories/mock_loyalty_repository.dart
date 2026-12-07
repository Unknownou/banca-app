import '../../repositories/loyalty_repository.dart';

class MockLoyaltyRepository implements LoyaltyRepository {
  final List<LoyaltyTransactionData> _history = [
    LoyaltyTransactionData(
      description: 'Compra #BNC-2026-0042',
      points: 350,
      date: DateTime.now().subtract(const Duration(days: 2)),
      isEarned: true,
    ),
    LoyaltyTransactionData(
      description: 'Compra #BNC-2026-0038',
      points: 200,
      date: DateTime.now().subtract(const Duration(days: 7)),
      isEarned: true,
    ),
    LoyaltyTransactionData(
      description: 'Avaliação de produto',
      points: 50,
      date: DateTime.now().subtract(const Duration(days: 10)),
      isEarned: true,
    ),
    LoyaltyTransactionData(
      description: 'Compra #BNC-2026-0035',
      points: 450,
      date: DateTime.now().subtract(const Duration(days: 15)),
      isEarned: true,
    ),
    LoyaltyTransactionData(
      description: 'Cupão resgatado: 10% DESC',
      points: -200,
      date: DateTime.now().subtract(const Duration(days: 20)),
      isEarned: false,
    ),
    LoyaltyTransactionData(
      description: 'Registo na plataforma',
      points: 100,
      date: DateTime.now().subtract(const Duration(days: 30)),
      isEarned: true,
    ),
    LoyaltyTransactionData(
      description: 'Primeira compra',
      points: 300,
      date: DateTime.now().subtract(const Duration(days: 28)),
      isEarned: true,
    ),
  ];

  int _points = 1250;

  @override
  Future<LoyaltyData> getLoyaltyData(String userId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return LoyaltyData(
      points: _points,
      tier: _calculateTier(_points),
      history: List.unmodifiable(_history),
    );
  }

  @override
  Future<void> addPoints(String userId, int points, String description) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _points += points;
    _history.insert(
      0,
      LoyaltyTransactionData(
        description: description,
        points: points,
        date: DateTime.now(),
        isEarned: true,
      ),
    );
  }

  @override
  Future<void> redeemPoints(
    String userId,
    int points,
    String description,
  ) async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (_points < points) throw Exception('Pontos insuficientes');
    _points -= points;
    _history.insert(
      0,
      LoyaltyTransactionData(
        description: description,
        points: -points,
        date: DateTime.now(),
        isEarned: false,
      ),
    );
  }

  String _calculateTier(int points) {
    if (points >= 5000) return 'Ouro';
    if (points >= 2500) return 'Prata';
    return 'Bronze';
  }
}
