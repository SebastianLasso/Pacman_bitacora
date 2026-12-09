import 'dart:math';

import 'constants.dart';
import 'levels.dart';

/// Instantánea serializable del estado actual del laberinto (puntos comidos,
/// fruta activa y temporizador/posiciones de paredes trampa).
class GameMapSnapshot {
  final List<List<int>> layout;
  final int trapTimerMs;
  final bool trapWallsOpen;
  final int trapMsUntilClose;
  final int activeTrapCount;
  final Map<int, int> trapUnderlying;

  const GameMapSnapshot({
    required this.layout,
    required this.trapTimerMs,
    required this.trapWallsOpen,
    required this.trapMsUntilClose,
    required this.activeTrapCount,
    required this.trapUnderlying,
  });

  Map<String, dynamic> toJson() => {
    'layout': layout.map((row) => List<int>.from(row)).toList(),
    'trapTimerMs': trapTimerMs,
    'trapWallsOpen': trapWallsOpen,
    'trapMsUntilClose': trapMsUntilClose,
    'activeTrapCount': activeTrapCount,
    'trapUnderlying': {
      for (final entry in trapUnderlying.entries) '${entry.key}': entry.value,
    },
  };

  static GameMapSnapshot? fromJson(Map<String, dynamic> json) {
    final rawLayout = json['layout'];
    if (rawLayout is! List || rawLayout.length != kMapHeight) return null;
    final parsedLayout = <List<int>>[];
    for (final row in rawLayout) {
      if (row is! List || row.length != kMapWidth) return null;
      parsedLayout.add(row.map((cell) => (cell as num).toInt()).toList());
    }

    final rawUnderlying = json['trapUnderlying'];
    final underlying = <int, int>{};
    if (rawUnderlying is Map) {
      for (final entry in rawUnderlying.entries) {
        final key = int.tryParse(entry.key.toString());
        if (key != null && entry.value is num) {
          underlying[key] = (entry.value as num).toInt();
        }
      }
    }

    return GameMapSnapshot(
      layout: parsedLayout,
      trapTimerMs: (json['trapTimerMs'] as num?)?.toInt() ?? 0,
      trapWallsOpen: json['trapWallsOpen'] as bool? ?? true,
      trapMsUntilClose: (json['trapMsUntilClose'] as num?)?.toInt() ?? kTrapOpenMs,
      activeTrapCount: (json['activeTrapCount'] as num?)?.toInt() ?? 0,
      trapUnderlying: underlying,
    );
  }
}

