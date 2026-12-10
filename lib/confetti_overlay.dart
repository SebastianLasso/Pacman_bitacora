import 'dart:math';

import 'package:flutter/material.dart';

import 'app_settings.dart';

/// Lluvia ligera de confeti navideño para celebrar niveles completados y podios.
/// No bloquea toques (`IgnorePointer`) y respeta el modo Alto contraste.
class FestiveConfettiOverlay extends StatefulWidget {
  final int pieceCount;

  const FestiveConfettiOverlay({super.key, this.pieceCount = 34});

  @override
  State<FestiveConfettiOverlay> createState() => _FestiveConfettiOverlayState();
}

class _FestiveConfettiOverlayState extends State<FestiveConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppSettings.highContrast) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(
              progress: _controller.value,
              pieceCount: widget.pieceCount,
            ),
          );
        },
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final int pieceCount;

  _ConfettiPainter({required this.progress, required this.pieceCount});

  static const _colors = [
    Color(0xFFFFD740),
    Color(0xFFFF5252),
    Color(0xFF69F0AE),
    Color(0xFF40C4FF),
    Color(0xFFFFFFFF),
    Color(0xFFFF4081),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    for (int i = 0; i < pieceCount; i++) {
      final seed = (i * 97 + 13) % 1000 / 1000.0;
      final speed = 0.75 + (i % 5) * 0.16;
      final yNorm = (seed + progress * speed) % 1.15 - 0.08;
      final baseX = ((i * 53 + 29) % 100) / 100.0;
      final sway = sin(progress * 2 * pi * 2 + i * 0.9) * 14.0;
      final x = baseX * size.width + sway;
      final y = yNorm * size.height;

      final color = _colors[i % _colors.length];
      final rot = progress * 2 * pi * (1 + (i % 3)) + i;
      final w = 6.0 + (i % 3) * 2.0;
      final h = 3.5 + (i % 2) * 2.0;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rot);
      final paint = Paint()..color = color.withAlpha(205);
      if (i % 4 == 0) {
        canvas.drawCircle(Offset.zero, w * 0.42, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
