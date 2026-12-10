import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';
import 'diploma_exporter_stub.dart'
    if (dart.library.js_interop) 'diploma_exporter_web.dart';
import 'haptics_manager.dart';
import 'high_score_storage.dart';
import 'life_skills_bank.dart';
import 'pacman_avatar_painter.dart';
import 'pacman_customization.dart';
import 'skills_progress_storage.dart';

/// Muestra una tarjeta / diploma descargable con el resumen del jugador y sus
/// logros en las 10 Habilidades para la Vida (OMS).
Future<void> showLifeSkillsDiplomaDialog(
  BuildContext context, {
  int? currentScore,
}) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Diploma Pac-Vida',
    barrierColor: Colors.black.withAlpha(200),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (context, animation, secondaryAnimation) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: _DiplomaDialogContent(currentScore: currentScore),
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

class _DiplomaDialogContent extends StatefulWidget {
  final int? currentScore;

  const _DiplomaDialogContent({this.currentScore});

  @override
  State<_DiplomaDialogContent> createState() => _DiplomaDialogContentState();
}

class _DiplomaDialogContentState extends State<_DiplomaDialogContent> {
  final GlobalKey _diplomaKey = GlobalKey();
  bool _exporting = false;

  int get _bestScore {
    final s = widget.currentScore ?? 0;
    return s > HighScoreStorage.cachedHighScore
        ? s
        : HighScoreStorage.cachedHighScore;
  }

  String _buildSummaryText() {
    final name = AppSettings.playerName.isNotEmpty
        ? AppSettings.playerName
        : 'Jugador de Pac-Vida';
    final correct = SkillsProgressStorage.totalCorrect;
    final attempts = SkillsProgressStorage.totalAttempts;
    final accuracy = attempts == 0 ? 0 : ((correct / attempts) * 100).round();
    final mastered = SkillsProgressStorage.masteredSkillsCount;
    return '🎄 DIPLOMA PAC-VIDA • Habilidades para la Vida (OMS)\n'
        'Jugador: $name\n'
        'Mejor puntaje: $_bestScore | Nivel máximo: ${SessionStats.highestLevel}\n'
        'Fantasmas atrapados: ${SessionStats.totalGhostsCaught} | Misiones cumplidas: ${SessionStats.totalMissionsCompleted}\n'
        'Retos acertados: $correct/$attempts ($accuracy%) | Habilidades dominadas: $mastered/10';
  }

  Future<void> _exportPng() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    HapticsManager.medium();
    bool downloaded = false;
    try {
      final boundary =
          _diplomaKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          downloaded = downloadDiplomaPng(
            byteData.buffer.asUint8List(),
            'diploma_pac_vida.png',
          );
        }
      }
    } catch (_) {
      downloaded = false;
    }

    if (!downloaded) {
      await Clipboard.setData(ClipboardData(text: _buildSummaryText()));
    }
    if (!mounted) return;
    setState(() => _exporting = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF132245),
          content: Text(
            downloaded
                ? '¡Diploma descargado como diploma_pac_vida.png!'
                : 'Resumen del diploma copiado al portapapeles.',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final highContrast = AppSettings.highContrast;
    final playerName = AppSettings.playerName.isNotEmpty
        ? AppSettings.playerName
        : 'Campeón de Pac-Vida';
    final totalCorrect = SkillsProgressStorage.totalCorrect;
    final totalAttempts = SkillsProgressStorage.totalAttempts;
    final accuracy = totalAttempts == 0
        ? 0
        : ((totalCorrect / totalAttempts) * 100).round();

    int gold = 0;
    int silver = 0;
    int bronze = 0;
    for (final skill in LifeSkill.values) {
      final c = SkillsProgressStorage.correctFor(skill);
      if (c >= SkillsProgressStorage.masteryTarget) {
        gold++;
      } else if (c == 2) {
        silver++;
      } else if (c == 1) {
        bronze++;
      }
    }

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RepaintBoundary(
                key: _diplomaKey,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: highContrast
                        ? Colors.black
                        : const Color(0xFF0A1429),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.amberAccent,
                      width: highContrast ? 2.8 : 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amberAccent.withAlpha(55),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.workspace_premium_rounded,
                            color: Colors.amberAccent,
                            size: 20,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'DIPLOMA PAC-VIDA • NAVIDAD',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.amberAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      PacmanAvatarPreview(
                        size: 76,
                        mouthOpen: 0.45,
                        colorSkin: PacmanCustomization.selectedColor,
                        hat: PacmanCustomization.selectedHat,
                        mask: PacmanCustomization.selectedMask,
                        highContrast: highContrast,
                        showSnowBackdrop: !highContrast,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        playerName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.yellow,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Reconocimiento en Habilidades para la Vida (OMS)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: highContrast
                              ? Colors.white
                              : Colors.cyanAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _statBox('Puntaje', '$_bestScore', Colors.yellow),
                          const SizedBox(width: 6),
                          _statBox(
                            'Nivel máx.',
                            '${SessionStats.highestLevel}',
                            Colors.cyanAccent,
                          ),
                          const SizedBox(width: 6),
                          _statBox('Precisión', '$accuracy%', Colors.greenAccent),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _statBox(
                            'Fantasmas',
                            '${SessionStats.totalGhostsCaught}',
                            Colors.pinkAccent,
                          ),
                          const SizedBox(width: 6),
                          _statBox(
                            'Misiones',
                            '${SessionStats.totalMissionsCompleted}',
                            Colors.orangeAccent,
                          ),
                          const SizedBox(width: 6),
                          _statBox(
                            'Premios',
                            '${PacmanCustomization.unlockedItemsCount}/${PacmanCustomization.totalUnlockableItems}',
                            Colors.amberAccent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF132245),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Text(
                                '🥇 Oro: $gold',
                                style: const TextStyle(
                                  color: Colors.amberAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                '🥈 Plata: $silver',
                                style: const TextStyle(
                                  color: Colors.cyanAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                '🥉 Bronce: $bronze',
                                style: const TextStyle(
                                  color: Color(0xFFFFB74D),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        backgroundColor: const Color(0xFF0E1830),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Cerrar'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _exporting ? null : _exportPng,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        backgroundColor: Colors.yellow,
                        foregroundColor: const Color(0xFF07101F),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.download_rounded, size: 19),
                            const SizedBox(width: 6),
                            Text(
                              _exporting
                                  ? 'Generando...'
                                  : 'Guardar Diploma',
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
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withAlpha(24),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: color.withAlpha(140)),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
