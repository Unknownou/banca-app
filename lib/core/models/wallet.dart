import '../extensions/meticais.dart';

enum TransactionType {
  deposit,
  withdrawal,
  purchase,
  sale,
  commission,
  deliveryFee,
  escrowHold,
  escrowRelease,
  refund,
}

enum TransactionStatus { pending, completed, failed, refunded }

enum EscrowStatus { held, released, autoReleased, disputed, refunded }

class Wallet {
  final String id;
  final String userId;
  final int balanceCents;
  final String currency;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Wallet({
    required this.id,
    required this.userId,
    this.balanceCents = 0,
    this.currency = 'MZN',
    required this.createdAt,
    required this.updatedAt,
  });

  double get balance => balanceCents / 100;
  String get formattedBalance => Meticais(balance).formatted;

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      balanceCents: json['balance_cents'] as int? ?? 0,
      currency: json['currency'] as String? ?? 'MZN',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'balance_cents': balanceCents,
    'currency': currency,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };
}

class WalletTransaction {
  final String id;
  final String walletId;
  final TransactionType type;
  final int amountCents;
  final int feeCents;
  final int netAmountCents;
  final TransactionStatus status;
  final String? paysuiteRef;
  final String? orderId;
  final String description;
  final DateTime createdAt;

  const WalletTransaction({
    required this.id,
    required this.walletId,
    required this.type,
    required this.amountCents,
    this.feeCents = 0,
    required this.netAmountCents,
    this.status = TransactionStatus.pending,
    this.paysuiteRef,
    this.orderId,
    required this.description,
    required this.createdAt,
  });

  double get amount => amountCents / 100;
  double get fee => feeCents / 100;
  double get netAmount => netAmountCents / 100;
  String get formattedAmount => Meticais(amount).formatted;
  String get formattedFee => Meticais(fee).formatted;
  String get formattedNet => Meticais(netAmount).formatted;

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] as String,
      walletId: json['wallet_id'] as String,
      type: TransactionType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => TransactionType.deposit,
      ),
      amountCents: json['amount_cents'] as int? ?? 0,
      feeCents: json['fee_cents'] as int? ?? 0,
      netAmountCents: json['net_amount_cents'] as int? ?? 0,
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => TransactionStatus.pending,
      ),
      paysuiteRef: json['paysuite_ref'] as String?,
      orderId: json['order_id'] as String?,
      description: json['description'] as String? ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'wallet_id': walletId,
    'type': type.name,
    'amount_cents': amountCents,
    'fee_cents': feeCents,
    'net_amount_cents': netAmountCents,
    'status': status.name,
    'paysuite_ref': paysuiteRef,
    'order_id': orderId,
    'description': description,
    'created_at': createdAt.toIso8601String(),
  };
}

/// Outcome of a Paysuite deposit request. The wallet is only credited once
/// Paysuite confirms the payment through the webhook, so [netAmountCents]
/// is what will arrive, not what has arrived.
class DepositResult {
  final String transactionId;
  final String reference;
  final String? checkoutUrl;
  final int amountCents;
  final int feeCents;
  final int netAmountCents;
  final String method;
  final String message;

  const DepositResult({
    required this.transactionId,
    required this.reference,
    this.checkoutUrl,
    required this.amountCents,
    required this.feeCents,
    required this.netAmountCents,
    required this.method,
    required this.message,
  });

  factory DepositResult.fromJson(Map<String, dynamic> json) {
    return DepositResult(
      transactionId: json['transaction_id'] as String,
      reference: json['reference'] as String? ?? '',
      checkoutUrl: json['checkout_url'] as String?,
      amountCents: json['amount_cents'] as int? ?? 0,
      feeCents: json['fee_cents'] as int? ?? 0,
      netAmountCents: json['net_amount_cents'] as int? ?? 0,
      method: json['method'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

class WithdrawResult {
  final String transactionId;
  final String reference;
  final int amountCents;
  final String method;
  final String message;

  const WithdrawResult({
    required this.transactionId,
    required this.reference,
    required this.amountCents,
    required this.method,
    required this.message,
  });

  factory WithdrawResult.fromJson(Map<String, dynamic> json) {
    return WithdrawResult(
      transactionId: json['transaction_id'] as String,
      reference: json['reference'] as String? ?? '',
      amountCents: json['amount_cents'] as int? ?? 0,
      method: json['method'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

class Escrow {
  final String id;
  final String orderId;
  final String buyerWalletId;
  final String sellerWalletId;
  final int amountCents;
  final int commissionCents;
  final int paysuiteFeeCents;
  final int sellerAmountCents;
  final EscrowStatus status;
  final DateTime createdAt;
  final DateTime? releasedAt;
  final DateTime autoReleaseAt;

  const Escrow({
    required this.id,
    required this.orderId,
    required this.buyerWalletId,
    required this.sellerWalletId,
    required this.amountCents,
    required this.commissionCents,
    required this.paysuiteFeeCents,
    required this.sellerAmountCents,
    required this.status,
    required this.createdAt,
    this.releasedAt,
    required this.autoReleaseAt,
  });

  double get amount => amountCents / 100;
  String get formattedAmount => Meticais(amount).formatted;

  factory Escrow.fromJson(Map<String, dynamic> json) {
    return Escrow(
      id: json['id'] as String,
      orderId: json['order_id'] as String,
      buyerWalletId: json['buyer_wallet_id'] as String,
      sellerWalletId: json['seller_wallet_id'] as String,
      amountCents: json['amount_cents'] as int? ?? 0,
      commissionCents: json['commission_cents'] as int? ?? 0,
      paysuiteFeeCents: json['paysuite_fee_cents'] as int? ?? 0,
      sellerAmountCents: json['seller_amount_cents'] as int? ?? 0,
      status: EscrowStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => EscrowStatus.held,
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
      releasedAt: json['released_at'] != null
          ? DateTime.parse(json['released_at'] as String)
          : null,
      autoReleaseAt: DateTime.parse(json['auto_release_at'] as String),
    );
  }
}
