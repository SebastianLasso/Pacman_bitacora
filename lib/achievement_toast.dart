import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'haptics_manager.dart';
import 'skills_progress_storage.dart';
import 'sound_manager.dart';

/// Muestra una notificación lateral animada (estilo logro desbloqueado)
/// con el título del logro, medalla y el significado de la habilidad,
/// sin bloquear ni interrumpir el juego.
class AchievementToast {
  AchievementToast._();

  static OverlayEntry? _activeEntry;

  static void show(
    BuildContext context,
    SkillAchievement achievement, {
    Duration duration = const Duration(milliseconds: 5200),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismissCurrent();
    SoundManager.instance.playAchievement();
    HapticsManager.medium();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _AchievementToastBanner(
        achievement: achievement,
        duration: duration,
        onFinished: () {
          if (_activeEntry == entry) {
            _activeEntry = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  static void dismissCurrent() {
    final entry = _activeEntry;
    _activeEntry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }
}

class _AchievementToastBanner extends StatefulWidget {
  final SkillAchievement achievement;
  final Duration duration;
  final VoidCallback onFinished;

  const _AchievementToastBanner({
    required this.achievement,
    required this.duration,
    required this.onFinished,
  });

  @override
  State<_AchievementToastBanner> createState() =>
      _AchievementToastBannerState();
}

class _AchievementToastBannerState extends State<_AchievementToastBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const double _enterEnd = 0.08;
  static const double _exitStart = 0.92;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onFinished();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.achievement;
    final currentTextScale = MediaQuery.textScalerOf(context).scale(1.0);
    final scale = currentTextScale >= AppSettings.textScale - 0.01
        ? 1.0
        : AppSettings.textScale;
    final highContrast = AppSettings.highContrast;

    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 10, right: 10, left: 16),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final t = _controller.value;

                // Entrada suave desde la derecha (0.._enterEnd) y salida (_exitStart..1).
                double slideX = 0.0;
                double opacity = 1.0;
                double iconScale = 1.0;

                if (t < _enterEnd) {
                  final p = (t / _enterEnd).clamp(0.0, 1.0);
                  final eased = Curves.easeOutBack.transform(p);
                  slideX = (1.0 - eased) * 1.15;
                  opacity = Curves.easeOut.transform(p).clamp(0.0, 1.0);
                  iconScale = (0.65 + 0.35 * eased).clamp(0.65, 1.15);
                } else if (t > _exitStart) {
                  final p = ((t - _exitStart) / (1.0 - _exitStart)).clamp(
                    0.0,
                    1.0,
                  );
                  final eased = Curves.easeInCubic.transform(p);
                  slideX = eased * 1.15;
                  opacity = (1.0 - eased).clamp(0.0, 1.0);
                }

                // Progreso restante de lectura mientras está visible.
                final holdProgress = t <= _enterEnd
                    ? 1.0
                    : t >= _exitStart
                    ? 0.0
                    : 1.0 - ((t - _enterEnd) / (_exitStart - _enterEnd));

                return Opacity(
                  opacity: opacity,
                  child: FractionalTranslation(
                    translation: Offset(slideX, 0),
                    child: Material(
                      color: Colors.transparent,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 315),
                        child: Container(
                          decoration: BoxDecoration(
                            color: highContrast
                                ? Colors.black
                                : const Color(0xFF0E1A35).withAlpha(245),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: a.color.withAlpha(highContrast ? 255 : 220),
                              width: highContrast ? 2.2 : 1.7,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: a.color.withAlpha(75),
                                blurRadius: 18,
                                spreadRadius: 1,
                              ),
                              BoxShadow(
                                color: Colors.black.withAlpha(140),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14.5),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    11,
                                    9,
                                    11,
                                    8,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Transform.scale(
                                        scale: iconScale,
                                        child: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: a.color.withAlpha(38),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: a.color,
                                              width: 1.6,
                                            ),
                                          ),
                                          child: Icon(
                                            a.icon,
                                            color: a.color,
                                            size: 21,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              a.badge,
                                              style: TextStyle(
                                                color: a.color,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.7,
                                              ),
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              a.title,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 13 * scale,
                                                fontWeight: FontWeight.w800,
                                                height: 1.2,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              a.meaning,
                                              style: TextStyle(
                                                color: highContrast
                                                    ? Colors.white
                                                    : Colors.white70,
                                                fontSize: 11 * scale,
                                                height: 1.28,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Barra inferior que indica el tiempo restante
                                LinearProgressIndicator(
                                  value: holdProgress.clamp(0.0, 1.0),
                                  minHeight: 3.5,
                                  backgroundColor: Colors.white12,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    a.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
