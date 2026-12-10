import 'package:flutter/material.dart';

import 'pacman_customization.dart';

enum MissionKind {
  doubleCatch,
  quizStreakThree,
  usePortals,
  clearLevel,
  catchFourGhosts,
  fiveCorrectQuizzes,
}

class GameMission {
  final MissionKind kind;
  final String title;
  final String description;
  final int target;
  final int bonusPoints;
  final IconData icon;
  final Color color;

  int progress = 0;
  bool completed = false;

  GameMission({
    required this.kind,
    required this.title,
    required this.description,
    required this.target,
    required this.bonusPoints,
    required this.icon,
    required this.color,
  });
}

/// Administra las misiones rápidas dentro de la partida que dan puntos bonus
/// y desbloquean premios de personalización para Pac-Man.
class MissionsManager {
  MissionsManager._();

  static List<GameMission> _missions = _buildDefaultMissions();

  static List<GameMission> _buildDefaultMissions() => [
    GameMission(
      kind: MissionKind.doubleCatch,
      title: 'Cazador Doble',
      description: 'Atrapa 2 fantasmas en un mismo poder',
      target: 2,
      bonusPoints: 150,
      icon: Icons.flash_on_rounded,
      color: Colors.cyanAccent,
    ),
    GameMission(
      kind: MissionKind.quizStreakThree,
      title: 'Mente Brillante',
      description: 'Responde 3 retos seguidos sin fallar',
      target: 3,
      bonusPoints: 150,
      icon: Icons.psychology_rounded,
      color: Colors.greenAccent,
    ),
    GameMission(
      kind: MissionKind.clearLevel,
      title: 'Espíritu Navideño',
      description: 'Completa 1 nivel entero',
      target: 1,
      bonusPoints: 200,
      icon: Icons.flag_rounded,
      color: Colors.amberAccent,
    ),
    GameMission(
      kind: MissionKind.catchFourGhosts,
      title: 'Atrapafantasmas',
      description: 'Atrapa 4 fantasmas en total',
      target: 4,
      bonusPoints: 150,
      icon: Icons.pest_control_rounded,
      color: Colors.pinkAccent,
    ),
    GameMission(
      kind: MissionKind.usePortals,
      title: 'Viajero Polar',
      description: 'Usa portales 2 veces para escapar',
      target: 2,
      bonusPoints: 120,
      icon: Icons.blur_circular_rounded,
      color: Colors.orangeAccent,
    ),
    GameMission(
      kind: MissionKind.fiveCorrectQuizzes,
      title: 'Sabio de Vida',
      description: 'Acierta 5 retos de frutas en total',
      target: 5,
      bonusPoints: 200,
      icon: Icons.workspace_premium_rounded,
      color: Colors.yellow,
    ),
  ];

  static List<GameMission> get all => List.unmodifiable(_missions);

  /// Devuelve la próxima misión activa pendiente (para mostrar en el HUD).
  static GameMission? get activeMission {
    for (final m in _missions) {
      if (!m.completed) return m;
    }
    return null;
  }

  static int get completedCount =>
      _missions.where((m) => m.completed).length;

  static List<GameMission> onGhostCaught({required int comboInPower}) {
    SessionStats.recordGhostCaught();
    final completedNow = <GameMission>[];
    for (final m in _missions) {
      if (m.completed) continue;
      if (m.kind == MissionKind.doubleCatch) {
        if (comboInPower > m.progress) {
          m.progress = comboInPower.clamp(0, m.target);
        }
        if (m.progress >= m.target) {
          _markComplete(m, completedNow);
        }
      } else if (m.kind == MissionKind.catchFourGhosts) {
        m.progress = (m.progress + 1).clamp(0, m.target);
        if (m.progress >= m.target) {
          _markComplete(m, completedNow);
        }
      }
    }
    return completedNow;
  }

  static List<GameMission> onQuizAnswered({
    required bool correct,
    required int currentStreak,
  }) {
    if (correct) {
      SessionStats.recordQuizStreak(currentStreak);
    }
    final completedNow = <GameMission>[];
    for (final m in _missions) {
      if (m.completed) continue;
      if (m.kind == MissionKind.quizStreakThree) {
        m.progress = correct ? currentStreak.clamp(0, m.target) : 0;
        if (m.progress >= m.target) {
          _markComplete(m, completedNow);
        }
      } else if (m.kind == MissionKind.fiveCorrectQuizzes && correct) {
        m.progress = (m.progress + 1).clamp(0, m.target);
        if (m.progress >= m.target) {
          _markComplete(m, completedNow);
        }
      }
    }
    return completedNow;
  }

  static List<GameMission> onPortalUsed() {
    SessionStats.recordPortalUsed();
    final completedNow = <GameMission>[];
    for (final m in _missions) {
      if (m.completed) continue;
      if (m.kind == MissionKind.usePortals) {
        m.progress = (m.progress + 1).clamp(0, m.target);
        if (m.progress >= m.target) {
          _markComplete(m, completedNow);
        }
      }
    }
    return completedNow;
  }

  static List<GameMission> onLevelCleared(int clearedLevel) {
    SessionStats.recordLevel(clearedLevel + 1);
    final completedNow = <GameMission>[];
    for (final m in _missions) {
      if (m.completed) continue;
      if (m.kind == MissionKind.clearLevel) {
        m.progress = (m.progress + 1).clamp(0, m.target);
        if (m.progress >= m.target) {
          _markComplete(m, completedNow);
        }
      }
    }
    return completedNow;
  }

  static void _markComplete(GameMission m, List<GameMission> out) {
    m.completed = true;
    m.progress = m.target;
    SessionStats.recordMissionCompleted();
    out.add(m);
  }

  static void resetAll() {
    _missions = _buildDefaultMissions();
  }
}
