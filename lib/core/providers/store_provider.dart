import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env_config.dart';
import '../network/api_client.dart';
import 'auth_provider.dart';

class Store {
  final String id;
  final String name;
  final String? logoUrl;
  final bool verified;

  const Store({
    required this.id,
    required this.name,
    this.logoUrl,
    this.verified = false,
  });

  factory Store.fromJson(Map<String, dynamic> j) => Store(
    id: j['profile_id'] as String,
    name: j['store_name'] as String,
    logoUrl: j['store_photo_url'] as String?,
    verified: j['verified'] as bool? ?? false,
  );
}

/// The real stores; empty until sellers are approved.
final storesProvider = FutureProvider<List<Store>>((ref) async {
  if (EnvConfig.current.useMockData) return const [];
  final rows = await ApiClient.client
      .from('seller_profile')
      .select('profile_id, store_name, store_photo_url, verified')
      .order('created_at', ascending: false)
      .limit(50);
  return rows.map(Store.fromJson).toList();
});

/// Whether the signed-in seller's own store has been verified.
final mySellerVerifiedProvider = FutureProvider.autoDispose<bool>((ref) async {
  final id = ref.watch(currentUserIdProvider);
  if (id == null || EnvConfig.current.useMockData) return false;
  final row = await ApiClient.client
      .from('seller_profile')
      .select('verified')
      .eq('profile_id', id)
      .maybeSingle();
  return row?['verified'] == true;
});
