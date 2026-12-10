import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:Pacman_peage/app_settings.dart';
import 'package:Pacman_peage/constants.dart';
import 'package:Pacman_peage/game_map.dart';
import 'package:Pacman_peage/ghost.dart';
import 'package:Pacman_peage/high_score_storage.dart';
import 'package:Pacman_peage/levels.dart';
import 'package:Pacman_peage/life_skills_bank.dart';
import 'package:Pacman_peage/main.dart';
import 'package:Pacman_peage/missions_manager.dart';
import 'package:Pacman_peage/pacman_customization.dart';
import 'package:Pacman_peage/saved_game_storage.dart';
import 'package:Pacman_peage/session_leaderboard.dart';
import 'package:Pacman_peage/skills_progress_storage.dart';
import 'package:Pacman_peage/sound_manager.dart';

void main() {
  test('debe contar los puntos restantes del mapa', () {
    GameMap.resetMap();
    final pellets = GameMap.countRemainingPellets();
    expect(pellets, greaterThan(0));
  });

  test('añade puertas intermitentes desde el nivel 3', () {
    final firstLevel = Levels.layoutForLevel(1);
    final thirdLevel = Levels.layoutForLevel(3);

    expect(firstLevel.expand((row) => row), isNot(contains(5)));
    expect(thirdLevel.expand((row) => row), contains(5));
  });

  test('la dificultad sube gradualmente sin velocidades extremas', () {
    expect(
      Levels.ghostSpeedForLevel(1),
      lessThan(Levels.ghostSpeedForLevel(5)),
    );
    expect(Levels.ghostSpeedForLevel(30), lessThan(3.0));
    expect(Levels.ghostCountForLevel(4), 4);
  });

  test('los fantasmas nunca aparecen dentro de una pared en ningún nivel', () {
    for (int level = 1; level <= 6; level++) {
      GameMap.loadLevel(level);
      for (final spawn in Levels.ghostStartsForLevel(level)) {
        expect(
          GameMap.isWall(spawn[0].round(), spawn[1].round()),
          isFalse,
          reason: 'Spawn $spawn cayó en pared en nivel $level',
        );
      }
    }
  });

  test('las paredes trampa avisan antes de cerrarse', () {
    GameMap.loadLevel(3);
    expect(GameMap.trapWallsOpen, isTrue);
    expect(GameMap.trapWallsWarning, isFalse);

    // Avanzamos justo al inicio de la ventana de advertencia.
    GameMap.updateTrapTimer(kTrapOpenMs - kTrapWarnMs + 100);
    expect(GameMap.trapWallsOpen, isTrue);
    expect(GameMap.trapWallsWarning, isTrue);

    // Avanzamos hasta que se cierren.
    GameMap.updateTrapTimer(kTrapWarnMs);
    expect(GameMap.trapWallsOpen, isFalse);
    expect(GameMap.trapWallsWarning, isFalse);
  });

  test('el banco cubre las 10 Habilidades para la Vida con 5 casos A/B/C cada una', () {
    expect(LifeSkillsBank.allQuestions.length, 50);
    for (final skill in LifeSkill.values) {
      final count =
          LifeSkillsBank.allQuestions.where((q) => q.skill == skill).length;
      expect(count, 5, reason: '${skill.label} debe tener 5 casos');
    }

    for (final q in LifeSkillsBank.allQuestions) {
      expect(q.options.length, 3);
      expect(q.correctIndex, inInclusiveRange(0, 2));
      expect(q.feedback.trim(), isNotEmpty);

      final shuffled = q.shuffledOptions(Random(42));
      expect(shuffled.options[shuffled.correctIndex], q.options[q.correctIndex]);
    }
  });

  test('el Nivel 3 tiene portales emparejados y una cantidad justa de puntos', () {
    GameMap.loadLevel(3);
    final pellets = GameMap.countRemainingPellets();
    expect(pellets, inInclusiveRange(55, 72));

    // Portales laterales en [1, 4] y [13, 4] se conectan entre sí.
    expect(GameMap.otherTeleporterFor(1, 4), [13, 4]);
    expect(GameMap.otherTeleporterFor(13, 4), [1, 4]);
  });

  test('registra logros por nivel y reinicia el progreso de Habilidades para la Vida', () async {
    await SkillsProgressStorage.resetAll();
    expect(SkillsProgressStorage.totalAttempts, 0);

    final wrong = await SkillsProgressStorage.recordAnswer(
      LifeSkill.empatia,
      correct: false,
    );
    expect(wrong, isNull);

    final bronze = await SkillsProgressStorage.recordAnswer(
      LifeSkill.empatia,
      correct: true,
    );
    expect(bronze, isNotNull);
    expect(bronze!.badge, contains('BRONCE'));
    expect(bronze.meaning, LifeSkill.empatia.meaning);

    final silver = await SkillsProgressStorage.recordAnswer(
      LifeSkill.empatia,
      correct: true,
    );
    expect(silver!.badge, contains('PLATA'));

    final gold = await SkillsProgressStorage.recordAnswer(
      LifeSkill.empatia,
      correct: true,
    );
    expect(gold!.badge, contains('ORO'));
    expect(SkillsProgressStorage.masteredSkillsCount, 1);

    await SkillsProgressStorage.resetAll();
    expect(SkillsProgressStorage.totalAttempts, 0);
  });

  test('nextQuestionForSkill entrega casos de la habilidad solicitada', () {
    final rng = Random(7);
    for (final skill in LifeSkill.values) {
      final q = LifeSkillsBank.nextQuestionForSkill(skill, rng);
      expect(q.skill, skill);
      expect(q.options.length, 3);
    }
  });

  test('AppSettings guarda y aplica preferencias de accesibilidad y ritmo', () async {
    AppSettings.resetForTest();
    expect(AppSettings.difficulty, GameDifficulty.classic);
    expect(AppSettings.textScale, 1.0);

    await AppSettings.save(
      newDifficulty: GameDifficulty.relaxed,
      newControlMode: ControlMode.swipe,
      newLargeText: true,
      newHighContrast: true,
      newHapticsEnabled: false,
      newPlayerName: '  Sebastián  ',
      newShowTutorialOnStart: true,
    );
    expect(AppSettings.difficulty, GameDifficulty.relaxed);
    expect(AppSettings.controlMode, ControlMode.swipe);
    expect(AppSettings.textScale, greaterThan(1.1));
    expect(AppSettings.highContrast, isTrue);
    expect(AppSettings.hapticsEnabled, isFalse);
    expect(AppSettings.playerName, 'Sebastián');
    expect(AppSettings.showTutorialOnStart, isTrue);

    int notifications = 0;
    void listener() => notifications++;
    AppSettings.notifier.addListener(listener);
    await AppSettings.completeOnboarding();
    AppSettings.notifier.removeListener(listener);
    expect(AppSettings.showTutorialOnStart, isFalse);
    expect(notifications, greaterThanOrEqualTo(1));
    AppSettings.resetForTest();
  });

  test('la velocidad de fantasmas siempre es proporcional y menor a la de Pac-Man', () {
    for (final diff in GameDifficulty.values) {
      for (int level = 1; level <= 20; level++) {
        final pac = Levels.pacmanSpeedForLevel(level, difficulty: diff);
        final ghost = Levels.ghostSpeedForLevel(level, difficulty: diff);
        final fright = Levels.frightenedSpeedForLevel(level, difficulty: diff);
        final ratio = ghost / pac;

        expect(ratio, inInclusiveRange(0.60, 0.90));
        expect(ghost, lessThan(pac));
        expect(fright, lessThan(ghost));
      }

      // Escala suave con el nivel en cada dificultad.
      expect(
        Levels.pacmanSpeedForLevel(1, difficulty: diff),
        lessThan(Levels.pacmanSpeedForLevel(8, difficulty: diff)),
      );
      expect(
        Levels.ghostSpeedForLevel(1, difficulty: diff),
        lessThan(Levels.ghostSpeedForLevel(8, difficulty: diff)),
      );
    }
  });

  test('los cubos trampa aparecen y se reubican al azar sin perder puntos', () {
    GameMap.loadLevel(3, Random(11));
    final initialPellets = GameMap.countRemainingPellets();

    List<String> trapPositions() {
      final pos = <String>[];
      for (int y = 0; y < kMapHeight; y++) {
        for (int x = 0; x < kMapWidth; x++) {
          if (GameMap.layout[y][x] == 5) pos.add('$x,$y');
        }
      }
      return pos;
    }

    final firstPositions = trapPositions();
    expect(firstPositions.length, Levels.trapCountForLevel(3));

    // Completamos un ciclo abierto + cerrado para disparar la reubicación aleatoria.
    GameMap.updateTrapTimer(kTrapOpenMs + 100, pacmanX: 1, pacmanY: 1, random: Random(99));
    expect(GameMap.trapWallsOpen, isFalse);
    GameMap.updateTrapTimer(kTrapClosedMs, pacmanX: 1, pacmanY: 1, random: Random(99));
    expect(GameMap.trapWallsOpen, isTrue);

    final secondPositions = trapPositions();
    expect(secondPositions.length, Levels.trapCountForLevel(3));
    expect(secondPositions, isNot(equals(firstPositions)));
    // Ningún punto del mapa se pierde al mover los cubos.
    expect(GameMap.countRemainingPellets(), initialPellets);
  });

  test('el bonus al pasar de nivel depende de la suerte de forma aleatoria', () {
    final rng = Random(123);
    int offers = 0;
    for (int i = 0; i < 40; i++) {
      if (Levels.shouldOfferLevelBonus(rng)) offers++;
    }
    expect(offers, greaterThan(5));
    expect(offers, lessThan(35));
  });

  test('SavedGameStorage guarda, serializa y restaura una partida completa', () async {
    SharedPreferences.setMockInitialValues({});
    SavedGameStorage.resetForTest();

    GameMap.loadLevel(3, Random(5));
    GameMap.layout[1][1] = 0;
    GameMap.layout[1][2] = 0;
    final mapBefore = GameMap.captureSnapshot();
    final pelletsBefore = GameMap.countRemainingPellets();

    final ghostA = Ghost(startX: 5, startY: 3, color: Colors.red, chaser: true)
      ..eatenThisLevel = true;
    final ghostB = Ghost(startX: 9, startY: 3, color: Colors.cyanAccent)
      ..x = 10.5
      ..y = 3.0
      ..mode = GhostMode.frightened;

    final state = SavedGameState(
      level: 3,
      difficulty: GameDifficulty.challenge,
      pacmanX: 2.5,
      pacmanY: 1.0,
      direction: 'right',
      nextDirection: 'down',
      facingAngle: 0,
      mouthOpenness: 0.4,
      mouthPhase: 1.2,
      score: 480,
      lives: 2,
      frightenedMsRemaining: 3200,
      frightenedMaxMs: 5300,
      superPowerActive: false,
      rainbowMs: 0,
      invulnerableMsRemaining: 0,
      countdownMsRemaining: 0,
      ghostComboCount: 1,
      quizStreak: 4,
      paused: false,
      readyPauseMsRemaining: 0,
      dying: false,
      dyingMs: 0,
      fruitX: null,
      fruitY: null,
      fruitActiveMsRemaining: 0,
      fruitSpawnCountdownMs: 4200,
      fruitOnEmptyCell: false,
      pacmanTeleportCooldownMs: 0,
      mapSnapshot: mapBefore,
      ghosts: [
        GhostSnapshot.fromGhost(ghostA),
        GhostSnapshot.fromGhost(ghostB),
      ],
      ghostProjectiles: const [],
    );

    await SavedGameStorage.save(state);
    expect(SavedGameStorage.hasSavedGame, isTrue);

    // Validamos que SavedGameState serializa y reconstruye correctamente.
    final loaded = SavedGameState.fromJson(state.toJson());
    expect(loaded, isNotNull);
    expect(loaded!.level, 3);
    expect(loaded.difficulty, GameDifficulty.challenge);
    expect(loaded.score, 480);
    expect(loaded.lives, 2);
    expect(loaded.pacmanX, 2.5);
    expect(loaded.quizStreak, 4);
    expect(loaded.ghosts.length, 2);
    expect(loaded.ghosts[0].eatenThisLevel, isTrue);
    expect(loaded.ghosts[1].eatenThisLevel, isFalse);
    expect(loaded.ghosts[1].mode, GhostMode.frightened);

    GameMap.loadLevel(1);
    GameMap.restoreSnapshot(loaded.mapSnapshot);
    expect(GameMap.countRemainingPellets(), pelletsBefore);
    expect(GameMap.layout[1][1], 0);
    expect(GameMap.layout[1][2], 0);

    await SavedGameStorage.clear();
    expect(SavedGameStorage.hasSavedGame, isFalse);

    // También limpia partidas heredadas si existían en SharedPreferences.
    SharedPreferences.setMockInitialValues({'pacman_saved_game_v1': '{}'});
    await SavedGameStorage.clearLegacyPersisted();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('pacman_saved_game_v1'), isFalse);
  });

  test('resetSessionStateOnLaunch restablece configuraciones y progreso al iniciar desde cero', () async {
    SharedPreferences.setMockInitialValues({});

    // Simulamos una sesión anterior con ajustes modificados, récord, logros y partida en pausa.
    await AppSettings.save(
      newDifficulty: GameDifficulty.challenge,
      newControlMode: ControlMode.swipe,
      newLargeText: true,
      newHighContrast: true,
      newHapticsEnabled: false,
      newMusicEnabled: false,
      newMusicMode: ChristmasMusicMode.festiveCarols,
      newPlayerName: 'Carlos',
      newShowTutorialOnStart: false,
    );
    await HighScoreStorage.saveIfHigher(1250);
    await SkillsProgressStorage.recordAnswer(LifeSkill.empatia, correct: true);
    PacmanCustomization.equipHat(PacmanHat.santaHat);
    PacmanCustomization.equipColor(PacmanColorSkin.christmasRed);
    PacmanCustomization.equipTheme(MazeTheme.classic);
    MissionsManager.onGhostCaught(comboInPower: 2);
    SessionLeaderboard.record(
      playerName: 'Carlos',
      score: 1250,
      levelReached: 3,
      correctQuizzes: 4,
    );
    GameMap.loadLevel(1);
    await SavedGameStorage.save(
      SavedGameState(
        level: 2,
        difficulty: GameDifficulty.challenge,
        pacmanX: 3,
        pacmanY: 1,
        direction: 'right',
        nextDirection: 'right',
        facingAngle: 0,
        mouthOpenness: 0.2,
        mouthPhase: 0.5,
        score: 300,
        lives: 2,
        frightenedMsRemaining: 0,
        frightenedMaxMs: 6000,
        superPowerActive: false,
        rainbowMs: 0,
        invulnerableMsRemaining: 0,
        countdownMsRemaining: 0,
        ghostComboCount: 0,
        quizStreak: 1,
        paused: false,
        readyPauseMsRemaining: 0,
        dying: false,
        dyingMs: 0,
        fruitX: null,
        fruitY: null,
        fruitActiveMsRemaining: 0,
        fruitSpawnCountdownMs: 3000,
        fruitOnEmptyCell: false,
        pacmanTeleportCooldownMs: 0,
        mapSnapshot: GameMap.captureSnapshot(),
        ghosts: [
          GhostSnapshot.fromGhost(
            Ghost(startX: 6, startY: 3, color: Colors.red),
          ),
        ],
        ghostProjectiles: const [],
      ),
    );

    // Al abrir el enlace desde cero se restablece TODO a sus valores normales.
    await resetSessionStateOnLaunch();

    expect(AppSettings.difficulty, GameDifficulty.classic);
    expect(AppSettings.controlMode, ControlMode.pad);
    expect(AppSettings.largeText, isFalse);
    expect(AppSettings.highContrast, isFalse);
    expect(AppSettings.hapticsEnabled, isTrue);
    expect(AppSettings.musicEnabled, isTrue);
    expect(AppSettings.musicMode, ChristmasMusicMode.mix);
    expect(AppSettings.playerName, isEmpty);
    expect(AppSettings.showTutorialOnStart, isTrue);
    expect(HighScoreStorage.cachedHighScore, 0);
    expect(SkillsProgressStorage.totalAttempts, 0);
    expect(SkillsProgressStorage.totalCorrect, 0);
    expect(SavedGameStorage.hasSavedGame, isFalse);
    expect(PacmanCustomization.selectedTheme, MazeTheme.christmas);
    expect(PacmanCustomization.selectedColor, PacmanColorSkin.classic);
    expect(PacmanCustomization.selectedHat, PacmanHat.none);
    expect(PacmanCustomization.selectedMask, PacmanMask.none);
    expect(PacmanCustomization.unlockedItemsCount, 0);
    expect(PacmanCustomization.totalUnlockableItems, 18);
    expect(MissionsManager.completedCount, 0);
    expect(SessionStats.totalMissionsCompleted, 0);
    expect(SessionLeaderboard.entries, isEmpty);

    // Recargar desde SharedPreferences tampoco revive valores de la sesión anterior.
    await AppSettings.load();
    await HighScoreStorage.loadHighScore();
    await SkillsProgressStorage.load();
    expect(AppSettings.difficulty, GameDifficulty.classic);
    expect(AppSettings.playerName, isEmpty);
    expect(HighScoreStorage.cachedHighScore, 0);
    expect(SkillsProgressStorage.totalAttempts, 0);
  });

  test('hay 5 mapas jugables y los mapas 4 y 5 tienen portales dobles emparejados', () {
    expect(Levels.mapCount, 5);

    for (final level in [4, 5]) {
      GameMap.loadLevel(level, Random(7));
      final cyanCells = <List<int>>[];
      final orangeCells = <List<int>>[];
      for (int y = 0; y < kMapHeight; y++) {
        for (int x = 0; x < kMapWidth; x++) {
          if (GameMap.layout[y][x] == 6) cyanCells.add([x, y]);
          if (GameMap.layout[y][x] == 7) orangeCells.add([x, y]);
        }
      }
      expect(cyanCells.length, 2, reason: 'Nivel $level debe tener 2 portales cian');
      expect(orangeCells.length, 2, reason: 'Nivel $level debe tener 2 portales naranja');
      expect(
        GameMap.otherTeleporterFor(cyanCells[0][0], cyanCells[0][1]),
        cyanCells[1],
      );
      expect(
        GameMap.otherTeleporterFor(orangeCells[0][0], orangeCells[0][1]),
        orangeCells[1],
      );
      expect(GameMap.countRemainingPellets(), greaterThan(45));
    }
  });

  test('la personalización de Pac-Man solo se desbloquea al responder bien retos o cumplir misiones', () async {
    SharedPreferences.setMockInitialValues({});
    await SkillsProgressStorage.resetAll();
    PacmanCustomization.resetAll();
    MissionsManager.resetAll();
    SessionStats.resetAll();

    // Por defecto viene el tema Navidad y 0 premios desbloqueados (0/18).
    expect(PacmanCustomization.selectedTheme, MazeTheme.christmas);
    expect(PacmanCustomization.unlockedItemsCount, 0);
    expect(PacmanCustomization.totalUnlockableItems, 18);
    expect(MazeTheme.christmas.festiveSnow, isTrue);
    expect(MazeTheme.christmas.ghostSantaHats, isTrue);

    // Artículos bloqueados NO pueden equiparse inicialmente.
    expect(PacmanCustomization.equipColor(PacmanColorSkin.christmasRed), isFalse);
    expect(PacmanCustomization.equipHat(PacmanHat.santaHat), isFalse);
    expect(PacmanCustomization.equipMask(PacmanMask.heroMask), isFalse);
    expect(PacmanCustomization.equipTheme(MazeTheme.classic), isFalse);
    expect(PacmanCustomization.equipTheme(MazeTheme.galaxy), isFalse);
    expect(PacmanCustomization.selectedHat, PacmanHat.none);

    // Responder mal NO desbloquea premios.
    await SkillsProgressStorage.recordAnswer(LifeSkill.empatia, correct: false);
    expect(PacmanCustomization.collectNewlyUnlockedRewards(), isEmpty);
    expect(PacmanCustomization.unlockedItemsCount, 0);
    expect(PacmanCustomization.equipHat(PacmanHat.santaHat), isFalse);

    // Responder 1 reto bien desbloquea Rojo Navidad, Gorro Navidad y Arcade Azul (3/18).
    await SkillsProgressStorage.recordAnswer(LifeSkill.empatia, correct: true);
    final rewards1 = PacmanCustomization.collectNewlyUnlockedRewards();
    expect(
      rewards1.map((r) => r.name),
      containsAll(['Rojo Navidad', 'Gorro Navidad', 'Arcade Azul']),
    );
    expect(PacmanCustomization.unlockedItemsCount, 3);
    // No se repiten en una segunda llamada.
    expect(PacmanCustomization.collectNewlyUnlockedRewards(), isEmpty);

    expect(PacmanCustomization.equipHat(PacmanHat.santaHat), isTrue);
    expect(PacmanCustomization.equipColor(PacmanColorSkin.christmasRed), isTrue);
    expect(PacmanCustomization.selectedHat, PacmanHat.santaHat);
    expect(PacmanCustomization.selectedColor, PacmanColorSkin.christmasRed);

    // Artículos que requieren más retos siguen bloqueados.
    expect(PacmanCustomization.equipHat(PacmanHat.elfHat), isFalse);
    expect(PacmanCustomization.equipHat(PacmanHat.topHat), isFalse);

    // Completar 1 misión rápida desbloquea premios de misión (Galaxia, Sombrero Copa, Visor Ciber).
    final completed = MissionsManager.onGhostCaught(comboInPower: 2);
    expect(completed.length, 1);
    expect(completed.first.kind, MissionKind.doubleCatch);
    expect(MissionsManager.completedCount, 1);
    expect(PacmanCustomization.equipHat(PacmanHat.topHat), isTrue);
    expect(PacmanCustomization.equipMask(PacmanMask.cyberVisor), isTrue);
    expect(PacmanCustomization.equipColor(PacmanColorSkin.galaxyPurple), isTrue);

    // Completar otras misiones (portales y nivel) suma correctamente.
    expect(MissionsManager.onPortalUsed(), isEmpty);
    final portalDone = MissionsManager.onPortalUsed();
    expect(portalDone.map((m) => m.kind), contains(MissionKind.usePortals));
    final levelDone = MissionsManager.onLevelCleared(1);
    expect(levelDone.map((m) => m.kind), contains(MissionKind.clearLevel));
    expect(MissionsManager.completedCount, 3);
    expect(PacmanCustomization.equipTheme(MazeTheme.royalWinter), isTrue);
  });

  test('la música navideña sintetiza 3 villancicos largos con cascabeles y rota en modo Mix', () {
    final tracks = SoundManager.synthesizeAllChristmasTracksForTest();
    expect(tracks.length, 3);

    for (final wav in tracks) {
      // Encabezado RIFF / WAVE válido
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      // 16000 Hz * 2 bytes = 32000 bytes/s -> cada canción dura > 15 segundos
      expect(wav.length, greaterThan(15 * 32000));
    }
    // Las 3 pistas son distintas entre sí.
    expect(tracks[0].length == tracks[1].length && tracks[1].length == tracks[2].length, isFalse);

    SoundManager.instance.resetMusicState();
    expect(SoundManager.instance.musicMode, ChristmasMusicMode.mix);
    final first = SoundManager.instance.currentTrackTitle;
    SoundManager.instance.advanceMixTrack();
    final second = SoundManager.instance.currentTrackTitle;
    SoundManager.instance.advanceMixTrack();
    final third = SoundManager.instance.currentTrackTitle;
    SoundManager.instance.advanceMixTrack();
    final looped = SoundManager.instance.currentTrackTitle;

    expect({first, second, third}.length, 3);
    expect(looped, first);

    SoundManager.instance.setMusicMode(ChristmasMusicMode.jingleBells);
    expect(SoundManager.instance.currentTrackTitle, 'Cascabeles');
    SoundManager.instance.resetMusicState();
  });

  test('los fantasmas tienen 4 personalidades, se congelan y sus ojos regresan a base al ser comidos', () {
    GameMap.loadLevel(1);

    final ambusher = Ghost(
      startX: 6,
      startY: 3,
      color: Colors.pinkAccent,
      personality: GhostPersonality.ambusher,
    )
      ..x = 10
      ..y = 3;

    // Serialización conserva la personalidad arcade.
    final snap = GhostSnapshot.fromGhost(ambusher);
    final restored = GhostSnapshot.fromJson(snap.toJson())!;
    expect(restored.personality, GhostPersonality.ambusher);
    expect(restored.chaser, isFalse);

    // Congelado no se mueve.
    ambusher.update(0.25, 1, 1, frozen: true);
    expect(ambusher.x, 10);
    expect(ambusher.y, 3);

    // Al ser comido, sus ojos regresan suavemente hacia su base (6, 3).
    ambusher.defeat();
    expect(ambusher.isAlive, isFalse);
    expect(ambusher.returningToBase, isTrue);
    expect(ambusher.x, 10);

    ambusher.update(0.2, 1, 1);
    expect(ambusher.x, lessThan(10));
    expect(ambusher.x, greaterThan(6));

    // Tras avanzar lo suficiente llega a la base y termina el retorno.
    for (int i = 0; i < 15; i++) {
      ambusher.update(0.1, 1, 1);
    }
    expect(ambusher.returningToBase, isFalse);
    expect(ambusher.x, closeTo(6, 0.01));
    expect(ambusher.y, closeTo(3, 0.01));

    // En modo dispersión (scatterMode: true) el fantasma puede avanzar sin errores.
    final chaser = Ghost(
      startX: 6,
      startY: 3,
      color: Colors.red,
      personality: GhostPersonality.chaser,
    );
    chaser.update(0.2, 1, 1, scatterMode: true);
    expect(chaser.isAlive, isTrue);
  });

  test('PacmanCustomization marca premios nuevos sin ver y los limpia al abrir el taller', () async {
    SharedPreferences.setMockInitialValues({});
    await SkillsProgressStorage.resetAll();
    PacmanCustomization.resetAll();
    expect(PacmanCustomization.hasUnseenReward, isFalse);

    await SkillsProgressStorage.recordAnswer(LifeSkill.empatia, correct: true);
    final rewards = PacmanCustomization.collectNewlyUnlockedRewards();
    expect(rewards, isNotEmpty);
    expect(PacmanCustomization.hasUnseenReward, isTrue);

    PacmanCustomization.markRewardsSeen();
    expect(PacmanCustomization.hasUnseenReward, isFalse);
  });

  test('SessionLeaderboard ordena y conserva estrictamente el Top 5 de la sesión', () {
    SessionLeaderboard.resetAll();
    expect(
      SessionLeaderboard.record(
        playerName: 'Cero',
        score: 0,
        levelReached: 1,
        correctQuizzes: 0,
      ),
      isNull,
    );

    expect(
      SessionLeaderboard.record(
        playerName: 'Ana',
        score: 400,
        levelReached: 2,
        correctQuizzes: 2,
      ),
      1,
    );
    expect(
      SessionLeaderboard.record(
        playerName: 'Luis',
        score: 950,
        levelReached: 3,
        correctQuizzes: 5,
      ),
      1,
    );
    SessionLeaderboard.record(
      playerName: 'Sofía',
      score: 700,
      levelReached: 2,
      correctQuizzes: 3,
      modeLabel: 'Relámpago ⚡',
    );
    SessionLeaderboard.record(
      playerName: 'Mateo',
      score: 500,
      levelReached: 2,
      correctQuizzes: 1,
    );
    SessionLeaderboard.record(
      playerName: 'Camila',
      score: 600,
      levelReached: 2,
      correctQuizzes: 2,
    );
    // Sexto puntaje más bajo queda fuera del Top 5.
    expect(
      SessionLeaderboard.record(
        playerName: 'Pedro',
        score: 200,
        levelReached: 1,
        correctQuizzes: 0,
      ),
      isNull,
    );

    expect(SessionLeaderboard.entries.length, 5);
    expect(SessionLeaderboard.entries.first.playerName, 'Luis');
    expect(SessionLeaderboard.entries.first.score, 950);
    expect(SessionLeaderboard.entries.last.playerName, 'Ana');
    SessionLeaderboard.resetAll();
    expect(SessionLeaderboard.entries, isEmpty);
  });
}
