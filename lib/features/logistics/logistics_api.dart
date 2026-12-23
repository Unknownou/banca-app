import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env_config.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/auth_provider.dart';

/// 'delivery' or 'pickup', chosen at checkout.
final fulfilmentProvider = StateProvider<String>((ref) => 'delivery');

/// Fulfilment, handover code, courier and timeline of one order.
final trackingProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>?, String>((ref, orderId) async {
      if (EnvConfig.current.useMockData) return null;
      final data = await ApiClient.client.rpc(
        'order_tracking',
        params: {'p_purchase': orderId},
      );
      final claim = await ApiClient.client.rpc(
        'order_claim',
        params: {'p_purchase': orderId},
      );
      return {...data as Map<String, dynamic>, 'claim': claim};
    });

/// The signed-in user's courier application, if any.
final myCourierProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((
  ref,
) async {
  final user = ref.watch(authProvider).user;
  if (user == null || EnvConfig.current.useMockData) return null;
  return ApiClient.client
      .from('courier')
      .select()
      .eq('profile_id', user.id)
      .maybeSingle();
});

/// Deliveries waiting for a courier, and the ones this courier took.
final courierJobsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  if (EnvConfig.current.useMockData) return {'open': [], 'mine': []};
  final data = await ApiClient.client.rpc('courier_jobs');
  return data as Map<String, dynamic>;
});

/// Runs a server action; returns the message to show when it was refused.
Future<String?> logisticsCall(String fn, Map<String, dynamic> params) async {
  try {
    final result = await ApiClient.client.rpc(fn, params: params);
    return result is String ? result : null;
  } on PostgrestException catch (e) {
    return e.message;
  } catch (_) {
    return 'Sem ligação. Tente novamente.';
  }
}

/// Stores a courier document in the private bucket and returns its path.
Future<String> uploadCourierDocument(String name, Uint8List bytes) async {
  final uid = ApiClient.auth.currentUser!.id;
  final path =
      '$uid/courier-${DateTime.now().millisecondsSinceEpoch}-$name.jpg';
  await ApiClient.client.storage
      .from('kyc-documents')
      .uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
  return path;
}

const deliveryStatusLabels = {
  'searching': 'À procura de estafeta',
  'accepted': 'Estafeta a caminho da loja',
  'picked_up': 'Encomenda com o estafeta',
  'in_transit': 'Em trânsito',
  'delivered': 'Entregue',
  'cancelled': 'Cancelada',
};

String formatWhen(String? iso) {
  if (iso == null) return '';
  final d = DateTime.parse(iso).toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
}
