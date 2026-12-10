import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';
import 'high_score_storage.dart';
import 'missions_manager.dart';
import 'onboarding_screen.dart';
import 'pacman_customization.dart';
import 'saved_game_storage.dart';
import 'session_leaderboard.dart';
import 'skills_progress_storage.dart';
import 'sound_manager.dart';
import 'start_screen.dart';

/// Restablece configuraciones y progreso a sus valores normales al abrir la app
/// o el enlace desde cero, para que cada inicio empiece limpio.
Future<void> resetSessionStateOnLaunch() async {
  PacmanCustomization.resetAll();
  MissionsManager.resetAll();
  SessionStats.resetAll();
  SessionLeaderboard.resetAll();
  SoundManager.instance.stopBackgroundMusic();
  await Future.wait([
    AppSettings.resetAll(),
    HighScoreStorage.resetAll(),
    SkillsProgressStorage.resetAll(),
    SavedGameStorage.clear(),
    SavedGameStorage.clearLegacyPersisted(),
  ]);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  await resetSessionStateOnLaunch();
  runApp(const PacmanApp());
}

class PacmanApp extends StatefulWidget {
  /// Permite forzar si arranca en el tutorial o en el menú (útil en pruebas).
  final bool? showTutorial;

  const PacmanApp({super.key, this.showTutorial});

  @override
  State<PacmanApp> createState() => _PacmanAppState();
}

class _PacmanAppState extends State<PacmanApp> {
  late final bool _initialShowTutorial;

  @override
  void initState() {
    super.initState();
    _initialShowTutorial =
        widget.showTutorial ?? AppSettings.showTutorialOnStart;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppSettings.notifier,
      builder: (context, _, _) {
        final highContrast = AppSettings.highContrast;
        final baseTheme = ThemeData.dark();
        final theme = highContrast
            ? baseTheme.copyWith(
                scaffoldBackgroundColor: Colors.black,
                colorScheme: const ColorScheme.highContrastDark(
                  primary: Colors.yellow,
                  secondary: Colors.cyanAccent,
                  surface: Colors.black,
                ),
              )
            : baseTheme;

        return MaterialApp(
          title: 'Pac-Vida',
          theme: theme,
          home: _initialShowTutorial
              ? const OnboardingScreen()
              : const StartScreen(),
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final currentScale = mq.textScaler.scale(1.0);
            final targetScale = AppSettings.largeText
                ? max(currentScale, AppSettings.textScale)
                : currentScale;
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(targetScale.clamp(1.0, 1.32)),
                highContrast: highContrast || mq.highContrast,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
    );
  }
}
