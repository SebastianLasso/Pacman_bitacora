import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'confetti_overlay.dart';
import 'customize_pacman_screen.dart';
import 'haptics_manager.dart';
import 'high_score_storage.dart';
import 'life_skills_bank.dart';
import 'missions_manager.dart';
import 'pacman_customization.dart';
import 'session_leaderboard.dart';
import 'skills_progress_storage.dart';
import 'sound_manager.dart';

/// Modo "Reto Relámpago ⚡": trivia rápida de 5 casos de Habilidades para la
/// Vida contra reloj (15 s por pregunta). Suma puntos por velocidad + racha,
/// registra medallas, desbloquea premios de Pac-Man y clasifica en el Top 5.
class LightningChallengeScreen extends StatefulWidget {
  const LightningChallengeScreen({super.key});

  @override
  State<LightningChallengeScreen> createState() =>
      _LightningChallengeScreenState();
}

class _LightningChallengeScreenState extends State<LightningChallengeScreen>
    with SingleTickerProviderStateMixin {
  static const int _totalQuestions = 5;
  static const int _secondsPerQuestion = 15;

  final Random _rand = Random();
  late final AnimationController _timerController;

  late List<LifeSkillQuestion> _questions;
  int _index = 0;
  int _score = 0;
  int _correctCount = 0;
  int _streak = 0;
  int? _selectedOption;
  bool _timedOut = false;
  bool _finished = false;
  int? _leaderboardRank;
  final List<UnlockedReward> _earnedRewards = [];
  LifeSkill? _topSkill;

  @override
  void initState() {
    super.initState();
    _timerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _secondsPerQuestion),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            _selectedOption == null &&
            !_timedOut &&
            !_finished) {
          unawaited(_handleTimeout());
        }
      });
    _startNewRound();
  }

  @override
  void dispose() {
    _timerController.dispose();
    super.dispose();
  }

  void _startNewRound() {
    final skills = List<LifeSkill>.from(LifeSkill.values)..shuffle(_rand);
    _questions = [
      for (int i = 0; i < _totalQuestions; i++)
        LifeSkillsBank.nextQuestionForSkill(skills[i], _rand)
            .shuffledOptions(_rand),
    ];
    setState(() {
      _index = 0;
      _score = 0;
      _correctCount = 0;
      _streak = 0;
      _selectedOption = null;
      _timedOut = false;
      _finished = false;
      _leaderboardRank = null;
      _earnedRewards.clear();
      _topSkill = null;
    });
    _timerController.forward(from: 0);
  }

  Future<void> _handleTimeout() async {
    SoundManager.instance.playWrongAnswer();
    HapticsManager.light();
    final q = _questions[_index];
    await SkillsProgressStorage.recordAnswer(q.skill, correct: false);
    MissionsManager.onQuizAnswered(correct: false, currentStreak: 0);
    if (!mounted) return;
    setState(() {
      _timedOut = true;
      _streak = 0;
    });
  }

  Future<void> _selectOption(int optionIdx) async {
    if (_selectedOption != null || _timedOut || _finished) return;
    _timerController.stop();
    final q = _questions[_index];
    final isCorrect = optionIdx == q.correctIndex;
    final remainingFrac = (1.0 - _timerController.value).clamp(0.0, 1.0);

    int gained = 0;
    if (isCorrect) {
      _streak += 1;
      _correctCount += 1;
      _topSkill ??= q.skill;
      final speedBonus = (remainingFrac * 75).round();
      final streakBonus = (_streak - 1) * 25;
      gained = 100 + speedBonus + streakBonus;
      _score += gained;
      SoundManager.instance.playCorrectAnswer();
      HapticsManager.medium();
    } else {
      _streak = 0;
      SoundManager.instance.playWrongAnswer();
      HapticsManager.light();
    }

    await SkillsProgressStorage.recordAnswer(q.skill, correct: isCorrect);
    final completedMissions = MissionsManager.onQuizAnswered(
      correct: isCorrect,
      currentStreak: _streak,
    );
    for (final m in completedMissions) {
      _score += m.bonusPoints;
    }
    final newRewards = PacmanCustomization.collectNewlyUnlockedRewards();
    if (newRewards.isNotEmpty) {
      _earnedRewards.addAll(newRewards);
      SoundManager.instance.playRewardUnlock();
    }

    if (!mounted) return;
    setState(() {
      _selectedOption = optionIdx;
    });
  }

  void _goNext() {
    HapticsManager.selection();
    if (_index + 1 < _totalQuestions) {
      setState(() {
        _index += 1;
        _selectedOption = null;
        _timedOut = false;
      });
      _timerController.forward(from: 0);
    } else {
      _finishRound();
    }
  }

  void _finishRound() {
    _timerController.stop();
    if (_score > 0) {
      unawaited(HighScoreStorage.saveIfHigher(_score));
      _leaderboardRank = SessionLeaderboard.record(
        playerName: AppSettings.playerName.isNotEmpty
            ? AppSettings.playerName
            : 'Jugador',
        score: _score,
        levelReached: 1,
        correctQuizzes: _correctCount,
        modeLabel: 'Relámpago ⚡',
      );
    }
    if (_correctCount >= 3) {
      SoundManager.instance.playLevelComplete();
      HapticsManager.medium();
    }
    setState(() => _finished = true);
  }

  Future<void> _openCustomize() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CustomizePacmanScreen()),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final highContrast = AppSettings.highContrast;
    return Scaffold(
      backgroundColor: highContrast ? Colors.black : const Color(0xFF050812),
      appBar: AppBar(
        backgroundColor: highContrast ? Colors.black : const Color(0xFF0B1429),
        foregroundColor: Colors.yellow,
        title: const Text(
          'Reto Relámpago ⚡',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amberAccent.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amberAccent),
                ),
                child: Text(
                  '$_score pts',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _finished
            ? _buildSummary(highContrast)
            : _buildQuestionView(highContrast),
      ),
    );
  }

  Widget _buildQuestionView(bool highContrast) {
    final q = _questions[_index];
    final answered = _selectedOption != null || _timedOut;
    final isCorrect = _selectedOption == q.correctIndex;
    const letters = ['A', 'B', 'C'];

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: highContrast ? Colors.black : const Color(0xFF0C152B),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: q.skill.color.withAlpha(highContrast ? 255 : 185),
                width: highContrast ? 2.4 : 1.8,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Progreso + racha + reloj
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: q.skill.color.withAlpha(32),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: q.skill.color),
                      ),
                      child: Text(
                        'Reto ${_index + 1}/$_totalQuestions',
                        style: TextStyle(
                          color: q.skill.color,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        q.skill.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_streak >= 2)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.deepOrangeAccent.withAlpha(42),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.orangeAccent),
                        ),
                        child: Text(
                          '🔥 x$_streak',
                          style: const TextStyle(
                            color: Colors.orangeAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Barra de tiempo restante (15 s)
                AnimatedBuilder(
                  animation: _timerController,
                  builder: (context, _) {
                    final rem = (1.0 - _timerController.value).clamp(0.0, 1.0);
                    final secs = (rem * _secondsPerQuestion).ceil();
                    final barColor = rem > 0.45
                        ? Colors.greenAccent
                        : (rem > 0.2 ? Colors.amberAccent : Colors.redAccent);
                    return Row(
                      children: [
                        Icon(Icons.timer_rounded, color: barColor, size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: LinearProgressIndicator(
                              value: rem,
                              minHeight: 7,
                              backgroundColor: Colors.white12,
                              valueColor: AlwaysStoppedAnimation<Color>(barColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${secs}s',
                          style: TextStyle(
                            color: barColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),

                // Enunciado del caso
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: highContrast
                        ? const Color(0xFF0A1020)
                        : const Color(0xFF132245),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    q.situation,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.38,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Opciones A / B / C
                for (int i = 0; i < q.options.length; i++) ...[
                  Builder(
                    builder: (context) {
                      Color border = highContrast
                          ? Colors.white60
                          : Colors.white24;
                      Color bg = highContrast
                          ? Colors.black
                          : const Color(0xFF101B35);
                      if (answered) {
                        if (i == q.correctIndex) {
                          border = Colors.greenAccent;
                          bg = Colors.greenAccent.withAlpha(38);
                        } else if (i == _selectedOption) {
                          border = Colors.redAccent;
                          bg = Colors.redAccent.withAlpha(38);
                        }
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: answered ? null : () => _selectOption(i),
                            borderRadius: BorderRadius.circular(13),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: border,
                                  width: answered && i == q.correctIndex
                                      ? 2.0
                                      : 1.2,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: border.withAlpha(45),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      letters[i],
                                      style: TextStyle(
                                        color: answered && i == q.correctIndex
                                            ? Colors.greenAccent
                                            : Colors.yellow,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      q.options[i],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],

                // Retroalimentación educativa + botón Siguiente
                if (answered) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (isCorrect
                              ? Colors.greenAccent
                              : Colors.orangeAccent)
                          .withAlpha(24),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isCorrect
                            ? Colors.greenAccent
                            : Colors.orangeAccent,
                      ),
                    ),
                    child: Text(
                      _timedOut
                          ? '⏱️ ¡Tiempo agotado! ${q.feedback}'
                          : (isCorrect
                                ? '✅ ¡Excelente! ${q.feedback}'
                                : '💡 ${q.feedback}'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: _goNext,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.yellow,
                        foregroundColor: const Color(0xFF07101F),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _index + 1 < _totalQuestions
                            ? 'Siguiente reto'
                            : 'Ver resultados ⚡',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummary(bool highContrast) {
    final (medal, title, accent) = switch (_correctCount) {
      5 => ('🥇', '¡Oro Relámpago!', Colors.amberAccent),
      4 => ('🥈', '¡Plata Relámpago!', Colors.cyanAccent),
      3 || 2 => ('🥉', '¡Bronce Relámpago!', const Color(0xFFFFB74D)),
      _ => ('⭐', '¡Buen entrenamiento!', Colors.greenAccent),
    };
    final accuracy = ((_correctCount / _totalQuestions) * 100).round();

    return Stack(
      fit: StackFit.expand,
      children: [
        if (_correctCount >= 3) const FestiveConfettiOverlay(pieceCount: 34),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: highContrast ? Colors.black : const Color(0xFF0C152B),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: accent, width: 2.2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      medal,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 44),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: accent,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Reto Relámpago completado',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: highContrast ? Colors.white : Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF132245),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Puntaje: $_score pts',
                            style: const TextStyle(
                              color: Colors.yellow,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Aciertos: $_correctCount/$_totalQuestions ($accuracy%)',
                            style: const TextStyle(
                              color: Colors.cyanAccent,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (_leaderboardRank != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              '🏅 Puesto #$_leaderboardRank en el Top 5',
                              style: const TextStyle(
                                color: Colors.greenAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                          if (_topSkill != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              '🌟 Fortaleza destacada: ${_topSkill!.label}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _topSkill!.color,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_earnedRewards.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent.withAlpha(28),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: Colors.amberAccent),
                        ),
                        child: Text(
                          '🎁 Premios desbloqueados: ${_earnedRewards.map((r) => r.name).join(', ')}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 42,
                        child: OutlinedButton(
                          onPressed: _openCustomize,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.amberAccent,
                            side: const BorderSide(
                              color: Colors.amberAccent,
                              width: 1.6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Estrenar premio en Personalizar 🎁',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Menú'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: _startNewRound,
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              backgroundColor: Colors.yellow,
                              foregroundColor: const Color(0xFF07101F),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Jugar otro Reto ⚡',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
