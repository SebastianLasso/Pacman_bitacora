import 'dart:math';

import 'package:flutter/material.dart';

import 'constants.dart';
import 'pacman_customization.dart';

/// Dibuja copos de nieve cayendo suavemente sobre el fondo festivo sin asignar
/// listas temporales por frame.
void drawFestiveSnow(
  Canvas canvas,
  Size size,
  int timeMs, {
  int count = 26,
  double opacityScale = 1.0,
}) {
  final t = timeMs / 1000.0;
  for (int i = 0; i < count; i++) {
    // Semillas determinísticas por copo
    final seedA = (i * 37 + 13) % 100 / 100.0;
    final seedB = (i * 53 + 29) % 100 / 100.0;
    final speed = 14.0 + (i % 5) * 6.5;
    final y = (seedB * size.height + t * speed) % size.height;
    final sway = sin(t * (1.1 + (i % 3) * 0.4) + i) * 8.0;
    final x = (seedA * size.width + sway + size.width) % size.width;
    final r = 1.1 + (i % 3) * 0.75;
    final alpha = ((110 + (i % 4) * 32) * opacityScale).round().clamp(20, 220);

    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()..color = Colors.white.withAlpha(alpha),
    );
  }
}

/// Dibuja un gorrito de Navidad rojo con borde blanco y pompón sobre un fantasma.
void drawSantaHatOnGhost(
  Canvas canvas,
  Offset headTopCenter,
  double ghostRadius,
) {
  final w = ghostRadius * 1.42;
  final h = ghostRadius * 1.08;
  final baseY = headTopCenter.dy + ghostRadius * 0.14;
  final tip = Offset(headTopCenter.dx + w * 0.56, baseY - h * 0.92);

  // Cuerpo rojo del gorro ligeramente inclinado hacia un lado
  final hatPath = Path()
    ..moveTo(headTopCenter.dx - w * 0.56, baseY)
    ..quadraticBezierTo(
      headTopCenter.dx - w * 0.08,
      baseY - h * 1.15,
      tip.dx,
      tip.dy,
    )
    ..quadraticBezierTo(
      headTopCenter.dx + w * 0.42,
      baseY - h * 0.35,
      headTopCenter.dx + w * 0.52,
      baseY,
    )
    ..close();

  canvas.drawPath(hatPath, Paint()..color = const Color(0xFFD32F2F));
  canvas.drawPath(
    hatPath,
    Paint()
      ..color = const Color(0xFFFF8A80).withAlpha(140)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(0.8, ghostRadius * 0.06),
  );

  // Franja blanca afelpada en la base del gorro
  final brimRect = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: Offset(headTopCenter.dx, baseY),
      width: w * 1.18,
      height: max(3.2, ghostRadius * 0.30),
    ),
    Radius.circular(ghostRadius * 0.18),
  );
  canvas.drawRRect(brimRect, Paint()..color = Colors.white);

  // Pompón blanco en la punta
  canvas.drawCircle(
    tip,
    max(2.2, ghostRadius * 0.24),
    Paint()..color = Colors.white,
  );
}

