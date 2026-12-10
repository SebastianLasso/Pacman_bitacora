import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:Pacman_peage/achievement_toast.dart';
import 'package:Pacman_peage/app_settings.dart';
import 'package:Pacman_peage/constants.dart';
import 'package:Pacman_peage/game_map.dart';
import 'package:Pacman_peage/game_screen.dart';
import 'package:Pacman_peage/ghost.dart';
import 'package:Pacman_peage/high_score_storage.dart';
import 'package:Pacman_peage/level_complete_dialog.dart';
import 'package:Pacman_peage/life_skill_dialog.dart';
import 'package:Pacman_peage/life_skills_bank.dart';
import 'package:Pacman_peage/lose_dialog.dart';
import 'package:Pacman_peage/main.dart';
import 'package:Pacman_peage/missions_manager.dart';
import 'package:Pacman_peage/pacman_customization.dart';
import 'package:Pacman_peage/saved_game_storage.dart';
import 'package:Pacman_peage/session_leaderboard.dart';
import 'package:Pacman_peage/skills_progress_storage.dart';
import 'package:Pacman_peage/sound_manager.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppSettings.resetForTest();
    SavedGameStorage.resetForTest();
    HighScoreStorage.resetCacheForTest();
    await SkillsProgressStorage.resetAll();
    PacmanCustomization.resetAll();
    MissionsManager.resetAll();
    SessionStats.resetAll();
    SessionLeaderboard.resetAll();
    SoundManager.instance.stopBackgroundMusic();
  });
  testWidgets('el menú presenta el botón para iniciar', (tester) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const PacmanApp());

    expect(find.text('PAC-VIDA'), findsOneWidget);
    expect(find.text('JUGAR'), findsOneWidget);
    await tester.tap(find.text('JUGAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.textContaining('Score:'), findsOneWidget);
    expect(find.text('Reiniciar'), findsOneWidget);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('el marcador y el pad táctil aparecen en el juego', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pump();

    expect(find.textContaining('Score:'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNWidgets(3));
    expect(find.text('0/3'), findsOneWidget);
    expect(find.text('Reiniciar'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_left), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_right), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('reiniciar y controles tactiles funcionan', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pump();

    await tester.tap(find.text('Reiniciar'));
    await tester.pump();
    expect(find.text('Score: 0'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byIcon(Icons.keyboard_arrow_left));
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets(
    'salir al menú desde pausa cambia JUGAR por CONTINUAR y retoma el progreso',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(const PacmanApp());

      await tester.tap(find.text('JUGAR'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Dejamos terminar la cuenta regresiva y avanzar a Pac-Man para sumar puntos.
      for (int i = 0; i < 65; i++) {
        await tester.pump(const Duration(milliseconds: 45));
      }
      final pelletsBeforePause = GameMap.countRemainingPellets();

      await tester.tap(find.text('Pausar'));
      await tester.pump();

      expect(find.text('PAUSA'), findsOneWidget);
      expect(find.text('Menú'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Menú'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // En el lugar del botón JUGAR ahora aparece CONTINUAR con el progreso guardado.
      expect(find.text('JUGAR'), findsNothing);
      expect(find.text('CONTINUAR'), findsOneWidget);
      expect(SavedGameStorage.hasSavedGame, isTrue);
      final savedScore = SavedGameStorage.cached!.score;
      expect(savedScore, greaterThan(0));
      expect(tester.takeException(), isNull);

      // Al pulsar CONTINUAR se retoma exactamente donde se dejó.
      await tester.tap(find.text('CONTINUAR'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.text('Score: $savedScore'), findsOneWidget);
      expect(GameMap.countRemainingPellets(), pelletsBeforePause);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets('el diálogo de Habilidades para la Vida valida respuestas A/B/C', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;

    final question = LifeSkillsBank.allQuestions.first;
    bool? dialogResult;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                dialogResult = await showLifeSkillDialog(
                  context,
                  question: question,
                  kind: LifeSkillChallengeKind.fruitPower,
                );
              },
              child: const Text('Abrir reto'),
            ),
          ),
        ),
      ),
    );

    // Probar respuesta correcta
    await tester.tap(find.text('Abrir reto'));
    await tester.pumpAndSettle();

    expect(find.text('RETO DE FRUTA • PODER'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    expect(find.text('C'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(question.options[question.correctIndex]));
    await tester.pumpAndSettle();
    expect(find.text('¡Activar poder!'), findsOneWidget);

    await tester.tap(find.text('¡Activar poder!'));
    await tester.pumpAndSettle();
    expect(dialogResult, isTrue);

    // Probar respuesta incorrecta
    final wrongIndex = (question.correctIndex + 1) % 3;
    await tester.tap(find.text('Abrir reto'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(question.options[wrongIndex]));
    await tester.pumpAndSettle();
    expect(find.text('Seguir jugando'), findsOneWidget);

    await tester.tap(find.text('Seguir jugando'));
    await tester.pumpAndSettle();
    expect(dialogResult, isFalse);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('la pantalla Mis Habilidades abre desde el inicio sin desbordes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const PacmanApp());

    expect(find.text('JUGAR'), findsOneWidget);
    expect(find.textContaining('Mis Habilidades'), findsOneWidget);

    await tester.tap(find.textContaining('Mis Habilidades'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('10 Habilidades para la Vida (OMS)'), findsOneWidget);
    expect(find.text('Autoconocimiento'), findsOneWidget);
    expect(find.text('Practicar'), findsWidgets);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('ajustes y guía Cómo jugar funcionan sin desbordes en móvil', (
    tester,
  ) async {
    AppSettings.resetForTest();
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const PacmanApp());

    // Abrir guía interactiva animada desde el botón "?" del menú
    await tester.tap(find.byTooltip('Cómo jugar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('¡Bienvenido a Pac-Vida!'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Controles y botones del juego'), findsOneWidget);
    await tester.tap(find.text('Omitir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('PAC-VIDA'), findsOneWidget);

    // Abrir ajustes y guardar nombre + modo deslizar + ritmo relajado + canción Cascabeles
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Ajustes y Accesibilidad'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Sebastián');
    await tester.tap(find.text('Deslizar'));
    await tester.pump();
    await tester.tap(find.text('Relajado'));
    await tester.pump();
    await tester.ensureVisible(find.text('Cascabeles'));
    await tester.tap(find.text('Cascabeles'));
    await tester.pump();
    await tester.tap(find.text('Guardar ajustes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('¡Hola, Sebastián!'), findsOneWidget);
    expect(AppSettings.controlMode, ControlMode.swipe);
    expect(AppSettings.musicMode, ChristmasMusicMode.jingleBells);
    expect(tester.takeException(), isNull);

    AppSettings.resetForTest();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('el modo Deslizar muestra aviso horizontal, espera Empezar y se adapta sin desbordes', (
    tester,
  ) async {
    AppSettings.resetForTest();
    await AppSettings.save(newControlMode: ControlMode.swipe);
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pump();

    // Antes de iniciar muestra el mensaje de girar horizontal y el botón Empezar.
    expect(
      find.text(
        'Por favor girar el teléfono horizontal para una mejor experiencia',
      ),
      findsOneWidget,
    );
    expect(find.text('Empezar'), findsOneWidget);
    expect(find.text('N1'), findsNothing);
    expect(tester.takeException(), isNull);

    // Aunque pase el tiempo, el juego espera a que el usuario presione Empezar.
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Empezar'), findsOneWidget);
    expect(find.text('N1'), findsNothing);

    await tester.tap(find.text('Empezar'));
    await tester.pump();

    expect(find.text('Empezar'), findsNothing);
    expect(find.text('N1'), findsOneWidget);
    expect(find.textContaining('Score:'), findsOneWidget);
    expect(find.text('0/3'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);
    expect(tester.takeException(), isNull);

    // También validamos la tarjeta de reto en pantalla horizontal (2 columnas)
    final question = LifeSkillsBank.allQuestions.first;
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showLifeSkillDialog(
                  context,
                  question: question,
                  kind: LifeSkillChallengeKind.fruitPower,
                );
              },
              child: const Text('Reto'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Reto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(question.options[question.correctIndex]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('¡Activar poder!'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(tester.takeException(), isNull);

    AppSettings.resetForTest();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('el gesto Atrás durante la partida pausa en vez de cerrar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const PacmanApp());

    await tester.tap(find.text('JUGAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GameScreen), findsOneWidget);

    // Simulamos el botón / gesto "Atrás" del sistema Android.
    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('PAUSA'), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('la notificación de logro aparece animada con su significado y se oculta sola', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;

    final achievement = SkillAchievement(
      badge: 'LOGRO BRONCE 🥉',
      title: 'Aprendiz: Empatía',
      meaning: LifeSkill.empatia.meaning,
      icon: LifeSkill.empatia.icon,
      color: Colors.greenAccent,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => AchievementToast.show(context, achievement),
              child: const Text('Mostrar logro'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mostrar logro'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('LOGRO BRONCE 🥉'), findsOneWidget);
    expect(find.text('Aprendiz: Empatía'), findsOneWidget);
    expect(find.text(LifeSkill.empatia.meaning), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Al pasar el tiempo de lectura (5.2s), la notificación se retira sola.
    await tester.pump(const Duration(milliseconds: 5000));
    await tester.pump();
    expect(find.text('Aprendiz: Empatía'), findsNothing);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('con 10 combos aparece el botón SÚPER PODER x2 y al usarlo vuelve el combo a cero', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      const MaterialApp(home: GameScreen(initialQuizStreak: 10)),
    );
    // Dejamos terminar la cuenta regresiva inicial 3-2-1.
    for (int i = 0; i < 45; i++) {
      await tester.pump(const Duration(milliseconds: 45));
    }

    expect(find.text('SÚPER PODER x2'), findsOneWidget);

    await tester.tap(find.text('SÚPER PODER x2'));
    await tester.pump();

    // Al usarlo, el combo vuelve a cero (desaparece el botón y la racha)
    // y se activa la barra especial SÚPER x2 de doble duración (12.0s).
    expect(find.text('SÚPER PODER x2'), findsNothing);
    expect(find.textContaining('🔥'), findsNothing);
    expect(find.text('SÚPER x2'), findsOneWidget);
    expect(find.text('12.0s'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets(
    'cuando se comen todos los fantasmas se retira la fruta activa y no salen más en ese nivel',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      GameMap.loadLevel(1);
      // Colocamos una fruta activa sobre un punto amarillo en (13, 7).
      GameMap.layout[7][13] = 3;
      final mapSnapshot = GameMap.captureSnapshot();

      // Dos fantasmas ya comidos y el último asustado justo delante de Pac-Man.
      final g1 = Ghost(startX: 6, startY: 3, color: kGhostColors[0], chaser: true)
        ..eatenThisLevel = true;
      final g2 = Ghost(startX: 8, startY: 3, color: kGhostColors[1])
        ..eatenThisLevel = true;
      final g3 = Ghost(startX: 7, startY: 7, color: kGhostColors[2])
        ..x = 2.0
        ..y = 1.0
        ..direction = 'left'
        ..mode = GhostMode.frightened;

      final saved = SavedGameState(
        level: 1,
        pacmanX: 1.0,
        pacmanY: 1.0,
        direction: 'right',
        nextDirection: 'right',
        facingAngle: 0,
        mouthOpenness: 0.15,
        mouthPhase: 0,
        score: 400,
        lives: 3,
        frightenedMsRemaining: 5000,
        frightenedMaxMs: 6000,
        superPowerActive: false,
        rainbowMs: 0,
        invulnerableMsRemaining: 0,
        countdownMsRemaining: 0,
        ghostComboCount: 2,
        quizStreak: 2,
        paused: false,
        readyPauseMsRemaining: 0,
        dying: false,
        dyingMs: 0,
        fruitX: 13,
        fruitY: 7,
        fruitActiveMsRemaining: 6000,
        fruitSpawnCountdownMs: 0,
        fruitOnEmptyCell: false,
        pacmanTeleportCooldownMs: 0,
        mapSnapshot: mapSnapshot,
        ghosts: [
          GhostSnapshot.fromGhost(g1),
          GhostSnapshot.fromGhost(g2),
          GhostSnapshot.fromGhost(g3),
        ],
        ghostProjectiles: const [],
      );

      await tester.pumpWidget(MaterialApp(home: GameScreen(savedState: saved)));
      await tester.pump();
      expect(find.text('2/3'), findsOneWidget);

      // Avanzamos cuenta regresiva (1.65s) + movimiento para comer al último fantasma.
      for (int i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 45));
      }

      // Todos los fantasmas fueron comidos y la fruta activa volvió a ser punto amarillo.
      expect(find.text('3/3'), findsOneWidget);
      expect(GameMap.layout[7][13], 2);

      // Simulamos más de 12 segundos adicionales con puntos amarillos restantes:
      // no debe volver a aparecer ninguna fruta (celda 3) en este nivel.
      for (int i = 0; i < 280; i++) {
        await tester.pump(const Duration(milliseconds: 45));
      }

      expect(GameMap.countRemainingPellets(), greaterThan(0));
      final hasAnyFruit = GameMap.layout.expand((row) => row).contains(3);
      expect(hasAnyFruit, isFalse);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'el aviso horizontal funciona en vertical, permite volver al menú sin crear partida guardada y rotar',
    (tester) async {
      await AppSettings.save(newControlMode: ControlMode.swipe);
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const PacmanApp());
      await tester.pump();

      await tester.tap(find.text('JUGAR'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.text(
          'Por favor girar el teléfono horizontal para una mejor experiencia',
        ),
        findsOneWidget,
      );
      expect(find.text('Empezar'), findsOneWidget);
      expect(find.text('Gira el dispositivo y pulsa Empezar'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Si vuelve al menú sin haber pulsado Empezar, no guarda una partida falsa.
      await tester.tap(find.text('Volver al menú'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('JUGAR'), findsOneWidget);
      expect(find.text('CONTINUAR'), findsNothing);
      expect(SavedGameStorage.hasSavedGame, isFalse);
      expect(tester.takeException(), isNull);

      AppSettings.resetForTest();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'en Game Over el botón Menú limpia la partida guardada y vuelve a mostrar JUGAR',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      GameMap.loadLevel(1);
      final mapSnapshot = GameMap.captureSnapshot();

      // 1 vida restante y un fantasma normal justo al lado de Pac-Man.
      final lethalGhost = Ghost(
        startX: 2,
        startY: 1,
        color: kGhostColors[0],
        chaser: true,
      )
        ..x = 1.6
        ..y = 1.0
        ..direction = 'left';

      final saved = SavedGameState(
        level: 2,
        pacmanX: 1.0,
        pacmanY: 1.0,
        direction: 'right',
        nextDirection: 'right',
        facingAngle: 0,
        mouthOpenness: 0.15,
        mouthPhase: 0,
        score: 650,
        lives: 1,
        frightenedMsRemaining: 0,
        frightenedMaxMs: 6000,
        superPowerActive: false,
        rainbowMs: 0,
        invulnerableMsRemaining: 0,
        countdownMsRemaining: 0,
        ghostComboCount: 0,
        quizStreak: 0,
        paused: false,
        readyPauseMsRemaining: 0,
        dying: false,
        dyingMs: 0,
        fruitX: null,
        fruitY: null,
        fruitActiveMsRemaining: 0,
        fruitSpawnCountdownMs: 5000,
        fruitOnEmptyCell: false,
        pacmanTeleportCooldownMs: 0,
        mapSnapshot: mapSnapshot,
        ghosts: [GhostSnapshot.fromGhost(lethalGhost)],
        ghostProjectiles: const [],
      );

      await SavedGameStorage.save(saved);
      await tester.pumpWidget(const PacmanApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('CONTINUAR'), findsOneWidget);
      await tester.tap(find.text('CONTINUAR'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Esperamos cuenta regresiva + colisión + animación de muerte (1.1s).
      for (int i = 0; i < 95; i++) {
        await tester.pump(const Duration(milliseconds: 45));
      }

      expect(find.text('¡Game Over!'), findsOneWidget);
      expect(SavedGameStorage.hasSavedGame, isFalse);

      await tester.tap(find.text('Menú'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('JUGAR'), findsOneWidget);
      expect(find.text('CONTINUAR'), findsNothing);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'al pasar al siguiente nivel vuelven a aparecer frutas normalmente',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      GameMap.loadLevel(1);
      // Dejamos solo un punto amarillo justo delante de Pac-Man en (2, 1).
      for (int y = 0; y < kMapHeight; y++) {
        for (int x = 0; x < kMapWidth; x++) {
          if (GameMap.layout[y][x] == 2) {
            GameMap.layout[y][x] = 0;
          }
        }
      }
      GameMap.layout[1][2] = 2;
      final mapSnapshot = GameMap.captureSnapshot();

      final eatenGhosts = [
        GhostSnapshot.fromGhost(
          Ghost(startX: 6, startY: 3, color: kGhostColors[0], chaser: true)
            ..eatenThisLevel = true,
        ),
        GhostSnapshot.fromGhost(
          Ghost(startX: 8, startY: 3, color: kGhostColors[1])
            ..eatenThisLevel = true,
        ),
        GhostSnapshot.fromGhost(
          Ghost(startX: 7, startY: 7, color: kGhostColors[2])
            ..eatenThisLevel = true,
        ),
      ];

      final saved = SavedGameState(
        level: 1,
        pacmanX: 1.0,
        pacmanY: 1.0,
        direction: 'right',
        nextDirection: 'right',
        facingAngle: 0,
        mouthOpenness: 0.15,
        mouthPhase: 0,
        score: 700,
        lives: 3,
        frightenedMsRemaining: 0,
        frightenedMaxMs: 6000,
        superPowerActive: false,
        rainbowMs: 0,
        invulnerableMsRemaining: 0,
        countdownMsRemaining: 0,
        ghostComboCount: 0,
        quizStreak: 0,
        paused: false,
        readyPauseMsRemaining: 0,
        dying: false,
        dyingMs: 0,
        fruitX: null,
        fruitY: null,
        fruitActiveMsRemaining: 0,
        fruitSpawnCountdownMs: 500,
        fruitOnEmptyCell: false,
        pacmanTeleportCooldownMs: 0,
        mapSnapshot: mapSnapshot,
        ghosts: eatenGhosts,
        ghostProjectiles: const [],
      );

      await tester.pumpWidget(MaterialApp(home: GameScreen(savedState: saved)));
      await tester.pump();

      // Pac-Man come el último punto amarillo y completa el nivel 1.
      for (int i = 0; i < 65; i++) {
        await tester.pump(const Duration(milliseconds: 45));
      }
      expect(find.text('¡Nivel 1 completado!'), findsOneWidget);

      await tester.tap(find.text('Siguiente nivel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Si apareció el reto bonus aleatorio entre niveles, lo respondemos.
      if (find.text('A').evaluate().isNotEmpty) {
        await tester.tap(find.text('A'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final continueBtn = find.byWidgetPredicate(
          (w) => w is ElevatedButton,
        );
        await tester.ensureVisible(continueBtn.last);
        await tester.tap(continueBtn.last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      expect(find.text('NIVEL 2'), findsWidgets);
      expect(find.text('0/3'), findsOneWidget);

      // Avanzamos cuenta regresiva (1.65s) + kFruitFirstDelayMs (3s) + margen
      // verificando en cada frame que aparezca la fruta del nivel 2.
      bool sawFruitInLevel2 = false;
      for (int i = 0; i < 160; i++) {
        await tester.pump(const Duration(milliseconds: 45));
        if (GameMap.layout.expand((row) => row).contains(3) ||
            find.text('RETO DE FRUTA • PODER').evaluate().isNotEmpty) {
          sawFruitInLevel2 = true;
          break;
        }
      }

      expect(sawFruitInLevel2, isTrue);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'la bienvenida de Pac-Man aparece antes del tutorial y permite omitir directamente a JUGAR',
    (tester) async {
      AppSettings.resetForTest(showTutorial: true);
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const PacmanApp());
      await tester.pump();

      expect(find.text('PAC-VIDA'), findsOneWidget);
      expect(find.text('¡Bienvenido a PAC-VIDA!'), findsOneWidget);
      expect(find.text('Ver tutorial animado'), findsOneWidget);
      expect(find.text('Omitir e ir al menú'), findsOneWidget);
      expect(find.text('JUGAR'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Omitir e ir al menú'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      expect(find.text('PAC-VIDA'), findsOneWidget);
      expect(find.text('JUGAR'), findsOneWidget);
      // Al volver a abrir desde cero sigue disponible la bienvenida por defecto.
      expect(AppSettings.showTutorialOnStart, isTrue);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'desde la bienvenida pasa al tutorial animado de 8 pasos (incluyendo retos, personalización, Turnos y Relámpago), personaliza ajustes y entra al menú',
    (tester) async {
      AppSettings.resetForTest(showTutorial: true);
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const PacmanApp());
      await tester.pump();

      // Pantalla de bienvenida de Pac-Man antes de entrar al tutorial
      expect(find.text('¡Bienvenido a PAC-VIDA!'), findsOneWidget);
      await tester.tap(find.text('Ver tutorial animado'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Paso 1: Cómo se juega (5 mapas + Regalo Navideño + IA fantasmas)
      expect(find.text('Paso 1 de 8'), findsOneWidget);
      expect(find.text('¡Bienvenido a Pac-Vida!'), findsOneWidget);
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Paso 2: Controles y botones
      expect(find.text('Controles y botones del juego'), findsOneWidget);
      expect(find.text('Pausar y Menú (con Continuar)'), findsOneWidget);
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Paso 3: Frutas = Retos de Vida
      expect(find.text('Frutas = Retos de Vida'), findsOneWidget);
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Paso 4: Botón especial de rachas
      expect(find.text('Botón especial: SÚPER PODER x2'), findsOneWidget);
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Paso 5: Logros y Mis Habilidades
      expect(find.text('Logros y Mis Habilidades'), findsOneWidget);
      expect(find.text('Bronce'), findsOneWidget);
      expect(find.text('Plata'), findsOneWidget);
      expect(find.text('Oro'), findsOneWidget);
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Paso 6: Retos, Misiones y Personalizar a Pac-Man
      expect(find.text('Paso 6 de 8'), findsOneWidget);
      expect(find.text('Retos, Misiones y Personalizar'), findsOneWidget);
      expect(find.text('Misiones rápidas en cada partida'), findsOneWidget);
      expect(find.text('Personaliza a Pac-Man por mérito'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Paso 7: Modos especiales — Reto por Turnos y Reto Relámpago ⚡
      expect(find.text('Paso 7 de 8'), findsOneWidget);
      expect(find.text('Modos: Turnos y Relámpago ⚡'), findsOneWidget);
      expect(find.text('Reto por Turnos (2 a 4 jugadores)'), findsOneWidget);
      expect(
        find.text('Reto Relámpago ⚡ (5 casos contra reloj)'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Paso 8: Personalizar nombre, controles y accesibilidad
      expect(find.text('Paso 8 de 8'), findsOneWidget);
      expect(find.text('Personaliza tu experiencia'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Laura');
      await tester.pump();
      expect(
        find.text('¡Hola, Laura! Todo listo para jugar'),
        findsOneWidget,
      );

      await tester.tap(find.text('Deslizar'));
      await tester.pump();
      await tester.tap(find.text('Relajado'));
      await tester.pump();

      // Activamos Texto grande y Alto contraste en vivo desde el tutorial
      await tester.tap(find.byType(Switch).at(0));
      await tester.pump();
      await tester.tap(find.byType(Switch).at(1));
      await tester.pump();

      await tester.tap(find.text('¡Listo, ir al menú!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.text('¡Hola, Laura!'), findsOneWidget);
      expect(find.text('JUGAR'), findsOneWidget);
      expect(AppSettings.playerName, 'Laura');
      expect(AppSettings.controlMode, ControlMode.swipe);
      expect(AppSettings.difficulty, GameDifficulty.relaxed);
      expect(AppSettings.largeText, isTrue);
      expect(AppSettings.highContrast, isTrue);
      expect(AppSettings.showTutorialOnStart, isTrue);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'todas las configuraciones de accesibilidad y ajustes en pausa funcionan en toda la app sin desbordes',
    (tester) async {
      await AppSettings.save(
        newPlayerName: 'Sofía',
        newLargeText: true,
        newHighContrast: true,
        newHapticsEnabled: true,
        newDifficulty: GameDifficulty.relaxed,
        newControlMode: ControlMode.pad,
        newShowTutorialOnStart: false,
      );
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const PacmanApp());
      await tester.pump();

      // Texto grande aplicado globalmente por MaterialApp
      final menuContext = tester.element(find.text('PAC-VIDA'));
      expect(
        MediaQuery.textScalerOf(menuContext).scale(1.0),
        closeTo(AppSettings.textScale, 0.01),
      );
      expect(find.text('¡Hola, Sofía!'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Mis Habilidades personalizado y sin desbordes con texto grande + alto contraste
      await tester.ensureVisible(find.textContaining('Mis Habilidades'));
      await tester.tap(find.textContaining('Mis Habilidades'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Habilidades de Sofía'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 150));

      // Entramos al juego, abrimos Pausa -> Ajustes y cambiamos ritmo en caliente
      await tester.ensureVisible(find.text('JUGAR'));
      await tester.tap(find.text('JUGAR'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      final gameContext = tester.element(find.byType(GameScreen));
      expect(
        MediaQuery.textScalerOf(gameContext).scale(1.0),
        closeTo(AppSettings.textScale, 0.01),
      );

      await tester.tap(find.text('Pausar'));
      await tester.pump();
      expect(find.text('PAUSA'), findsOneWidget);
      expect(find.text('Ajustes'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ajustes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Ajustes y Accesibilidad'), findsOneWidget);
      // La dificultad debe estar bloqueada una vez iniciada la partida.
      expect(find.text('Bloqueado en partida'), findsOneWidget);

      await tester.tap(find.text('Desafío'));
      await tester.pump();
      // Pero otros ajustes como Alto contraste sí pueden cambiarse.
      await tester.ensureVisible(find.text('Alto contraste'));
      await tester.tap(find.byType(Switch).at(1));
      await tester.pump();
      await tester.tap(find.text('Guardar ajustes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(AppSettings.difficulty, GameDifficulty.relaxed);
      expect(AppSettings.highContrast, isFalse);
      expect(tester.takeException(), isNull);

      // Si vuelve al Menú con partida en pausa (CONTINUAR), la dificultad sigue
      // bloqueada en Ajustes del menú para evitar trampa.
      await tester.tap(find.text('Menú'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.text('CONTINUAR'), findsOneWidget);

      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Bloqueado en partida'), findsOneWidget);
      await tester.tap(find.text('Desafío'));
      await tester.pump();
      await tester.tap(find.text('Guardar ajustes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(AppSettings.difficulty, GameDifficulty.relaxed);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'pantallas compactas vertical y horizontal con texto grande y alto contraste no tienen desbordes',
    (tester) async {
      await AppSettings.save(
        newLargeText: true,
        newHighContrast: true,
        newControlMode: ControlMode.swipe,
        newShowTutorialOnStart: true,
      );

      // 1. Bienvenida y tutorial completo (incluyendo paso 6) en móvil compacto (360x640) con texto grande + alto contraste
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(const PacmanApp());
      await tester.pump();
      expect(find.text('¡Bienvenido a PAC-VIDA!'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ver tutorial animado'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      for (int step = 0; step < 5; step++) {
        await tester.tap(find.text('Siguiente'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }
      expect(find.text('Retos, Misiones y Personalizar'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Siguiente'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Modos: Turnos y Relámpago ⚡'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Omitir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.text('JUGAR'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Modo horizontal en pantalla compacta (640x320) con Súper Poder y pausa
      tester.view.physicalSize = const Size(640, 320);
      await tester.pumpWidget(
        const MaterialApp(home: GameScreen(initialQuizStreak: 10)),
      );
      await tester.pump();
      expect(find.text('Empezar'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Empezar'));
      await tester.pump();
      expect(find.text('PODER x2'), findsOneWidget);
      expect(find.textContaining('Cazador Doble'), findsOneWidget);
      // Deslizar dispara feedback visual direccional sin errores.
      await tester.drag(find.byType(GameScreen), const Offset(80, 0));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Pausar'));
      await tester.pump();
      expect(find.text('PAUSA'), findsOneWidget);
      expect(find.text('Personalizar'), findsOneWidget);
      expect(find.text('Misiones'), findsOneWidget);
      expect(find.text('Ajustes'), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'el taller Personalizar bloquea premios sin retos y permite equiparlos al responder bien',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const PacmanApp());
      await tester.pump();

      expect(find.text('🎄 Edición Navidad'), findsOneWidget);
      expect(find.text('Personalizar (0/18)'), findsOneWidget);

      await tester.ensureVisible(find.text('Personalizar (0/18)'));
      await tester.tap(find.text('Personalizar (0/18)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Personalizar Pac-Man'), findsOneWidget);
      expect(find.text('Premios: 0/18'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // En Sombreros, Gorro Navidad está bloqueado hasta acertar 1 reto.
      await tester.tap(find.text('Sombreros'));
      await tester.pump();
      await tester.tap(find.text('Gorro Navidad'));
      await tester.pump();

      expect(PacmanCustomization.selectedHat, PacmanHat.none);
      expect(find.textContaining('Premio bloqueado'), findsOneWidget);

      // Tras acertar 1 reto de Habilidades para la Vida se desbloquea y se puede equipar.
      await SkillsProgressStorage.recordAnswer(LifeSkill.empatia, correct: true);
      await tester.tap(find.text('Colores'));
      await tester.pump();
      await tester.tap(find.text('Sombreros'));
      await tester.pump();
      await tester.tap(find.text('Gorro Navidad'));
      await tester.pump();

      expect(PacmanCustomization.selectedHat, PacmanHat.santaHat);

      // Verificamos también las pestañas Máscaras y Mapa sin desbordes.
      await tester.tap(find.text('Máscaras'));
      await tester.pump();
      await tester.tap(find.text('Mapa'));
      await tester.pump();
      expect(find.text('Navidad 🎄'), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'el diploma de Habilidades para la Vida abre desde Mis Habilidades sin desbordes',
    (tester) async {
      await AppSettings.save(
        newPlayerName: 'Camila',
        newLargeText: true,
        newShowTutorialOnStart: false,
      );
      await SkillsProgressStorage.recordAnswer(LifeSkill.empatia, correct: true);
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const PacmanApp());
      await tester.pump();

      await tester.ensureVisible(find.textContaining('Mis Habilidades'));
      await tester.tap(find.textContaining('Mis Habilidades'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.byTooltip('Ver Diploma'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('DIPLOMA PAC-VIDA • NAVIDAD'), findsOneWidget);
      expect(find.text('Camila'), findsOneWidget);
      expect(find.text('Guardar Diploma'), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'el modo multijugador Reto por Turnos completa 2 turnos y muestra el podio final',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const PacmanApp());
      await tester.pump();

      await tester.ensureVisible(find.textContaining('Reto por Turnos'));
      await tester.tap(find.textContaining('Reto por Turnos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('¿Cuántos jugadores participan?'), findsOneWidget);
      await tester.tap(find.text('Iniciar Reto'));
      await tester.pump();

      // Turno 1: Jugador 1
      expect(find.text('¡Le toca a Jugador 1!'), findsOneWidget);
      await tester.tap(find.text('¡Empezar turno!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.text('N1 • Jugador 1'), findsOneWidget);
      // En modo por turnos no se permite Reiniciar para evitar trampa.
      expect(find.text('Reiniciar'), findsNothing);

      await tester.tap(find.text('Pausar'));
      await tester.pump();
      await tester.tap(find.text('Terminar turno'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Turno 2: Jugador 2
      expect(find.text('¡Le toca a Jugador 2!'), findsOneWidget);
      await tester.tap(find.text('¡Empezar turno!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('N1 • Jugador 2'), findsOneWidget);
      await tester.tap(find.text('Pausar'));
      await tester.pump();
      await tester.tap(find.text('Terminar turno'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Podio final sin desbordes
      expect(find.text('¡PODIO FINAL!'), findsOneWidget);
      expect(find.text('Jugar otra ronda'), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'el panel interactivo de Misiones y Personalizar se abren desde la partida sin perder avance ni desbordes',
    (tester) async {
      await AppSettings.save(newLargeText: true, newShowTutorialOnStart: false);
      await SkillsProgressStorage.recordAnswer(LifeSkill.empatia, correct: true);
      PacmanCustomization.collectNewlyUnlockedRewards();
      expect(PacmanCustomization.hasUnseenReward, isTrue);

      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const MaterialApp(home: GameScreen()));
      await tester.pump();

      // Al tocar el chip de misión activa se pausa y abre el panel de las 6 misiones.
      await tester.tap(find.textContaining('Cazador Doble'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Misiones y Premios'), findsOneWidget);
      expect(find.text('Viajero Polar'), findsOneWidget);
      expect(find.text('Estrenar premio 🎁'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Desde el panel de misiones entramos directo a Personalizar y equipamos Gorro Navidad.
      await tester.tap(find.text('Estrenar premio 🎁'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Personalizar Pac-Man'), findsOneWidget);
      expect(PacmanCustomization.hasUnseenReward, isFalse);
      await tester.tap(find.text('Sombreros'));
      await tester.pump();
      await tester.tap(find.text('Gorro Navidad'));
      await tester.pump();
      expect(PacmanCustomization.selectedHat, PacmanHat.santaHat);

      // Regresamos directo a la misma partida en pausa sin haber perdido nada.
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.text('PAUSA'), findsOneWidget);
      // Desde PAUSA también se puede cambiar a la siguiente canción navideña.
      expect(find.text('Cascabeles'), findsOneWidget);
      await tester.tap(find.text('Siguiente ⏭️'));
      await tester.pump();
      expect(find.text('¡Feliz Navidad!'), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'completar el Nivel 5 muestra celebración de 5 mapas dominados y botón directo al Diploma',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      bool diplomaOpened = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showLevelCompleteDialog(
                  context,
                  5,
                  2400,
                  () {},
                  quizStreak: 4,
                  onDiploma: () => diplomaOpened = true,
                ),
                child: const Text('Abrir nivel 5'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir nivel 5'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('🏆 ¡5 Mapas Dominados!'), findsOneWidget);
      expect(find.text('Ver mi Diploma 🏆'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ver mi Diploma 🏆'));
      await tester.pump();
      expect(diplomaOpened, isTrue);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'la esquina del menú muestra la foto del autor y abre Acerca del Desarrollador sin desbordes',
    (tester) async {
      await AppSettings.save(
        newLargeText: true,
        newHighContrast: true,
        newShowTutorialOnStart: false,
      );
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const PacmanApp());
      await tester.pump();

      expect(find.byTooltip('Acerca del desarrollador'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Acerca del desarrollador'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('AUTOR Y DESARROLLADOR'), findsOneWidget);
      expect(find.text('Sebastián Lasso'), findsOneWidget);
      expect(find.text('sebastianlassosevilla19@gmail.com'), findsOneWidget);
      expect(find.text('github.com/SebastianLasso'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Cerrar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('AUTOR Y DESARROLLADOR'), findsNothing);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'Reto Relámpago completa 5 preguntas contra reloj, registra Top 5 y Game Over muestra Tu fortaleza hoy sin desbordes',
    (tester) async {
      await AppSettings.save(
        newPlayerName: 'Valeria',
        newLargeText: true,
        newShowTutorialOnStart: false,
      );
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const PacmanApp());
      await tester.pump();

      await tester.ensureVisible(find.text('Reto Relámpago ⚡'));
      await tester.tap(find.text('Reto Relámpago ⚡'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Reto 1/5'), findsOneWidget);
      expect(tester.takeException(), isNull);

      for (int i = 0; i < 5; i++) {
        await tester.ensureVisible(find.text('A'));
        await tester.tap(find.text('A'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        final nextLabel = i < 4 ? 'Siguiente reto' : 'Ver resultados ⚡';
        await tester.ensureVisible(find.text(nextLabel));
        await tester.tap(find.text(nextLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
      }

      expect(find.text('Reto Relámpago completado'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Menú'));
      await tester.tap(find.text('Menú'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Abrimos la tabla Top 5 desde la esquina superior derecha del menú
      await tester.tap(find.byTooltip('Top 5 puntajes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Top 5 de la Sesión'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cerrar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Validamos Game Over con "Tu fortaleza hoy" + puesto Top 5 sin desbordes
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showLoseDialog(
                  context,
                  920,
                  () {},
                  highScore: 920,
                  isNewRecord: true,
                  topSkill: LifeSkill.empatia,
                  leaderboardRank: 1,
                  onMenu: () {},
                  onDiploma: () {},
                  onLeaderboard: () {},
                ),
                child: const Text('Abrir Game Over'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir Game Over'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('🌟 Tu fortaleza hoy: Empatía'), findsOneWidget);
      expect(find.text('🏅 Puesto #1 en el Top 5 de la sesión'), findsOneWidget);
      expect(find.text('Top 5'), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
