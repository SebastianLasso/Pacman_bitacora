import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'life_skills_bank.dart';

/// Logro desbloqueado al responder correctamente un reto de Habilidades para la Vida.
class SkillAchievement {
  final String badge;
  final String title;
  final String meaning;
  final IconData icon;
  final Color color;

  const SkillAchievement({
    required this.badge,
    required this.title,
    required this.meaning,
    required this.icon,
    required this.color,
  });
}

/// Guarda el progreso del jugador en cada una de las 10 Habilidades para la Vida.
class SkillsProgressStorage {
  SkillsProgressStorage._();

  static const int masteryTarget = 3;

  static final Map<LifeSkill, int> _correct = {
    for (final s in LifeSkill.values) s: 0,
  };
  static final Map<LifeSkill, int> _attempts = {
    for (final s in LifeSkill.values) s: 0,
  };

  static String _correctKey(LifeSkill skill) => 'skill_correct_${skill.name}';
  static String _attemptsKey(LifeSkill skill) => 'skill_attempts_${skill.name}';

  static int correctFor(LifeSkill skill) => _correct[skill] ?? 0;
  static int attemptsFor(LifeSkill skill) => _attempts[skill] ?? 0;

  static int get totalCorrect => _correct.values.fold(0, (a, b) => a + b);
  static int get totalAttempts => _attempts.values.fold(0, (a, b) => a + b);

  static int get practicedSkillsCount =>
      LifeSkill.values.where((s) => correctFor(s) > 0).length;

  static int get masteredSkillsCount =>
      LifeSkill.values.where((s) => correctFor(s) >= masteryTarget).length;

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final skill in LifeSkill.values) {
        _correct[skill] = prefs.getInt(_correctKey(skill)) ?? _correct[skill]!;
        _attempts[skill] =
            prefs.getInt(_attemptsKey(skill)) ?? _attempts[skill]!;
      }
    } catch (_) {
      // En tests o plataformas sin almacenamiento nativo mantenemos la memoria.
    }
  }

  /// Registra una respuesta y devuelve el [SkillAchievement] desbloqueado
  /// si el jugador alcanzó un nuevo logro (o `null` si falló).
  static Future<SkillAchievement?> recordAnswer(
    LifeSkill skill, {
    required bool correct,
  }) async {
    final prevMastered = masteredSkillsCount;
    _attempts[skill] = attemptsFor(skill) + 1;
    SkillAchievement? unlocked;

    if (correct) {
      final newCorrect = correctFor(skill) + 1;
      _correct[skill] = newCorrect;

      if (newCorrect == masteryTarget &&
          masteredSkillsCount == LifeSkill.values.length &&
          prevMastered < LifeSkill.values.length) {
        unlocked = const SkillAchievement(
          badge: 'LOGRO LEGENDARIO 👑',
          title: '¡Maestro en Habilidades para la Vida!',
          meaning:
              'Dominaste las 10 Habilidades para la Vida de la OMS. ¡Gran crecimiento personal!',
          icon: Icons.workspace_premium_rounded,
          color: Colors.amberAccent,
        );
      } else if (newCorrect == masteryTarget) {
        unlocked = SkillAchievement(
          badge: 'LOGRO ORO 🏆',
          title: 'Dominada: ${skill.label}',
          meaning: skill.meaning,
          icon: skill.icon,
          color: Colors.amberAccent,
        );
      } else if (newCorrect == 2) {
        unlocked = SkillAchievement(
          badge: 'LOGRO PLATA 🥈',
          title: 'En práctica: ${skill.label}',
          meaning: skill.meaning,
          icon: skill.icon,
          color: Colors.cyanAccent,
        );
      } else if (newCorrect == 1) {
        unlocked = SkillAchievement(
          badge: 'LOGRO BRONCE 🥉',
          title: 'Aprendiz: ${skill.label}',
          meaning: skill.meaning,
          icon: skill.icon,
          color: Colors.greenAccent,
        );
      } else {
        unlocked = SkillAchievement(
          badge: 'MAESTRÍA ACTIVA ⭐',
          title: '${skill.label} (+1)',
          meaning: skill.meaning,
          icon: skill.icon,
          color: skill.color,
        );
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_attemptsKey(skill), _attempts[skill]!);
      await prefs.setInt(_correctKey(skill), _correct[skill]!);
    } catch (_) {
      // Mantenemos el registro en memoria si falla el disco.
    }

    return unlocked;
  }

  static Future<void> resetAll() async {
    for (final skill in LifeSkill.values) {
      _correct[skill] = 0;
      _attempts[skill] = 0;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final skill in LifeSkill.values) {
        await prefs.remove(_correctKey(skill));
        await prefs.remove(_attemptsKey(skill));
      }
    } catch (_) {
      // Ignoramos si no hay canal nativo disponible.
    }
  }
}