/// Dibuja a Pac-Man con su color, sombrero y máscara personalizados (usado en
/// el juego, en el menú, en el taller de personalización y en el diploma).
void drawCustomizedPacman(
  Canvas canvas, {
  required Offset center,
  required double baseRadius,
  required double facingAngle,
  required double mouthOpenness,
  required PacmanColorSkin colorSkin,
  required PacmanHat hat,
  required PacmanMask mask,
  bool superPowerActive = false,
  int rainbowMs = 0,
  bool highContrast = false,
  double dyingProgress = 0,
  int invulnerableMsRemaining = 0,
}) {
  final dying = dyingProgress > 0;
  double radius = baseRadius;
  double angle = facingAngle;
  double mouthHalf;
  int alpha = 255;

  if (dying) {
    final p = min(1.0, dyingProgress);
    mouthHalf = p * pi * 0.97;
    angle = -pi / 2 + p * pi * 2;
    radius = baseRadius * (1 - 0.3 * p);
    final fade = p < 0.7 ? 1.0 : max(0.0, 1 - (p - 0.7) / 0.3);
    alpha = (255 * fade).round();
  } else {
    mouthHalf = 0.04 + mouthOpenness * 0.62;
  }

  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(angle);

  final rect = Rect.fromCircle(center: Offset.zero, radius: radius);

  final isRainbow = superPowerActive && !dying;
  final hue = (rainbowMs * 0.30) % 360.0;
  final rainbowMain = HSVColor.fromAHSV(1.0, hue, 0.92, 1.0).toColor();
  final rainbowHighlight = HSVColor.fromAHSV(
    1.0,
    (hue + 40) % 360.0,
    0.55,
    1.0,
  ).toColor();
  final rainbowShadow = HSVColor.fromAHSV(
    1.0,
    (hue + 315) % 360.0,
    1.0,
    0.92,
  ).toColor();

  final glowColor = isRainbow ? rainbowMain : colorSkin.main;
  if (!dying) {
    final glow = Paint()
      ..color = glowColor.withAlpha(isRainbow ? 125 : 55)
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        radius * (isRainbow ? 0.55 : 0.35),
      );
    canvas.drawCircle(
      Offset.zero,
      radius * (isRainbow ? 1.42 : 1.25),
      glow,
    );
  }

  final bodyPaint = Paint()
    ..shader = RadialGradient(
      center: const Alignment(-0.35, -0.4),
      radius: 1.0,
      colors: isRainbow
          ? [rainbowHighlight, rainbowMain, rainbowShadow]
          : [colorSkin.highlight, colorSkin.main, colorSkin.shadow],
      stops: const [0.0, 0.55, 1.0],
      transform: GradientRotation(-angle),
    ).createShader(rect);

  if (dying) {
    bodyPaint.colorFilter = ColorFilter.mode(
      Color.fromARGB(alpha, 255, 255, 255),
      BlendMode.modulate,
    );
  }

  canvas.drawArc(rect, mouthHalf, 2 * pi - mouthHalf * 2, true, bodyPaint);
  if (highContrast && !dying) {
    canvas.drawArc(
      rect,
      mouthHalf,
      2 * pi - mouthHalf * 2,
      true,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.4, radius * 0.08),
    );
  }
  canvas.restore();

  if (dying) return;

  // Posición del ojo (nunca queda dentro de la boca)
  final cosA = cos(facingAngle);
  final sinA = sin(facingAngle);
  final u = max(0.0, -sinA);
  final ex = 0.25 * cosA + 1.0 * u;
  final ey = 0.25 * sinA - 0.85 * (1 - u) + 0.16 * u;
  final eyeCenter = center + Offset(ex, ey) * (radius * 0.55);

  // Máscaras que van detrás o sobre la zona del ojo
  _drawPacmanMask(canvas, center, eyeCenter, radius, cosA, mask);

  // Ojo (a menos que unas gafas/visor lo cubran)
  if (mask != PacmanMask.starShades && mask != PacmanMask.cyberVisor) {
    canvas.drawCircle(eyeCenter, radius * 0.2, Paint()..color = kEyeColor);
    canvas.drawCircle(
      eyeCenter + Offset(-radius * 0.06, -radius * 0.07),
      radius * 0.06,
      Paint()..color = Colors.white.withAlpha(210),
    );
  }

  // Sombrero sobre la cabeza
  _drawPacmanHat(canvas, center, radius, hat);

  // Escudo breve de seguridad tras responder una pregunta fallida
  if (invulnerableMsRemaining > 0) {
    final flash = (invulnerableMsRemaining ~/ 120) % 2 == 0;
    canvas.drawCircle(
      center,
      radius * 1.32,
      Paint()
        ..color = Colors.cyanAccent.withAlpha(flash ? 185 : 90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }
}

void _drawPacmanMask(
  Canvas canvas,
  Offset center,
  Offset eyeCenter,
  double radius,
  double cosA,
  PacmanMask mask,
) {
  final facingLeft = cosA < -0.25;
  final dirSign = facingLeft ? -1.0 : 1.0;

  switch (mask) {
    case PacmanMask.none:
      return;

    case PacmanMask.heroMask:
      final maskRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: eyeCenter,
          width: radius * 0.88,
          height: radius * 0.42,
        ),
        Radius.circular(radius * 0.22),
      );
      canvas.drawRRect(maskRect, Paint()..color = const Color(0xFF1565C0));
      canvas.drawRRect(
        maskRect,
        Paint()
          ..color = Colors.cyanAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, radius * 0.07),
      );
      break;

    case PacmanMask.starShades:
      final lensRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: eyeCenter,
          width: radius * 0.78,
          height: radius * 0.44,
        ),
        Radius.circular(radius * 0.14),
      );
      canvas.drawRRect(lensRect, Paint()..color = const Color(0xFF0A1020));
      canvas.drawRRect(
        lensRect,
        Paint()
          ..color = Colors.amberAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.3, radius * 0.1),
      );
      // Patilla de las gafas
      canvas.drawLine(
        Offset(eyeCenter.dx - dirSign * radius * 0.38, eyeCenter.dy),
        Offset(center.dx - dirSign * radius * 0.86, eyeCenter.dy - radius * 0.06),
        Paint()
          ..color = Colors.amberAccent
          ..strokeWidth = max(1.2, radius * 0.09),
      );
      // Destello brillante
      canvas.drawCircle(
        eyeCenter + Offset(dirSign * radius * 0.12, -radius * 0.06),
        radius * 0.09,
        Paint()..color = Colors.white,
      );
      break;

    case PacmanMask.santaBeard:
      // Barba esponjosa de Santa en la mejilla inferior
      final beardCenter = Offset(
        center.dx + dirSign * radius * 0.18,
        center.dy + radius * 0.62,
      );
      final whitePaint = Paint()..color = Colors.white;
      canvas.drawCircle(beardCenter, radius * 0.34, whitePaint);
      canvas.drawCircle(
        beardCenter + Offset(-radius * 0.26, -radius * 0.08),
        radius * 0.26,
        whitePaint,
      );
      canvas.drawCircle(
        beardCenter + Offset(radius * 0.26, -radius * 0.08),
        radius * 0.26,
        whitePaint,
      );
      // Bigote festivo
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            center.dx + dirSign * radius * 0.26,
            center.dy + radius * 0.34,
          ),
          width: radius * 0.54,
          height: radius * 0.22,
        ),
        Paint()..color = const Color(0xFFF5F5F5),
      );
      break;

    case PacmanMask.cyberVisor:
      final visorRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: eyeCenter,
          width: radius * 0.92,
          height: radius * 0.36,
        ),
        Radius.circular(radius * 0.18),
      );
      canvas.drawRRect(
        visorRect,
        Paint()
          ..color = Colors.pinkAccent.withAlpha(110)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawRRect(
        visorRect,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF00E5FF), Color(0xFFFF4081)],
          ).createShader(visorRect.outerRect),
      );
      canvas.drawLine(
        Offset(visorRect.left + radius * 0.14, eyeCenter.dy),
        Offset(visorRect.right - radius * 0.14, eyeCenter.dy),
        Paint()
          ..color = Colors.white.withAlpha(220)
          ..strokeWidth = max(1.0, radius * 0.07),
      );
      break;

    case PacmanMask.ninjaBand:
      final bandY = center.dy - radius * 0.42;
      final bandRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, bandY),
          width: radius * 1.72,
          height: radius * 0.26,
        ),
        Radius.circular(radius * 0.12),
      );
      canvas.drawRRect(bandRect, Paint()..color = const Color(0xFFD50000));
      // Cinta colgante detrás de la cabeza
      final knotX = center.dx - dirSign * radius * 0.86;
      final tail = Path()
        ..moveTo(knotX, bandY)
        ..lineTo(knotX - dirSign * radius * 0.38, bandY + radius * 0.24)
        ..lineTo(knotX - dirSign * radius * 0.24, bandY + radius * 0.36)
        ..lineTo(knotX, bandY + radius * 0.12)
        ..close();
      canvas.drawPath(tail, Paint()..color = const Color(0xFFFF1744));
      // Placa metálica frontal
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(center.dx + dirSign * radius * 0.22, bandY),
            width: radius * 0.44,
            height: radius * 0.2,
          ),
          Radius.circular(radius * 0.06),
        ),
        Paint()..color = const Color(0xFFCFD8DC),
      );
      break;
  }
}

