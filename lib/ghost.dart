import 'dart:math';

import 'package:flutter/material.dart';

import 'constants.dart';
import 'game_map.dart';

enum GhostMode { normal, frightened }

/// Personalidad arcade de cada fantasma navideño.
enum GhostPersonality {
  chaser, // Rojo: persigue directamente a Pac-Man
  ambusher, // Rosa: apunta 3 celdas delante para emboscar
  flanker, // Cian: flanquea por los costados para rodearte
  shy, // Naranja: persigue de lejos pero se desvía al estar muy cerca
}

class Ghost {
  double x;
  double y;
  String direction;
  final Color color;
  final double startX;
  final double startY;
  final GhostPersonality personality;

  /// Compatibilidad: indica si este fantasma es el perseguidor directo.
  bool get chaser => personality == GhostPersonality.chaser;

  GhostMode mode = GhostMode.normal;

  /// Se marca en true la primera vez que Pac-Man se lo come estando
  /// asustado. Se usa para saber si ya se completó el nivel (hay que
  /// comerse a todos los fantasmas al menos una vez).
  bool eatenThisLevel = false;

  /// Cuando Pac-Man lo atrapa, sus ojitos regresan volando a su base antes de
  /// desaparecer del todo hasta el próximo nivel.
  bool returningToBase = false;

  /// Un fantasma comido ya no representa peligro hasta que termina el nivel.
  bool get isAlive => !eatenThisLevel;

  /// Velocidades (celdas por segundo), configurables desde afuera según
  /// la dificultad del nivel actual.
  double normalSpeed = kGhostSpeed;
  double frightenedSpeed = kFrightenedGhostSpeed;
  int weaponMsRemaining = 0;
  int shotCooldownMs = 0;

  /// Evita que un teletransportador rebote al fantasma de un lado a otro
  /// sin parar apenas llega.
  int teleportCooldownMs = 0;

  static final Random _rand = Random();

  static const Map<String, String> _opposite = {
    'up': 'down',
    'down': 'up',
    'left': 'right',
    'right': 'left',
  };

  static const Map<String, List<int>> _deltas = {
    'up': [0, -1],
    'down': [0, 1],
    'left': [-1, 0],
    'right': [1, 0],
  };

  Ghost({
    required this.startX,
    required this.startY,
    required this.color,
    this.direction = 'up',
    bool chaser = false,
    GhostPersonality? personality,
  }) : personality =
           personality ??
           (chaser ? GhostPersonality.chaser : GhostPersonality.flanker),
       x = startX,
       y = startY;

  /// Devuelve al fantasma a su punto de origen (por ejemplo, después de que
  /// Pac-Man pierde una vida). No lo "revive": si ya fue comido en este
  /// nivel, sigue eliminado.
  void reset() {
    x = startX;
    y = startY;
    direction = 'up';
    mode = GhostMode.normal;
    returningToBase = false;
    teleportCooldownMs = 0;
    weaponMsRemaining = 0;
    shotCooldownMs = 0;
  }

  /// Pac-Man se comió al fantasma: queda eliminado y sus ojos regresan a base.
  void defeat() {
    eatenThisLevel = true;
    returningToBase = true;
    mode = GhostMode.normal;
    weaponMsRemaining = 0;
    shotCooldownMs = 0;
  }

  List<String> _openDirections(int gx, int gy, {bool allowReverse = false}) {
    final dirs = <String>[];
    for (final d in _deltas.keys) {
      if (!allowReverse && d == _opposite[direction]) continue;
      final delta = _deltas[d]!;
      if (!GameMap.isWall(gx + delta[0], gy + delta[1])) {
        dirs.add(d);
      }
    }

    // Si es un callejón sin salida, se permite retroceder.
    if (dirs.isEmpty && !allowReverse) {
      return _openDirections(gx, gy, allowReverse: true);
    }
    return dirs;
  }

