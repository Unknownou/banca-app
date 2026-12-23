import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/models/ad.dart';
import '../../../data/di/repositories_module.dart';

final _homeBannersProvider = FutureProvider.autoDispose<List<SponsoredAd>>((
  ref,
) {
  return ref.watch(adsRepositoryProvider).sponsoredFor('home_banner', limit: 1);
});

/// The paid home-page banner. Takes no space when there is no live campaign.
class SponsoredBanner extends ConsumerStatefulWidget {
  const SponsoredBanner({super.key});

  @override
  ConsumerState<SponsoredBanner> createState() => _SponsoredBannerState();
}

class _SponsoredBannerState extends ConsumerState<SponsoredBanner> {
  String? _seenId;

  Future<void> _open(SponsoredAd ad) async {
    ref.read(adsRepositoryProvider).recordEvent(ad.id, clicked: true);
    final uri = Uri.tryParse(ad.linkUrl ?? '');
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ads = ref.watch(_homeBannersProvider).valueOrNull ?? const [];
    if (ads.isEmpty || (ads.first.imageUrl ?? '').isEmpty) {
      return const SizedBox.shrink();
    }
    final ad = ads.first;
    if (_seenId != ad.id) {
      _seenId = ad.id;
      ref.read(adsRepositoryProvider).recordEvent(ad.id, clicked: false);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 7,
          child: GestureDetector(
            onTap: () => _open(ad),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  ad.imageUrl!,
                  fit: BoxFit.cover,
                  semanticLabel: ad.title ?? 'Anúncio patrocinado',
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const TrText(
                      'Patrocinado',
                      style: TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
