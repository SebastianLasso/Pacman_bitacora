import 'dart:math';

import 'package:flutter/material.dart';

import 'constants.dart';
import 'effects.dart';
import 'game_map.dart';
import 'ghost.dart';
import 'pacman_avatar_painter.dart';
import 'pacman_customization.dart';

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
  int? giftX;
  int? giftY;
  int giftMsRemaining = 0;
  int freezeGhostsMsRemaining = 0;
  bool hasChristmasShield = false;
  List<Offset> pacmanTrail = const [];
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
    final theme = PacmanCustomization.selectedTheme;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final isChristmas = theme == MazeTheme.christmas;

    // Fondo temático (negro puro en alto contraste)
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = highContrast ? Colors.black : theme.backgroundColor,
    );

    // Nieve festiva suave detrás de los personajes en temas invernales/navideños
    if (theme.festiveSnow && !highContrast) {
      drawFestiveSnow(canvas, size, nowMs, count: 24, opacityScale: 0.72);
    }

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
          case 1: // Pared temática
            final wallPaint = Paint()
              ..color = highContrast
                  ? const Color(0xFF0D47A1)
                  : theme.wallColor;
            canvas.drawRect(rect, wallPaint);

            final borderPaint = Paint()
              ..color = highContrast
                  ? const Color(0xFF80D8FF)
                  : theme.wallBorderColor;
            final thickness = highContrast ? 2.6 : 2.0;
            canvas.drawRect(
              Rect.fromLTWH(rect.left, rect.top, rect.width, thickness),
              borderPaint,
            );
            canvas.drawRect(
              Rect.fromLTWH(rect.left, rect.top, thickness, rect.height),
              borderPaint,
            );

            // Lucecitas navideñas parpadeantes y copito de nieve en el tema Navidad
            if (isChristmas && !highContrast && (x + y) % 3 == 0) {
              const bulbColors = [
                Color(0xFFFF5252),
                Color(0xFFFFD740),
                Color(0xFF69F0AE),
                Color(0xFF40C4FF),
              ];
              final phase = ((nowMs ~/ 450) + x + y) % bulbColors.length;
              final bulbColor = bulbColors[phase];
              final bulbCenter = Offset(
                rect.center.dx,
                rect.top + rect.height * 0.52,
              );
              canvas.drawCircle(
                bulbCenter,
                cellWidth * 0.13,
                Paint()..color = bulbColor.withAlpha(70),
              );
              canvas.drawCircle(
                bulbCenter,
                cellWidth * 0.065,
                Paint()..color = bulbColor,
              );
            }
            break;

          case 2: // Punto normal
            canvas.drawCircle(
              rect.center,
              cellWidth * (highContrast ? 0.13 : 0.1),
              Paint()
                ..color = highContrast
                    ? const Color(0xFFFFFF8D)
                    : theme.dotColor,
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

    // Regalo navideño sorpresa (🎁) encima de su celda si está activo
    if (data.giftX != null && data.giftY != null) {
      final flashing =
          data.giftMsRemaining > 0 &&
          data.giftMsRemaining < 2000 &&
          (data.giftMsRemaining ~/ 140) % 2 == 0;
      if (!flashing) {
        final giftCenter = Offset(
          (data.giftX! + 0.5) * cellWidth,
          (data.giftY! + 0.5) * cellHeight,
        );
        _drawChristmasGift(canvas, giftCenter, cellWidth, cellHeight, nowMs);
      }
    }

    // Durante la animación de muerte los fantasmas se ocultan.
    if (dyingProgress == 0) {
      _drawGhosts(canvas, cellWidth, cellHeight, nowMs);
    }
    _drawGhostProjectiles(canvas, cellWidth, cellHeight);
    _drawPacmanTrail(canvas, cellWidth, cellHeight);
    _drawPacman(canvas, cellWidth, cellHeight, nowMs);
    _drawParticles(canvas, cellWidth, cellHeight);
    _drawFloatingTexts(canvas, cellWidth, cellHeight);
  }

  void _drawChristmasGift(
    Canvas canvas,
    Offset center,
    double cellWidth,
    double cellHeight,
    int nowMs,
  ) {
    final bob = sin(nowMs / 240.0) * cellHeight * 0.05;
    final c = Offset(center.dx, center.dy + bob);
    final boxW = cellWidth * 0.54;
    final boxH = cellHeight * 0.50;

    // Resplandor dorado navideño
    canvas.drawCircle(
      c,
      boxW * 0.72,
      Paint()
        ..color = Colors.amberAccent.withAlpha(75)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    final boxRect = Rect.fromCenter(center: c, width: boxW, height: boxH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(boxRect, Radius.circular(boxW * 0.14)),
      Paint()..color = const Color(0xFFE53935),
    );

    // Cinta dorada vertical y horizontal
    final ribbon = Paint()..color = const Color(0xFFFFD740);
    canvas.drawRect(
      Rect.fromCenter(center: c, width: boxW * 0.22, height: boxH),
      ribbon,
    );
    canvas.drawRect(
      Rect.fromCenter(center: c, width: boxW, height: boxH * 0.22),
      ribbon,
    );

    // Moño superior
    final bowY = boxRect.top - boxH * 0.08;
    canvas.drawCircle(
      Offset(c.dx - boxW * 0.14, bowY),
      boxW * 0.13,
      Paint()
        ..color = const Color(0xFFFFD740)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawCircle(
      Offset(c.dx + boxW * 0.14, bowY),
      boxW * 0.13,
      Paint()
        ..color = const Color(0xFFFFD740)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    if (highContrast) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(boxRect, Radius.circular(boxW * 0.14)),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  void _drawPacmanTrail(Canvas canvas, double cellWidth, double cellHeight) {
    if (dyingProgress > 0 || data.pacmanTrail.isEmpty) return;
    final showTrail = superPowerActive || data.hasChristmasShield;
    if (!showTrail) return;
    final baseRadius = min(cellWidth, cellHeight) * 0.36;
    final total = data.pacmanTrail.length;
    for (int i = 0; i < total; i++) {
      final pos = data.pacmanTrail[i];
      final factor = (i + 1) / (total + 1);
      final trailColor = superPowerActive
          ? HSVColor.fromAHSV(
              1.0,
              (rainbowMs * 0.35 + i * 38) % 360.0,
              0.85,
              1.0,
            ).toColor()
          : Colors.greenAccent;
      canvas.drawCircle(
        Offset((pos.dx + 0.5) * cellWidth, (pos.dy + 0.5) * cellHeight),
        baseRadius * (0.45 + 0.45 * factor),
        Paint()..color = trailColor.withAlpha((110 * factor).round()),
      );
    }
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
  // Pac-Man personalizado (color, sombrero y máscara)
  // ---------------------------------------------------------------------

  void _drawPacman(
    Canvas canvas,
    double cellWidth,
    double cellHeight,
    int nowMs,
  ) {
    final center = Offset(
      (pacmanX + 0.5) * cellWidth,
      (pacmanY + 0.5) * cellHeight,
    );
    final baseRadius = min(cellWidth, cellHeight) * 0.45;
    drawCustomizedPacman(
      canvas,
      center: center,
      baseRadius: baseRadius,
      facingAngle: facingAngle,
      mouthOpenness: mouthOpenness,
      colorSkin: PacmanCustomization.selectedColor,
      hat: PacmanCustomization.selectedHat,
      mask: PacmanCustomization.selectedMask,
      superPowerActive: superPowerActive,
      rainbowMs: rainbowMs,
      highContrast: highContrast,
      dyingProgress: dyingProgress,
      invulnerableMsRemaining: invulnerableMsRemaining,
    );

    // Halo giratorio de Escudo Navideño (regalo sorpresa 🛡️)
    if (data.hasChristmasShield && dyingProgress == 0) {
      final spin = nowMs / 350.0;
      final shieldR = baseRadius * 1.24;
      canvas.drawCircle(
        center,
        shieldR,
        Paint()
          ..color = Colors.greenAccent.withAlpha(195)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: shieldR),
        spin,
        pi * 0.7,
        false,
        Paint()
          ..color = Colors.amberAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round,
      );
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

  void _drawGhosts(
    Canvas canvas,
    double cellWidth,
    double cellHeight,
    int nowMs,
  ) {
    // La falda alterna entre dos formas para dar sensación de ondulación.
    final wavePhase = (nowMs ~/ 160) % 2;
    final frozen = data.freezeGhostsMsRemaining > 0;

    for (final ghost in ghosts) {
      final rect = Rect.fromLTWH(
        ghost.x * cellWidth,
        ghost.y * cellHeight,
        cellWidth,
        cellHeight,
      );

      // Ojos volando de regreso a la base cuando fue atrapado
      if (ghost.returningToBase) {
        canvas.drawCircle(
          rect.center,
          cellWidth * 0.24,
          Paint()
            ..color = Colors.cyanAccent.withAlpha(70)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        final eyeWhite = Paint()..color = Colors.white;
        final eyeLeft = Offset(
          rect.center.dx - cellWidth * 0.14,
          rect.center.dy - cellHeight * 0.03,
        );
        final eyeRight = Offset(
          rect.center.dx + cellWidth * 0.14,
          rect.center.dy - cellHeight * 0.03,
        );
        canvas.drawCircle(eyeLeft, cellWidth * 0.10, eyeWhite);
        canvas.drawCircle(eyeRight, cellWidth * 0.10, eyeWhite);
        final pupilPaint = Paint()..color = const Color(0xFF0D47A1);
        final pupilOffset = _pupilOffsetFor(ghost.direction, cellWidth);
        canvas.drawCircle(eyeLeft + pupilOffset, cellWidth * 0.05, pupilPaint);
        canvas.drawCircle(eyeRight + pupilOffset, cellWidth * 0.05, pupilPaint);
        continue;
      }

      if (!ghost.isAlive) continue;

      Color bodyColor = ghost.color;
      if (frozen && ghost.mode != GhostMode.frightened) {
        bodyColor = const Color(0xFF80D8FF);
      } else if (ghost.mode == GhostMode.frightened) {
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

      // Gorrito navideño en todos los fantasmas (Edición Navidad 🎅)
      if (PacmanCustomization.selectedTheme.ghostSantaHats) {
        drawSantaHatOnGhost(
          canvas,
          Offset(rect.center.dx, top),
          radius * 0.86,
        );
      }

      // Escarcha cristalina cuando están congelados por el Regalo ❄️
      if (frozen) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect.deflate(cellWidth * 0.05),
            Radius.circular(cellWidth * 0.2),
          ),
          Paint()
            ..color = Colors.cyanAccent.withAlpha(185)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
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
