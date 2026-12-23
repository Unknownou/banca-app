import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../core/models/ad.dart';
import '../../../data/di/repositories_module.dart';

final _homeBannersProvider = FutureProvider.autoDispose<List<SponsoredAd>>((
  ref,
) {
  return ref.watch(adsRepositoryProvider).sponsoredFor('home_banner', limit: 1);
});

/// Paid home banner. Supports images and muted, looping video creatives.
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
                if (ad.mediaType == 'video')
                  _MutedBannerVideo(url: ad.imageUrl!)
                else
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

class _MutedBannerVideo extends StatefulWidget {
  const _MutedBannerVideo({required this.url});
  final String url;

  @override
  State<_MutedBannerVideo> createState() => _MutedBannerVideoState();
}

class _MutedBannerVideoState extends State<_MutedBannerVideo> {
  late final VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..setLooping(true)
      ..setVolume(0)
      ..initialize().then((_) {
        if (mounted) {
          setState(() {});
          _controller.play();
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_controller.value.isInitialized || _controller.value.hasError) {
      return const ColoredBox(color: Color(0xFF172033));
    }
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: _controller.value.size.width,
        height: _controller.value.size.height,
        child: VideoPlayer(_controller),
      ),
    );
  }
}
