import '../../core/models/wallet.dart';

abstract class WalletRepository {
  Future<Wallet> getWallet();
  Future<List<WalletTransaction>> getTransactions({int limit = 20, int offset = 0});

  /// Starts a Paysuite collection. The operator is derived from [phone]
  /// server-side; the balance only moves when Paysuite confirms.
  Future<DepositResult> deposit({
    required int amountCents,
    required String phone,
  });

  /// Requests a Paysuite payout. Funds are held immediately and returned
  /// if the payout fails.
  Future<WithdrawResult> withdraw({
    required int amountCents,
    required String phone,
    String? holder,
  });

  Future<Wallet> refreshBalance();
}
