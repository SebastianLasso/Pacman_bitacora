import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'confetti_overlay.dart';
import 'game_screen.dart';
import 'haptics_manager.dart';
import 'session_leaderboard.dart';

/// Resultado de un turno individual en el modo Reto por Turnos (2 a 4 jugadores).
class TurnResult {
  final String playerName;
  final int score;
  final int levelReached;
  final int ghostsCaught;
  final int correctQuizzes;

  const TurnResult({
    required this.playerName,
    required this.score,
    required this.levelReached,
    required this.ghostsCaught,
    required this.correctQuizzes,
  });
}

enum _MultiplayerPhase { setup, handoff, podium }

/// Modo competitivo local de 2 a 4 jugadores por turnos con podio final.
class MultiplayerScreen extends StatefulWidget {
  const MultiplayerScreen({super.key});

  @override
  State<MultiplayerScreen> createState() => _MultiplayerScreenState();
}

class _MultiplayerScreenState extends State<MultiplayerScreen> {
  _MultiplayerPhase _phase = _MultiplayerPhase.setup;
  int _playerCount = 2;
  int _livesPerTurn = 1; // 1 = Rápido (ideal para clase), 3 = Clásico
  GameDifficulty _difficulty = AppSettings.difficulty;
  final List<TextEditingController> _controllers = List.generate(
    4,
    (i) => TextEditingController(text: 'Jugador ${i + 1}'),
  );

  int _currentTurnIndex = 0;
  final List<TurnResult> _results = [];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _activeNames => List.generate(_playerCount, (i) {
    final t = _controllers[i].text.trim();
    return t.isEmpty ? 'Jugador ${i + 1}' : t;
  });

  void _startMatch() {
    HapticsManager.medium();
    setState(() {
      _results.clear();
      _currentTurnIndex = 0;
      _phase = _MultiplayerPhase.handoff;
    });
  }

