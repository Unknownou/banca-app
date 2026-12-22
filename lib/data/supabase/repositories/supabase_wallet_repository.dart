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
  Future<WalletTransaction> deposit({
    required int amountCents,
    required String phone,
    required String operator_,
  }) async {
    final wallet = await getWallet();
    final feeCents = (amountCents * 0.03).round();
    final netCents = amountCents - feeCents;

    final data = await _client
        .from('wallet_transactions')
        .insert({
          'wallet_id': wallet.id,
          'type': 'deposit',
          'amount_cents': amountCents,
          'fee_cents': feeCents,
          'net_amount_cents': netCents,
          'status': 'pending',
          'phone': phone,
          'operator': operator_,
          'description': 'Depósito via $operator_',
        })
        .select()
        .single();
    return WalletTransaction.fromJson(data);
  }

  @override
  Future<WalletTransaction> withdraw({
    required int amountCents,
    required String phone,
    required String operator_,
  }) async {
    final wallet = await getWallet();
    if (wallet.balanceCents < amountCents) {
      throw Exception('Saldo insuficiente');
    }

    final data = await _client
        .from('wallet_transactions')
        .insert({
          'wallet_id': wallet.id,
          'type': 'withdrawal',
          'amount_cents': amountCents,
          'fee_cents': 0,
          'net_amount_cents': amountCents,
          'status': 'pending',
          'phone': phone,
          'operator': operator_,
          'description': 'Levantamento via $operator_',
        })
        .select()
        .single();
    return WalletTransaction.fromJson(data);
  }

  @override
  Future<Wallet> refreshBalance() async {
    return getWallet();
  }
}
