import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/tr.dart';
import '../../core/location/current_location.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_snackbar.dart';
import 'logistics_api.dart';

/// The number the administration staffs; no button while there is none.
final emergencyPhoneProvider = FutureProvider.autoDispose<String?>((ref) async {
  try {
    return await ApiClient.client.rpc('emergency_phone') as String?;
  } catch (_) {
    return null;
  }
});

class EmergencyButton extends ConsumerWidget {
  const EmergencyButton({super.key});

  Future<void> _call(BuildContext context, String phone) async {
    // the call comes first; telling the administration must not delay it
    await launchUrl(Uri(scheme: 'tel', path: phone));
    ({double lat, double lng})? at;
    try {
      at = await currentLocation();
    } catch (_) {
      // the alert goes without a position
    }
    final error = await logisticsCall('courier_emergency', {
      'p_lat': at?.lat,
      'p_lng': at?.lng,
    });
    if (context.mounted && error == null) {
      AppSnackbar.success(context, 'A administração foi avisada.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phone = ref.watch(emergencyPhoneProvider).valueOrNull;
    if (phone == null || phone.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
        onPressed: () => _call(context, phone),
        icon: const Icon(Icons.sos),
        label: const TrText('Emergência'),
      ),
    );
  }
}

/// Everything that happened in one delivery.
Future<void> showJobDetail(BuildContext context, String jobId) async {
  final Map<String, dynamic>? d;
  try {
    d = await ApiClient.client.rpc(
      'courier_job_detail',
      params: {'p_job': jobId},
    ) as Map<String, dynamic>?;
  } catch (_) {
    if (context.mounted) {
      AppSnackbar.error(context, 'Sem ligação. Tente novamente.');
    }
    return;
  }
  if (d == null || !context.mounted) return;
  final job = d;
  Widget line(String label, Object? value) => value == null || '$value'.isEmpty
      ? const SizedBox.shrink()
      : ListTile(dense: true, title: TrText(label), subtitle: Text('$value'));
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          line('Loja', job['store']),
          line('Endereço de recolha', job['store_address']),
          line('Cliente', job['customer']),
          line('Endereço de entrega', job['address']),
          line('Valor a receber', '${job['pay']} MT'),
          line('Carga', '${job['kg']} kg · ${job['items']}'),
          line('Aceite', formatWhen(job['accepted_at'] as String?)),
          line('Recolhida', formatWhen(job['picked_up_at'] as String?)),
          line('Entregue', formatWhen(job['delivered_at'] as String?)),
          for (final e in (job['events'] as List? ?? const []))
            ListTile(
              dense: true,
              leading: const Icon(Icons.circle, size: 10),
              title: TrText(deliveryStatusLabels[e['status']] ?? ''),
              subtitle: Text(
                [
                  formatWhen(e['at'] as String),
                  if (e['note'] != null) e['note'],
                ].join(' · '),
              ),
            ),
        ],
      ),
    ),
  );
}
