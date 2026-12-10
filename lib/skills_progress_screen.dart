import 'package:flutter/material.dart';

import 'achievement_toast.dart';
import 'app_settings.dart';
import 'diploma_dialog.dart';
import 'life_skill_dialog.dart';
import 'life_skills_bank.dart';
import 'pacman_customization.dart';
import 'skills_progress_storage.dart';
import 'sound_manager.dart';

class SkillsProgressScreen extends StatefulWidget {
  const SkillsProgressScreen({super.key});

  @override
  State<SkillsProgressScreen> createState() => _SkillsProgressScreenState();
}

class _SkillsProgressScreenState extends State<SkillsProgressScreen> {
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    await SkillsProgressStorage.load();
    if (mounted) setState(() {});
  }

  Future<void> _practiceSkill(LifeSkill skill) async {
    final question = LifeSkillsBank.nextQuestionForSkill(skill);
    final correct = await showLifeSkillDialog(
      context,
      question: question,
      kind: LifeSkillChallengeKind.practice,
    );
    final unlocked = await SkillsProgressStorage.recordAnswer(
      skill,
      correct: correct,
    );
    if (!mounted) return;
    setState(() {});
    final rewards = PacmanCustomization.collectNewlyUnlockedRewards();
    if (unlocked != null) {
      AchievementToast.show(context, unlocked);
    } else if (rewards.isNotEmpty) {
      final first = rewards.first;
      SoundManager.instance.playRewardUnlock();
      AchievementToast.show(
        context,
        SkillAchievement(
          badge: '🎁 ¡PREMIO DESBLOQUEADO!',
          title: '${first.category}: ${first.name}',
          meaning: 'Equípalo en el taller Personalizar Pac-Man.',
          icon: first.icon,
          color: first.color,
        ),
      );
    }
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0E1B36),
        title: const Text(
          '¿Reiniciar progreso?',
          style: TextStyle(color: Colors.yellow),
        ),
        content: const Text(
          'Se borrarán tus aciertos registrados en las 10 Habilidades para la Vida.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Reiniciar',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await SkillsProgressStorage.resetAll();
      if (mounted) setState(() {});
    }
  }

  String _rankLabel(int correct) {
    if (correct >= SkillsProgressStorage.masteryTarget) return 'Dominada 🏆';
    if (correct == 2) return 'En práctica 🥈';
    if (correct == 1) return 'Aprendiz 🥉';
    return 'Por explorar';
  }

  Color _rankColor(int correct) {
    if (correct >= SkillsProgressStorage.masteryTarget) {
      return Colors.amberAccent;
    }
    if (correct == 2) return Colors.cyanAccent;
    if (correct == 1) return Colors.greenAccent;
    return Colors.white38;
  }

  @override
  Widget build(BuildContext context) {
    final totalCorrect = SkillsProgressStorage.totalCorrect;
    final totalAttempts = SkillsProgressStorage.totalAttempts;
    final accuracy = totalAttempts == 0
        ? 0
        : ((totalCorrect / totalAttempts) * 100).round();
    final mastered = SkillsProgressStorage.masteredSkillsCount;
    final highContrast = AppSettings.highContrast;
    final playerName = AppSettings.playerName;

    return Scaffold(
      backgroundColor: highContrast ? Colors.black : const Color(0xFF050812),
      appBar: AppBar(
        backgroundColor: highContrast ? Colors.black : const Color(0xFF0B1429),
        foregroundColor: Colors.yellow,
        title: Text(
          playerName.isNotEmpty
              ? 'Habilidades de $playerName'
              : 'Mis Habilidades',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: () => showLifeSkillsDiplomaDialog(context),
            tooltip: 'Ver Diploma',
            icon: const Icon(
              Icons.workspace_premium_rounded,
              color: Colors.amberAccent,
            ),
          ),
          if (totalAttempts > 0)
            IconButton(
              onPressed: _confirmReset,
              tooltip: 'Reiniciar progreso',
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          children: [
            // Tarjeta de resumen global
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: highContrast
                    ? const Color(0xFF0A1020)
                    : const Color(0xFF0F1B35),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.cyanAccent.withAlpha(highContrast ? 255 : 110),
                  width: highContrast ? 2.0 : 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '10 Habilidades para la Vida (OMS)',
                    style: TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Acierta 3 casos de una habilidad (jugando o practicando aquí) para dominarla.',
                    style: TextStyle(
                      color: highContrast ? Colors.white : Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _SummaryPill(
                        label: 'Aciertos',
                        value: '$totalCorrect',
                        color: Colors.greenAccent,
                      ),
                      const SizedBox(width: 8),
                      _SummaryPill(
                        label: 'Precisión',
                        value: '$accuracy%',
                        color: Colors.yellow,
                      ),
                      const SizedBox(width: 8),
                      _SummaryPill(
                        label: 'Dominadas',
                        value: '$mastered/10',
                        color: Colors.amberAccent,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Lista de las 10 habilidades
            for (final skill in LifeSkill.values) _buildSkillCard(skill),
          ],
        ),
      ),
    );
  }

  Widget _buildSkillCard(LifeSkill skill) {
    final correct = SkillsProgressStorage.correctFor(skill);
    final attempts = SkillsProgressStorage.attemptsFor(skill);
    final progress = (correct / SkillsProgressStorage.masteryTarget)
        .clamp(0.0, 1.0);
    final rankLabel = _rankLabel(correct);
    final rankColor = _rankColor(correct);
    final highContrast = AppSettings.highContrast;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highContrast ? const Color(0xFF0A1020) : const Color(0xFF0E172E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: correct >= SkillsProgressStorage.masteryTarget
              ? Colors.amberAccent.withAlpha(highContrast ? 255 : 170)
              : skill.color.withAlpha(highContrast ? 235 : 90),
          width: highContrast ? 1.8 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: skill.color.withAlpha(32),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(skill.icon, color: skill.color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      skill.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      attempts == 0
                          ? 'Aún sin intentos'
                          : '$correct aciertos de $attempts intentos',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: rankColor.withAlpha(28),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: rankColor.withAlpha(130)),
                ),
                child: Text(
                  rankLabel,
                  style: TextStyle(
                    color: rankColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            skill.meaning,
            style: TextStyle(
              color: highContrast ? Colors.white : Colors.white70,
              fontSize: 11.5,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      correct >= SkillsProgressStorage.masteryTarget
                          ? Colors.amberAccent
                          : skill.color,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              TextButton.icon(
                onPressed: () => _practiceSkill(skill),
                icon: Icon(Icons.play_circle_outline_rounded,
                    size: 16, color: skill.color),
                label: Text(
                  'Practicar',
                  style: TextStyle(
                    color: skill.color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: skill.color.withAlpha(24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withAlpha(22),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(110)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