void _drawPacmanHat(
  Canvas canvas,
  Offset center,
  double radius,
  PacmanHat hat,
) {
  final top = Offset(center.dx, center.dy - radius * 0.88);
  switch (hat) {
    case PacmanHat.none:
      return;

    case PacmanHat.santaHat:
      drawSantaHatOnGhost(canvas, Offset(center.dx, center.dy - radius * 0.86), radius * 0.92);
      break;

    case PacmanHat.elfHat:
      final tip = Offset(top.dx - radius * 0.58, top.dy - radius * 0.72);
      final path = Path()
        ..moveTo(top.dx - radius * 0.62, top.dy + radius * 0.1)
        ..quadraticBezierTo(
          top.dx - radius * 0.05,
          top.dy - radius * 0.95,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          top.dx + radius * 0.38,
          top.dy - radius * 0.35,
          top.dx + radius * 0.62,
          top.dy + radius * 0.1,
        )
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFF2E7D32));
      // Borde festivo rojo/dorado
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(top.dx, top.dy + radius * 0.08),
            width: radius * 1.36,
            height: max(3.2, radius * 0.26),
          ),
          Radius.circular(radius * 0.14),
        ),
        Paint()..color = const Color(0xFFE53935),
      );
      // Cascabel dorado en la punta
      canvas.drawCircle(
        tip,
        max(2.4, radius * 0.2),
        Paint()..color = Colors.amberAccent,
      );
      break;

    case PacmanHat.reindeerAntlers:
      final antlerPaint = Paint()
        ..color = const Color(0xFF8D6E63)
        ..strokeWidth = max(2.0, radius * 0.16)
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      for (final side in [-1.0, 1.0]) {
        final base = Offset(top.dx + side * radius * 0.34, top.dy + radius * 0.1);
        final mid = Offset(top.dx + side * radius * 0.56, top.dy - radius * 0.42);
        final end = Offset(top.dx + side * radius * 0.78, top.dy - radius * 0.68);
        final branch = Offset(top.dx + side * radius * 0.36, top.dy - radius * 0.66);
        canvas.drawLine(base, mid, antlerPaint);
        canvas.drawLine(mid, end, antlerPaint);
        canvas.drawLine(mid, branch, antlerPaint);
      }
      // Muérdago navideño en el centro
      canvas.drawCircle(
        Offset(top.dx, top.dy + radius * 0.04),
        radius * 0.14,
        Paint()..color = Colors.redAccent,
      );
      break;

    case PacmanHat.topHat:
      // Ala del sombrero
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(top.dx, top.dy + radius * 0.08),
            width: radius * 1.48,
            height: max(3.0, radius * 0.2),
          ),
          Radius.circular(radius * 0.1),
        ),
        Paint()..color = const Color(0xFF1A237E),
      );
      // Copa del sombrero
      final crownRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(top.dx, top.dy - radius * 0.34),
          width: radius * 0.96,
          height: radius * 0.74,
        ),
        Radius.circular(radius * 0.12),
      );
      canvas.drawRRect(crownRect, Paint()..color = const Color(0xFF121833));
      canvas.drawRRect(
        crownRect,
        Paint()
          ..color = Colors.cyanAccent.withAlpha(180)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, radius * 0.06),
      );
      // Cinta dorada
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(top.dx, top.dy - radius * 0.08),
          width: radius * 0.96,
          height: max(2.2, radius * 0.16),
        ),
        Paint()..color = Colors.amberAccent,
      );
      break;

    case PacmanHat.royalCrown:
      final baseY = top.dy + radius * 0.12;
      final crownPath = Path()
        ..moveTo(top.dx - radius * 0.56, baseY)
        ..lineTo(top.dx - radius * 0.64, top.dy - radius * 0.44)
        ..lineTo(top.dx - radius * 0.24, top.dy - radius * 0.12)
        ..lineTo(top.dx, top.dy - radius * 0.62)
        ..lineTo(top.dx + radius * 0.24, top.dy - radius * 0.12)
        ..lineTo(top.dx + radius * 0.64, top.dy - radius * 0.44)
        ..lineTo(top.dx + radius * 0.56, baseY)
        ..close();
      canvas.drawPath(crownPath, Paint()..color = const Color(0xFFFFD54F));
      canvas.drawPath(
        crownPath,
        Paint()
          ..color = const Color(0xFFFF8F00)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, radius * 0.07),
      );
      // Gemas de colores
      canvas.drawCircle(
        Offset(top.dx, baseY - radius * 0.22),
        radius * 0.11,
        Paint()..color = Colors.redAccent,
      );
      canvas.drawCircle(
        Offset(top.dx - radius * 0.34, baseY - radius * 0.18),
        radius * 0.08,
        Paint()..color = Colors.cyanAccent,
      );
      canvas.drawCircle(
        Offset(top.dx + radius * 0.34, baseY - radius * 0.18),
        radius * 0.08,
        Paint()..color = Colors.cyanAccent,
      );
      break;
  }
}

