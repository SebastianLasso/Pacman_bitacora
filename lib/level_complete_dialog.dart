import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'confetti_overlay.dart';
import 'levels.dart';
import 'pacman_customization.dart';

void showLevelCompleteDialog(
  BuildContext context,
  int level,
  int score,
  VoidCallback onNextLevel, {
  int quizStreak = 0,
  Future<void> Function()? onCustomize,
  VoidCallback? onDiploma,
}) {
  final name = AppSettings.playerName;
  final highContrast = AppSettings.highContrast;
  final completedAllMaps = level > 0 && level % Levels.mapCount == 0;
  final titleText = completedAllMaps
      ? (level == Levels.mapCount
            ? '🏆 ¡5 Mapas Dominados!'
            : '🏆 ¡Nivel $level Dominado!')
      : '¡Nivel $level completado!';
  final subtitle = completedAllMaps
      ? '¡Campeón${name.isNotEmpty ? ', $name' : ''}! Dominaste los ${Levels.mapCount} laberintos navideños. Ahora sigue el Modo Infinito (Nivel ${level + 1}).'
      : (name.isNotEmpty
            ? '¡Gran trabajo, $name! Prepárate para el nivel ${level + 1}.'
            : '¡Prepárate para el nivel ${level + 1}!');

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Nivel completado',
    barrierColor: Colors.black.withAlpha(185),
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (context, animation, secondaryAnimation) {
      return Stack(
        fit: StackFit.expand,
        children: [
          const FestiveConfettiOverlay(pieceCount: 36),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Material(
                  color: Colors.transparent,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 370),
                    child: StatefulBuilder(
                      builder: (context, setDialogState) {
                        final hasNewReward =
                            PacmanCustomization.hasUnseenReward;
                        return Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: highContrast
                                ? Colors.black
                                : const Color(0xFF0C152B),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.yellow.withAlpha(
                                highContrast ? 255 : 210,
                              ),
                              width: highContrast ? 2.6 : 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.yellow.withAlpha(55),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                      const Center(
                        child: Icon(
                          Icons.emoji_events_rounded,
                          color: Colors.yellow,
                          size: 48,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        titleText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.yellow,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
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
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF132245),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Colors.yellow,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Puntuación: $score',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (quizStreak >= 2) ...[
                        const SizedBox(height: 8),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.deepOrangeAccent.withAlpha(40),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.orangeAccent.withAlpha(170),
                              ),
                            ),
                            child: Text(
                              '🔥 Racha activa: $quizStreak aciertos seguidos',
                              style: const TextStyle(
                                color: Colors.orangeAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onNextLevel();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.yellow,
                            foregroundColor: const Color(0xFF07101F),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.arrow_forward_rounded),
                                SizedBox(width: 8),
                                Text(
                                  'Siguiente nivel',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (completedAllMaps && onDiploma != null) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 40,
                          child: OutlinedButton(
                            onPressed: onDiploma,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.cyanAccent,
                              side: BorderSide(
                                color: Colors.cyanAccent.withAlpha(
                                  highContrast ? 255 : 210,
                                ),
                                width: 1.5,
                              ),
                              backgroundColor: Colors.cyanAccent.withAlpha(24),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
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
                                  Icon(
                                    Icons.workspace_premium_rounded,
                                    size: 17,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Ver mi Diploma 🏆',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (onCustomize != null) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 40,
                          child: OutlinedButton(
                            onPressed: () async {
                              await onCustomize();
                              setDialogState(() {});
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.amberAccent,
                              side: BorderSide(
                                color: Colors.amberAccent.withAlpha(
                                  hasNewReward ? 255 : 160,
                                ),
                                width: hasNewReward ? 1.8 : 1.1,
                              ),
                              backgroundColor: hasNewReward
                                  ? Colors.amberAccent.withAlpha(26)
                                  : const Color(0xFF132245),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.palette_rounded, size: 17),
                                  const SizedBox(width: 6),
                                  Text(
                                    hasNewReward
                                        ? 'Estrenar premio 🎁'
                                        : 'Personalizar Pac-Man',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  ),
                );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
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
