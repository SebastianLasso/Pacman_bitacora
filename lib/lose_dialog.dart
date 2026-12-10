import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'life_skills_bank.dart';

void showLoseDialog(
  BuildContext context,
  int score,
  VoidCallback onRetry, {
  int highScore = 0,
  bool isNewRecord = false,
  LifeSkill? topSkill,
  int? leaderboardRank,
  VoidCallback? onMenu,
  VoidCallback? onDiploma,
  VoidCallback? onLeaderboard,
}) {
  final name = AppSettings.playerName;
  final highContrast = AppSettings.highContrast;
  final message = name.isNotEmpty
      ? '¡Buen intento, $name! Cada partida suma práctica.'
      : 'Los fantasmas te atraparon. ¡Suerte a la próxima!';

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Fin de la partida',
    barrierColor: Colors.black.withAlpha(190),
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (context, animation, secondaryAnimation) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 370),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: highContrast ? Colors.black : const Color(0xFF0C152B),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: (isNewRecord
                              ? Colors.amberAccent
                              : Colors.redAccent)
                          .withAlpha(highContrast ? 255 : 210),
                      width: highContrast ? 2.6 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isNewRecord
                                ? Colors.amberAccent
                                : Colors.redAccent)
                            .withAlpha(55),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                      Center(
                        child: Icon(
                          isNewRecord
                              ? Icons.emoji_events_rounded
                              : Icons.sentiment_dissatisfied_rounded,
                          color: isNewRecord
                              ? Colors.amberAccent
                              : Colors.redAccent,
                          size: 46,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '¡Game Over!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: highContrast ? Colors.white : Colors.white70,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF132245),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Puntuación final: $score',
                              style: const TextStyle(
                                color: Colors.yellow,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            if (highScore > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                isNewRecord
                                    ? '🏆 ¡NUEVO RÉCORD: $highScore!'
                                    : 'Mejor récord: $highScore',
                                style: TextStyle(
                                  color: isNewRecord
                                      ? Colors.amberAccent
                                      : Colors.cyanAccent,
                                  fontWeight: isNewRecord
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                            if (leaderboardRank != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '🏅 Puesto #$leaderboardRank en el Top 5 de la sesión',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (topSkill != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: topSkill.color.withAlpha(
                              highContrast ? 38 : 24,
                            ),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: topSkill.color.withAlpha(
                                highContrast ? 255 : 165,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                topSkill.icon,
                                color: topSkill.color,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '🌟 Tu fortaleza hoy: ${topSkill.label}',
                                      style: TextStyle(
                                        color: topSkill.color,
                                        fontSize: 12.2,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      topSkill.meaning,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: highContrast
                                            ? Colors.white
                                            : Colors.white70,
                                        fontSize: 11,
                                        height: 1.25,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      if (onDiploma != null || onLeaderboard != null) ...[
                        Row(
                          children: [
                            if (onDiploma != null)
                              Expanded(
                                flex: 2,
                                child: SizedBox(
                                  height: 40,
                                  child: OutlinedButton(
                                    onPressed: onDiploma,
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      side: BorderSide(
                                        color: Colors.amberAccent.withAlpha(180),
                                      ),
                                      backgroundColor:
                                          Colors.amberAccent.withAlpha(20),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.workspace_premium_rounded,
                                            color: Colors.amberAccent,
                                            size: 17,
                                          ),
                                          SizedBox(width: 5),
                                          Text(
                                            'Ver Diploma y Logros',
                                            style: TextStyle(
                                              color: Colors.amberAccent,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (onDiploma != null && onLeaderboard != null)
                              const SizedBox(width: 8),
                            if (onLeaderboard != null)
                              Expanded(
                                child: SizedBox(
                                  height: 40,
                                  child: OutlinedButton(
                                    onPressed: onLeaderboard,
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      side: BorderSide(
                                        color: Colors.cyanAccent.withAlpha(180),
                                      ),
                                      backgroundColor:
                                          Colors.cyanAccent.withAlpha(20),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.leaderboard_rounded,
                                            color: Colors.cyanAccent,
                                            size: 16,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Top 5',
                                            style: TextStyle(
                                              color: Colors.cyanAccent,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          if (onMenu != null) ...[
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  onMenu();
                                },
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: highContrast
                                        ? Colors.white
                                        : Colors.white38,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.home_rounded, size: 18),
                                      SizedBox(width: 5),
                                      Text('Menú'),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(context).pop();
                                onRetry();
                              },
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                backgroundColor: Colors.yellow,
                                foregroundColor: const Color(0xFF07101F),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.refresh_rounded, size: 19),
                                    SizedBox(width: 6),
                                    Text(
                                      'Intentar de nuevo',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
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
          scale: Tween<double>(begin: 0.86, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}