  Future<void> _launchCurrentTurn() async {
    final playerName = _activeNames[_currentTurnIndex];
    HapticsManager.selection();
    final result = await Navigator.of(context).push<TurnResult>(
      MaterialPageRoute(
        builder: (context) => GameScreen(
          turnPlayerName: playerName,
          turnStartingLives: _livesPerTurn,
          turnDifficulty: _difficulty,
        ),
      ),
    );
    if (!mounted) return;

    final recorded =
        result ??
        TurnResult(
          playerName: playerName,
          score: 0,
          levelReached: 1,
          ghostsCaught: 0,
          correctQuizzes: 0,
        );

    SessionLeaderboard.record(
      playerName: recorded.playerName,
      score: recorded.score,
      levelReached: recorded.levelReached,
      correctQuizzes: recorded.correctQuizzes,
      modeLabel: 'Turnos',
    );
    setState(() {
      _results.add(recorded);
      if (_currentTurnIndex + 1 < _playerCount) {
        _currentTurnIndex++;
        _phase = _MultiplayerPhase.handoff;
      } else {
        _phase = _MultiplayerPhase.podium;
      }
    });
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
          'Reto por Turnos',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: switch (_phase) {
          _MultiplayerPhase.setup => _buildSetup(highContrast),
          _MultiplayerPhase.handoff => _buildHandoff(highContrast),
          _MultiplayerPhase.podium => _buildPodium(highContrast),
        },
      ),
    );
  }

  Widget _buildSetup(bool highContrast) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: highContrast ? Colors.black : const Color(0xFF0C152B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.cyanAccent.withAlpha(highContrast ? 255 : 175),
                width: highContrast ? 2.2 : 1.6,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '¿Cuántos jugadores participan?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.yellow,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final count in [2, 3, 4]) ...[
                      Expanded(
                        child: _selectChip(
                          label: '$count Jugadores',
                          selected: _playerCount == count,
                          onTap: () {
                            HapticsManager.selection();
                            setState(() => _playerCount = count);
                          },
                        ),
                      ),
                      if (count != 4) const SizedBox(width: 6),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                for (int i = 0; i < _playerCount; i++) ...[
                  TextField(
                    controller: _controllers[i],
                    maxLength: 16,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                    decoration: InputDecoration(
                      labelText: 'Jugador ${i + 1}',
                      labelStyle: const TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 12,
                      ),
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFF132245),
                      prefixIcon: const Icon(
                        Icons.person_rounded,
                        color: Colors.yellow,
                        size: 18,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 4),
                const Text(
                  'Duración por turno',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _selectChip(
                        label: 'Rápido (1 vida)',
                        selected: _livesPerTurn == 1,
                        onTap: () => setState(() => _livesPerTurn = 1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _selectChip(
                        label: 'Clásico (3 vidas)',
                        selected: _livesPerTurn == 3,
                        onTap: () => setState(() => _livesPerTurn = 3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Dificultad igual para todos',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final diff in GameDifficulty.values) ...[
                      Expanded(
                        child: _selectChip(
                          label: diff.label,
                          selected: _difficulty == diff,
                          onTap: () => setState(() => _difficulty = diff),
                        ),
                      ),
                      if (diff != GameDifficulty.values.last)
                        const SizedBox(width: 6),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _startMatch,
                    icon: const Icon(Icons.emoji_events_rounded),
                    label: const Text(
                      'Iniciar Reto',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      foregroundColor: const Color(0xFF07101F),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHandoff(bool highContrast) {
    final currentPlayer = _activeNames[_currentTurnIndex];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: highContrast ? Colors.black : const Color(0xFF0C152B),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.yellow, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: Icon(
                    Icons.sports_esports_rounded,
                    color: Colors.cyanAccent,
                    size: 52,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Turno ${_currentTurnIndex + 1} de $_playerCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '¡Le toca a $currentPlayer!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.yellow,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pasa el dispositivo a $currentPlayer. Ritmo: ${_difficulty.label} • $_livesPerTurn ${_livesPerTurn == 1 ? 'vida' : 'vidas'}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                if (_results.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF132245),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Puntajes registrados:',
                          style: TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (final r in _results)
                          Text(
                            '• ${r.playerName}: ${r.score} pts (Aciertos: ${r.correctQuizzes})',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _launchCurrentTurn,
                    icon: const Icon(Icons.play_arrow_rounded, size: 24),
                    label: const Text(
                      '¡Empezar turno!',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      foregroundColor: const Color(0xFF07101F),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPodium(bool highContrast) {
    final ranked = List<TurnResult>.from(_results)
      ..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        return b.correctQuizzes.compareTo(a.correctQuizzes);
      });
    const medals = ['🥇', '🥈', '🥉', '⭐'];
    const colors = [
      Colors.amberAccent,
      Colors.cyanAccent,
      Color(0xFFFFB74D),
      Colors.white70,
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        const FestiveConfettiOverlay(pieceCount: 40),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: highContrast ? Colors.black : const Color(0xFF0C152B),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.amberAccent, width: 2.2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                const Center(
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: Colors.amberAccent,
                    size: 52,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '¡PODIO FINAL!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.yellow,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                if (ranked.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '¡Ganador: ${ranked.first.playerName}!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                for (int i = 0; i < ranked.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: i == 0
                          ? Colors.amberAccent.withAlpha(32)
                          : const Color(0xFF132245),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors[i].withAlpha(i == 0 ? 220 : 120),
                        width: i == 0 ? 1.8 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(medals[i], style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}.º ${ranked[i].playerName}',
                                style: TextStyle(
                                  color: colors[i],
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'Nivel ${ranked[i].levelReached} • Fantasmas: ${ranked[i].ghostsCaught} • Retos bien: ${ranked[i].correctQuizzes}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${ranked[i].score} pts',
                          style: const TextStyle(
                            color: Colors.yellow,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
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
                        child: const Text('Menú'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            setState(() => _phase = _MultiplayerPhase.setup),
                        icon: const Icon(Icons.refresh_rounded, size: 19),
                        label: const Text(
                          'Jugar otra ronda',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          backgroundColor: Colors.yellow,
                          foregroundColor: const Color(0xFF07101F),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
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

  Widget _selectChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? Colors.yellow.withAlpha(40)
              : const Color(0xFF132245),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? Colors.yellow : Colors.white24,
            width: selected ? 1.7 : 1,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.yellow : Colors.white70,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
