import 'dart:math';

import 'package:flutter/material.dart';

import 'constants.dart';
import 'effects.dart';
import 'game_map.dart';
import 'ghost.dart';

/// Estado mutable de renderizado actualizado en el loop a 60/120 Hz.
/// Permite repintar solo el Canvas mediante `Listenable` sin reconstruir
/// el árbol de widgets en cada frame.
class GameRenderData {
  double pacmanX = GameMap.pacmanStart[0];
  double pacmanY = GameMap.pacmanStart[1];
  double facingAngle = 0;
  double mouthOpenness = 0.15;
  double dyingProgress = 0;
  List<Ghost> ghosts = const [];
  List<GhostProjectile> ghostProjectiles = const [];
  int frightenedMsRemaining = 0;
  int invulnerableMsRemaining = 0;
  bool superPowerActive = false;
  int rainbowMs = 0;
  bool highContrast = false;
  int level = 1;
  int fruitMsRemaining = 0;
  List<Particle> particles = const [];
  List<FloatingText> floatingTexts = const [];
}

class GamePainter extends CustomPainter {
  final GameRenderData data;

  GamePainter({
    required this.data,
    required Listenable repaint,
  }) : super(repaint: repaint);

  double get pacmanX => data.pacmanX;
  double get pacmanY => data.pacmanY;
  double get facingAngle => data.facingAngle;
  double get mouthOpenness => data.mouthOpenness;
  double get dyingProgress => data.dyingProgress;
  List<Ghost> get ghosts => data.ghosts;
  List<GhostProjectile> get ghostProjectiles => data.ghostProjectiles;
  int get frightenedMsRemaining => data.frightenedMsRemaining;
  int get invulnerableMsRemaining => data.invulnerableMsRemaining;
  bool get superPowerActive => data.superPowerActive;
  int get rainbowMs => data.rainbowMs;
  bool get highContrast => data.highContrast;
  int get level => data.level;
  int get fruitMsRemaining => data.fruitMsRemaining;
  List<Particle> get particles => data.particles;
  List<FloatingText> get floatingTexts => data.floatingTexts;

  @override
  void paint(Canvas canvas, Size size) {
    final cellWidth = size.width / kMapWidth;
    final cellHeight = size.height / kMapHeight;

    // Fondo negro
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.black,
    );

    // Dibujar el mapa
    for (int y = 0; y < kMapHeight; y++) {
      for (int x = 0; x < kMapWidth; x++) {
        final rect = Rect.fromLTWH(
          x * cellWidth,
          y * cellHeight,
          cellWidth,
          cellHeight,
        );

        switch (GameMap.layout[y][x]) {
          case 1: // Pared
            final wallPaint = Paint()
              ..color = highContrast ? const Color(0xFF0D47A1) : kWallColor;
            canvas.drawRect(rect, wallPaint);

            final borderPaint = Paint()
              ..color = highContrast
                  ? const Color(0xFF80D8FF)
                  : kWallBorderColor;
            final thickness = highContrast ? 2.6 : 2.0;
            canvas.drawRect(
              Rect.fromLTWH(rect.left, rect.top, rect.width, thickness),
              borderPaint,
            );
            canvas.drawRect(
              Rect.fromLTWH(rect.left, rect.top, thickness, rect.height),
              borderPaint,
            );
            break;

          case 2: // Punto normal
            canvas.drawCircle(
              rect.center,
              cellWidth * (highContrast ? 0.13 : 0.1),
              Paint()..color = highContrast ? const Color(0xFFFFFF8D) : kDotColor,
            );
            break;

          case 3: // Fruta (power-up), aparece y desaparece dinámicamente
            final flashing =
                fruitMsRemaining > 0 &&
                fruitMsRemaining < kFruitFlashStartMs &&
                (fruitMsRemaining ~/ 150) % 2 == 0;
            if (!flashing) {
              _drawFruit(canvas, rect.center, cellWidth, cellHeight);
            }
            break;

          case 5: // Pared intermitente (trampa aleatoria)
            _drawTrapWall(canvas, rect, x, y, cellWidth);
            break;

          case 6: // Teletransportador, extremo A
            _drawPortal(canvas, rect, Colors.cyanAccent);
            break;

          case 7: // Teletransportador, extremo B
            _drawPortal(canvas, rect, Colors.orangeAccent);
            break;
        }
      }
    }

