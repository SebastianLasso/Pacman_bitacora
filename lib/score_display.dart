import 'package:flutter/material.dart';

import 'app_settings.dart';

class ScoreDisplay extends StatelessWidget {
  final int level;
  final int score;
  final int lives;
  final bool isPaused;
  final bool isMuted;
  final bool isMusicEnabled;
  final String? turnPlayerName;
  final VoidCallback? onReset;
  final VoidCallback onTogglePause;
  final VoidCallback onToggleMute;
  final VoidCallback? onToggleMusic;

  const ScoreDisplay({
    super.key,
    required this.level,
    required this.score,
    required this.lives,
    required this.isPaused,
    required this.isMuted,
    this.isMusicEnabled = true,
    this.turnPlayerName,
    required this.onReset,
    required this.onTogglePause,
    required this.onToggleMute,
    this.onToggleMusic,
  });

  @override
  Widget build(BuildContext context) {
    final highContrast = AppSettings.highContrast;
    final btnBg = highContrast ? Colors.black : const Color(0xFF101B35);
    final btnBorder = BorderSide(
      color: highContrast ? Colors.cyanAccent : Colors.blue.shade300,
      width: highContrast ? 1.8 : 1.0,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 148),
                child: _Badge(
                  icon: turnPlayerName != null
                      ? Icons.person_rounded
                      : Icons.flag_rounded,
                  label: turnPlayerName != null
                      ? 'N$level • $turnPlayerName'
                      : 'NIVEL $level',
                  color: Colors.cyanAccent,
                  highContrast: highContrast,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Badge(
                  icon: Icons.star_rounded,
                  label: 'Score: $score',
                  color: Colors.yellow,
                  centered: true,
                  highContrast: highContrast,
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  lives,
                  (index) => const Icon(
                    Icons.favorite,
                    color: Colors.redAccent,
                    size: 19,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              if (onReset != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReset,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      foregroundColor: Colors.yellow,
                      side: btnBorder,
                      backgroundColor: btnBg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded, size: 19),
                          SizedBox(width: 6),
                          Text('Reiniciar'),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: OutlinedButton(
                  onPressed: onTogglePause,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: Colors.yellow,
                    side: btnBorder,
                    backgroundColor: btnBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPaused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          size: 19,
                        ),
                        const SizedBox(width: 6),
                        Text(isPaused ? 'Continuar' : 'Pausar'),
                      ],
                    ),
                  ),
                ),
              ),
              if (onToggleMusic != null) ...[
                const SizedBox(width: 6),
                Semantics(
                  button: true,
                  label: isMusicEnabled
                      ? 'Silenciar música'
                      : 'Activar música navideña',
                  child: Tooltip(
                    message: isMusicEnabled
                        ? 'Silenciar música'
                        : 'Activar música navideña',
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: OutlinedButton(
                        onPressed: onToggleMusic,
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          foregroundColor: isMusicEnabled
                              ? Colors.greenAccent
                              : Colors.white54,
                          side: btnBorder,
                          backgroundColor: btnBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Icon(
                          isMusicEnabled
                              ? Icons.music_note_rounded
                              : Icons.music_off_rounded,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Semantics(
                button: true,
                label: isMuted ? 'Activar sonido' : 'Silenciar sonido',
                child: Tooltip(
                  message: isMuted ? 'Activar sonido' : 'Silenciar sonido',
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: OutlinedButton(
                      onPressed: onToggleMute,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor:
                            isMuted ? Colors.white54 : Colors.yellow,
                        side: btnBorder,
                        backgroundColor: btnBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Icon(
                        isMuted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        size: 20,
                      ),
                    ),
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

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool centered;
  final bool highContrast;

  const _Badge({
    required this.icon,
    required this.label,
    required this.color,
    this.centered = false,
    this.highContrast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      decoration: BoxDecoration(
        color: highContrast ? Colors.black : const Color(0xFF101B35),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: color.withAlpha(highContrast ? 255 : 120),
          width: highContrast ? 1.8 : 1.0,
        ),
      ),
      child: Row(
        mainAxisAlignment:
            centered ? MainAxisAlignment.center : MainAxisAlignment.start,
        mainAxisSize: centered ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
