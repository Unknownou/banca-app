import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/wallet.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/wallet_repository.dart';

class SupabaseWalletRepository implements WalletRepository {
  SupabaseClient get _client => ApiClient.client;
  String get _userId => ApiClient.auth.currentUser!.id;

  @override
  Future<Wallet> getWallet() async {
    final data = await _client
        .from('wallets')
        .select()
        .eq('user_id', _userId)
        .single();
    return Wallet.fromJson(data);
  }

  @override
  Future<List<WalletTransaction>> getTransactions({
    int limit = 20,
    int offset = 0,
  }) async {
    final wallet = await getWallet();
    final data = await _client
        .from('wallet_transactions')
        .select()
        .eq('wallet_id', wallet.id)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);
    return (data as List)
        .map((e) => WalletTransaction.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<DepositResult> deposit({
    required int amountCents,
    required String phone,
  }) async {
    final response = await _client.functions.invoke(
      'paysuite-deposit',
      body: {'amount_cents': amountCents, 'phone': phone},
    );

    final data = response.data as Map<String, dynamic>?;
    if (response.status != 200 || data == null || data['success'] != true) {
      throw Exception(data?['error'] ?? 'Falha ao iniciar o depósito');
    }
    return DepositResult.fromJson(data);
  }

  @override
  Future<WithdrawResult> withdraw({
    required int amountCents,
    required String phone,
    String? holder,
  }) async {
    final response = await _client.functions.invoke(
      'paysuite-withdraw',
      body: {
        'amount_cents': amountCents,
        'phone': phone,
        if (holder != null && holder.isNotEmpty) 'holder': holder,
      },
    );

    final data = response.data as Map<String, dynamic>?;
    if (response.status != 200 || data == null || data['success'] != true) {
      throw Exception(data?['error'] ?? 'Falha ao solicitar o levantamento');
    }
    return WithdrawResult.fromJson(data);
  }

  @override
  Future<Wallet> refreshBalance() async {
    return getWallet();
  }
}
