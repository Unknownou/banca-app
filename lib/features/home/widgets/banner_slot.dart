import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/app_snackbar.dart';

/// Banners and campaign covers published by the administration for a position.
final bannersProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, ({String position, String? category})>((
      ref,
      slot,
    ) async {
      final rows = await ApiClient.client.rpc(
        'get_banners',
        params: {'p_position': slot.position, 'p_category': slot.category},
      );
      return List<Map<String, dynamic>>.from(rows as List);
    });

Future<void> openBanner(BuildContext context, Map<String, dynamic> b) async {
  final value = b['action_value']?.toString() ?? '';
  if (value.isEmpty) return;
  switch (b['action_type']) {
    case 'product':
      context.push('/product/$value');
    case 'category':
      context.push('/categories?categoria=$value');
    case 'coupon':
      await Clipboard.setData(ClipboardData(text: value));
      if (context.mounted) {
        AppSnackbar.success(
          context,
          'Cupão $value copiado. Use-o no checkout.',
        );
      }
    case 'url':
      final uri = Uri.tryParse(value);
      if (uri != null && uri.scheme == 'https') {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
  }
}

/// One position in the app; several banners rotate. Empty means no space used.
class BannerSlot extends ConsumerStatefulWidget {
  const BannerSlot({
    super.key,
    required this.position,
    this.category,
    this.ratio = 16 / 9,
    this.inset = 16,
  });
  final String position;
  final String? category;
  final double ratio;

  /// Side margin, zero where the parent already has one.
  final double inset;

  @override
  ConsumerState<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends ConsumerState<BannerSlot> {
  final _pages = PageController();
  Timer? _timer;
  int _count = 0;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (_count > 1 && _pages.hasClients) {
        _pages.animateToPage(
          (_page + 1) % _count,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banners =
        ref
            .watch(
              bannersProvider((
                position: widget.position,
                category: widget.category,
              )),
            )
            .valueOrNull ??
        const [];
    _count = banners.length;
    if (banners.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.inset, vertical: 8),
      child: AspectRatio(
        aspectRatio: widget.ratio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: PageView.builder(
            controller: _pages,
            onPageChanged: (i) => _page = i,
            itemCount: banners.length,
            itemBuilder: (context, i) => BannerCard(banner: banners[i]),
          ),
        ),
      ),
    );
  }
}

class BannerCard extends StatelessWidget {
  const BannerCard({super.key, required this.banner});
  final Map<String, dynamic> banner;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => openBanner(context, banner),
    child: banner['media_type'] == 'video'
        ? _BannerVideo(url: banner['media_url'] as String)
        : Image.network(
            banner['media_url'] as String,
            fit: BoxFit.cover,
            semanticLabel: banner['title'] as String?,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: Color(0xFF172033)),
          ),
  );
}

/// Loops silently; the button turns the sound on.
class _BannerVideo extends StatefulWidget {
  const _BannerVideo({required this.url});
  final String url;

  @override
  State<_BannerVideo> createState() => _BannerVideoState();
}

class _BannerVideoState extends State<_BannerVideo> {
  late final _video = VideoPlayerController.networkUrl(Uri.parse(widget.url));
  bool _muted = true;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await _video.initialize();
      await _video.setLooping(true);
      await _video.setVolume(0);
      await _video.play();
    } catch (_) {
      // an unplayable video leaves the dark placeholder
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_video.value.isInitialized) {
      return const ColoredBox(color: Color(0xFF172033));
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: _video.value.size.width,
            height: _video.value.size.height,
            child: VideoPlayer(_video),
          ),
        ),
        Positioned(
          right: 6,
          bottom: 6,
          child: IconButton.filled(
            tooltip: _muted ? 'Ativar som' : 'Silenciar',
            style: IconButton.styleFrom(backgroundColor: Colors.black54),
            icon: Icon(
              _muted ? Icons.volume_off : Icons.volume_up,
              color: Colors.white,
              size: 18,
            ),
            onPressed: () => setState(() {
              _muted = !_muted;
              _video.setVolume(_muted ? 0 : 1);
            }),
          ),
        ),
      ],
    );
  }
}

/// Shows the pop-up position once per visit to the screen.
class BannerPopup extends ConsumerStatefulWidget {
  const BannerPopup({super.key});

  @override
  ConsumerState<BannerPopup> createState() => _BannerPopupState();
}

class _BannerPopupState extends ConsumerState<BannerPopup> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final banners = ref
        .watch(bannersProvider((position: 'popup', category: null)))
        .valueOrNull;
    if (!_shown && banners != null && banners.isNotEmpty) {
      _shown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          builder: (dialog) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: AspectRatio(
              aspectRatio: 4 / 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  BannerCard(banner: banners.first),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                      ),
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(dialog).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      });
    }
    return const SizedBox.shrink();
  }
}
