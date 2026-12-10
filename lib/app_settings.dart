import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sound_manager.dart';

enum ControlMode {
  pad(
    label: 'Joystick',
    orientationLabel: 'Vertical',
    description: 'Pantalla vertical con pad táctil deslizable y botones',
  ),
  swipe(
    label: 'Deslizar',
    orientationLabel: 'Horizontal',
    description: 'Pantalla horizontal completa deslizando en cualquier zona',
  );

  final String label;
  final String orientationLabel;
  final String description;

  const ControlMode({
    required this.label,
    required this.orientationLabel,
    required this.description,
  });
}

enum GameDifficulty {
  relaxed(
    label: 'Relajado',
    description: 'Fantasmas más lentos y poder más largo',
    pacmanMultiplier: 0.92,
    ghostRatioOffset: -0.08,
    frightenedBonusMs: 1500,
  ),
  classic(
    label: 'Clásico',
    description: 'Equilibrio proporcional ideal para móvil',
    pacmanMultiplier: 1.0,
    ghostRatioOffset: 0.0,
    frightenedBonusMs: 0,
  ),
  challenge(
    label: 'Desafío',
    description: 'Ritmo rápido y retador, siempre justo',
    pacmanMultiplier: 1.08,
    ghostRatioOffset: 0.04,
    frightenedBonusMs: -600,
  );

  final String label;
  final String description;
  final double pacmanMultiplier;

  /// Ajuste sobre la proporción (velocidad fantasma / velocidad Pac-Man).
  final double ghostRatioOffset;
  final int frightenedBonusMs;

  const GameDifficulty({
    required this.label,
    required this.description,
    required this.pacmanMultiplier,
    required this.ghostRatioOffset,
    required this.frightenedBonusMs,
  });
}

/// Preferencias de accesibilidad, dificultad y perfil del jugador.
class AppSettings {
  AppSettings._();

  static const _kDifficulty = 'settings_difficulty';
  static const _kControlMode = 'settings_control_mode';
  static const _kLargeText = 'settings_large_text';
  static const _kHighContrast = 'settings_high_contrast';
  static const _kHaptics = 'settings_haptics';
  static const _kMusicEnabled = 'settings_music_enabled';
  static const _kMusicMode = 'settings_music_mode';
  static const _kPlayerName = 'settings_player_name';
  static const _kShowTutorialOnStart = 'settings_show_tutorial_on_start_v2';

  /// Notificador global para que la app reaccione al instante a cambios de
  /// accesibilidad, nombre, controles o dificultad en cualquier pantalla.
  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  static GameDifficulty difficulty = GameDifficulty.classic;
  static ControlMode controlMode = ControlMode.pad;
  static bool largeText = false;
  static bool highContrast = false;
  static bool hapticsEnabled = true;
  static bool musicEnabled = true;
  static ChristmasMusicMode musicMode = ChristmasMusicMode.mix;
  static String playerName = '';
  static bool showTutorialOnStart = true;

  static double get textScale => largeText ? 1.15 : 1.0;