  List<double> _scatterCornerForPersonality() {
    switch (personality) {
      case GhostPersonality.chaser:
        return [kMapWidth - 2.0, 1.0];
      case GhostPersonality.ambusher:
        return [1.0, kMapHeight - 2.0];
      case GhostPersonality.flanker:
        return [kMapWidth - 2.0, kMapHeight - 2.0];
      case GhostPersonality.shy:
        return [startX, startY];
    }
  }

  List<double> _targetForPersonality(
    double pacmanX,
    double pacmanY,
    String pacmanDirection,
  ) {
    final pDelta = _deltas[pacmanDirection] ?? const [1, 0];
    final dx = x - pacmanX;
    final dy = y - pacmanY;
    final distSq = dx * dx + dy * dy;

    switch (personality) {
      case GhostPersonality.chaser:
        return [pacmanX, pacmanY];
      case GhostPersonality.ambusher:
        // Si ya está muy cerca, abre paso hacia su esquina para no hacer
        // pinzas imposibles en pasillos estrechos.
        if (distSq < 6.5) {
          return _scatterCornerForPersonality();
        }
        return [
          (pacmanX + pDelta[0] * 2).clamp(1.0, kMapWidth - 2.0),
          (pacmanY + pDelta[1] * 2).clamp(1.0, kMapHeight - 2.0),
        ];
      case GhostPersonality.flanker:
        // Patrulla de forma amplia; evita pegarse encima si ya está cerca.
        if (distSq < 9.0) {
          return _scatterCornerForPersonality();
        }
        return [
          (pacmanX + pDelta[0] * 2 - pDelta[1] * 2).clamp(1.0, kMapWidth - 2.0),
          (pacmanY + pDelta[1] * 2 + pDelta[0] * 2).clamp(
            1.0,
            kMapHeight - 2.0,
          ),
        ];
      case GhostPersonality.shy:
        // Si está lejos se acerca; a menos de ~5.5 celdas se retira a su zona.
        if (distSq > 30.0) {
          return [pacmanX, pacmanY];
        }
        return [startX, startY];
    }
  }

  String _chooseDirection(
    List<String> options,
    double pacmanX,
    double pacmanY,
    String pacmanDirection, {
    required bool scatterMode,
  }) {
    if (mode == GhostMode.frightened) {
      // Asustados huyen moderadamente para que sean alcanzables con el poder.
      if (_rand.nextDouble() < 0.35) {
        String farthest = options.first;
        double maxDist = -1;
        for (final d in options) {
          final delta = _deltas[d]!;
          final nx = x.round() + delta[0];
          final ny = y.round() + delta[1];
          final dist =
              (nx - pacmanX) * (nx - pacmanX) + (ny - pacmanY) * (ny - pacmanY);
          if (dist > maxDist) {
            maxDist = dist;
            farthest = d;
          }
        }
        return farthest;
      }
      return options[_rand.nextInt(options.length)];
    }

    // Durante las fases de dispersión (Scatter) los fantasmas se abren hacia
    // sus esquinas para dar respiro y evitar encierros injustos.
    if (scatterMode) {
      if (_rand.nextDouble() < 0.72) {
        final corner = _scatterCornerForPersonality();
        return _bestDirectionToward(options, corner[0], corner[1]);
      }
      return options[_rand.nextInt(options.length)];
    }

    final tacticalChance = switch (personality) {
      GhostPersonality.chaser => 0.68,
      GhostPersonality.ambusher => 0.46,
      GhostPersonality.flanker => 0.36,
      GhostPersonality.shy => 0.45,
    };
    if (_rand.nextDouble() > tacticalChance) {
      return options[_rand.nextInt(options.length)];
    }

    final target = _targetForPersonality(pacmanX, pacmanY, pacmanDirection);
    return _bestDirectionToward(options, target[0], target[1]);
  }

  String _bestDirectionToward(
    List<String> options,
    double targetX,
    double targetY,
  ) {
    String best = options.first;
    double bestDist = double.infinity;
    for (final d in options) {
      final delta = _deltas[d]!;
      final nx = x.round() + delta[0];
      final ny = y.round() + delta[1];
      final dist =
          (nx - targetX) * (nx - targetX) + (ny - targetY) * (ny - targetY);
      if (dist < bestDist) {
        bestDist = dist;
        best = d;
      }
    }
    return best;
  }

