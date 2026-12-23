import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/di/repositories_module.dart';
import '../models/wallet.dart';

final walletProvider = FutureProvider.autoDispose<Wallet>((ref) async {
  return ref.watch(walletRepositoryProvider).getWallet();
});

final walletTransactionsProvider =
    FutureProvider.autoDispose<List<WalletTransaction>>((ref) async {
      return ref.watch(walletRepositoryProvider).getTransactions(limit: 50);
    });
