import 'dart:async';

import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'haptics_manager.dart';
import 'sound_manager.dart';

/// Abre el panel de ajustes de perfil, dificultad y accesibilidad.
/// Si [lockDifficulty] es `true` (partida iniciada o en pausa), bloquea el
/// cambio de dificultad para evitar trampa durante el juego.
Future<void> showSettingsDialog(
  BuildContext context, {
  bool lockDifficulty = false,
}) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Ajustes',
    barrierColor: Colors.black.withAlpha(185),
    transitionDuration: const Duration(milliseconds: 230),
    pageBuilder: (context, animation, secondaryAnimation) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: _SettingsDialogCard(lockDifficulty: lockDifficulty),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _SettingsDialogCard extends StatefulWidget {
  final bool lockDifficulty;

  const _SettingsDialogCard({required this.lockDifficulty});

  @override
  State<_SettingsDialogCard> createState() => _SettingsDialogCardState();
}

class _SettingsDialogCardState extends State<_SettingsDialogCard> {
  late final TextEditingController _nameController;
  late GameDifficulty _difficulty;
  late ControlMode _controlMode;
  late bool _largeText;
  late bool _highContrast;
  late bool _haptics;
  late bool _musicEnabled;
  late ChristmasMusicMode _musicMode;
  late bool _showTutorialOnStart;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: AppSettings.playerName);
    _difficulty = AppSettings.difficulty;
    _controlMode = AppSettings.controlMode;
    _largeText = AppSettings.largeText;
    _highContrast = AppSettings.highContrast;
    _haptics = AppSettings.hapticsEnabled;
    _musicEnabled = AppSettings.musicEnabled;
    _musicMode = AppSettings.musicMode;
    _showTutorialOnStart = AppSettings.showTutorialOnStart;
  }

  @override
  void dispose() {
    SoundManager.instance.stopPreview();
    _nameController.dispose();
    super.dispose();
  }

  void _saveAndClose() {
    SoundManager.instance.stopPreview();
    unawaited(
      AppSettings.save(
        newDifficulty: widget.lockDifficulty ? null : _difficulty,
        newControlMode: _controlMode,
        newLargeText: _largeText,
        newHighContrast: _highContrast,
        newHapticsEnabled: _haptics,
        newMusicEnabled: _musicEnabled,
        newMusicMode: _musicMode,
        newPlayerName: _nameController.text,
        newShowTutorialOnStart: _showTutorialOnStart,
      ),
    );
    if (_haptics) {
      HapticsManager.selection();
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            color: _highContrast ? Colors.black : const Color(0xFF0C152B),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.cyanAccent.withAlpha(_highContrast ? 255 : 180),
              width: _highContrast ? 2.4 : 1.8,
            ),
            boxShadow: [
              BoxShadow(color: Colors.cyanAccent.withAlpha(45), blurRadius: 22),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.tune_rounded,
                      color: Colors.cyanAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Ajustes y Accesibilidad',
                        style: TextStyle(
                          color: Colors.yellow,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Cerrar',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white60,
                        size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [

                // Nombre del jugador
                const Text(
                  'Tu nombre (opcional)',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: _nameController,
                  maxLength: 18,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: 'Ej. "Alex"',
                    hintStyle: const TextStyle(color: Colors.white38),
                    counterText: '',
                    isDense: true,
                    prefixIcon: const Icon(
                      Icons.person_rounded,
                      color: Colors.cyanAccent,
                      size: 18,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF132245),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white24),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.cyanAccent),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Modo de control (Joystick vertical vs Deslizar horizontal)
                const Text(
                  'Modo de control',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    for (final mode in ControlMode.values) ...[
                      Expanded(
                        child: _ControlModeCard(
                          mode: mode,
                          selected: _controlMode == mode,
                          onTap: () => setState(() => _controlMode = mode),
                        ),
                      ),
                      if (mode != ControlMode.values.last)
                        const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  _controlMode.description,
                  style: const TextStyle(color: Colors.white54, fontSize: 10.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),

                // Dificultad / Velocidad
                Row(
                  children: [
                    const Text(
                      'Ritmo del juego',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (widget.lockDifficulty) ...[
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.lock_rounded,
                        color: Colors.amberAccent,
                        size: 13,
                      ),
                      const SizedBox(width: 3),
                      const Flexible(
                        child: Text(
                          'Bloqueado en partida',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    for (final diff in GameDifficulty.values) ...[
                      Expanded(
                        child: _DifficultyChip(
                          difficulty: diff,
                          selected: _difficulty == diff,
                          locked: widget.lockDifficulty,
                          onTap: widget.lockDifficulty
                              ? null
                              : () {
                                  setState(() => _difficulty = diff);
                                  if (_haptics) HapticsManager.selection();
                                },
                        ),
                      ),
                      if (diff != GameDifficulty.values.last)
                        const SizedBox(width: 6),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  widget.lockDifficulty
                      ? 'No se puede cambiar la dificultad mientras haya una partida en curso.'
                      : _difficulty.description,
                  style: TextStyle(
                    color: widget.lockDifficulty
                        ? Colors.amberAccent.withAlpha(220)
                        : Colors.white54,
                    fontSize: 10.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),

                // Switches de accesibilidad
                _ToggleRow(
                  icon: Icons.text_fields_rounded,
                  title: 'Texto grande',
                  subtitle: 'Aumenta la lectura en toda la app',
                  value: _largeText,
                  onChanged: (v) {
                    setState(() => _largeText = v);
                    if (_haptics) HapticsManager.selection();
                  },
                ),
                _ToggleRow(
                  icon: Icons.contrast_rounded,
                  title: 'Alto contraste',
                  subtitle: 'Bordes, tablero y textos más nítidos',
                  value: _highContrast,
                  onChanged: (v) {
                    setState(() => _highContrast = v);
                    if (_haptics) HapticsManager.selection();
                  },
                ),
                _ToggleRow(
                  icon: Icons.vibration_rounded,
                  title: 'Vibración táctil',
                  subtitle: 'Respuesta háptica al girar, comer y logros',
                  value: _haptics,
                  onChanged: (v) {
                    setState(() => _haptics = v);
                    if (v) {
                      AppSettings.hapticsEnabled = true;
                      HapticsManager.medium();
                    }
                  },
                ),
                _ToggleRow(
                  icon: Icons.music_note_rounded,
                  title: 'Música navideña 8-bit',
                  subtitle: _musicMode.description,
                  value: _musicEnabled,
                  onChanged: (v) {
                    setState(() => _musicEnabled = v);
                    if (_haptics) HapticsManager.selection();
                  },
                ),
                if (_musicEnabled) ...[
                  const SizedBox(height: 2),
                  for (int row = 0; row < 2; row++) ...[
                    Row(
                      children: [
                        for (int col = 0; col < 2; col++) ...[
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final m =
                                    ChristmasMusicMode.values[row * 2 + col];
                                final selected = _musicMode == m;
                                return InkWell(
                                  onTap: () {
                                    setState(() => _musicMode = m);
                                    if (_haptics) HapticsManager.selection();
                                    SoundManager.instance.previewMusicMode(m);
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                      horizontal: 6,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? Colors.greenAccent.withAlpha(36)
                                          : const Color(0xFF132245),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: selected
                                            ? Colors.greenAccent
                                            : Colors.white24,
                                        width: selected ? 1.6 : 1.0,
                                      ),
                                    ),
                                    child: Text(
                                      m.shortLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.greenAccent
                                            : Colors.white70,
                                        fontSize: 11.5,
                                        fontWeight: selected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          if (col == 0) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                    if (row == 0) const SizedBox(height: 5),
                  ],
                  const SizedBox(height: 4),
                ],
                _ToggleRow(
                  icon: Icons.school_rounded,
                  title: 'Tutorial al iniciar',
                  subtitle: 'Muestra la guía animada al abrir el juego',
                  value: _showTutorialOnStart,
                  onChanged: (v) {
                    setState(() => _showTutorialOnStart = v);
                    if (_haptics) HapticsManager.selection();
                  },
                ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: _saveAndClose,
                    icon: const Icon(Icons.check_rounded, size: 19),
                    label: const Text(
                      'Guardar ajustes',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      foregroundColor: const Color(0xFF07101F),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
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

class _ControlModeCard extends StatelessWidget {
  final ControlMode mode;
  final bool selected;
  final VoidCallback onTap;

  const _ControlModeCard({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSwipe = mode == ControlMode.swipe;
    final accent = isSwipe ? Colors.cyanAccent : Colors.yellow;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent.withAlpha(35) : const Color(0xFF132245),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : Colors.white24,
            width: selected ? 1.7 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSwipe ? Icons.screen_rotation_rounded : Icons.gamepad_rounded,
              color: selected ? accent : Colors.white70,
              size: 18,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mode.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? accent : Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    mode.orientationLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? accent.withAlpha(220) : Colors.white54,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyChip extends StatelessWidget {
  final GameDifficulty difficulty;
  final bool selected;
  final bool locked;
  final VoidCallback? onTap;

  const _DifficultyChip({
    required this.difficulty,
    required this.selected,
    this.locked = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: locked && !selected ? 0.42 : 1.0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? Colors.yellow.withAlpha(38)
                : const Color(0xFF132245),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? Colors.yellow : Colors.white24,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (locked && selected) ...[
                const Icon(
                  Icons.lock_rounded,
                  color: Colors.yellow,
                  size: 13,
                ),
                const SizedBox(width: 3),
              ],
              Flexible(
                child: Text(
                  difficulty.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.yellow : Colors.white70,
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, color: Colors.cyanAccent, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            activeThumbColor: Colors.yellow,
            activeTrackColor: Colors.yellow.withAlpha(90),
          ),
        ],
      ),
    );
  }
}