  static void _notify() {
    notifier.value++;
  }

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final diffIdx = prefs.getInt(_kDifficulty);
      if (diffIdx != null &&
          diffIdx >= 0 &&
          diffIdx < GameDifficulty.values.length) {
        difficulty = GameDifficulty.values[diffIdx];
      }
      final modeIdx = prefs.getInt(_kControlMode);
      if (modeIdx != null &&
          modeIdx >= 0 &&
          modeIdx < ControlMode.values.length) {
        controlMode = ControlMode.values[modeIdx];
      }
      largeText = prefs.getBool(_kLargeText) ?? largeText;
      highContrast = prefs.getBool(_kHighContrast) ?? highContrast;
      hapticsEnabled = prefs.getBool(_kHaptics) ?? hapticsEnabled;
      musicEnabled = prefs.getBool(_kMusicEnabled) ?? musicEnabled;
      final musicIdx = prefs.getInt(_kMusicMode);
      if (musicIdx != null &&
          musicIdx >= 0 &&
          musicIdx < ChristmasMusicMode.values.length) {
        musicMode = ChristmasMusicMode.values[musicIdx];
      }
      SoundManager.instance.setMusicEnabled(musicEnabled);
      SoundManager.instance.setMusicMode(musicMode);
      playerName = prefs.getString(_kPlayerName) ?? playerName;
      showTutorialOnStart =
          prefs.getBool(_kShowTutorialOnStart) ?? showTutorialOnStart;
      _notify();
    } catch (_) {
      // En tests sin almacenamiento nativo conservamos los valores en memoria.
    }
  }

  static Future<void> save({
    GameDifficulty? newDifficulty,
    ControlMode? newControlMode,
    bool? newLargeText,
    bool? newHighContrast,
    bool? newHapticsEnabled,
    bool? newMusicEnabled,
    ChristmasMusicMode? newMusicMode,
    String? newPlayerName,
    bool? newShowTutorialOnStart,
  }) async {
    if (newDifficulty != null) difficulty = newDifficulty;
    if (newControlMode != null) controlMode = newControlMode;
    if (newLargeText != null) largeText = newLargeText;
    if (newHighContrast != null) highContrast = newHighContrast;
    if (newHapticsEnabled != null) hapticsEnabled = newHapticsEnabled;
    if (newMusicEnabled != null) {
      musicEnabled = newMusicEnabled;
      SoundManager.instance.setMusicEnabled(musicEnabled);
    }
    if (newMusicMode != null) {
      musicMode = newMusicMode;
      SoundManager.instance.setMusicMode(musicMode);
    }
    if (newPlayerName != null) playerName = newPlayerName.trim();
    if (newShowTutorialOnStart != null) {
      showTutorialOnStart = newShowTutorialOnStart;
    }
    _notify();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kDifficulty, difficulty.index);
      await prefs.setInt(_kControlMode, controlMode.index);
      await prefs.setBool(_kLargeText, largeText);
      await prefs.setBool(_kHighContrast, highContrast);
      await prefs.setBool(_kHaptics, hapticsEnabled);
      await prefs.setBool(_kMusicEnabled, musicEnabled);
      await prefs.setInt(_kMusicMode, musicMode.index);
      await prefs.setString(_kPlayerName, playerName);
      await prefs.setBool(_kShowTutorialOnStart, showTutorialOnStart);
    } catch (_) {
      // Conservamos en memoria si falla el almacenamiento local.
    }
  }

  static Future<void> completeOnboarding() {
    return save(newShowTutorialOnStart: false);
  }

  /// Restablece todas las configuraciones a sus valores normales por defecto
  /// (tanto en memoria como en el almacenamiento local).
  static Future<void> resetAll() async {
    difficulty = GameDifficulty.classic;
    controlMode = ControlMode.pad;
    largeText = false;
    highContrast = false;
    hapticsEnabled = true;
    musicEnabled = true;
    musicMode = ChristmasMusicMode.mix;
    SoundManager.instance.resetMusicState();
    playerName = '';
    showTutorialOnStart = true;
    _notify();

    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove(_kDifficulty),
        prefs.remove(_kControlMode),
        prefs.remove(_kLargeText),
        prefs.remove(_kHighContrast),
        prefs.remove(_kHaptics),
        prefs.remove(_kMusicEnabled),
        prefs.remove(_kMusicMode),
        prefs.remove(_kPlayerName),
        prefs.remove(_kShowTutorialOnStart),
        prefs.remove('settings_show_tutorial_on_start'),
      ]);
    } catch (_) {
      // En tests sin almacenamiento nativo basta con restablecer memoria.
    }
  }

  static void resetForTest({bool showTutorial = false}) {
    difficulty = GameDifficulty.classic;
    controlMode = ControlMode.pad;
    largeText = false;
    highContrast = false;
    hapticsEnabled = true;
    musicEnabled = true;
    musicMode = ChristmasMusicMode.mix;
    SoundManager.instance.resetMusicState();
    playerName = '';
    showTutorialOnStart = showTutorial;
    _notify();
  }
}
