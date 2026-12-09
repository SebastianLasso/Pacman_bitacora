import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constants.dart';
import 'game_map.dart';
import 'ghost.dart';

/// Instantánea serializable de un fantasma en partida.
class GhostSnapshot {
  final double x;
  final double y;
  final double startX;
  final double startY;
  final String direction;
  final int colorArgb;
  final bool chaser;
  final GhostMode mode;
  final bool eatenThisLevel;
  final int weaponMsRemaining;
  final int shotCooldownMs;
  final int teleportCooldownMs;

  const GhostSnapshot({
    required this.x,
    required this.y,
    required this.startX,
    required this.startY,
    required this.direction,
    required this.colorArgb,
    required this.chaser,
    required this.mode,
    required this.eatenThisLevel,
    required this.weaponMsRemaining,
    required this.shotCooldownMs,
    required this.teleportCooldownMs,
  });

  factory GhostSnapshot.fromGhost(Ghost ghost) {
    return GhostSnapshot(
      x: ghost.x,
      y: ghost.y,
      startX: ghost.startX,
      startY: ghost.startY,
      direction: ghost.direction,
      colorArgb: ghost.color.toARGB32(),
      chaser: ghost.chaser,
      mode: ghost.mode,
      eatenThisLevel: ghost.eatenThisLevel,
      weaponMsRemaining: ghost.weaponMsRemaining,
      shotCooldownMs: ghost.shotCooldownMs,
      teleportCooldownMs: ghost.teleportCooldownMs,
    );
  }

