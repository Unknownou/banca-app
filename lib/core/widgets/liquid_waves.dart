import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Slow brand-coloured waves along the bottom of a screen.
class LiquidWaves extends StatefulWidget {
  const LiquidWaves({super.key});

  @override
  State<LiquidWaves> createState() => _LiquidWavesState();
}

class _LiquidWavesState extends State<LiquidWaves>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _WavePainter(_c)),
    ),
  );
}

class _WavePainter extends CustomPainter {
  final Animation<double> phase;

  _WavePainter(this.phase) : super(repaint: phase);

  @override
  void paint(Canvas canvas, Size size) {
    // height from the bottom, amplitude, speed, colour
    const waves = [
      (0.20, 22.0, 1, Color(0x330A8CFF)),
      (0.15, 18.0, 2, Color(0x4D1E90FF)),
      (0.11, 14.0, 1, Color(0x66001F5C)),
    ];
    for (final (height, amp, speed, colour) in waves) {
      final base = size.height * (1 - height);
      final path = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width + 8; x += 8) {
        final angle =
            x / size.width * 2 * math.pi + phase.value * 2 * math.pi * speed;
        path.lineTo(x, base + math.sin(angle) * amp);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = colour);
      if (speed == 2) {
        final crest = Path()
          ..moveTo(0, base + math.sin(phase.value * 4 * math.pi) * amp);
        for (double x = 8; x <= size.width + 8; x += 8) {
          final angle =
              x / size.width * 2 * math.pi + phase.value * 4 * math.pi;
          crest.lineTo(x, base + math.sin(angle) * amp);
        }
        canvas.drawPath(
          crest,
          Paint()
            ..color = const Color(0xFFFACC15)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => false;
}
