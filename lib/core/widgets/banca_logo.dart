import 'package:flutter/material.dart';

/// The BANCA mark: a market stall, drawn rather than shipped as an asset so it
/// stays crisp at any size and needs no bundling.
///
/// [animate] brings the canopy down, pops the goods onto the counter and then
/// lets the canopy breathe, so a screen waiting on the network still looks
/// alive. It settles to the same frame the static version paints, and honours
/// the platform's reduce-motion setting.
class BancaLogo extends StatefulWidget {
  final double size;
  final bool animate;
  final Color canopyColor;
  final Color structureColor;
  final Color accentColor;

  const BancaLogo({
    super.key,
    this.size = 96,
    this.animate = false,
    this.canopyColor = const Color(0xFFFACC15),
    this.structureColor = Colors.white,
    this.accentColor = const Color(0xFFFDE047),
  });

  @override
  State<BancaLogo> createState() => _BancaLogoState();
}

class _BancaLogoState extends State<BancaLogo> with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final AnimationController _breathe;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      duration: const Duration(milliseconds: 950),
      vsync: this,
      value: widget.animate ? 0 : 1,
    );
    _breathe = AnimationController(
      duration: const Duration(milliseconds: 2600),
      vsync: this,
      value: 0,
    );
    if (widget.animate) _entrance.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the system setting rather than animating regardless.
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.animate && !reduceMotion) {
      if (!_breathe.isAnimating) _breathe.repeat(reverse: true);
    } else {
      _breathe.stop();
      _breathe.value = 0;
      if (reduceMotion) _entrance.value = 1;
    }
  }

  @override
  void didUpdateWidget(BancaLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _entrance.forward(from: 0);
        _breathe.repeat(reverse: true);
      } else {
        _entrance.value = 1;
        _breathe.stop();
        _breathe.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _breathe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_entrance, _breathe]),
        builder: (context, _) {
          final t = _entrance.value;
          // canopy unfurls over the first 55% of the entrance
          final canopy = Curves.easeOutBack.transform(
            (t / 0.55).clamp(0.0, 1.0),
          );
          // the three goods land one after another in the remaining time
          double good(int i) {
            final start = 0.45 + i * 0.13;
            final local = ((t - start) / 0.22).clamp(0.0, 1.0);
            return Curves.easeOutBack.transform(local);
          }

          final breathe = 1 + 0.035 * Curves.easeInOut.transform(_breathe.value);

          return CustomPaint(
            size: Size.square(widget.size),
            painter: _StallPainter(
              canopyProgress: canopy,
              canopyBreathe: breathe,
              goodProgress: [good(0), good(1), good(2)],
              canopyColor: widget.canopyColor,
              structureColor: widget.structureColor,
              accentColor: widget.accentColor,
            ),
          );
        },
      ),
    );
  }
}

class _StallPainter extends CustomPainter {
  final double canopyProgress;
  final double canopyBreathe;
  final List<double> goodProgress;
  final Color canopyColor;
  final Color structureColor;
  final Color accentColor;

  _StallPainter({
    required this.canopyProgress,
    required this.canopyBreathe,
    required this.goodProgress,
    required this.canopyColor,
    required this.structureColor,
    required this.accentColor,
  });

  // The mark is authored on a 512 grid, the same one the app icon uses.
  static const _grid = 512.0;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / _grid;
    canvas.save();
    canvas.scale(s);

    final paint = Paint()..isAntiAlias = true;

    // posts, behind the canopy
    paint.color = structureColor.withValues(alpha: 0.55);
    for (final x in [128.0, 366.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 150, 18, 235),
          const Radius.circular(9),
        ),
        paint,
      );
    }

    // canopy, scaled from its top edge so it unfurls downward
    canvas.save();
    canvas.translate(256, 122);
    canvas.scale(1, (canopyProgress * canopyBreathe).clamp(0.0, 2.0));
    canvas.translate(-256, -122);

    final canopyPath = Path()
      ..moveTo(100, 122)
      ..lineTo(412, 122)
      ..lineTo(412, 212);
    // three scallops along the lower edge, each a downward half circle
    for (final endX in [308.0, 204.0, 100.0]) {
      canopyPath.arcToPoint(
        Offset(endX, 212),
        radius: const Radius.circular(52),
        clockwise: true,
      );
    }
    canopyPath.close();

    // A shader is still multiplied by the paint's own alpha, and the posts
    // above left it at 55%. Reset to opaque or the canopy turns olive.
    paint.color = const Color(0xFFFFFFFF);
    paint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFDE047), Color(0xFFF7B916)],
    ).createShader(const Rect.fromLTWH(100, 122, 312, 142));
    canvas.drawPath(canopyPath, paint);
    paint.shader = null;
    canvas.restore();

    // counter
    paint.color = structureColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(96, 340, 320, 34),
        const Radius.circular(17),
      ),
      paint,
    );

    // goods resting on the counter
    final goods = [
      (const Offset(190, 316), 26.0, structureColor.withValues(alpha: 0.9)),
      (const Offset(256, 308), 34.0, accentColor),
      (const Offset(324, 316), 26.0, structureColor.withValues(alpha: 0.9)),
    ];
    for (var i = 0; i < goods.length; i++) {
      final p = goodProgress[i].clamp(0.0, 1.5);
      if (p <= 0) continue;
      final (centre, radius, colour) = goods[i];
      paint.color = colour;
      canvas.drawCircle(centre, radius * p, paint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_StallPainter old) =>
      old.canopyProgress != canopyProgress ||
      old.canopyBreathe != canopyBreathe ||
      old.goodProgress[0] != goodProgress[0] ||
      old.goodProgress[1] != goodProgress[1] ||
      old.goodProgress[2] != goodProgress[2];
}

/// The mark inside its rounded navy tile, matching the launcher icon.
class BancaLogoTile extends StatelessWidget {
  final double size;
  final bool animate;

  const BancaLogoTile({super.key, this.size = 110, this.animate = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A62CC), Color(0xFF001F3F)],
        ),
        borderRadius: BorderRadius.circular(size * 0.223),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: size * 0.36,
            offset: Offset(0, size * 0.11),
          ),
        ],
      ),
      child: Center(
        child: BancaLogo(size: size * 0.82, animate: animate),
      ),
    );
  }
}