/// Widget reutilizable que muestra a Pac-Man animado con los artículos equipados.
class PacmanAvatarPreview extends StatelessWidget {
  final double size;
  final double mouthOpen;
  final PacmanColorSkin colorSkin;
  final PacmanHat hat;
  final PacmanMask mask;
  final bool highContrast;
  final bool showSnowBackdrop;

  const PacmanAvatarPreview({
    super.key,
    required this.size,
    required this.mouthOpen,
    required this.colorSkin,
    required this.hat,
    required this.mask,
    this.highContrast = false,
    this.showSnowBackdrop = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _PacmanAvatarPreviewPainter(
        mouthOpen: mouthOpen,
        colorSkin: colorSkin,
        hat: hat,
        mask: mask,
        highContrast: highContrast,
        showSnowBackdrop: showSnowBackdrop,
      ),
    );
  }
}

class _PacmanAvatarPreviewPainter extends CustomPainter {
  final double mouthOpen;
  final PacmanColorSkin colorSkin;
  final PacmanHat hat;
  final PacmanMask mask;
  final bool highContrast;
  final bool showSnowBackdrop;

  _PacmanAvatarPreviewPainter({
    required this.mouthOpen,
    required this.colorSkin,
    required this.hat,
    required this.mask,
    required this.highContrast,
    required this.showSnowBackdrop,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (showSnowBackdrop) {
      drawFestiveSnow(
        canvas,
        size,
        DateTime.now().millisecondsSinceEpoch,
        count: 14,
        opacityScale: 0.7,
      );
    }
    final center = Offset(size.width * 0.5, size.height * 0.58);
    final radius = min(size.width, size.height) * 0.33;
    drawCustomizedPacman(
      canvas,
      center: center,
      baseRadius: radius,
      facingAngle: 0,
      mouthOpenness: mouthOpen,
      colorSkin: colorSkin,
      hat: hat,
      mask: mask,
      highContrast: highContrast,
    );
  }

  @override
  bool shouldRepaint(covariant _PacmanAvatarPreviewPainter oldDelegate) =>
      oldDelegate.mouthOpen != mouthOpen ||
      oldDelegate.colorSkin != colorSkin ||
      oldDelegate.hat != hat ||
      oldDelegate.mask != mask ||
      oldDelegate.highContrast != highContrast;
}
