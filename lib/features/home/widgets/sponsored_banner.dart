import 'dart:ui';

import 'package:banca_app/core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../core/models/ad.dart';
import '../../../data/di/repositories_module.dart';

final _placementAdsProvider = FutureProvider.autoDispose
    .family<List<SponsoredAd>, String>((ref, placement) {
      return ref.watch(adsRepositoryProvider).sponsoredFor(placement, limit: 1);
    });

Future<void> _openSponsoredAd(
  BuildContext context,
  WidgetRef ref,
  SponsoredAd ad,
) async {
  ref.read(adsRepositoryProvider).recordEvent(ad.id, clicked: true);
  final uri = Uri.tryParse(ad.linkUrl ?? '');
  if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else if (context.mounted && ad.productId != null) {
    context.push('/product/${ad.productId}');
  } else if (context.mounted && ad.adType == AdType.store) {
    context.push('/store/${ad.sellerId}');
  }
}

/// Sponsored creative for a supported in-app placement.
class SponsoredBanner extends ConsumerStatefulWidget {
  const SponsoredBanner({super.key, this.placement = 'home_banner'});
  final String placement;

  @override
  ConsumerState<SponsoredBanner> createState() => _SponsoredBannerState();
}

class _SponsoredBannerState extends ConsumerState<SponsoredBanner> {
  String? _seenId;

  @override
  Widget build(BuildContext context) {
    final ads =
        ref.watch(_placementAdsProvider(widget.placement)).valueOrNull ??
        const [];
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
            onTap: () => _openSponsoredAd(context, ref, ad),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _SponsoredMedia(ad: ad),
                Positioned(top: 8, left: 8, child: _SponsoredLabel()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Displays a popup campaign once per home-screen visit.
class SponsoredPopup extends ConsumerStatefulWidget {
  const SponsoredPopup({super.key});

  @override
  ConsumerState<SponsoredPopup> createState() => _SponsoredPopupState();
}

class _SponsoredPopupState extends ConsumerState<SponsoredPopup> {
  String? _shownId;

  @override
  Widget build(BuildContext context) {
    final ads =
        ref.watch(_placementAdsProvider('popup')).valueOrNull ?? const [];
    if (ads.isNotEmpty &&
        ads.first.id != _shownId &&
        (ads.first.imageUrl ?? '').isNotEmpty) {
      final ad = ads.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _shownId == ad.id) return;
        _shownId = ad.id;
        ref.read(adsRepositoryProvider).recordEvent(ad.id, clicked: false);
        showDialog<void>(
          context: context,
          barrierDismissible: true,
          builder: (dialogContext) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        Navigator.of(dialogContext).pop();
                        await _openSponsoredAd(context, ref, ad);
                      },
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: _SponsoredMedia(ad: ad),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton.filled(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(Icons.close),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((ad.title ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      ad.title!,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        );
      });
    }
    return const SizedBox.shrink();
  }
}

class _SponsoredLabel extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(20),
    ),
    child: const TrText(
      'Patrocinado',
      style: TextStyle(color: Colors.white, fontSize: 11),
    ),
  );
}

class _SponsoredMedia extends StatelessWidget {
  const _SponsoredMedia({required this.ad});
  final SponsoredAd ad;

  @override
  Widget build(BuildContext context) {
    if (ad.mediaType == 'video') return _MutedBannerVideo(url: ad.imageUrl!);
    Widget picture(BoxFit fit) => Image.network(
      ad.imageUrl!,
      fit: fit,
      semanticLabel: ad.title ?? 'Anúncio patrocinado',
      errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF172033)),
    );
    // the whole photo, whatever its shape; a blurred copy fills the sides
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: picture(BoxFit.cover),
        ),
        const ColoredBox(color: Color(0x33000000)),
        picture(BoxFit.contain),
      ],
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
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      await _controller.setVolume(0);
      if (!mounted) return;
      setState(() {});
      await _controller.play();
    } catch (_) {
      if (mounted) setState(() {});
    }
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