  void update(
    double dt,
    double pacmanX,
    double pacmanY, {
    String pacmanDirection = 'right',
    bool frozen = false,
    bool scatterMode = false,
  }) {
    if (returningToBase) {
      final dx = startX - x;
      final dy = startY - y;
      final dist = sqrt(dx * dx + dy * dy);
      final step = 7.5 * dt;
      if (dist <= step || dist < 0.12) {
        x = startX;
        y = startY;
        returningToBase = false;
      } else {
        x += (dx / dist) * step;
        y += (dy / dist) * step;
        if (dx.abs() >= dy.abs()) {
          direction = dx > 0 ? 'right' : 'left';
        } else {
          direction = dy > 0 ? 'down' : 'up';
        }
      }
      return;
    }

    if (!isAlive || frozen) return;
    if (teleportCooldownMs > 0) {
      teleportCooldownMs = max(0, teleportCooldownMs - (dt * 1000).round());
    }

    final speed = mode == GhostMode.frightened ? frightenedSpeed : normalSpeed;
    var remaining = speed * dt;

    // Avanzamos por segmentos hasta el siguiente centro de celda para no
    // saltarnos cruces ni atravesar paredes aunque varíe el dt en móvil.
    for (int iter = 0; iter < 3 && remaining > 1e-6; iter++) {
      final gx = x.round();
      final gy = y.round();
      final atCenter = (x - gx).abs() < 1e-4 && (y - gy).abs() < 1e-4;

      if (atCenter) {
        x = gx.toDouble();
        y = gy.toDouble();

        if (teleportCooldownMs <= 0) {
          final dest = GameMap.otherTeleporterFor(gx, gy);
          if (dest != null) {
            x = dest[0].toDouble();
            y = dest[1].toDouble();
            teleportCooldownMs = 500;
            return;
          }
        }

        final options = _openDirections(gx, gy);
        if (options.isEmpty) {
          return; // rodeado momentáneamente por paredes trampa
        }
        direction = _chooseDirection(
          options,
          pacmanX,
          pacmanY,
          pacmanDirection,
          scatterMode: scatterMode,
        );
      }

      final delta = _deltas[direction]!;
      final dx = delta[0].toDouble();
      final dy = delta[1].toDouble();

      // Distancia hasta el próximo centro entero en la dirección actual.
      double distToNextCenter;
      int nextCellX;
      int nextCellY;
      if (dx != 0) {
        final targetX = dx > 0 ? x.floor() + 1.0 : x.ceil() - 1.0;
        distToNextCenter = (targetX - x).abs();
        nextCellX = targetX.round();
        nextCellY = gy;
      } else {
        final targetY = dy > 0 ? y.floor() + 1.0 : y.ceil() - 1.0;
        distToNextCenter = (targetY - y).abs();
        nextCellX = gx;
        nextCellY = targetY.round();
      }

      // Si una pared trampa se cerró justo delante, revertimos hacia atrás.
      if (GameMap.isWall(nextCellX, nextCellY)) {
        final rev = _opposite[direction]!;
        final revDelta = _deltas[rev]!;
        if (!GameMap.isWall(gx + revDelta[0], gy + revDelta[1])) {
          direction = rev;
          continue;
        }
        x = gx.toDouble();
        y = gy.toDouble();
        return;
      }

      if (distToNextCenter <= remaining) {
        x = nextCellX.toDouble();
        y = nextCellY.toDouble();
        remaining -= distToNextCenter;
      } else {
        x += dx * remaining;
        y += dy * remaining;
        remaining = 0;
      }
    }
  }
}

class GhostProjectile {
  double x;
  double y;
  final double velocityX;
  final double velocityY;

  GhostProjectile({
    required this.x,
    required this.y,
    required this.velocityX,
    required this.velocityY,
  });

  void update(double dt) {
    x += velocityX * dt;
    y += velocityY * dt;
  }
}
