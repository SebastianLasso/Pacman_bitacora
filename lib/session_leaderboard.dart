import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'haptics_manager.dart';

/// Registro individual de una partida dentro del ranking Top 5 de la sesión.
class LeaderboardEntry {
  final String playerName;
  final int score;
  final int levelReached;
  final int correctQuizzes;
  final String modeLabel;

  const LeaderboardEntry({
    required this.playerName,
    required this.score,
    required this.levelReached,
    required this.correctQuizzes,
    required this.modeLabel,
  });
}

/// Administra el ranking Top 5 de mejores puntajes de la sesión actual
/// (Arcade, Reto por Turnos y Reto Relámpago). Se limpia al iniciar desde cero.
class SessionLeaderboard {
  SessionLeaderboard._();

  static const int maxEntries = 5;
  static final List<LeaderboardEntry> _entries = [];

  static List<LeaderboardEntry> get entries => List.unmodifiable(_entries);

  /// Registra un puntaje (> 0) y devuelve la posición alcanzada (1..5), o
  /// `null` si el puntaje fue 0 o quedó fuera del Top 5.
  static int? record({
    required String playerName,
    required int score,
    required int levelReached,
    required int correctQuizzes,
    String modeLabel = 'Arcade',
  }) {
    if (score <= 0) return null;
    final cleanName = playerName.trim().isNotEmpty
        ? playerName.trim()
        : 'Jugador';
    final entry = LeaderboardEntry(
      playerName: cleanName,
      score: score,
      levelReached: levelReached,
      correctQuizzes: correctQuizzes,
      modeLabel: modeLabel,
    );
    _entries.add(entry);
    _entries.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.correctQuizzes.compareTo(a.correctQuizzes);
    });
    if (_entries.length > maxEntries) {
      _entries.removeRange(maxEntries, _entries.length);
    }
    final idx = _entries.indexOf(entry);
    return idx >= 0 ? idx + 1 : null;
  }

  static void resetAll() {
    _entries.clear();
  }
}

/// Muestra el modal con la tabla Top 5 de mejores puntajes de la sesión.
Future<void> showLeaderboardDialog(BuildContext context) async {
  HapticsManager.selection();
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Top 5 puntajes',
    barrierColor: Colors.black.withAlpha(195),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animation, secondaryAnimation) {
      return const SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: _LeaderboardDialogCard(),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _LeaderboardDialogCard extends StatelessWidget {
  const _LeaderboardDialogCard();

  @override
  Widget build(BuildContext context) {
    final highContrast = AppSettings.highContrast;
    final entries = SessionLeaderboard.entries;
    const medals = ['🥇', '🥈', '🥉', '4.º', '5.º'];
    const colors = [
      Colors.amberAccent,
      Colors.cyanAccent,
      Color(0xFFFFB74D),
      Colors.white70,
      Colors.white60,
    ];

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            color: highContrast ? Colors.black : const Color(0xFF0C152B),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.amberAccent.withAlpha(highContrast ? 255 : 205),
              width: highContrast ? 2.4 : 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.amberAccent.withAlpha(45),
                blurRadius: 22,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Encabezado fijo
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.leaderboard_rounded,
                      color: Colors.amberAccent,
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Top 5 de la Sesión',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.yellow,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Cerrar',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: entries.isEmpty
                      ? Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: highContrast
                                ? const Color(0xFF0A1020)
                                : const Color(0xFF132245),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.emoji_events_outlined,
                                color: Colors.amberAccent,
                                size: 38,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Aún no hay puntajes registrados.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: highContrast
                                      ? Colors.white
                                      : Colors.yellow,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Juega una partida, compite en Reto por Turnos o prueba el Reto Relámpago ⚡ para subir al podio.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: highContrast
                                      ? Colors.white
                                      : Colors.white70,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < entries.length; i++)
                              Container(
                                margin: const EdgeInsets.only(bottom: 7),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: i == 0
                                      ? Colors.amberAccent.withAlpha(30)
                                      : (highContrast
                                            ? const Color(0xFF0A1020)
                                            : const Color(0xFF132245)),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: colors[i].withAlpha(
                                      i == 0 || highContrast ? 230 : 120,
                                    ),
                                    width: i == 0 ? 1.7 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 30,
                                      child: Text(
                                        medals[i],
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: colors[i],
                                          fontSize: i < 3 ? 19 : 13,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            entries[i].playerName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: colors[i],
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          Text(
                                            '${entries[i].modeLabel} • Nivel ${entries[i].levelReached} • Aciertos: ${entries[i].correctQuizzes}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: highContrast
                                                  ? Colors.white
                                                  : Colors.white70,
                                              fontSize: 10.8,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${entries[i].score} pts',
                                      style: const TextStyle(
                                        color: Colors.yellow,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: SizedBox(
                  height: 42,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      foregroundColor: const Color(0xFF07101F),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'Cerrar',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
