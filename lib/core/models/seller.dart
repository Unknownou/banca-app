class Seller {
  final String id;
  final String storeName;
  final String? logoUrl;
  final bool isVerified;
  final double totalSalesToday;
  final int totalOrdersToday;
  final double salesGrowthPercent;
  final double ordersGrowthPercent;
  final double commissionRate;
  final double balance;
  final DateTime createdAt;

  const Seller({
    required this.id,
    required this.storeName,
    this.logoUrl,
    this.isVerified = false,
    this.totalSalesToday = 0,
    this.totalOrdersToday = 0,
    this.salesGrowthPercent = 0,
    this.ordersGrowthPercent = 0,
    this.commissionRate = 0.15,
    this.balance = 0,
    required this.createdAt,
  });

  String get formattedSalesToday =>
      '${totalSalesToday.toStringAsFixed(0)} MT';
  String get formattedBalance => '${balance.toStringAsFixed(0)} MT';
}