  Ghost toGhost({
    required double normalSpeed,
    required double frightenedSpeed,
  }) {
    return Ghost(
        startX: startX,
        startY: startY,
        color: Color(colorArgb),
        direction: direction,
        chaser: chaser,
      )
      ..x = x
      ..y = y
      ..mode = mode
      ..eatenThisLevel = eatenThisLevel
      ..normalSpeed = normalSpeed
      ..frightenedSpeed = frightenedSpeed
      ..weaponMsRemaining = weaponMsRemaining
      ..shotCooldownMs = shotCooldownMs
      ..teleportCooldownMs = teleportCooldownMs;
  }

  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'startX': startX,
    'startY': startY,
    'direction': direction,
    'colorArgb': colorArgb,
    'chaser': chaser,
    'mode': mode.index,
    'eatenThisLevel': eatenThisLevel,
    'weaponMsRemaining': weaponMsRemaining,
    'shotCooldownMs': shotCooldownMs,
    'teleportCooldownMs': teleportCooldownMs,
  };

  static GhostSnapshot? fromJson(Map<String, dynamic> json) {
    final x = (json['x'] as num?)?.toDouble();
    final y = (json['y'] as num?)?.toDouble();
    final startX = (json['startX'] as num?)?.toDouble();
    final startY = (json['startY'] as num?)?.toDouble();
    final direction = json['direction'] as String?;
    final colorArgb = (json['colorArgb'] as num?)?.toInt();
    if (x == null ||
        y == null ||
        startX == null ||
        startY == null ||
        direction == null ||
        colorArgb == null) {
      return null;
    }
    final modeIdx = (json['mode'] as num?)?.toInt() ?? 0;
    final mode = (modeIdx >= 0 && modeIdx < GhostMode.values.length)
        ? GhostMode.values[modeIdx]
        : GhostMode.normal;
    return GhostSnapshot(
      x: x,
      y: y,
      startX: startX,
      startY: startY,
      direction: direction,
      colorArgb: colorArgb,
      chaser: json['chaser'] as bool? ?? false,
      mode: mode,
      eatenThisLevel: json['eatenThisLevel'] as bool? ?? false,
      weaponMsRemaining: (json['weaponMsRemaining'] as num?)?.toInt() ?? 0,
      shotCooldownMs: (json['shotCooldownMs'] as num?)?.toInt() ?? 0,
      teleportCooldownMs: (json['teleportCooldownMs'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Instantánea serializable de un proyectil de fantasma.
class GhostProjectileSnapshot {
  final double x;
  final double y;
  final double velocityX;
  final double velocityY;

  const GhostProjectileSnapshot({
    required this.x,
    required this.y,
    required this.velocityX,
    required this.velocityY,
  });

  factory GhostProjectileSnapshot.fromProjectile(GhostProjectile p) {
    return GhostProjectileSnapshot(
      x: p.x,
      y: p.y,
      velocityX: p.velocityX,
      velocityY: p.velocityY,
    );
  }

  GhostProjectile toProjectile() {
    return GhostProjectile(
      x: x,
      y: y,
      velocityX: velocityX,
      velocityY: velocityY,
    );
  }

  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'velocityX': velocityX,
    'velocityY': velocityY,
  };

  static GhostProjectileSnapshot? fromJson(Map<String, dynamic> json) {
    final x = (json['x'] as num?)?.toDouble();
    final y = (json['y'] as num?)?.toDouble();
    final vx = (json['velocityX'] as num?)?.toDouble();
    final vy = (json['velocityY'] as num?)?.toDouble();
    if (x == null || y == null || vx == null || vy == null) return null;
    return GhostProjectileSnapshot(x: x, y: y, velocityX: vx, velocityY: vy);
  }
}

/// Estado completo de una partida pausada al salir con el botón de Menú.
class SavedGameState {
  final int level;
  final double pacmanX;
  final double pacmanY;
  final String direction;
  final String nextDirection;
  final double facingAngle;
  final double mouthOpenness;
  final double mouthPhase;
  final int score;
  final int lives;
  final int frightenedMsRemaining;
  final int frightenedMaxMs;
  final bool superPowerActive;
  final int rainbowMs;
  final int invulnerableMsRemaining;
  final int countdownMsRemaining;
  final int ghostComboCount;
  final int quizStreak;
  final bool paused;
  final int readyPauseMsRemaining;
  final bool dying;
  final int dyingMs;
  final int? fruitX;
  final int? fruitY;
  final int fruitActiveMsRemaining;
  final int fruitSpawnCountdownMs;
  final bool fruitOnEmptyCell;
  final int pacmanTeleportCooldownMs;
  final GameMapSnapshot mapSnapshot;
  final List<GhostSnapshot> ghosts;
  final List<GhostProjectileSnapshot> ghostProjectiles;

  const SavedGameState({
    required this.level,
    required this.pacmanX,
    required this.pacmanY,
    required this.direction,
    required this.nextDirection,
    required this.facingAngle,
    required this.mouthOpenness,
    required this.mouthPhase,
    required this.score,
    required this.lives,
    required this.frightenedMsRemaining,
    required this.frightenedMaxMs,
    required this.superPowerActive,
    required this.rainbowMs,
    required this.invulnerableMsRemaining,
    required this.countdownMsRemaining,
    required this.ghostComboCount,
    required this.quizStreak,
    required this.paused,
    required this.readyPauseMsRemaining,
    required this.dying,
    required this.dyingMs,
    required this.fruitX,
    required this.fruitY,
    required this.fruitActiveMsRemaining,
    required this.fruitSpawnCountdownMs,
    required this.fruitOnEmptyCell,
    required this.pacmanTeleportCooldownMs,
    required this.mapSnapshot,
    required this.ghosts,
    required this.ghostProjectiles,
  });

  Map<String, dynamic> toJson() => {
    'level': level,
    'pacmanX': pacmanX,
    'pacmanY': pacmanY,
    'direction': direction,
    'nextDirection': nextDirection,
    'facingAngle': facingAngle,
    'mouthOpenness': mouthOpenness,
    'mouthPhase': mouthPhase,
    'score': score,
    'lives': lives,
    'frightenedMsRemaining': frightenedMsRemaining,
    'frightenedMaxMs': frightenedMaxMs,
    'superPowerActive': superPowerActive,
    'rainbowMs': rainbowMs,
    'invulnerableMsRemaining': invulnerableMsRemaining,
    'countdownMsRemaining': countdownMsRemaining,
    'ghostComboCount': ghostComboCount,
    'quizStreak': quizStreak,
    'paused': paused,
    'readyPauseMsRemaining': readyPauseMsRemaining,
    'dying': dying,
    'dyingMs': dyingMs,
    'fruitX': fruitX,
    'fruitY': fruitY,
    'fruitActiveMsRemaining': fruitActiveMsRemaining,
    'fruitSpawnCountdownMs': fruitSpawnCountdownMs,
    'fruitOnEmptyCell': fruitOnEmptyCell,
    'pacmanTeleportCooldownMs': pacmanTeleportCooldownMs,
    'mapSnapshot': mapSnapshot.toJson(),
    'ghosts': ghosts.map((g) => g.toJson()).toList(),
    'ghostProjectiles': ghostProjectiles.map((p) => p.toJson()).toList(),
  };

  static SavedGameState? fromJson(Map<String, dynamic> json) {
    final level = (json['level'] as num?)?.toInt();
    final lives = (json['lives'] as num?)?.toInt();
    final rawMap = json['mapSnapshot'];
    final rawGhosts = json['ghosts'];
    if (level == null ||
        level < 1 ||
        lives == null ||
        lives <= 0 ||
        rawMap is! Map<String, dynamic> ||
        rawGhosts is! List ||
        rawGhosts.isEmpty) {
      return null;
    }

    final mapSnapshot = GameMapSnapshot.fromJson(rawMap);
    if (mapSnapshot == null) return null;

    final ghosts = <GhostSnapshot>[];
    for (final entry in rawGhosts) {
      if (entry is! Map<String, dynamic>) return null;
      final parsed = GhostSnapshot.fromJson(entry);
      if (parsed == null) return null;
      ghosts.add(parsed);
    }

    final projectiles = <GhostProjectileSnapshot>[];
    final rawProjectiles = json['ghostProjectiles'];
    if (rawProjectiles is List) {
      for (final entry in rawProjectiles) {
        if (entry is Map<String, dynamic>) {
          final parsed = GhostProjectileSnapshot.fromJson(entry);
          if (parsed != null) projectiles.add(parsed);
        }
      }
    }

    return SavedGameState(
      level: level,
      pacmanX: (json['pacmanX'] as num?)?.toDouble() ?? GameMap.pacmanStart[0],
      pacmanY: (json['pacmanY'] as num?)?.toDouble() ?? GameMap.pacmanStart[1],
      direction: json['direction'] as String? ?? 'right',
      nextDirection: json['nextDirection'] as String? ?? 'right',
      facingAngle: (json['facingAngle'] as num?)?.toDouble() ?? 0,
      mouthOpenness: (json['mouthOpenness'] as num?)?.toDouble() ?? 0.15,
      mouthPhase: (json['mouthPhase'] as num?)?.toDouble() ?? 0,
      score: (json['score'] as num?)?.toInt() ?? 0,
      lives: lives,
      frightenedMsRemaining:
          (json['frightenedMsRemaining'] as num?)?.toInt() ?? 0,
      frightenedMaxMs:
          (json['frightenedMaxMs'] as num?)?.toInt() ?? kFrightenedDurationMs,
      superPowerActive: json['superPowerActive'] as bool? ?? false,
      rainbowMs: (json['rainbowMs'] as num?)?.toInt() ?? 0,
      invulnerableMsRemaining:
          (json['invulnerableMsRemaining'] as num?)?.toInt() ?? 0,
      countdownMsRemaining:
          (json['countdownMsRemaining'] as num?)?.toInt() ?? 0,
      ghostComboCount: (json['ghostComboCount'] as num?)?.toInt() ?? 0,
      quizStreak: (json['quizStreak'] as num?)?.toInt() ?? 0,
      paused: json['paused'] as bool? ?? false,
      readyPauseMsRemaining:
          (json['readyPauseMsRemaining'] as num?)?.toInt() ?? 0,
      dying: json['dying'] as bool? ?? false,
      dyingMs: (json['dyingMs'] as num?)?.toInt() ?? 0,
      fruitX: (json['fruitX'] as num?)?.toInt(),
      fruitY: (json['fruitY'] as num?)?.toInt(),
      fruitActiveMsRemaining:
          (json['fruitActiveMsRemaining'] as num?)?.toInt() ?? 0,
      fruitSpawnCountdownMs:
          (json['fruitSpawnCountdownMs'] as num?)?.toInt() ??
          kFruitFirstDelayMs,
      fruitOnEmptyCell: json['fruitOnEmptyCell'] as bool? ?? false,
      pacmanTeleportCooldownMs:
          (json['pacmanTeleportCooldownMs'] as num?)?.toInt() ?? 0,
      mapSnapshot: mapSnapshot,
      ghosts: ghosts,
      ghostProjectiles: projectiles,
    );
  }
}

/// Guarda y restaura una partida pausada cuando el jugador vuelve al menú.
class SavedGameStorage {
  SavedGameStorage._();

  static const String _key = 'pacman_saved_game_v1';

  static SavedGameState? _cached;
  static Future<void>? _pendingOp;
  static int _mutationVersion = 0;

  static SavedGameState? get cached => _cached;

  static bool get hasSavedGame => _cached != null;

  static Future<SavedGameState?> load() async {
    final pending = _pendingOp;
    if (pending != null) {
      try {
        await pending;
      } catch (_) {}
    }
    final versionBefore = _mutationVersion;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (_mutationVersion != versionBefore) {
        return _cached;
      }
      if (raw == null || raw.isEmpty) {
        _cached = null;
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _cached = SavedGameState.fromJson(decoded);
        return _cached;
      }
      _cached = null;
      return null;
    } catch (_) {
      return _cached;
    }
  }

  static Future<void> save(SavedGameState state) {
    _cached = state;
    _mutationVersion++;
    final encoded = jsonEncode(state.toJson());
    final previous = _pendingOp;
    final op = () async {
      if (previous != null) {
        try {
          await previous;
        } catch (_) {}
      }
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_key, encoded);
      } catch (_) {
        // Conservamos la partida en memoria si falla el almacenamiento local.
      }
    }();
    _pendingOp = op;
    return op;
  }

  static Future<void> clear() {
    _cached = null;
    _mutationVersion++;
    final previous = _pendingOp;
    final op = () async {
      if (previous != null) {
        try {
          await previous;
        } catch (_) {}
      }
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_key);
      } catch (_) {}
    }();
    _pendingOp = op;
    return op;
  }

  static void resetForTest() {
    _cached = null;
    _pendingOp = null;
    _mutationVersion++;
  }
}
