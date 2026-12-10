import 'dart:math';

import 'app_settings.dart';
import 'constants.dart';

/// Define los mapas disponibles y cómo escala la dificultad con el nivel.
class Levels {
  Levels._();

  // Los 5 mapas rotan: niveles 1..5 usan cada uno un laberinto distinto
  // (incluyendo doble portal cian 6 y naranja 7 en niveles 4 y 5), y desde el
  // nivel 6 rotan con mayor dificultad progresiva.
  //
  // Valores de celda: 1 = pared, 2 = punto normal, 6 = portal cian, 7 = portal naranja.
  // Ya no hay frutas (3) fijas en el mapa: aparecen dinámicamente durante la partida.
  static const List<List<List<int>>> _layouts = [
    // Mapa 1: laberinto clásico.
    [
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
      [1, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 1],
      [1, 2, 1, 1, 2, 1, 2, 1, 2, 1, 2, 1, 1, 2, 1],
      [1, 2, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 2, 1],
      [1, 2, 1, 1, 2, 1, 1, 1, 1, 1, 2, 1, 1, 2, 1],
      [1, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 1],
      [1, 2, 1, 1, 2, 1, 2, 1, 2, 1, 2, 1, 1, 2, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
    ],
    // Mapa 2: mismo estilo, invertido verticalmente (recorrido distinto).
    [
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
      [1, 2, 1, 1, 2, 1, 2, 1, 2, 1, 2, 1, 1, 2, 1],
      [1, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 1],
      [1, 2, 1, 1, 2, 1, 1, 1, 1, 1, 2, 1, 1, 2, 1],
      [1, 2, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 2, 1],
      [1, 2, 1, 1, 2, 1, 2, 1, 2, 1, 2, 1, 1, 2, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
    ],
    // Mapa 3: laberinto simétrico con pasillos claros y portales laterales (6)
    // para escapar con estrategia sin sentirse encerrado.
    [
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
      [1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 2, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
      [1, 6, 1, 1, 2, 1, 2, 1, 2, 1, 2, 1, 1, 6, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
      [1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 2, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
    ],
    // Mapa 4: Doble portal — laterales cian (6) + diagonales naranja (7).
    [
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
      [1, 2, 2, 7, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 1],
      [1, 2, 1, 1, 2, 1, 2, 1, 2, 1, 2, 1, 1, 2, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
      [1, 6, 1, 2, 1, 1, 2, 1, 2, 1, 1, 2, 1, 6, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
      [1, 2, 1, 1, 2, 1, 2, 1, 2, 1, 2, 1, 1, 2, 1],
      [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 7, 2, 2, 1],
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
    ],
    // Mapa 5: Fortaleza Navideña con cámara central y doble portal en cruz (6 y 7).
    [
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
      [1, 2, 2, 2, 2, 2, 2, 6, 2, 2, 2, 2, 2, 2, 1],
      [1, 2, 1, 2, 1, 1, 2, 1, 2, 1, 1, 2, 1, 2, 1],
      [1, 2, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 2, 1],
      [1, 7, 2, 2, 1, 2, 1, 2, 1, 2, 1, 2, 2, 7, 1],
      [1, 2, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 2, 1],
      [1, 2, 1, 2, 1, 1, 2, 1, 2, 1, 1, 2, 1, 2, 1],
      [1, 2, 2, 2, 2, 2, 2, 6, 2, 2, 2, 2, 2, 2, 1],
      [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
    ],
  ];

  static int get mapCount => _layouts.length;

  /// Puntos de aparición válidos para los fantasmas según el mapa del nivel.
  static List<List<double>> ghostStartsForLevel(int level) {
    final mapIndex = (level - 1) % _layouts.length;
    if (mapIndex == 2) {
      return const [
        [5, 3],
        [9, 3],
        [7, 7],
      ];
    }
    if (mapIndex == 3) {
      return const [
        [5, 3],
        [9, 3],
        [7, 5],
        [7, 7],
      ];
    }
    if (mapIndex == 4) {
      return const [
        [5, 3],
        [9, 3],
        [7, 4],
        [7, 5],
      ];
    }
    return const [
      [6, 3],
      [8, 3],
      [7, 7],
    ];
  }

  /// Cantidad de cubos intermitentes (trampas) activos a partir del nivel 3.
  static int trapCountForLevel(int level) {
    if (level < 3) return 0;
    return level >= 5 ? 3 : 2;
  }

  /// Decide puramente al azar si al completar un nivel aparece el reto bonus
  /// (vida extra o puntos). Aplica igual para todos los niveles, sin depender
  /// de si es un nivel inicial o avanzado.
  static bool shouldOfferLevelBonus(Random random) {
    return random.nextDouble() < 0.45;
  }

  /// Devuelve una copia nueva (mutable) del layout que le toca a este nivel.
  /// Desde el nivel 3 coloca cubos intermitentes (5) en celdas abiertas al azar
  /// (evitando el inicio de Pac-Man, spawns de fantasmas y portales).
  static List<List<int>> layoutForLevel(int level, [Random? random]) {
    final base = _layouts[(level - 1) % _layouts.length];
    final layout = base.map((row) => List<int>.from(row)).toList();

    final trapCount = trapCountForLevel(level);
    if (trapCount > 0) {
      final rng = random ?? Random();
      final spawns = ghostStartsForLevel(level);
      final candidates = <List<int>>[];

      for (int y = 1; y < kMapHeight - 1; y++) {
        for (int x = 1; x < kMapWidth - 1; x++) {
          if (layout[y][x] != 2) continue;
          // Evitamos el inicio de Pac-Man y su salida inmediata.
          if (x <= 2 && y <= 2) continue;
          // Evitamos spawns de fantasmas.
          final nearGhost = spawns.any(
            (s) => (s[0].round() == x && s[1].round() == y),
          );
          if (nearGhost) continue;
          // Evitamos celdas pegadas a portales para no taparlos.
          if (_isAdjacentToPortal(layout, x, y)) continue;
          candidates.add([x, y]);
        }
      }

      candidates.shuffle(rng);
      final count = min(trapCount, candidates.length);
      for (int i = 0; i < count; i++) {
        final p = candidates[i];
        layout[p[1]][p[0]] = 5;
      }
    }

    return layout;
  }

  static bool _isAdjacentToPortal(List<List<int>> layout, int x, int y) {
    const dirs = [
      [0, 0],
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1],
    ];
    for (final d in dirs) {
      final nx = x + d[0];
      final ny = y + d[1];
      if (nx >= 0 && nx < kMapWidth && ny >= 0 && ny < kMapHeight) {
        final cell = layout[ny][nx];
        if (cell == 6 || cell == 7) return true;
      }
    }
    return false;
  }

  // -------------------------------------------------------------------
  // Escalado proporcional de velocidades y dificultad.
  // La velocidad de los fantasmas siempre se calcula como un porcentaje
  // controlado de la velocidad actual de Pac-Man, subiendo suave con cada
  // nivel pero manteniendo siempre ventaja justa para el jugador.
  // -------------------------------------------------------------------

  /// Velocidad de Pac-Man según nivel y dificultad elegida.
  static double pacmanSpeedForLevel(
    int level, {
    GameDifficulty difficulty = GameDifficulty.classic,
  }) {
    final base = (kPacmanSpeed + (level - 1) * 0.04).clamp(
      kPacmanSpeed,
      kPacmanSpeed + 0.32,
    );
    return base * difficulty.pacmanMultiplier;
  }

  /// Relación (velocidad fantasma / velocidad Pac-Man):
  /// inicia en 64% en nivel 1 y sube +1.5% por nivel hasta un techo justo de
  /// 78% (en Desafío hasta 82%), dando margen real para girar y escapar.
  static double ghostSpeedRatioForLevel(
    int level, {
    GameDifficulty difficulty = GameDifficulty.classic,
  }) {
    final baseRatio = (0.64 + (level - 1) * 0.015).clamp(0.64, 0.78);
    return (baseRatio + difficulty.ghostRatioOffset).clamp(0.60, 0.86);
  }

  static double ghostSpeedForLevel(
    int level, {
    GameDifficulty difficulty = GameDifficulty.classic,
  }) {
    return pacmanSpeedForLevel(level, difficulty: difficulty) *
        ghostSpeedRatioForLevel(level, difficulty: difficulty);
  }

  static double frightenedSpeedForLevel(
    int level, {
    GameDifficulty difficulty = GameDifficulty.classic,
  }) {
    final ratio = (0.44 + (level - 1) * 0.012).clamp(0.44, 0.54);
    return pacmanSpeedForLevel(level, difficulty: difficulty) * ratio;
  }

  /// Velocidad de proyectiles (nivel 4+) proporcional a Pac-Man.
  static double ghostProjectileSpeedForLevel(
    int level, {
    GameDifficulty difficulty = GameDifficulty.classic,
  }) {
    return pacmanSpeedForLevel(level, difficulty: difficulty) * 0.74;
  }

  static int frightenedDurationForLevel(int level) {
    final duration = kFrightenedDurationMs - (level - 1) * 350;
    return duration.clamp(2600, kFrightenedDurationMs);
  }

  static int ghostCountForLevel(int level) {
    final count = 3 + ((level - 1) ~/ 3);
    return count.clamp(3, kGhostColors.length);
  }

  /// Cuánto tiempo permanece visible una fruta antes de desaparecer si no
  /// se come. Baja con el nivel, hasta un mínimo razonable.
  static int fruitLifetimeForLevel(int level) {
    final duration = kFruitLifetimeMs - (level - 1) * 500;
    return duration.clamp(3000, kFruitLifetimeMs);
  }
}
