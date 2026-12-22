import '../../core/models/wallet.dart';

abstract class WalletRepository {
  Future<Wallet> getWallet();
  Future<List<WalletTransaction>> getTransactions({int limit = 20, int offset = 0});
  Future<WalletTransaction> deposit({
    required int amountCents,
    required String phone,
    required String operator_,
  });
  Future<WalletTransaction> withdraw({
    required int amountCents,
    required String phone,
    required String operator_,
  });
  Future<Wallet> refreshBalance();
}
