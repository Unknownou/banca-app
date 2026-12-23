import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The BANCA app icon. With [animate] it spins in, then keeps floating,
/// tilting and glowing while a light sweep crosses it. The system
/// reduce-motion setting keeps it still.
class BancaLogoTile extends StatefulWidget {
  final double size;
  final bool animate;

  const BancaLogoTile({super.key, this.size = 110, this.animate = false});

  @override
  State<BancaLogoTile> createState() => _BancaLogoTileState();
}

class _BancaLogoTileState extends State<BancaLogoTile>
    with TickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = !widget.animate || MediaQuery.disableAnimationsOf(context);
    if (still) {
      _reveal.value = 1;
      _loop.stop();
      _loop.value = 0;
    } else {
      if (_reveal.value == 0) _reveal.forward();
      if (!_loop.isAnimating) _loop.repeat();
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final image = Image.asset(
      'assets/brand/logo.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'BANCA',
    );

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_reveal, _loop]),
        builder: (context, _) {
          final t = _loop.value;
          final wave = math.sin(t * 2 * math.pi);
          final pop = Curves.easeOutBack.transform(_reveal.value);
          final spin =
              (1 - Curves.easeOutCubic.transform(_reveal.value)) * math.pi;
          // the sweep crosses during the first 45% of each loop
          final sweep = -1.6 + (t / 0.45).clamp(0.0, 1.0) * 3.2;
          final glow = 0.25 + 0.2 * (0.5 + 0.5 * wave);

          return Transform.translate(
            offset: Offset(0, widget.animate ? wave * size * 0.05 : 0),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(spin + (widget.animate ? wave * 0.14 : 0)),
              child: Transform.scale(
                scale: pop,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(size * 0.2),
                    boxShadow: widget.animate
                        ? [
                            BoxShadow(
                              color: const Color(0xFFFACC15)
                                  .withValues(alpha: glow),
                              blurRadius: size * 0.35,
                              spreadRadius: size * 0.01,
                            ),
                          ]
                        : null,
                  ),
                  child: widget.animate
                      ? ShaderMask(
                          blendMode: BlendMode.srcATop,
                          shaderCallback: (rect) => LinearGradient(
                            begin: Alignment(sweep - 0.5, -1),
                            end: Alignment(sweep + 0.5, 1),
                            colors: const [
                              Color(0x00FFFFFF),
                              Color(0x8CFFFFFF),
                              Color(0x00FFFFFF),
                            ],
                            stops: const [0.35, 0.5, 0.65],
                          ).createShader(rect),
                          child: image,
                        )
                      : image,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
