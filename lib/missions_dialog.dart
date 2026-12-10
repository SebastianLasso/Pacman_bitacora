import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'haptics_manager.dart';
import 'missions_manager.dart';
import 'pacman_customization.dart';
import 'skills_progress_storage.dart';

/// Abre un panel interactivo con todas las misiones rápidas de la partida,
/// sus barras de progreso, puntos bonus y premios que desbloquean.
Future<void> showMissionsDialog(
  BuildContext context, {
  VoidCallback? onOpenCustomize,
}) async {
  HapticsManager.selection();
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Misiones rápidas',
    barrierColor: Colors.black.withAlpha(190),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animation, secondaryAnimation) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: _MissionsDialogCard(onOpenCustomize: onOpenCustomize),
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

class _MissionsDialogCard extends StatelessWidget {
  final VoidCallback? onOpenCustomize;

  const _MissionsDialogCard({this.onOpenCustomize});

  @override
  Widget build(BuildContext context) {
    final highContrast = AppSettings.highContrast;
    final missions = MissionsManager.all;
    final completed = MissionsManager.completedCount;
    final hasNewReward = PacmanCustomization.hasUnseenReward;

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Container(
          decoration: BoxDecoration(
            color: highContrast ? Colors.black : const Color(0xFF0C152B),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.amberAccent.withAlpha(highContrast ? 255 : 200),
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
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.track_changes_rounded,
                      color: Colors.amberAccent,
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Misiones y Premios',
                            style: TextStyle(
                              color: Colors.yellow,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            '$completed/${missions.length} cumplidas • Retos bien: ${SkillsProgressStorage.totalCorrect}',
                            style: TextStyle(
                              color: highContrast
                                  ? Colors.white
                                  : Colors.cyanAccent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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
              // Lista desplazable de las 6 misiones
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF132245),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.amberAccent.withAlpha(110),
                          ),
                        ),
                        child: Text(
                          '🎁 1 misión = Galaxia, Sombrero Copa y Visor Ciber • 2 misiones = Oro Navideño, Corona Real y Palacio Polar.',
                          style: TextStyle(
                            color: highContrast ? Colors.white : Colors.white70,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final m in missions)
                        _MissionTile(mission: m, highContrast: highContrast),
                    ],
                  ),
                ),
              ),
              // Pie fijo con botones
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Cerrar'),
                        ),
                      ),
                    ),
                    if (onOpenCustomize != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onOpenCustomize!();
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 42),
                            backgroundColor: Colors.yellow,
                            foregroundColor: const Color(0xFF07101F),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.palette_rounded, size: 18),
                                const SizedBox(width: 6),
                                Text(
                                  hasNewReward
                                      ? 'Estrenar premio 🎁'
                                      : 'Personalizar',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _MissionTile extends StatelessWidget {
  final GameMission mission;
  final bool highContrast;

  const _MissionTile({required this.mission, required this.highContrast});

  @override
  Widget build(BuildContext context) {
    final pct = (mission.progress / mission.target).clamp(0.0, 1.0);
    final accent = mission.completed ? Colors.greenAccent : mission.color;

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: mission.completed
            ? Colors.greenAccent.withAlpha(highContrast ? 38 : 22)
            : (highContrast
                  ? const Color(0xFF0A1020)
                  : const Color(0xFF101B35)),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: accent.withAlpha(highContrast ? 255 : 130),
          width: mission.completed ? 1.6 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                mission.completed ? Icons.check_circle_rounded : mission.icon,
                color: accent,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  mission.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: mission.completed ? Colors.greenAccent : Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withAlpha(32),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  mission.completed
                      ? '✓ +${mission.bonusPoints}'
                      : '+${mission.bonusPoints} pts',
                  style: TextStyle(
                    color: accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            mission.description,
            style: TextStyle(
              color: highContrast ? Colors.white : Colors.white70,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 5,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${mission.progress}/${mission.target}',
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