    // Durante la animación de muerte los fantasmas se ocultan.
    if (dyingProgress == 0) {
      _drawGhosts(canvas, cellWidth, cellHeight);
    }
    _drawGhostProjectiles(canvas, cellWidth, cellHeight);
    _drawPacman(canvas, cellWidth, cellHeight);
    _drawParticles(canvas, cellWidth, cellHeight);
    _drawFloatingTexts(canvas, cellWidth, cellHeight);
  }

  void _drawGhostProjectiles(
    Canvas canvas,
    double cellWidth,
    double cellHeight,
  ) {
    for (final projectile in ghostProjectiles) {
      final center = Offset(
        projectile.x * cellWidth,
        projectile.y * cellHeight,
      );
      canvas.drawCircle(
        center,
        cellWidth * 0.28,
        Paint()
          ..color = Colors.redAccent.withAlpha(95)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        center,
        cellWidth * 0.13,
        Paint()..color = Colors.orangeAccent,
      );
    }
  }

  void _drawFruit(
    Canvas canvas,
    Offset center,
    double cellWidth,
    double cellHeight,
  ) {
    final color = kFruitColors[(level - 1) % kFruitColors.length];
    final radius = cellWidth * 0.22;

    // Brillo suave detrás de la fruta
    final glow = Paint()
      ..color = color.withAlpha(70)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawCircle(center, radius * 1.3, glow);

    // Cuerpo de la fruta
    canvas.drawCircle(center, radius, Paint()..color = color);
    if (highContrast) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // Brillito (highlight)
    canvas.drawCircle(
      Offset(center.dx - radius * 0.35, center.dy - radius * 0.35),
      radius * 0.25,
      Paint()..color = Colors.white.withAlpha(140),
    );

    // Tallo
    final stemPaint = Paint()
      ..color = const Color(0xFF6D4C41)
      ..strokeWidth = cellWidth * 0.05
      ..strokeCap = StrokeCap.round;
    final stemStart = Offset(center.dx, center.dy - radius);
    final stemEnd = Offset(
      center.dx + cellWidth * 0.06,
      center.dy - radius - cellHeight * 0.14,
    );
    canvas.drawLine(stemStart, stemEnd, stemPaint);

    // Hoja
    final leafPaint = Paint()..color = Colors.green;
    final leafPath = Path()
      ..moveTo(stemEnd.dx, stemEnd.dy)
      ..quadraticBezierTo(
        stemEnd.dx + cellWidth * 0.18,
        stemEnd.dy - cellHeight * 0.04,
        stemEnd.dx + cellWidth * 0.02,
        stemEnd.dy + cellHeight * 0.09,
      )
      ..close();
    canvas.drawPath(leafPath, leafPaint);
  }

  void _drawTrapWall(
    Canvas canvas,
    Rect rect,
    int cellX,
    int cellY,
    double cellWidth,
  ) {
    if (GameMap.trapWallsOpen) {
      if (GameMap.trapWallsWarning) {
        // Destello de advertencia justo antes de que se cierre la pared.
        final flashOn = (GameMap.trapMsUntilClose ~/ 140) % 2 == 0;
        final warnColor = flashOn
            ? Colors.amberAccent
            : const Color(0xFFE040FB);
        canvas.drawRect(
          rect.deflate(rect.width * 0.06),
          Paint()..color = warnColor.withAlpha(flashOn ? 75 : 35),
        );
        canvas.drawRect(
          rect.deflate(rect.width * 0.06),
          Paint()
            ..color = warnColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
      } else {
        // Pasaje abierto: contorno tenue que marca dónde vuelve a cerrarse.
        canvas.drawRect(
          rect.deflate(rect.width * 0.08),
          Paint()
            ..color = const Color(0xFFCE93D8).withAlpha(90)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }

      // Si había un punto debajo del cubo abierto, lo seguimos mostrando.
      if (GameMap.hasDotUnderTrap(cellX, cellY)) {
        canvas.drawCircle(
          rect.center,
          cellWidth * (highContrast ? 0.13 : 0.1),
          Paint()..color = highContrast ? const Color(0xFFFFFF8D) : kDotColor,
        );
      }
    } else {
      canvas.drawRect(rect, Paint()..color = const Color(0xFF4A148C));
      final borderPaint = Paint()..color = const Color(0xFFCE93D8);
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, 2),
        borderPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, 2, rect.height),
        borderPaint,
      );
    }
  }

  void _drawPortal(Canvas canvas, Rect rect, Color color) {
    final t = DateTime.now().millisecondsSinceEpoch / 300.0;
    for (int i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1.0;
      final r = rect.width * 0.5 * phase;
      final alpha = ((1 - phase) * 200).round();
      canvas.drawCircle(
        rect.center,
        r,
        Paint()
          ..color = color.withAlpha(alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.drawCircle(rect.center, rect.width * 0.12, Paint()..color = color);
  }

  // ---------------------------------------------------------------------
  // Pac-Man
  // ---------------------------------------------------------------------

  void _drawPacman(Canvas canvas, double cellWidth, double cellHeight) {
    final center = Offset(
      (pacmanX + 0.5) * cellWidth,
      (pacmanY + 0.5) * cellHeight,
    );
    final baseRadius = min(cellWidth, cellHeight) * 0.47;
    final dying = dyingProgress > 0;

    double radius = baseRadius;
    double angle = facingAngle;
    double mouthHalf;
    int alpha = 255;

    if (dying) {
      // Muerte: gira una vuelta completa mientras la boca se abre hasta que
      // el cuerpo desaparece, y se va desvaneciendo al final.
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

    // Resplandor suave alrededor de Pac-Man (en Super Poder cambia de colores)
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

    if (!dying) {
      final glow = Paint()
        ..color = (isRainbow ? rainbowMain : kPacmanColor).withAlpha(
          isRainbow ? 125 : 50,
        )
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

    // Cuerpo con degradado radial (luz arriba a la izquierda). En Super Poder
    // Pac-Man brilla y cambia dinámicamente de colores arcoíris.
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.4),
        radius: 1.0,
        colors: isRainbow
            ? [rainbowHighlight, rainbowMain, rainbowShadow]
            : const [Color(0xFFFFF9C4), Colors.yellow, Color(0xFFFFA000)],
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
          ..strokeWidth = 1.6,
      );
    }
    canvas.restore();

    // Ojo (se dibuja sin rotar). Su posición depende de hacia dónde mira
    // Pac-Man para que nunca quede metido en la boca:
    //  - mirando a los lados o hacia abajo: arriba, un poco hacia el frente;
    //  - mirando hacia arriba: a un costado, a media altura.
    if (!dying) {
      final cosA = cos(facingAngle);
      final sinA = sin(facingAngle);
      final u = max(0.0, -sinA); // 0 = no mira hacia arriba, 1 = de lleno
      final ex = 0.25 * cosA + 1.0 * u;
      final ey = 0.25 * sinA - 0.85 * (1 - u) + 0.16 * u;
      final eyeCenter = center + Offset(ex, ey) * (radius * 0.55);

      canvas.drawCircle(eyeCenter, radius * 0.2, Paint()..color = kEyeColor);
      canvas.drawCircle(
        eyeCenter + Offset(-radius * 0.06, -radius * 0.07),
        radius * 0.06,
        Paint()..color = Colors.white.withAlpha(210),
      );

      // Escudo breve de seguridad tras responder una pregunta.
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
  }

  // ---------------------------------------------------------------------
  // Efectos
  // ---------------------------------------------------------------------

  void _drawParticles(Canvas canvas, double cellWidth, double cellHeight) {
    for (final p in particles) {
      final fade = 1 - p.progress;
      final paint = Paint()..color = p.color.withAlpha((255 * fade).round());
      canvas.drawCircle(
        Offset(p.x * cellWidth, p.y * cellHeight),
        p.size * cellWidth * (1 - 0.5 * p.progress),
        paint,
      );
    }
  }

  void _drawFloatingTexts(Canvas canvas, double cellWidth, double cellHeight) {
    for (final t in floatingTexts) {
      final p = t.progress;
      final alpha = p < 0.5 ? 255 : (255 * (1 - (p - 0.5) / 0.5)).round();
      // Pequeño "pop": el texto aparece un poco chico y crece rápido.
      final pop = p < 0.15 ? 0.7 + (p / 0.15) * 0.4 : 1.1 - (p - 0.15) * 0.1;

      final painter = TextPainter(
        text: TextSpan(
          text: t.text,
          style: TextStyle(
            color: t.color.withAlpha(alpha),
            fontSize: cellWidth * 0.42 * t.scale * pop,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(color: Colors.black.withAlpha(alpha), blurRadius: 3),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      painter.paint(
        canvas,
        Offset(
          t.x * cellWidth - painter.width / 2,
          t.y * cellHeight - painter.height / 2,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------
  // Fantasmas
  // ---------------------------------------------------------------------

  void _drawGhosts(Canvas canvas, double cellWidth, double cellHeight) {
    // La falda alterna entre dos formas para dar sensación de ondulación.
    final wavePhase = (DateTime.now().millisecondsSinceEpoch ~/ 160) % 2;

    for (final ghost in ghosts) {
      if (!ghost.isAlive) continue;

      final rect = Rect.fromLTWH(
        ghost.x * cellWidth,
        ghost.y * cellHeight,
        cellWidth,
        cellHeight,
      );

      Color bodyColor = ghost.color;
      if (ghost.mode == GhostMode.frightened) {
        final flashing =
            frightenedMsRemaining < kFrightenedFlashStartMs &&
            (frightenedMsRemaining ~/ 200) % 2 == 0;
        bodyColor = flashing
            ? kFrightenedGhostFlashColor
            : kFrightenedGhostColor;
      }

      final paint = Paint()..color = bodyColor;
      final path = Path();
      final left = rect.left + rect.width * 0.08;
      final right = rect.right - rect.width * 0.08;
      final top = rect.top + rect.height * 0.1;
      final bottom = rect.bottom - rect.height * 0.08;
      final radius = (right - left) / 2;

      // Cabeza redondeada
      path.moveTo(left, bottom);
      path.arcTo(
        Rect.fromCircle(
          center: Offset(rect.center.dx, top + radius),
          radius: radius,
        ),
        pi,
        pi,
        false,
      );
      path.lineTo(right, bottom);

      // Base ondulada (la "falda" clásica del fantasma), animada.
      const waveCount = 3;
      final waveWidth = (right - left) / (waveCount * 2);
      for (int i = 0; i < waveCount * 2; i++) {
        final dx = right - waveWidth * (i + 1);
        final high = (i + wavePhase) % 2 == 0;
        final dy = high ? bottom - rect.height * 0.12 : bottom;
        path.lineTo(dx, dy);
      }
      path.close();
      canvas.drawPath(path, paint);
      if (highContrast) {
        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }

      // Ojos
      if (ghost.mode != GhostMode.frightened) {
        final eyeWhite = Paint()..color = Colors.white;
        final eyeLeft = Offset(
          rect.center.dx - cellWidth * 0.15,
          rect.center.dy - cellHeight * 0.05,
        );
        final eyeRight = Offset(
          rect.center.dx + cellWidth * 0.15,
          rect.center.dy - cellHeight * 0.05,
        );
        canvas.drawCircle(eyeLeft, cellWidth * 0.09, eyeWhite);
        canvas.drawCircle(eyeRight, cellWidth * 0.09, eyeWhite);

        final pupilPaint = Paint()..color = Colors.black;
        final pupilOffset = _pupilOffsetFor(ghost.direction, cellWidth);
        canvas.drawCircle(eyeLeft + pupilOffset, cellWidth * 0.045, pupilPaint);
        canvas.drawCircle(
          eyeRight + pupilOffset,
          cellWidth * 0.045,
          pupilPaint,
        );
      } else {
        final eyeWhite = Paint()..color = Colors.white;
        canvas.drawCircle(
          Offset(rect.center.dx - cellWidth * 0.15, rect.center.dy),
          cellWidth * 0.06,
          eyeWhite,
        );
        canvas.drawCircle(
          Offset(rect.center.dx + cellWidth * 0.15, rect.center.dy),
          cellWidth * 0.06,
          eyeWhite,
        );
      }
    }
  }

  Offset _pupilOffsetFor(String direction, double cellWidth) {
    final d = cellWidth * 0.03;
    switch (direction) {
      case 'left':
        return Offset(-d, 0);
      case 'right':
        return Offset(d, 0);
      case 'up':
        return Offset(0, -d);
      case 'down':
        return Offset(0, d);
      default:
        return Offset.zero;
    }
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) {
    return oldDelegate.data != data;
  }
}
