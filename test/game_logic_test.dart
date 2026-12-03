import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:Pacman/app_settings.dart';
import 'package:Pacman/constants.dart';
import 'package:Pacman/game_map.dart';
import 'package:Pacman/levels.dart';
import 'package:Pacman/life_skills_bank.dart';
import 'package:Pacman/skills_progress_storage.dart';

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
    );
    expect(AppSettings.difficulty, GameDifficulty.relaxed);
    expect(AppSettings.controlMode, ControlMode.swipe);
    expect(AppSettings.textScale, greaterThan(1.1));
    expect(AppSettings.highContrast, isTrue);
    expect(AppSettings.hapticsEnabled, isFalse);
    expect(AppSettings.playerName, 'Sebastián');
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
}
