import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/ad.dart';
import '../../../core/network/api_client.dart';
import '../../repositories/ads_repository.dart';

class SupabaseAdsRepository implements AdsRepository {
  SupabaseClient get _client => ApiClient.client;

  @override
  Future<AdRequest> requestPromotion({
    required AdType adType,
    String? productId,
    required String goal,
    String? notes,
  }) async {
    final userId = ApiClient.auth.currentUser?.id;
    if (userId == null) throw Exception('Utilizador não autenticado');

    if (adType == AdType.product && (productId == null || productId.isEmpty)) {
      throw Exception('Escolha o produto que quer destacar');
    }

    // The request reaches the administration through support, so it lands in
    // the same queue as everything else they answer.
    final ticket = await _client
        .from('support_tickets')
        .insert({
          'user_id': userId,
          'subject': 'Pedido de anúncio patrocinado — ${adType.label}',
          'description':
              goal + (notes != null && notes.isNotEmpty ? '\n\n$notes' : ''),
          'category': 'publicidade',
          'status': 'open',
          'priority': 'normal',
        })
        .select('id')
        .single();

    final data = await _client
        .from('ad_requests')
        .insert({
          'seller_id': userId,
          'ticket_id': ticket['id'],
          'ad_type': adType.dbValue,
          'product_id': productId,
          'goal': goal,
          'notes': notes,
          'status': 'pending',
        })
        .select('*, product:product_id(name)')
        .single();

    return AdRequest.fromJson(data);
  }

  @override
  Future<List<AdRequest>> myRequests() async {
    final userId = ApiClient.auth.currentUser?.id;
    if (userId == null) return [];

    final data = await _client
        .from('ad_requests')
        .select('*, product:product_id(name)')
        .eq('seller_id', userId)
        .order('created_at', ascending: false);

    return (data as List)
        .map((e) => AdRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<SponsoredAd>> sponsoredFor(
    String placement, {
    int limit = 10,
  }) async {
    final data = await _client.rpc(
      'get_sponsored_ads_v2',
      params: {'p_placement': placement, 'p_limit': limit},
    );

    return (data as List? ?? [])
        .map((e) => SponsoredAd.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> recordEvent(String campaignId, {required bool clicked}) async {
    try {
      await _client.from('ad_events').insert({
        'campaign_id': campaignId,
        'kind': clicked ? 'click' : 'impression',
        'user_id': ApiClient.auth.currentUser?.id,
      });
    } catch (_) {
      // Statistics must never break a screen.
    }
  }
}
