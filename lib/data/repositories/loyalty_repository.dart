abstract class LoyaltyRepository {
  Future<LoyaltyData> getLoyaltyData(String userId);
  Future<void> addPoints(String userId, int points, String description);
  Future<void> redeemPoints(String userId, int points, String description);
}

class LoyaltyData {
  final int points;
  final String tier;
  final List<LoyaltyTransactionData> history;

  const LoyaltyData({
    required this.points,
    required this.tier,
    required this.history,
  });
}

class LoyaltyTransactionData {
  final String description;
  final int points;
  final DateTime date;
  final bool isEarned;

  const LoyaltyTransactionData({
    required this.description,
    required this.points,
    required this.date,
    required this.isEarned,
  });
}