class GameMap {
  static const List<List<int>> originalLayout = [
    [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
    [1, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 1],
    [1, 2, 1, 1, 2, 1, 2, 1, 2, 1, 2, 1, 1, 2, 1],
    [1, 3, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1, 3, 1],
    [1, 2, 1, 1, 2, 1, 1, 1, 1, 1, 2, 1, 1, 2, 1],
    [1, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 1],
    [1, 2, 1, 1, 2, 1, 2, 1, 2, 1, 2, 1, 1, 2, 1],
    [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
    [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
  ];

  static late List<List<int>> layout;
  static int _trapTimerMs = 0;
  static bool trapWallsOpen = true;
  static int trapMsUntilClose = kTrapOpenMs;
  static int _activeTrapCount = 0;
  static final Random _rand = Random();

  /// Conserva qué había originalmente debajo de cada cubo trampa (0 = vacío,
  /// 2 = punto normal) para que al reubicarse al azar nunca se pierdan puntos.
  static final Map<int, int> _trapUnderlying = {};

  static bool get trapWallsWarning =>
      trapWallsOpen && trapMsUntilClose <= kTrapWarnMs;

  // Punto de aparición de Pac-Man.
  static const List<double> pacmanStart = [1, 1];

  // Puntos de aparición de los fantasmas (celdas abiertas cerca del centro).
  static const List<List<double>> ghostStarts = [
    [6, 3],
    [8, 3],
    [7, 7],
  ];

  static int _cellKey(int x, int y) => y * kMapWidth + x;

  static void resetMap() {
    layout = originalLayout.map((row) => List<int>.from(row)).toList();
    _activeTrapCount = 0;
    _resetDynamicState();
  }

  static void loadLevel(int level, [Random? random]) {
    layout = Levels.layoutForLevel(level, random);
    _activeTrapCount = Levels.trapCountForLevel(level);
    _resetDynamicState();
  }

  static GameMapSnapshot captureSnapshot() {
    return GameMapSnapshot(
      layout: layout.map((row) => List<int>.from(row)).toList(),
      trapTimerMs: _trapTimerMs,
      trapWallsOpen: trapWallsOpen,
      trapMsUntilClose: trapMsUntilClose,
      activeTrapCount: _activeTrapCount,
      trapUnderlying: Map<int, int>.from(_trapUnderlying),
    );
  }

  static void restoreSnapshot(GameMapSnapshot snapshot) {
    layout = snapshot.layout.map((row) => List<int>.from(row)).toList();
    _trapTimerMs = snapshot.trapTimerMs;
    trapWallsOpen = snapshot.trapWallsOpen;
    trapMsUntilClose = snapshot.trapMsUntilClose;
    _activeTrapCount = snapshot.activeTrapCount;
    _trapUnderlying
      ..clear()
      ..addAll(snapshot.trapUnderlying);
  }

  static void _resetDynamicState() {
    _trapTimerMs = 0;
    trapWallsOpen = true;
    trapMsUntilClose = kTrapOpenMs;
    _trapUnderlying.clear();
    // Los cubos iniciales del nivel se colocan sobre celdas que tenían punto (2).
    for (int y = 0; y < kMapHeight; y++) {
      for (int x = 0; x < kMapWidth; x++) {
        if (layout[y][x] == 5) {
          _trapUnderlying[_cellKey(x, y)] = 2;
        }
      }
    }
  }

  /// Si la celda `(x, y)` tiene un cubo trampa abierto con un punto debajo,
  /// consume ese punto y devuelve `true`.
  static bool consumeDotUnderTrap(int x, int y) {
    final key = _cellKey(x, y);
    if (layout[y][x] == 5 && _trapUnderlying[key] == 2) {
      _trapUnderlying[key] = 0;
      return true;
    }
    return false;
  }

  /// Actualiza el temporizador de cubos intermitentes. Cuando terminan de estar
  /// cerrados y vuelven a abrirse, los reubica en nuevas celdas al azar del
  /// laberinto sin caer sobre Pac-Man, fantasmas, frutas ni portales.
  static void updateTrapTimer(
    int deltaMs, {
    double? pacmanX,
    double? pacmanY,
    List<List<double>> occupiedPositions = const [],
    Random? random,
  }) {
    final wasOpen = trapWallsOpen;
    _trapTimerMs += deltaMs;
    final cycleMs = kTrapOpenMs + kTrapClosedMs;
    final phase = _trapTimerMs % cycleMs;
    trapWallsOpen = phase < kTrapOpenMs;
    trapMsUntilClose = trapWallsOpen ? (kTrapOpenMs - phase) : 0;

    // Al volver a abrirse tras un ciclo cerrado, movemos los cubos a lugares
    // aleatorios nuevos del laberinto.
    if (!wasOpen && trapWallsOpen && _activeTrapCount > 0) {
      relocateTrapsRandomly(
        pacmanX: pacmanX,
        pacmanY: pacmanY,
        occupiedPositions: occupiedPositions,
        random: random,
      );
    }
  }

  /// Reubica todos los cubos trampa (celda 5) a nuevas posiciones aleatorias
  /// válidas del laberinto, restaurando exactamente el contenido anterior.
  static void relocateTrapsRandomly({
    double? pacmanX,
    double? pacmanY,
    List<List<double>> occupiedPositions = const [],
    Random? random,
  }) {
    if (_activeTrapCount <= 0) return;
    final rng = random ?? _rand;

    // 1. Restaurar las celdas donde estaban los cubos anteriores.
    for (int y = 0; y < kMapHeight; y++) {
      for (int x = 0; x < kMapWidth; x++) {
        if (layout[y][x] == 5) {
          layout[y][x] = _trapUnderlying.remove(_cellKey(x, y)) ?? 0;
        }
      }
    }
    _trapUnderlying.clear();

    // 2. Recolectar celdas candidatas seguras en cualquier parte del laberinto.
    final candidates = <List<int>>[];
    for (int y = 1; y < kMapHeight - 1; y++) {
      for (int x = 1; x < kMapWidth - 1; x++) {
        final cell = layout[y][x];
        if (cell != 0 && cell != 2) continue;
        // No bloquear el punto de inicio de Pac-Man.
        if (x == pacmanStart[0].round() && y == pacmanStart[1].round()) {
          continue;
        }
        // No colocar encima o pegado a Pac-Man.
        if (pacmanX != null &&
            pacmanY != null &&
            (x - pacmanX).abs() < 1.3 &&
            (y - pacmanY).abs() < 1.3) {
          continue;
        }
        // No colocar encima de fantasmas vivos.
        final hitsEntity = occupiedPositions.any(
          (pos) => (x - pos[0]).abs() < 1.1 && (y - pos[1]).abs() < 1.1,
        );
        if (hitsEntity) continue;
        // No bloquear portales ni sus salidas inmediatas.
        if (_nearPortal(x, y)) continue;

        candidates.add([x, y]);
      }
    }

    candidates.shuffle(rng);
    final count = min(_activeTrapCount, candidates.length);
    for (int i = 0; i < count; i++) {
      final p = candidates[i];
      final x = p[0];
      final y = p[1];
      _trapUnderlying[_cellKey(x, y)] = layout[y][x];
      layout[y][x] = 5;
    }
  }

  static bool _nearPortal(int x, int y) {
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
        final c = layout[ny][nx];
        if (c == 6 || c == 7) return true;
      }
    }
    return false;
  }

  static bool isWall(int x, int y) {
    if (x < 0 || x >= kMapWidth || y < 0 || y >= kMapHeight) return true;
    final cell = layout[y][x];
    return cell == 1 || (cell == 5 && !trapWallsOpen);
  }

  static List<int>? otherTeleporterFor(int x, int y) {
    if (x < 0 || x >= kMapWidth || y < 0 || y >= kMapHeight) return null;
    final cell = layout[y][x];
    if (cell != 6 && cell != 7) return null;

    for (int row = 0; row < kMapHeight; row++) {
      for (int column = 0; column < kMapWidth; column++) {
        if (layout[row][column] == cell && (column != x || row != y)) {
          return [column, row];
        }
      }
    }
    return null;
  }

  /// Indica si bajo un cubo trampa abierto todavía hay un punto normal (2).
  static bool hasDotUnderTrap(int x, int y) {
    return layout[y][x] == 5 && _trapUnderlying[_cellKey(x, y)] == 2;
  }

  /// Cuenta cuántos puntos (normales y power pellets) quedan sin comer,
  /// incluyendo los puntos que estén temporalmente debajo de un cubo trampa.
  static int countRemainingPellets() {
    int count = 0;
    for (int y = 0; y < kMapHeight; y++) {
      for (int x = 0; x < kMapWidth; x++) {
        final cell = layout[y][x];
        if (cell == 2 || cell == 3) {
          count++;
        } else if (cell == 5 && _trapUnderlying[_cellKey(x, y)] == 2) {
          count++;
        }
      }
    }
    return count;
  }
}
