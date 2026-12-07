import '../extensions/meticais.dart';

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

  factory Seller.fromJson(Map<String, dynamic> json) {
    return Seller(
      id: json['id'] as String,
      storeName: json['store_name'] as String,
      logoUrl: json['logo_url'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      totalSalesToday: (json['total_sales_today'] as num?)?.toDouble() ?? 0,
      totalOrdersToday: json['total_orders_today'] as int? ?? 0,
      salesGrowthPercent:
          (json['sales_growth_percent'] as num?)?.toDouble() ?? 0,
      ordersGrowthPercent:
          (json['orders_growth_percent'] as num?)?.toDouble() ?? 0,
      commissionRate: (json['commission_rate'] as num?)?.toDouble() ?? 0.15,
      balance: (json['balance'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'store_name': storeName,
      'logo_url': logoUrl,
      'is_verified': isVerified,
      'total_sales_today': totalSalesToday,
      'total_orders_today': totalOrdersToday,
      'sales_growth_percent': salesGrowthPercent,
      'orders_growth_percent': ordersGrowthPercent,
      'commission_rate': commissionRate,
      'balance': balance,
      'created_at': createdAt.toIso8601String(),
    };
  }

  String get formattedSalesToday => Meticais(totalSalesToday).formatted;
  String get formattedBalance => Meticais(balance).formatted;
}
