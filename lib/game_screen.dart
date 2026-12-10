import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'achievement_toast.dart';
import 'app_settings.dart';
import 'constants.dart';
import 'customize_pacman_screen.dart';
import 'diploma_dialog.dart';
import 'effects.dart';
import 'game_map.dart';
import 'game_painter.dart';
import 'ghost.dart';
import 'haptics_manager.dart';
import 'high_score_storage.dart';
import 'level_complete_dialog.dart';
import 'levels.dart';
import 'life_skill_dialog.dart';
import 'life_skills_bank.dart';
import 'lose_dialog.dart';
import 'missions_dialog.dart';
import 'missions_manager.dart';
import 'multiplayer_screen.dart';
import 'pacman_customization.dart';
import 'saved_game_storage.dart';
import 'score_display.dart';
import 'session_leaderboard.dart';
import 'settings_dialog.dart';
import 'skills_progress_storage.dart';
import 'sound_manager.dart';

class GameScreen extends StatefulWidget {
  final int initialQuizStreak;
  final SavedGameState? savedState;
  final String? turnPlayerName;
  final int? turnStartingLives;
  final GameDifficulty? turnDifficulty;

  const GameScreen({
    super.key,
    this.initialQuizStreak = 0,
    this.savedState,
    this.turnPlayerName,
    this.turnStartingLives,
    this.turnDifficulty,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int level = 1;
  GameDifficulty _sessionDifficulty = AppSettings.difficulty;

  bool get _isTurnMode => widget.turnPlayerName != null;
  int _turnGhostsCaught = 0;
  int _turnCorrectQuizzes = 0;
  final Map<LifeSkill, int> _sessionSkillCorrect = {};

  LifeSkill? get _topSessionSkill {
    LifeSkill? best;
    int bestCount = 0;
    for (final entry in _sessionSkillCorrect.entries) {
      if (entry.value > bestCount) {
        bestCount = entry.value;
        best = entry.key;
      }
    }
    if (best != null) return best;
    for (final s in LifeSkill.values) {
      final c = SkillsProgressStorage.correctFor(s);
      if (c > bestCount) {
        bestCount = c;
        best = s;
      }
    }
    return best;
  }

  double pacmanX = GameMap.pacmanStart[0];
  double pacmanY = GameMap.pacmanStart[1];
  String direction = 'right';
  String nextDirection = 'right';

  int score = 0;
  int highScore = HighScoreStorage.cachedHighScore;
  int lives = kStartingLives;
  int frightenedMsRemaining = 0;
  int _frightenedMaxMs = kFrightenedDurationMs;
  bool superPowerActive = false;
  int _rainbowMs = 0;
  int invulnerableMsRemaining = 0;
  int countdownMsRemaining = 1650; // cuenta regresiva 3-2-1 al iniciar nivel
  int ghostComboCount = 0; // combo +200 -> +400 -> +800 -> +1600
  int quizStreak = 0; // racha de respuestas correctas sin equivocarse

  bool get _canActivateSuperPower =>
      quizStreak >= kSuperPowerComboTarget &&
      gameRunning &&
      !_awaitingLandscapeStart &&
      !userPaused &&
      !questionActive &&
      !dying;

  double get _pacmanSpeed =>
      Levels.pacmanSpeedForLevel(level, difficulty: _sessionDifficulty);

  int get _frightenedDurationMs =>
      (Levels.frightenedDurationForLevel(level) +
              _sessionDifficulty.frightenedBonusMs)
          .clamp(2200, 9000);

  int get _eatenGhostCount => ghosts.where((g) => g.eatenThisLevel).length;

  bool get _allGhostsEaten =>
      ghosts.isNotEmpty && ghosts.every((g) => g.eatenThisLevel);

  bool gameRunning = true;
  bool paused = false; // breve pausa tras perder una vida
  int readyPauseMsRemaining = 0;
  bool userPaused = false; // pausa manual (botón, barra espaciadora o P)
  bool questionActive = false; // pausa automática durante retos educativos
  bool _awaitingLandscapeStart =
      false; // espera a que el jugador gire el teléfono y pulse Empezar

  // --- Animación de Pac-Man ---
  double facingAngle = 0; // hacia dónde mira (suavizado)
  double mouthOpenness = 0.15; // 0 = cerrada, 1 = abierta
  double _mouthPhase = 0; // avanza con la distancia recorrida
  bool dying = false;
  int dyingMs = 0;

  // --- Efectos visuales ---
  final List<Particle> particles = [];
  final List<FloatingText> floatingTexts = [];
  final List<GhostProjectile> ghostProjectiles = [];
  final List<Offset> _pacmanTrail = [];
  int _trailSampleMs = 0;
  int _shakeMsRemaining = 0;
  double _shakeIntensity = 0;
  String? _swipeFeedbackDir;
  int _swipeFeedbackMs = 0;

  // --- Regalo navideño sorpresa (🎁): congela fantasmas o da escudo ---
  int? giftX;
  int? giftY;
  int giftActiveMsRemaining = 0;
  int giftSpawnCountdownMs = 11000;
  int freezeGhostsMsRemaining = 0;
  bool hasChristmasShield = false;
  bool _nextGiftIsFreeze = true;

  // --- Fruta dinámica: aparece una a la vez, en una celda al azar ---
  int? fruitX;
  int? fruitY;
  int fruitActiveMsRemaining = 0;
  int fruitSpawnCountdownMs = kFruitFirstDelayMs;
  bool _fruitOnEmptyCell = false; // true si se puso sobre una celda ya vacía
  final Random _rand = Random();

  // Evita que un teletransportador rebote a Pac-Man de un lado a otro.
  int pacmanTeleportCooldownMs = 0;

  // Ciclo clásico Dispersión (Scatter) <-> Persecución (Chase) para que los
  // fantasmas abran espacio periódicamente y nunca encierren sin salida.
  int _ghostCycleMs = 0;
  bool get _isScatterPhase {
    // 3.5 s de dispersión al arrancar cada nivel/vida, luego ciclos de
    // 5.5 s persecución + 4.5 s dispersión.
    if (_ghostCycleMs < 3500) return true;
    final cyclePos = (_ghostCycleMs - 3500) % 10000;
    return cyclePos >= 5500;
  }

  // Acumulador de desplazamiento táctil para swipes continuos sin soltar el dedo.
  Offset _panAccumulated = Offset.zero;

  late final Ticker _ticker;
  Duration? _lastTickElapsed;
  late List<Ghost> ghosts;

  // Renderizado sin jank: solo el Canvas se repinta a 60/120 Hz mediante
  // `_frameNotifier` dentro de un RepaintBoundary, evitando rebuilds de UI.
  final GameRenderData _renderData = GameRenderData();
  final ValueNotifier<int> _frameNotifier = ValueNotifier<int>(0);
  late final GamePainter _painter;

  // Se reutiliza el mismo FocusNode en cada build: crear uno nuevo por build
  // roba el foco constantemente y es muy costoso.
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _awaitingLandscapeStart = AppSettings.controlMode == ControlMode.swipe;
    WidgetsBinding.instance.addObserver(this);
    _applyOrientation();
    unawaited(_loadHighScore());
    if (widget.savedState != null) {
      _restoreFromSavedState(widget.savedState!);
      SessionStats.recordLevel(level);
    } else {
      _sessionDifficulty = widget.turnDifficulty ?? AppSettings.difficulty;
      lives = widget.turnStartingLives ?? kStartingLives;
      quizStreak = widget.initialQuizStreak;
      SessionStats.recordLevel(level);
      GameMap.loadLevel(level, _rand);
      ghosts = _createGhosts();
      ghostProjectiles.clear();
    }
    _painter = GamePainter(data: _renderData, repaint: _frameNotifier);
    _syncRenderData();
    _ticker = createTicker(_onTick);
    if (!_awaitingLandscapeStart) {
      startGame();
    }
  }

  void _restoreFromSavedState(SavedGameState saved) {
    level = saved.level;
    _sessionDifficulty = saved.difficulty;
    GameMap.restoreSnapshot(saved.mapSnapshot);
    pacmanX = saved.pacmanX;
    pacmanY = saved.pacmanY;
    direction = saved.direction;
    nextDirection = saved.nextDirection;
    facingAngle = saved.facingAngle;
    mouthOpenness = saved.mouthOpenness;
    _mouthPhase = saved.mouthPhase;
    score = saved.score;
    lives = saved.lives;
    frightenedMsRemaining = saved.frightenedMsRemaining;
    _frightenedMaxMs = saved.frightenedMaxMs;
    superPowerActive = saved.superPowerActive;
    _rainbowMs = saved.rainbowMs;
    invulnerableMsRemaining = saved.invulnerableMsRemaining;
    // Breve cuenta regresiva 3-2-1 al reanudar para evitar golpes al instante.
    countdownMsRemaining = saved.dying
        ? saved.countdownMsRemaining
        : max(saved.countdownMsRemaining, 1650);
    ghostComboCount = saved.ghostComboCount;
    quizStreak = saved.quizStreak;
    paused = saved.paused;
    readyPauseMsRemaining = saved.readyPauseMsRemaining;
    dying = saved.dying;
    dyingMs = saved.dyingMs;
    fruitX = saved.fruitX;
    fruitY = saved.fruitY;
    fruitActiveMsRemaining = saved.fruitActiveMsRemaining;
    fruitSpawnCountdownMs = saved.fruitSpawnCountdownMs;
    _fruitOnEmptyCell = saved.fruitOnEmptyCell;
    pacmanTeleportCooldownMs = saved.pacmanTeleportCooldownMs;

    final difficulty = _sessionDifficulty;
    final normalSpeed = Levels.ghostSpeedForLevel(
      level,
      difficulty: difficulty,
    );
    final frightSpeed = Levels.frightenedSpeedForLevel(
      level,
      difficulty: difficulty,
    );
    ghosts = saved.ghosts
        .map(
          (g) => g.toGhost(
            normalSpeed: normalSpeed,
            frightenedSpeed: frightSpeed,
          ),
        )
        .toList();
    ghostProjectiles
      ..clear()
      ..addAll(saved.ghostProjectiles.map((p) => p.toProjectile()));

    if (_allGhostsEaten && fruitX != null) {
      _despawnFruit(eaten: false);
    }

    gameRunning = true;
    userPaused = false;
    questionActive = false;
    giftX = null;
    giftY = null;
    giftActiveMsRemaining = 0;
    giftSpawnCountdownMs = 11000;
    freezeGhostsMsRemaining = 0;
    hasChristmasShield = false;
    _ghostCycleMs = 0;
    _pacmanTrail.clear();
    _shakeMsRemaining = 0;
    _swipeFeedbackDir = null;
    _swipeFeedbackMs = 0;
    particles.clear();
    floatingTexts.clear();
  }

  SavedGameState _captureSavedState() {
    return SavedGameState(
      level: level,
      difficulty: _sessionDifficulty,
      pacmanX: pacmanX,
      pacmanY: pacmanY,
      direction: direction,
      nextDirection: nextDirection,
      facingAngle: facingAngle,
      mouthOpenness: mouthOpenness,
      mouthPhase: _mouthPhase,
      score: score,
      lives: lives,
      frightenedMsRemaining: frightenedMsRemaining,
      frightenedMaxMs: _frightenedMaxMs,
      superPowerActive: superPowerActive,
      rainbowMs: _rainbowMs,
      invulnerableMsRemaining: invulnerableMsRemaining,
      countdownMsRemaining: countdownMsRemaining,
      ghostComboCount: ghostComboCount,
      quizStreak: quizStreak,
      paused: paused,
      readyPauseMsRemaining: readyPauseMsRemaining,
      dying: dying,
      dyingMs: dyingMs,
      fruitX: fruitX,
      fruitY: fruitY,
      fruitActiveMsRemaining: fruitActiveMsRemaining,
      fruitSpawnCountdownMs: fruitSpawnCountdownMs,
      fruitOnEmptyCell: _fruitOnEmptyCell,
      pacmanTeleportCooldownMs: pacmanTeleportCooldownMs,
      mapSnapshot: GameMap.captureSnapshot(),
      ghosts: ghosts.map(GhostSnapshot.fromGhost).toList(),
      ghostProjectiles: ghostProjectiles
          .map(GhostProjectileSnapshot.fromProjectile)
          .toList(),
    );
  }

  void _confirmLandscapeStart() {
    if (!_awaitingLandscapeStart) return;
    HapticsManager.selection();
    setState(() {
      _awaitingLandscapeStart = false;
    });
    startGame();
    _focusNode.requestFocus();
  }

  void _syncRenderData() {
    _renderData
      ..pacmanX = pacmanX
      ..pacmanY = pacmanY
      ..facingAngle = facingAngle
      ..mouthOpenness = mouthOpenness
      ..dyingProgress = dying ? dyingMs / kDeathAnimMs : 0.0
      ..ghosts = ghosts
      ..ghostProjectiles = ghostProjectiles
      ..frightenedMsRemaining = frightenedMsRemaining
      ..invulnerableMsRemaining = invulnerableMsRemaining
      ..superPowerActive = superPowerActive
      ..rainbowMs = _rainbowMs
      ..highContrast = AppSettings.highContrast
      ..level = level
      ..fruitMsRemaining = fruitActiveMsRemaining
      ..giftX = giftX
      ..giftY = giftY
      ..giftMsRemaining = giftActiveMsRemaining
      ..freezeGhostsMsRemaining = freezeGhostsMsRemaining
      ..hasChristmasShield = hasChristmasShield
      ..pacmanTrail = List<Offset>.unmodifiable(_pacmanTrail)
      ..particles = particles
      ..floatingTexts = floatingTexts;
  }

  void _notifyCanvas() {
    _syncRenderData();
    _frameNotifier.value++;
  }

  void _applyOrientation() {
    if (AppSettings.controlMode == ControlMode.swipe) {
      unawaited(
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]),
      );
    } else {
      unawaited(
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
      );
    }
  }

  Future<void> _loadHighScore() async {
    final loaded = await HighScoreStorage.loadHighScore();
    if (mounted) {
      setState(() => highScore = loaded);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pausa automáticamente si el usuario minimiza la app o entra una llamada.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (gameRunning &&
          !_awaitingLandscapeStart &&
          !userPaused &&
          !questionActive) {
        SoundManager.instance.stopBackgroundMusic();
        setState(() {
          userPaused = true;
          _lastTickElapsed = null;
        });
      }
    }
  }

  List<Ghost> _createGhosts() {
    final spawns = Levels.ghostStartsForLevel(level);
    final count = Levels.ghostCountForLevel(level);
    final difficulty = _sessionDifficulty;
    final normalSpeed = Levels.ghostSpeedForLevel(
      level,
      difficulty: difficulty,
    );
    final frightSpeed = Levels.frightenedSpeedForLevel(
      level,
      difficulty: difficulty,
    );

    return List.generate(count, (i) {
      final spawn = spawns[i % spawns.length];
      final personality =
          GhostPersonality.values[i % GhostPersonality.values.length];
      return Ghost(
          startX: spawn[0],
          startY: spawn[1],
          color: kGhostColors[i % kGhostColors.length],
          personality: personality,
        )
        ..normalSpeed = normalSpeed
        ..frightenedSpeed = frightSpeed;
    });
  }

  void startGame() {
    _lastTickElapsed = null;
    if (!_ticker.isActive) {
      _ticker.start();
    }
    SoundManager.instance.startBackgroundMusic();
  }

  void _stopLoop() {
    if (_ticker.isActive) {
      _ticker.stop();
    }
    _lastTickElapsed = null;
  }

  @override
  void dispose() {
    AchievementToast.dismissCurrent();
    SoundManager.instance.stopBackgroundMusic();
    SoundManager.instance.stopPreview();
    WidgetsBinding.instance.removeObserver(this);
    // Al salir de la partida restauramos orientación vertical para el menú.
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
    _ticker.dispose();
    _frameNotifier.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Reinicio completo: vuelve al nivel 1 con puntaje y vidas en cero.
  void resetGame() {
    if (_isTurnMode) return;
    _stopLoop();
    unawaited(SavedGameStorage.clear());
    setState(() {
      _awaitingLandscapeStart = false;
      _sessionDifficulty = widget.turnDifficulty ?? AppSettings.difficulty;
      level = 1;
      SessionStats.recordLevel(level);
      GameMap.loadLevel(level, _rand);
      pacmanX = GameMap.pacmanStart[0];
      pacmanY = GameMap.pacmanStart[1];
      direction = 'right';
      nextDirection = 'right';
      score = 0;
      lives = widget.turnStartingLives ?? kStartingLives;
      _turnGhostsCaught = 0;
      _turnCorrectQuizzes = 0;
      _sessionSkillCorrect.clear();
      frightenedMsRemaining = 0;
      _frightenedMaxMs = _frightenedDurationMs;
      superPowerActive = false;
      _rainbowMs = 0;
      countdownMsRemaining = 1650;
      ghostComboCount = 0;
      quizStreak = 0;
      gameRunning = true;
      paused = false;
      readyPauseMsRemaining = 0;
      ghosts = _createGhosts();
      ghostProjectiles.clear();
      _resetFruitState();
      _resetVisualState();
      _syncRenderData();
    });
    _frameNotifier.value++;
    SoundManager.instance.advanceMixTrack();
    startGame();
    _focusNode.requestFocus();
  }

  /// Avanza al siguiente nivel conservando puntaje y vidas.
  void _startNextLevel({String? bonusMessage, Color? bonusColor}) {
    _stopLoop();
    setState(() {
      level += 1;
      SessionStats.recordLevel(level);
      GameMap.loadLevel(level, _rand);
      pacmanX = GameMap.pacmanStart[0];
      pacmanY = GameMap.pacmanStart[1];
      direction = 'right';
      nextDirection = 'right';
      frightenedMsRemaining = 0;
      _frightenedMaxMs = _frightenedDurationMs;
      superPowerActive = false;
      _rainbowMs = 0;
      countdownMsRemaining = 1650;
      ghostComboCount = 0;
      gameRunning = true;
      paused = false;
      readyPauseMsRemaining = 0;
      ghosts = _createGhosts();
      _resetFruitState();
      _resetVisualState();
      if (bonusMessage != null) {
        final color = bonusColor ?? Colors.amberAccent;
        _spawnBurst(
          pacmanX,
          pacmanY,
          color,
          count: 16,
          speed: 2.8,
          lifeMs: 700,
          size: 0.07,
        );
        _spawnText(
          pacmanX + 0.5,
          pacmanY + 0.2,
          bonusMessage,
          color,
          scale: 1.05,
          lifeMs: 1100,
        );
      }
      _syncRenderData();
    });
    _frameNotifier.value++;
    SoundManager.instance.advanceMixTrack();
    startGame();
    _focusNode.requestFocus();
  }

  /// Al pasar de nivel puede aparecer puramente al azar (en cualquier nivel,
  /// no solo en los primeros) un reto de Habilidades para la Vida que otorga
  /// +1 vida (o puntos extra si ya tienes las vidas completas).
  Future<void> _handleNextLevelTransition() async {
    final getsLuckyChance = Levels.shouldOfferLevelBonus(_rand);
    if (!getsLuckyChance) {
      _startNextLevel();
      return;
    }

    final needsLife = lives < kStartingLives;
    final kind = needsLife
        ? LifeSkillChallengeKind.extraLife
        : LifeSkillChallengeKind.bonusPoints;

    final question = LifeSkillsBank.nextQuestion(_rand);
    setState(() => questionActive = true);
    final correct = await showLifeSkillDialog(
      context,
      question: question,
      kind: kind,
      currentStreak: quizStreak,
    );
    final unlocked = await SkillsProgressStorage.recordAnswer(
      question.skill,
      correct: correct,
    );
    if (!mounted) return;

    String? bonusMessage;
    Color? bonusColor;
    if (correct) {
      quizStreak += 1;
      _turnCorrectQuizzes += 1;
      _sessionSkillCorrect[question.skill] =
          (_sessionSkillCorrect[question.skill] ?? 0) + 1;
      if (needsLife) {
        lives += 1;
        bonusMessage = '+1 ❤️ VIDA';
        bonusColor = Colors.pinkAccent;
      } else {
        score += kBonusQuizPoints;
        bonusMessage = '+$kBonusQuizPoints ⭐';
        bonusColor = Colors.amberAccent;
        if (score > highScore) {
          highScore = score;
          unawaited(HighScoreStorage.saveIfHigher(score));
        }
      }
    } else {
      quizStreak = 0;
    }

    final completedMissions = MissionsManager.onQuizAnswered(
      correct: correct,
      currentStreak: quizStreak,
    );
    _handleCompletedMissions(completedMissions, deferToast: true);

    _startNextLevel(bonusMessage: bonusMessage, bonusColor: bonusColor);
    _showQuizResultNotifications(
      unlockedAchievement: unlocked,
      completedMissions: completedMissions,
    );
  }

  void _resetVisualState() {
    userPaused = false;
    questionActive = false;
    invulnerableMsRemaining = 0;
    dying = false;
    dyingMs = 0;
    facingAngle = 0;
    mouthOpenness = 0.15;
    _mouthPhase = 0;
    giftX = null;
    giftY = null;
    giftActiveMsRemaining = 0;
    giftSpawnCountdownMs = 11000;
    freezeGhostsMsRemaining = 0;
    hasChristmasShield = false;
    _ghostCycleMs = 0;
    _pacmanTrail.clear();
    _trailSampleMs = 0;
    _shakeMsRemaining = 0;
    _shakeIntensity = 0;
    _swipeFeedbackDir = null;
    _swipeFeedbackMs = 0;
    particles.clear();
    floatingTexts.clear();
    ghostProjectiles.clear();
  }

  void _triggerScreenShake({double intensity = 4.5, int durationMs = 180}) {
    if (AppSettings.highContrast) return;
    _shakeIntensity = intensity;
    _shakeMsRemaining = durationMs;
  }

  void _updateChristmasGift(int deltaMs) {
    if (_allGhostsEaten) {
      giftX = null;
      giftY = null;
      giftActiveMsRemaining = 0;
      return;
    }
    if (giftX != null) {
      giftActiveMsRemaining -= deltaMs;
      if (giftActiveMsRemaining <= 0) {
        giftX = null;
        giftY = null;
        giftActiveMsRemaining = 0;
        giftSpawnCountdownMs = 15000;
      }
    } else {
      giftSpawnCountdownMs -= deltaMs;
      if (giftSpawnCountdownMs <= 0) {
        _spawnChristmasGift();
      }
    }
  }

  void _spawnChristmasGift() {
    if (_allGhostsEaten) return;
    final candidates = <List<int>>[];
    for (int y = 1; y < kMapHeight - 1; y++) {
      for (int x = 1; x < kMapWidth - 1; x++) {
        final cell = GameMap.layout[y][x];
        if (cell != 0 && cell != 2) continue;
        if (fruitX == x && fruitY == y) continue;
        if ((x - pacmanX).abs() < 2.0 && (y - pacmanY).abs() < 2.0) continue;
        candidates.add([x, y]);
      }
    }
    if (candidates.isEmpty) {
      giftSpawnCountdownMs = 2000;
      return;
    }
    final chosen = candidates[_rand.nextInt(candidates.length)];
    giftX = chosen[0];
    giftY = chosen[1];
    giftActiveMsRemaining = 8000;
  }

  void _checkChristmasGiftPickup() {
    if (giftX == null || giftY == null) return;
    if ((pacmanX - giftX!).abs() < 0.55 && (pacmanY - giftY!).abs() < 0.55) {
      final gx = giftX!.toDouble();
      final gy = giftY!.toDouble();
      giftX = null;
      giftY = null;
      giftActiveMsRemaining = 0;
      giftSpawnCountdownMs = 18000;
      HapticsManager.medium();

      final applyFreeze = _nextGiftIsFreeze || hasChristmasShield;
      _nextGiftIsFreeze = !applyFreeze;
      if (applyFreeze) {
        SoundManager.instance.playFreezeGift();
        freezeGhostsMsRemaining = 3200;
        _spawnBurst(
          gx,
          gy,
          Colors.cyanAccent,
          count: 16,
          speed: 2.8,
          lifeMs: 650,
          size: 0.065,
        );
        _spawnText(
          gx + 0.5,
          gy + 0.15,
          '❄️ ¡CONGELADOS!',
          Colors.cyanAccent,
          scale: 1.0,
          lifeMs: 1000,
        );
      } else {
        SoundManager.instance.playShieldGift();
        hasChristmasShield = true;
        _spawnBurst(
          gx,
          gy,
          Colors.greenAccent,
          count: 16,
          speed: 2.8,
          lifeMs: 650,
          size: 0.065,
        );
        _spawnText(
          gx + 0.5,
          gy + 0.15,
          '🛡️ ¡ESCUDO NAVIDEÑO!',
          Colors.greenAccent,
          scale: 1.0,
          lifeMs: 1000,
        );
      }
    }
  }

  // ---------------------------------------------------------------------
  // Loop principal sincronizado con pantalla (vsync 60/90/120 Hz)
  // ---------------------------------------------------------------------

  void _onTick(Duration elapsed) {
    final prev = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    if (prev == null) return;
    if (!gameRunning || _awaitingLandscapeStart || userPaused || questionActive) {
      return;
    }

    final rawMs = (elapsed - prev).inMicroseconds / 1000.0;
    // Acotamos el delta para evitar saltos bruscos si la app vuelve de 2º plano.
    final clampedMs = rawMs.clamp(1.0, 50.0);
    final dt = clampedMs / 1000.0;
    final deltaMs = clampedMs.round();

    final prevScore = score;
    final prevLives = lives;
    final prevGhostsEaten = _eatenGhostCount;
    final prevRunning = gameRunning;
    final prevQuestion = questionActive;

    _updateEffects(deltaMs);

    // Animación de muerte: todo lo demás queda congelado.
    if (dying) {
      _updateDeath(deltaMs);
      if (!mounted) return;
      _notifyCanvas();
      if (gameRunning != prevRunning || lives != prevLives) {
        setState(() {});
      }
      return;
    }

    // Cuenta regresiva inicial 3, 2, 1 antes de arrancar cada nivel.
    if (countdownMsRemaining > 0) {
      final prevDigit = ((countdownMsRemaining - 1) ~/ 550) + 1;
      countdownMsRemaining = max(0, countdownMsRemaining - deltaMs);
      if (countdownMsRemaining == 0) {
        SoundManager.instance.playCountdownGo();
      } else {
        final nextDigit = ((countdownMsRemaining - 1) ~/ 550) + 1;
        if (nextDigit != prevDigit) {
          SoundManager.instance.playCountdownTick();
        }
      }
      _notifyCanvas();
      return;
    }

    // Pausa breve después de perder una vida (los efectos siguen animándose).
    if (paused) {
      readyPauseMsRemaining -= deltaMs;
      if (readyPauseMsRemaining <= 0) {
        readyPauseMsRemaining = 0;
        paused = false;
      }
      _notifyCanvas();
      return;
    }

    if (invulnerableMsRemaining > 0) {
      invulnerableMsRemaining = max(0, invulnerableMsRemaining - deltaMs);
    }

    if (freezeGhostsMsRemaining > 0) {
      freezeGhostsMsRemaining = max(0, freezeGhostsMsRemaining - deltaMs);
    }

    if (_shakeMsRemaining > 0) {
      _shakeMsRemaining = max(0, _shakeMsRemaining - deltaMs);
    }

    if (_swipeFeedbackMs > 0) {
      _swipeFeedbackMs = max(0, _swipeFeedbackMs - deltaMs);
      if (_swipeFeedbackMs == 0) {
        _swipeFeedbackDir = null;
      }
    }

    if (frightenedMsRemaining > 0) {
      frightenedMsRemaining -= deltaMs;
      if (superPowerActive) {
        _rainbowMs += deltaMs;
      }
      if (frightenedMsRemaining <= 0) {
        frightenedMsRemaining = 0;
        superPowerActive = false;
        _rainbowMs = 0;
        ghostComboCount = 0;
        for (final g in ghosts) {
          g.mode = GhostMode.normal;
        }
      }
    }

    GameMap.updateTrapTimer(
      deltaMs,
      pacmanX: pacmanX,
      pacmanY: pacmanY,
      occupiedPositions: [
        for (final g in ghosts)
          if (g.isAlive) [g.x, g.y],
      ],
      random: _rand,
    );
    _updateFruit(deltaMs);
    _updateChristmasGift(deltaMs);
    final moved = _updatePacman(dt, deltaMs);
    _updateFacingAndMouth(dt, moved);
    _checkChristmasGiftPickup();

    // Estela brillante detrás de Pac-Man durante Súper Poder o Escudo
    if (superPowerActive || hasChristmasShield) {
      _trailSampleMs += deltaMs;
      if (_trailSampleMs >= 45) {
        _trailSampleMs = 0;
        _pacmanTrail.add(Offset(pacmanX, pacmanY));
        if (_pacmanTrail.length > 6) {
          _pacmanTrail.removeAt(0);
        }
      }
    } else if (_pacmanTrail.isNotEmpty) {
      _pacmanTrail.clear();
    }

    if (!gameRunning || questionActive) {
      // Se completó el nivel o se abrió un reto educativo en esta celda.
      _notifyCanvas();
      setState(() {});
      return;
    }

    final ghostsFrozen = freezeGhostsMsRemaining > 0;
    if (!ghostsFrozen && frightenedMsRemaining <= 0) {
      _ghostCycleMs += deltaMs;
    }
    final scatterNow = _isScatterPhase;
    for (final g in ghosts) {
      g.update(
        dt,
        pacmanX,
        pacmanY,
        pacmanDirection: direction,
        frozen: ghostsFrozen,
        scatterMode: scatterNow,
      );
      if (!ghostsFrozen) {
        _updateGhostWeapon(g, deltaMs);
      }
    }
    _updateGhostProjectiles(dt);
    _checkGhostCollisions();

    _notifyCanvas();

    // Solo reconstruimos el HUD si cambió puntaje, vidas, fantasmas o estado.
    if (score != prevScore ||
        lives != prevLives ||
        _eatenGhostCount != prevGhostsEaten ||
        gameRunning != prevRunning ||
        questionActive != prevQuestion) {
      setState(() {});
    }
  }

  Offset _deltaFor(String dir) {
    switch (dir) {
      case 'right':
        return const Offset(1, 0);
      case 'left':
        return const Offset(-1, 0);
      case 'up':
        return const Offset(0, -1);
      case 'down':
        return const Offset(0, 1);
      default:
        return Offset.zero;
    }
  }

  double _angleFor(String dir) {
    switch (dir) {
      case 'down':
        return pi / 2;
      case 'left':
        return pi;
      case 'up':
        return -pi / 2;
      default:
        return 0;
    }
  }

  bool _isOpen(int gx, int gy, String dir) {
    final delta = _deltaFor(dir);
    return !GameMap.isWall(gx + delta.dx.round(), gy + delta.dy.round());
  }

  /// Mueve a Pac-Man con respuesta fluida:
  /// - Giro instantáneo de 180° en mitad de un pasillo.
  /// - Buffer de giro exacto al cruzar el centro de cada celda (sin saltarse
  ///   cruces aunque varíe el framerate en móvil).
  /// - Protección ante paredes trampa que se cierren delante.
  bool _updatePacman(double dt, int deltaMs) {
    if (pacmanTeleportCooldownMs > 0) {
      pacmanTeleportCooldownMs = max(0, pacmanTeleportCooldownMs - deltaMs);
    }

    // Reversa instantánea (180°): se siente mucho más ágil en móvil.
    if (nextDirection == _oppositeDirection(direction)) {
      direction = nextDirection;
    }

    var remaining = _pacmanSpeed * dt;
    bool moved = false;

    for (int iter = 0; iter < 3 && remaining > 1e-6; iter++) {
      final gx = pacmanX.round();
      final gy = pacmanY.round();
      final atCenter = (pacmanX - gx).abs() < 1e-4 && (pacmanY - gy).abs() < 1e-4;

      if (atCenter) {
        pacmanX = gx.toDouble();
        pacmanY = gy.toDouble();

        // Aplica la dirección en buffer si está abierta en este cruce.
        if (_isOpen(gx, gy, nextDirection)) {
          direction = nextDirection;
        }

        _handleCell(gx, gy);
        if (!gameRunning || questionActive) return moved;

        if (pacmanTeleportCooldownMs <= 0) {
          final dest = GameMap.otherTeleporterFor(gx, gy);
          if (dest != null) {
            _spawnBurst(
              gx.toDouble(),
              gy.toDouble(),
              Colors.cyanAccent,
              count: 10,
              speed: 2.4,
              lifeMs: 400,
              size: 0.05,
            );
            pacmanX = dest[0].toDouble();
            pacmanY = dest[1].toDouble();
            pacmanTeleportCooldownMs = 500;
            SoundManager.instance.playTeleport();
            HapticsManager.light();
            _handleCompletedMissions(MissionsManager.onPortalUsed());
            _spawnBurst(
              pacmanX,
              pacmanY,
              Colors.cyanAccent,
              count: 10,
              speed: 2.4,
              lifeMs: 400,
              size: 0.05,
            );
            return true;
          }
        }

        if (!_isOpen(gx, gy, direction)) {
          return moved; // pared por delante: Pac-Man se detiene limpio
        }
      }

      final delta = _deltaFor(direction);
      double distToNextCenter;
      int nextCellX;
      int nextCellY;
      if (delta.dx != 0) {
        final targetX = delta.dx > 0 ? pacmanX.floor() + 1.0 : pacmanX.ceil() - 1.0;
        distToNextCenter = (targetX - pacmanX).abs();
        nextCellX = targetX.round();
        nextCellY = gy;
      } else {
        final targetY = delta.dy > 0 ? pacmanY.floor() + 1.0 : pacmanY.ceil() - 1.0;
        distToNextCenter = (targetY - pacmanY).abs();
        nextCellX = gx;
        nextCellY = targetY.round();
      }

      // Si una pared trampa se cerró justo delante mientras avanzaba, frena.
      if (GameMap.isWall(nextCellX, nextCellY)) {
        pacmanX = gx.toDouble();
        pacmanY = gy.toDouble();
        return moved;
      }

      if (distToNextCenter <= remaining) {
        pacmanX = nextCellX.toDouble();
        pacmanY = nextCellY.toDouble();
        remaining -= distToNextCenter;
        moved = true;
      } else {
        pacmanX += delta.dx * remaining;
        pacmanY += delta.dy * remaining;
        remaining = 0;
        moved = true;
      }
    }

    return moved;
  }

  /// Giro suave hacia la dirección actual y boca ligada a la distancia
  /// recorrida (si Pac-Man se detiene, la boca se relaja).
  void _updateFacingAndMouth(double dt, bool moved) {
    final target = _angleFor(direction);
    var diff = target - facingAngle;
    while (diff > pi) {
      diff -= 2 * pi;
    }
    while (diff < -pi) {
      diff += 2 * pi;
    }
    facingAngle += diff * (1 - exp(-dt * 22));

    if (moved) {
      _mouthPhase += _pacmanSpeed * dt;
      // Un ciclo completo de abrir/cerrar cada ~0.9 celdas recorridas.
      mouthOpenness = (1 - cos(2 * pi * _mouthPhase / 0.9)) / 2;
    } else {
      mouthOpenness += (0.15 - mouthOpenness) * 0.2;
    }
  }

  void _handleCell(int gx, int gy) {
    final cell = GameMap.layout[gy][gx];
    final ateDot =
        cell == 2 || (cell == 5 && GameMap.consumeDotUnderTrap(gx, gy));
    if (ateDot) {
      if (cell == 2) GameMap.layout[gy][gx] = 0;
      score += kNormalDotPoints;
      SoundManager.instance.playChomp();
      _spawnBurst(
        gx.toDouble(),
        gy.toDouble(),
        kDotColor,
        count: 4,
        speed: 1.4,
        lifeMs: 320,
        size: 0.045,
      );
      _spawnText(
        gx + 0.5,
        gy + 0.25,
        '+$kNormalDotPoints',
        kDotColor,
        scale: 0.6,
        lifeMs: 450,
      );
    } else if (cell == 3) {
      GameMap.layout[gy][gx] = 0;
      _despawnFruit(eaten: true);
      HapticsManager.light();
      questionActive = true;
      _lastTickElapsed = null;
      unawaited(_triggerFruitChallenge(gx, gy));
      return; // se revisa si completó nivel cuando termine el reto
    }
    _checkLevelComplete();
  }

  /// Abre un reto de Habilidades para la Vida al comer una fruta.
  /// Solo si responde correctamente se activa el modo poder para comer fantasmas.
  Future<void> _triggerFruitChallenge(int gx, int gy) async {
    final question = LifeSkillsBank.nextQuestion(_rand);
    final correct = await showLifeSkillDialog(
      context,
      question: question,
      kind: LifeSkillChallengeKind.fruitPower,
      currentStreak: quizStreak,
    );
    final unlocked = await SkillsProgressStorage.recordAnswer(
      question.skill,
      correct: correct,
    );
    if (!mounted || !gameRunning) return;

    setState(() {
      questionActive = false;
      _lastTickElapsed = null;
      final fruitColor = kFruitColors[(level - 1) % kFruitColors.length];

      if (correct) {
        quizStreak += 1;
        _turnCorrectQuizzes += 1;
        _sessionSkillCorrect[question.skill] =
            (_sessionSkillCorrect[question.skill] ?? 0) + 1;
        final streakBonus = quizStreak >= 2
            ? min(100, (quizStreak - 1) * 25)
            : 0;
        score += kPowerDotPoints + streakBonus;
        SoundManager.instance.playPower();
        HapticsManager.medium();
        _activateFrightenedMode();
        _spawnBurst(
          gx.toDouble(),
          gy.toDouble(),
          fruitColor,
          count: 16,
          speed: 3.0,
          lifeMs: 650,
          size: 0.07,
        );
        _spawnText(
          gx + 0.5,
          gy + 0.25,
          quizStreak == kSuperPowerComboTarget
              ? '🌈 ¡SÚPER PODER LISTO!'
              : (streakBonus > 0
                    ? '🔥 x$quizStreak +${kPowerDotPoints + streakBonus}'
                    : '+$kPowerDotPoints ¡PODER!'),
          quizStreak >= kSuperPowerComboTarget
              ? Colors.amberAccent
              : (streakBonus > 0 ? Colors.amberAccent : Colors.cyanAccent),
          scale: 1.0,
          lifeMs: 950,
        );
      } else {
        quizStreak = 0;
        // Breve inmunidad al volver al tablero para evitar golpes injustos.
        invulnerableMsRemaining = kPostQuestionShieldMs;
        _spawnBurst(
          gx.toDouble(),
          gy.toDouble(),
          Colors.orangeAccent,
          count: 6,
          speed: 1.6,
          lifeMs: 400,
          size: 0.05,
        );
        _spawnText(
          gx + 0.5,
          gy + 0.25,
          'Sin poder',
          Colors.orangeAccent,
          scale: 0.85,
          lifeMs: 750,
        );
      }

      final completedMissions = MissionsManager.onQuizAnswered(
        correct: correct,
        currentStreak: quizStreak,
      );
      _handleCompletedMissions(completedMissions, deferToast: true);
      _checkLevelComplete();
      _syncRenderData();
      _pendingQuizMissions = completedMissions;
    });
    _frameNotifier.value++;
    _showQuizResultNotifications(
      unlockedAchievement: unlocked,
      completedMissions: _pendingQuizMissions,
    );
    _pendingQuizMissions = const [];
    _focusNode.requestFocus();
  }

  List<GameMission> _pendingQuizMissions = const [];

  void _handleCompletedMissions(
    List<GameMission> completed, {
    bool deferToast = false,
  }) {
    if (completed.isEmpty) return;
    int totalBonus = 0;
    for (final m in completed) {
      totalBonus += m.bonusPoints;
    }
    score += totalBonus;
    if (score > highScore) {
      highScore = score;
      unawaited(HighScoreStorage.saveIfHigher(score));
    }
    SoundManager.instance.playMissionComplete();
    HapticsManager.medium();
    _spawnText(
      pacmanX + 0.5,
      pacmanY + 0.1,
      '🎯 +$totalBonus',
      Colors.amberAccent,
      scale: 1.0,
      lifeMs: 1050,
    );
    if (!deferToast && mounted) {
      final newRewards = PacmanCustomization.collectNewlyUnlockedRewards();
      final first = completed.first;
      final rewardNote = newRewards.isNotEmpty
          ? ' 🎁 ¡Premio desbloqueado: ${newRewards.first.name}!'
          : '';
      if (newRewards.isNotEmpty) {
        SoundManager.instance.playRewardUnlock();
      }
      AchievementToast.show(
        context,
        SkillAchievement(
          badge: 'MISIÓN CUMPLIDA 🎯 (+${first.bonusPoints} pts)',
          title: first.title,
          meaning: '${first.description}.$rewardNote',
          icon: first.icon,
          color: first.color,
        ),
      );
    }
  }

  void _showQuizResultNotifications({
    required SkillAchievement? unlockedAchievement,
    required List<GameMission> completedMissions,
  }) {
    if (!mounted) return;
    final newRewards = PacmanCustomization.collectNewlyUnlockedRewards();
    if (newRewards.isNotEmpty) {
      SoundManager.instance.playRewardUnlock();
    }

    if (unlockedAchievement != null) {
      final extraReward = newRewards.isNotEmpty
          ? ' 🎁 ¡Premio para Pac-Man: ${newRewards.map((r) => r.name).join(', ')}!'
          : '';
      AchievementToast.show(
        context,
        extraReward.isEmpty
            ? unlockedAchievement
            : SkillAchievement(
                badge: unlockedAchievement.badge,
                title: unlockedAchievement.title,
                meaning: '${unlockedAchievement.meaning}$extraReward',
                icon: unlockedAchievement.icon,
                color: unlockedAchievement.color,
              ),
      );
      return;
    }

    if (completedMissions.isNotEmpty) {
      final first = completedMissions.first;
      final rewardNote = newRewards.isNotEmpty
          ? ' 🎁 ¡Premio desbloqueado: ${newRewards.first.name}!'
          : '';
      AchievementToast.show(
        context,
        SkillAchievement(
          badge: 'MISIÓN CUMPLIDA 🎯 (+${first.bonusPoints} pts)',
          title: first.title,
          meaning: '${first.description}.$rewardNote',
          icon: first.icon,
          color: first.color,
        ),
      );
      return;
    }

    if (newRewards.isNotEmpty) {
      final first = newRewards.first;
      final extra = newRewards.length > 1
          ? ' (+${newRewards.length - 1} más en Personalizar)'
          : ' — ¡Equípalo en Personalizar!';
      AchievementToast.show(
        context,
        SkillAchievement(
          badge: '🎁 ¡PREMIO DESBLOQUEADO!',
          title: '${first.category}: ${first.name}',
          meaning: 'Ganado por responder bien tus retos$extra',
          icon: first.icon,
          color: first.color,
        ),
      );
    }
  }

  // --- Efectos ------------------------------------------------------------

  void _spawnBurst(
    double cellX,
    double cellY,
    Color color, {
    int count = 8,
    double speed = 2.2,
    int lifeMs = 500,
    double size = 0.06,
  }) {
    particles.addAll(
      Particle.burst(
        _rand,
        cellX: cellX,
        cellY: cellY,
        color: color,
        count: count,
        speed: speed,
        lifeMs: lifeMs,
        size: size,
      ),
    );
  }

  void _spawnText(
    double x,
    double y,
    String text,
    Color color, {
    double scale = 1.0,
    int lifeMs = 700,
  }) {
    floatingTexts.add(
      FloatingText(
        x: x,
        y: y,
        text: text,
        color: color,
        scale: scale,
        lifeMs: lifeMs,
      ),
    );
  }

  void _updateEffects(int dtMs) {
    for (final p in particles) {
      p.update(dtMs);
    }
    particles.removeWhere((p) => p.isDead);

    for (final t in floatingTexts) {
      t.update(dtMs);
    }
    floatingTexts.removeWhere((t) => t.isDead);
  }

  // --- Fruta dinámica -----------------------------------------------

  void _resetFruitState() {
    fruitX = null;
    fruitY = null;
    fruitActiveMsRemaining = 0;
    fruitSpawnCountdownMs = kFruitFirstDelayMs;
    _fruitOnEmptyCell = false;
  }

  void _updateFruit(int deltaMs) {
    // Una vez derrotados todos los fantasmas del nivel no vuelven a salir
    // frutas hasta el siguiente nivel para evitar farmear puntos infinitos.
    if (_allGhostsEaten) {
      if (fruitX != null) {
        _despawnFruit(eaten: false);
      }
      return;
    }

    if (fruitX != null) {
      fruitActiveMsRemaining -= deltaMs;
      if (fruitActiveMsRemaining <= 0) {
        _despawnFruit(eaten: false);
      }
    } else {
      fruitSpawnCountdownMs -= deltaMs;
      if (fruitSpawnCountdownMs <= 0) {
        _spawnFruit();
      }
    }
  }

  void _spawnFruit() {
    if (_allGhostsEaten) return;
    // Preferimos poner la fruta sobre un punto normal que todavía no se
    // haya comido (así no se pierde ningún punto, solo cambia su forma
    // temporalmente). Si ya no quedan puntos, la ponemos sobre una celda
    // vacía cualquiera para que siempre haya oportunidad de activar el
    // modo "frightened" y terminar de atrapar a los fantasmas.
    final dotCells = <List<int>>[];
    for (int y = 0; y < kMapHeight; y++) {
      for (int x = 0; x < kMapWidth; x++) {
        if (GameMap.layout[y][x] == 2) dotCells.add([x, y]);
      }
    }

    List<int> chosen;
    bool onEmptyCell;
    if (dotCells.isNotEmpty) {
      chosen = dotCells[_rand.nextInt(dotCells.length)];
      onEmptyCell = false;
    } else {
      final emptyCells = <List<int>>[];
      for (int y = 0; y < kMapHeight; y++) {
        for (int x = 0; x < kMapWidth; x++) {
          if (GameMap.layout[y][x] == 0) emptyCells.add([x, y]);
        }
      }
      if (emptyCells.isEmpty) {
        // No hay dónde poner una fruta ahora mismo; se reintenta pronto.
        fruitSpawnCountdownMs = 500;
        return;
      }
      chosen = emptyCells[_rand.nextInt(emptyCells.length)];
      onEmptyCell = true;
    }

    fruitX = chosen[0];
    fruitY = chosen[1];
    _fruitOnEmptyCell = onEmptyCell;
    GameMap.layout[fruitY!][fruitX!] = 3;
    fruitActiveMsRemaining = Levels.fruitLifetimeForLevel(level);
  }

  void _despawnFruit({required bool eaten}) {
    if (fruitX == null) return;
    if (!eaten) {
      // Si nadie se la comió, la celda vuelve a lo que era antes: un punto
      // normal, o quedar vacía si no había ningún punto ahí.
      GameMap.layout[fruitY!][fruitX!] = _fruitOnEmptyCell ? 0 : 2;
    }
    fruitX = null;
    fruitY = null;
    fruitActiveMsRemaining = 0;
    fruitSpawnCountdownMs = kFruitSpawnIntervalMs;
  }

  void _activateFrightenedMode({bool superPower = false}) {
    final duration = superPower
        ? _frightenedDurationMs * 2
        : _frightenedDurationMs;
    if (superPower) {
      superPowerActive = true;
      _rainbowMs = 0;
      frightenedMsRemaining = duration;
      _frightenedMaxMs = duration;
    } else {
      if (frightenedMsRemaining < duration) {
        frightenedMsRemaining = duration;
      }
      if (!superPowerActive) {
        _frightenedMaxMs = duration;
      }
    }
    ghostComboCount = 0;
    for (final g in ghosts) {
      if (!g.isAlive) continue;
      g.mode = GhostMode.frightened;
      g.direction = _oppositeDirection(g.direction);
    }
  }

  /// Bonus especial por lograr 10 aciertos seguidos sin equivocarse:
  /// activa poder de doble duración, cambia a Pac-Man a modo arcoíris y
  /// reinicia el contador de combos a cero inmediatamente.
  void _activateSuperPower() {
    if (!_canActivateSuperPower) return;
    setState(() {
      quizStreak = 0;
      _activateFrightenedMode(superPower: true);
      SoundManager.instance.playSuperPower();
      HapticsManager.heavy();
      for (final c in const [
        Colors.yellow,
        Colors.redAccent,
        Colors.greenAccent,
        Colors.cyanAccent,
        Colors.pinkAccent,
      ]) {
        _spawnBurst(
          pacmanX,
          pacmanY,
          c,
          count: 9,
          speed: 3.5,
          lifeMs: 850,
          size: 0.08,
        );
      }
      _triggerScreenShake(intensity: 3.5, durationMs: 160);
      _spawnText(
        pacmanX + 0.5,
        pacmanY + 0.15,
        '🌈 ¡SÚPER PODER x2!',
        Colors.amberAccent,
        scale: 1.15,
        lifeMs: 1100,
      );
      _syncRenderData();
    });
    _frameNotifier.value++;
    _focusNode.requestFocus();
  }

  String _oppositeDirection(String d) {
    switch (d) {
      case 'up':
        return 'down';
      case 'down':
        return 'up';
      case 'left':
        return 'right';
      case 'right':
        return 'left';
      default:
        return d;
    }
  }

  /// El nivel se completa cuando no quedan puntos/frutas por comer Y,
  /// además, cada fantasma fue atrapado al menos una vez en este nivel.
  void _checkLevelComplete() {
    if (GameMap.countRemainingPellets() > 0) return;
    if (!ghosts.every((g) => g.eatenThisLevel)) return;

    gameRunning = false;
    _stopLoop();
    _handleCompletedMissions(MissionsManager.onLevelCleared(level));
    if (score > highScore) {
      highScore = score;
      unawaited(HighScoreStorage.saveIfHigher(score));
    }
    SoundManager.instance.playLevelComplete();
    HapticsManager.medium();
    showLevelCompleteDialog(
      context,
      level,
      score,
      () => unawaited(_handleNextLevelTransition()),
      quizStreak: quizStreak,
      onCustomize: _openCustomizeInGame,
      onDiploma: () => unawaited(
        showLifeSkillsDiplomaDialog(context, currentScore: score),
      ),
    );
  }

  void _checkGhostCollisions() {
    for (final g in ghosts) {
      if (!g.isAlive) continue; // comido y esperando para reaparecer
      final dx = (g.x - pacmanX).abs();
      final dy = (g.y - pacmanY).abs();
      if (dx < 0.5 && dy < 0.5) {
        if (g.mode == GhostMode.frightened) {
          final comboMultiplier = 1 << min(ghostComboCount, 3);
          final points = kGhostEatenPoints * comboMultiplier;
          ghostComboCount += 1;
          score += points;
          SoundManager.instance.playEatGhost();
          HapticsManager.medium();
          g.eatenThisLevel = true;
          _spawnBurst(
            g.x,
            g.y,
            g.color,
            count: 16,
            speed: 3.0,
            lifeMs: 650,
            size: 0.07,
          );
          _spawnText(
            g.x + 0.5,
            g.y + 0.2,
            comboMultiplier > 1 ? '+$points x$comboMultiplier!' : '+$points',
            comboMultiplier > 1 ? Colors.amberAccent : Colors.cyanAccent,
            scale: comboMultiplier > 1 ? 1.4 : 1.25,
            lifeMs: 950,
          );
          g.defeat();
          if (comboMultiplier >= 2) {
            _triggerScreenShake(
              intensity: comboMultiplier >= 4 ? 5.0 : 3.2,
              durationMs: 170,
            );
          }
          _turnGhostsCaught += 1;
          _handleCompletedMissions(
            MissionsManager.onGhostCaught(comboInPower: ghostComboCount),
          );
          if (_allGhostsEaten && fruitX != null) {
            _despawnFruit(eaten: false);
          }
          if (_allGhostsEaten) {
            giftX = null;
            giftY = null;
            giftActiveMsRemaining = 0;
          }
          _checkLevelComplete();
        } else if (invulnerableMsRemaining <= 0) {
          _handleHitOrShield();
        }
        break;
      }
    }
  }

  void _updateGhostWeapon(Ghost ghost, int deltaMs) {
    if (level < 4 || !ghost.isAlive) return;

    if (ghost.weaponMsRemaining > 0) {
      ghost.weaponMsRemaining -= deltaMs;
    }
    if (ghost.shotCooldownMs > 0) {
      ghost.shotCooldownMs -= deltaMs;
    }

    if (fruitX != null &&
        (ghost.x - fruitX!).abs() < 0.3 &&
        (ghost.y - fruitY!).abs() < 0.3) {
      ghost.weaponMsRemaining = kGhostWeaponDurationMs;
      _despawnFruit(eaten: false);
      _spawnText(
        ghost.x + 0.5,
        ghost.y + 0.2,
        '¡ARMADO!',
        Colors.redAccent,
        scale: 0.8,
        lifeMs: 700,
      );
    }

    if (ghost.weaponMsRemaining <= 0 || ghost.shotCooldownMs > 0) return;

    final dx = pacmanX - ghost.x;
    final dy = pacmanY - ghost.y;
    final distance = sqrt(dx * dx + dy * dy);
    if (distance == 0) return;

    final projectileSpeed = Levels.ghostProjectileSpeedForLevel(
      level,
      difficulty: _sessionDifficulty,
    );
    ghostProjectiles.add(
      GhostProjectile(
        x: ghost.x + 0.5,
        y: ghost.y + 0.5,
        velocityX: dx / distance * projectileSpeed,
        velocityY: dy / distance * projectileSpeed,
      ),
    );
    SoundManager.instance.playGhostShot();
    ghost.shotCooldownMs = kGhostShotCooldownMs;
  }

  void _updateGhostProjectiles(double dt) {
    for (final projectile in ghostProjectiles) {
      projectile.update(dt);
    }
    ghostProjectiles.removeWhere((projectile) {
      final x = projectile.x.floor();
      final y = projectile.y.floor();
      if (x < 0 ||
          x >= kMapWidth ||
          y < 0 ||
          y >= kMapHeight ||
          GameMap.isWall(x, y)) {
        return true;
      }

      final dx = projectile.x - (pacmanX + 0.5);
      final dy = projectile.y - (pacmanY + 0.5);
      if (dx * dx + dy * dy < 0.16) {
        if (invulnerableMsRemaining <= 0) {
          _handleHitOrShield();
        }
        return true;
      }
      return false;
    });
  }

  // --- Muerte de Pac-Man ----------------------------------------------

  void _handleHitOrShield() {
    if (hasChristmasShield) {
      hasChristmasShield = false;
      invulnerableMsRemaining = 1700;
      ghostProjectiles.clear();
      SoundManager.instance.playPower();
      HapticsManager.medium();
      _triggerScreenShake(intensity: 4.0, durationMs: 180);
      _spawnBurst(
        pacmanX,
        pacmanY,
        Colors.greenAccent,
        count: 16,
        speed: 3.0,
        lifeMs: 600,
        size: 0.07,
      );
      _spawnText(
        pacmanX + 0.5,
        pacmanY + 0.15,
        '🛡️ ¡ESCUDO!',
        Colors.greenAccent,
        scale: 1.05,
        lifeMs: 900,
      );
      return;
    }
    _triggerScreenShake(intensity: 5.5, durationMs: 220);
    _startDeath();
  }

  void _startDeath() {
    if (dying) return;
    dying = true;
    dyingMs = 0;
    lives -= 1; // el corazón se resta de inmediato
    ghostProjectiles.clear();
    SoundManager.instance.playDeath();
    HapticsManager.heavy();
  }

  void _updateDeath(int deltaMs) {
    dyingMs += deltaMs;
    if (dyingMs >= kDeathAnimMs) {
      _finishDeath();
    }
  }

  void _finishDeath() {
    if (lives <= 0) {
      // Game over: Pac-Man queda invisible detrás del diálogo.
      dyingMs = kDeathAnimMs;
      particles.clear();
      floatingTexts.clear();
      gameRunning = false;
      _stopLoop();
      SoundManager.instance.stopBackgroundMusic();
      if (_isTurnMode) {
        if (score > highScore) {
          highScore = score;
          unawaited(HighScoreStorage.saveIfHigher(score));
        }
        Navigator.of(context).pop(
          TurnResult(
            playerName: widget.turnPlayerName!,
            score: score,
            levelReached: level,
            ghostsCaught: _turnGhostsCaught,
            correctQuizzes: _turnCorrectQuizzes,
          ),
        );
        return;
      }
      unawaited(SavedGameStorage.clear());
      final isNewRecord = score > 0 && score > highScore;
      if (isNewRecord) {
        highScore = score;
        unawaited(HighScoreStorage.saveIfHigher(score));
      }
      final rank = SessionLeaderboard.record(
        playerName: AppSettings.playerName.isNotEmpty
            ? AppSettings.playerName
            : 'Jugador',
        score: score,
        levelReached: level,
        correctQuizzes: _turnCorrectQuizzes,
        modeLabel: 'Arcade',
      );
      showLoseDialog(
        context,
        score,
        resetGame,
        highScore: highScore,
        isNewRecord: isNewRecord,
        topSkill: _topSessionSkill,
        leaderboardRank: rank,
        onMenu: () => _returnToMenu(saveProgress: false),
        onDiploma: () => unawaited(
          showLifeSkillsDiplomaDialog(context, currentScore: score),
        ),
        onLeaderboard: () => unawaited(showLeaderboardDialog(context)),
      );
      return;
    }

    // Explosión de partículas en el lugar donde murió.
    _spawnBurst(
      pacmanX,
      pacmanY,
      kPacmanColor,
      count: 18,
      speed: 3.2,
      lifeMs: 700,
      size: 0.07,
    );

    dying = false;
    dyingMs = 0;
    paused = true;
    readyPauseMsRemaining = kReadyPauseMs;
    pacmanX = GameMap.pacmanStart[0];
    pacmanY = GameMap.pacmanStart[1];
    direction = 'right';
    nextDirection = 'right';
    facingAngle = 0;
    mouthOpenness = 0.15;
    _mouthPhase = 0;
    frightenedMsRemaining = 0;
    superPowerActive = false;
    _rainbowMs = 0;
    freezeGhostsMsRemaining = 0;
    _ghostCycleMs = 0;
    _pacmanTrail.clear();
    for (final g in ghosts) {
      g.reset(); // no borra eatenThisLevel: el progreso del nivel se conserva
    }
  }

  // ---------------------------------------------------------------------
  // Controles
  // ---------------------------------------------------------------------

  void changeDirection(String newDirection, {bool haptic = false}) {
    if (nextDirection != newDirection) {
      nextDirection = newDirection;
      if (haptic) {
        HapticsManager.selection();
      }
      // En modo Joystick actualizamos el resaltado de la flecha activa.
      if (AppSettings.controlMode == ControlMode.pad && mounted) {
        setState(() {});
      }
    }
  }

  void togglePause() {
    if (!gameRunning || _awaitingLandscapeStart || questionActive) return;
    HapticsManager.selection();
    setState(() {
      userPaused = !userPaused;
      _lastTickElapsed = null;
    });
    if (userPaused) {
      SoundManager.instance.stopBackgroundMusic();
    } else {
      SoundManager.instance.startBackgroundMusic();
    }
    _focusNode.requestFocus(); // para que las flechas sigan funcionando
  }

  /// Permite ajustar controles, nombre y accesibilidad desde la pausa
  /// manteniendo bloqueada la dificultad para evitar trampa en partida.
  Future<void> _openInGameSettings() async {
    final wasSwipe = AppSettings.controlMode == ControlMode.swipe;
    await showSettingsDialog(context, lockDifficulty: true);
    if (!mounted) return;
    final isNowSwipe = AppSettings.controlMode == ControlMode.swipe;
    setState(() {
      if (!wasSwipe && isNowSwipe) {
        _awaitingLandscapeStart = true;
        userPaused = false;
        _stopLoop();
        SoundManager.instance.stopBackgroundMusic();
      } else if (wasSwipe && !isNowSwipe) {
        _awaitingLandscapeStart = false;
      }
      _syncRenderData();
    });
    if (!AppSettings.musicEnabled) {
      SoundManager.instance.stopBackgroundMusic();
    } else if (!userPaused && !_awaitingLandscapeStart && gameRunning) {
      SoundManager.instance.startBackgroundMusic();
    }
    _applyOrientation();
    _frameNotifier.value++;
  }

  void _returnToMenu({bool saveProgress = true}) {
    SoundManager.instance.stopBackgroundMusic();
    if (score > highScore) {
      highScore = score;
      unawaited(HighScoreStorage.saveIfHigher(score));
    }
    if (_isTurnMode) {
      _stopLoop();
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(
          TurnResult(
            playerName: widget.turnPlayerName!,
            score: score,
            levelReached: level,
            ghostsCaught: _turnGhostsCaught,
            correctQuizzes: _turnCorrectQuizzes,
          ),
        );
      }
      return;
    }
    if (saveProgress &&
        gameRunning &&
        lives > 0 &&
        !_awaitingLandscapeStart) {
      unawaited(SavedGameStorage.save(_captureSavedState()));
    }
    _stopLoop();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void toggleMute() {
    HapticsManager.selection();
    setState(() => SoundManager.instance.toggleMuted());
    _focusNode.requestFocus();
  }

  void toggleMusic() {
    HapticsManager.selection();
    final next = !AppSettings.musicEnabled;
    unawaited(AppSettings.save(newMusicEnabled: next));
    if (next && gameRunning && !userPaused && !_awaitingLandscapeStart) {
      SoundManager.instance.startBackgroundMusic();
    }
    setState(() {});
    _focusNode.requestFocus();
  }

  String get _levelHint {
    final prefix = _isTurnMode ? 'Turno de ${widget.turnPlayerName} • ' : '';
    if (_allGhostsEaten) {
      return '$prefix¡Fantasmas derrotados! Come los puntos restantes para pasar de nivel';
    }
    if (level >= 4) {
      return '$prefix¡Portales dobles activos! Cuidado: los fantasmas disparan con la fruta';
    }
    if (level >= 3) {
      return '$prefix¡Usa los portales y vigila las paredes intermitentes!';
    }
    if (level == 2) return '${prefix}Nuevo laberinto: cambia tu ruta para escapar';
    return '${prefix}Come frutas y responde el reto para ganar poder y premios';
  }

  Future<void> _openCustomizeInGame() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CustomizePacmanScreen()),
    );
    if (!mounted) return;
    setState(() {
      _syncRenderData();
    });
    _frameNotifier.value++;
  }

  Future<void> _openMissionsPanel() async {
    if (gameRunning && !_awaitingLandscapeStart && !userPaused && !questionActive) {
      SoundManager.instance.stopBackgroundMusic();
      setState(() {
        userPaused = true;
        _lastTickElapsed = null;
      });
    }
    await showMissionsDialog(
      context,
      onOpenCustomize: _openCustomizeInGame,
    );
    if (mounted) {
      setState(() {});
    }
  }

  Widget _buildActiveMissionChip() {
    final mission = MissionsManager.activeMission;
    final highContrast = AppSettings.highContrast;
    final chip = mission == null
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: highContrast ? Colors.black : const Color(0xFF102418),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.greenAccent.withAlpha(highContrast ? 255 : 160),
              ),
            ),
            child: const Text(
              '🎯 Misiones ✓',
              style: TextStyle(
                color: Colors.greenAccent,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          )
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: highContrast ? Colors.black : const Color(0xFF141B34),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: mission.color.withAlpha(highContrast ? 255 : 155),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(mission.icon, color: mission.color, size: 12.5),
                const SizedBox(width: 4),
                Text(
                  '${mission.title} ${mission.progress}/${mission.target}',
                  style: TextStyle(
                    color: mission.color,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          );

    return Tooltip(
      message: 'Ver todas las misiones',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openMissionsPanel,
          borderRadius: BorderRadius.circular(14),
          child: chip,
        ),
      ),
    );
  }

  Widget _buildGhostProgressChip() {
    final eatenCount = ghosts.where((g) => g.eatenThisLevel).length;
    final allCaught = eatenCount == ghosts.length;
    final accent = allCaught ? Colors.greenAccent : Colors.cyanAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF101B35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withAlpha(140)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Fantasmas',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 7),
          for (final g in ghosts)
            Container(
              width: 11,
              height: 11,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: g.eatenThisLevel ? g.color : Colors.transparent,
                border: Border.all(color: g.color, width: 1.7),
              ),
              child: g.eatenThisLevel
                  ? const Icon(Icons.check, size: 7.5, color: Colors.black)
                  : null,
            ),
          const SizedBox(width: 3),
          Text(
            '$eatenCount/${ghosts.length}',
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComboOrSuperPower({bool compact = false}) {
    if (quizStreak >= kSuperPowerComboTarget && gameRunning) {
      return Semantics(
        button: true,
        label: 'Activar Súper Poder de doble duración',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _canActivateSuperPower ? _activateSuperPower : null,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 9 : 11,
                vertical: compact ? 4 : 5,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFFD54F),
                    Color(0xFFFF4081),
                    Color(0xFF00E5FF),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amberAccent.withAlpha(140),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: Color(0xFF07101F),
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    compact ? 'PODER x2' : 'SÚPER PODER x2',
                    style: const TextStyle(
                      color: Color(0xFF07101F),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (quizStreak >= 1) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 8,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: Colors.deepOrangeAccent.withAlpha(38),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orangeAccent.withAlpha(160)),
        ),
        child: Text(
          '🔥 $quizStreak/$kSuperPowerComboTarget',
          style: TextStyle(
            color: Colors.orangeAccent,
            fontSize: compact ? 11 : 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  void _nextChristmasSong() {
    HapticsManager.selection();
    SoundManager.instance.nextTrack(previewIfPaused: userPaused);
    setState(() {});
  }

  Widget _buildGiftStatusBadges() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        if (freezeGhostsMsRemaining > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(205),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.cyanAccent, width: 1.4),
            ),
            child: Text(
              '❄️ CONGELADOS ${(freezeGhostsMsRemaining / 1000).toStringAsFixed(1)}s',
              style: const TextStyle(
                color: Colors.cyanAccent,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        if (hasChristmasShield)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(205),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.greenAccent, width: 1.4),
            ),
            child: const Text(
              '🛡️ Escudo listo',
              style: TextStyle(
                color: Colors.greenAccent,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPowerBar() {
    final maxMs = max(1, _frightenedMaxMs);
    final progress = (frightenedMsRemaining / maxMs).clamp(0.0, 1.0);
    final warning = frightenedMsRemaining <= kFrightenedFlashStartMs;
    final barColor = warning
        ? Colors.orangeAccent
        : (superPowerActive
              ? HSVColor.fromAHSV(
                  1.0,
                  (_rainbowMs * 0.30) % 360.0,
                  0.85,
                  1.0,
                ).toColor()
              : Colors.cyanAccent);
    final seconds = (frightenedMsRemaining / 1000).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(190),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: barColor.withAlpha(210), width: 1.4),
      ),
      child: Row(
        children: [
          Icon(
            superPowerActive ? Icons.auto_awesome_rounded : Icons.bolt_rounded,
            color: barColor,
            size: 14,
          ),
          if (superPowerActive) ...[
            const SizedBox(width: 4),
            Text(
              'SÚPER x2',
              style: TextStyle(
                color: barColor,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
          const SizedBox(width: 5),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: Colors.white24,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${seconds}s',
            style: TextStyle(
              color: barColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _directionLabel(String dir) {
    switch (dir) {
      case 'up':
        return 'Mover arriba';
      case 'down':
        return 'Mover abajo';
      case 'left':
        return 'Mover izquierda';
      case 'right':
        return 'Mover derecha';
      default:
        return dir;
    }
  }

  Widget _directionButton(String dir, IconData icon, double size) {
    final canControl = gameRunning && !userPaused && !questionActive;
    final active = nextDirection == dir && canControl;
    final highContrast = AppSettings.highContrast;
    return Semantics(
      button: true,
      label: _directionLabel(dir),
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: active
              ? (highContrast ? const Color(0xFF0D47A1) : const Color(0xFF1F3E7A))
              : (highContrast ? Colors.black : const Color(0xFF162B56)),
          shape: CircleBorder(
            side: BorderSide(
              color: active
                  ? Colors.yellow
                  : (highContrast ? Colors.cyanAccent : const Color(0xFF42A5F5)),
              width: highContrast ? 2.4 : 2.0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            // Responde al instante al tocar (sin esperar a levantar el dedo).
            onTapDown: canControl
                ? (_) => changeDirection(dir, haptic: true)
                : null,
            onTap: canControl ? () => changeDirection(dir) : null,
            child: Icon(icon, color: Colors.yellow, size: size * 0.72),
          ),
        ),
      ),
    );
  }

  void _onSwipeStart(DragStartDetails _) {
    _panAccumulated = Offset.zero;
  }

  void _onSwipeUpdate(DragUpdateDetails details) {
    if (!gameRunning ||
        _awaitingLandscapeStart ||
        userPaused ||
        questionActive) {
      return;
    }
    _panAccumulated += details.delta;
    const threshold = 20.0;
    if (_panAccumulated.distance < threshold) return;

    String swipedDir;
    if (_panAccumulated.dx.abs() > _panAccumulated.dy.abs()) {
      swipedDir = _panAccumulated.dx > 0 ? 'right' : 'left';
    } else {
      swipedDir = _panAccumulated.dy > 0 ? 'down' : 'up';
    }
    changeDirection(swipedDir, haptic: true);
    _swipeFeedbackDir = swipedDir;
    _swipeFeedbackMs = 340;
    // Reiniciamos el acumulador para permitir giros encadenados sin soltar.
    _panAccumulated = Offset.zero;
  }

  void _onSwipeEnd(DragEndDetails _) {
    _panAccumulated = Offset.zero;
  }

  Widget _touchControls(double availableHeight) {
    final size = (availableHeight * 0.105).clamp(48.0, 64.0);
    const gap = 4.0;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: _onSwipeStart,
      onPanUpdate: _onSwipeUpdate,
      onPanEnd: _onSwipeEnd,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [_directionButton('up', Icons.keyboard_arrow_up, size)],
          ),
          const SizedBox(height: gap),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _directionButton('left', Icons.keyboard_arrow_left, size),
              const SizedBox(width: gap),
              SizedBox(
                width: size,
                height: size,
                child: const Icon(
                  Icons.circle,
                  color: Color(0xFF263238),
                  size: 22,
                ),
              ),
              const SizedBox(width: gap),
              _directionButton('right', Icons.keyboard_arrow_right, size),
            ],
          ),
          const SizedBox(height: gap),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _directionButton('down', Icons.keyboard_arrow_down, size),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLandscapeHud() {
    final isMuted = SoundManager.instance.muted;
    final musicOn = AppSettings.musicEnabled;
    final hudRow = Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF101B35),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.cyanAccent.withAlpha(120)),
          ),
          child: Text(
            _isTurnMode ? 'N$level • ${widget.turnPlayerName}' : 'N$level',
            style: const TextStyle(
              color: Colors.cyanAccent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF101B35),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.yellow.withAlpha(120)),
          ),
          child: Text(
            'Score: $score',
            style: const TextStyle(
              color: Colors.yellow,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            lives,
            (_) => const Icon(
              Icons.favorite,
              color: Colors.redAccent,
              size: 16,
            ),
          ),
        ),
        const Spacer(),
        _buildGhostProgressChip(),
        const SizedBox(width: 6),
        _buildActiveMissionChip(),
        if (quizStreak >= 1) ...[
          const SizedBox(width: 6),
          _buildComboOrSuperPower(compact: true),
        ],
        const Spacer(),
        if (!_isTurnMode) ...[
          _compactHudIcon(
            icon: Icons.refresh_rounded,
            tooltip: 'Reiniciar',
            onPressed: resetGame,
          ),
          const SizedBox(width: 6),
        ],
        _compactHudIcon(
          icon: userPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
          tooltip: userPaused ? 'Continuar' : 'Pausar',
          onPressed: togglePause,
        ),
        const SizedBox(width: 6),
        _compactHudIcon(
          icon: musicOn ? Icons.music_note_rounded : Icons.music_off_rounded,
          tooltip: musicOn ? 'Silenciar música' : 'Activar música navideña',
          color: musicOn ? Colors.greenAccent : Colors.white54,
          onPressed: toggleMusic,
        ),
        const SizedBox(width: 6),
        _compactHudIcon(
          icon: isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          tooltip: isMuted ? 'Activar sonido' : 'Silenciar sonido',
          color: isMuted ? Colors.white54 : Colors.yellow,
          onPressed: toggleMute,
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 3),
      child: LayoutBuilder(
        builder: (context, hudConstraints) {
          const minHudWidth = 1060.0;
          if (hudConstraints.maxWidth < minHudWidth) {
            return FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(width: minHudWidth, child: hudRow),
            );
          }
          return hudRow;
        },
      ),
    );
  }

  Widget _buildLandscapeStartPrompt(BoxConstraints constraints) {
    final isLandscape = constraints.maxWidth > constraints.maxHeight;
    final isCompactHeight = constraints.maxHeight < 420;
    final isResuming = widget.savedState != null;
    final highContrast = AppSettings.highContrast;

    return Container(
      color: highContrast ? Colors.black : const Color(0xFF050812),
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: 20,
            vertical: isCompactHeight ? 10 : 20,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              padding: EdgeInsets.all(isCompactHeight ? 16 : 22),
              decoration: BoxDecoration(
                color: highContrast ? Colors.black : const Color(0xFF0C152B),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: Colors.cyanAccent.withAlpha(highContrast ? 255 : 190),
                  width: highContrast ? 2.6 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withAlpha(50),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: isCompactHeight ? 52 : 66,
                      height: isCompactHeight ? 52 : 66,
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withAlpha(28),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.cyanAccent,
                          width: 1.8,
                        ),
                      ),
                      child: Icon(
                        Icons.screen_rotation_rounded,
                        color: Colors.cyanAccent,
                        size: isCompactHeight ? 28 : 34,
                      ),
                    ),
                  ),
                  SizedBox(height: isCompactHeight ? 10 : 14),
                  const Text(
                    'Modo Horizontal',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.yellow,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  SizedBox(height: isCompactHeight ? 6 : 10),
                  const Text(
                    'Por favor girar el teléfono horizontal para una mejor experiencia',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                  SizedBox(height: isCompactHeight ? 8 : 12),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: (isLandscape
                                ? Colors.greenAccent
                                : Colors.amberAccent)
                            .withAlpha(28),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (isLandscape
                                  ? Colors.greenAccent
                                  : Colors.amberAccent)
                              .withAlpha(150),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isLandscape
                                ? Icons.check_circle_outline_rounded
                                : Icons.rotate_90_degrees_cw_rounded,
                            color: isLandscape
                                ? Colors.greenAccent
                                : Colors.amberAccent,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              isLandscape
                                  ? (isResuming
                                        ? '¡Listo! Nivel $level • Score: $score'
                                        : '¡Pantalla horizontal lista!')
                                  : 'Gira el dispositivo y pulsa Empezar',
                              style: TextStyle(
                                color: isLandscape
                                    ? Colors.greenAccent
                                    : Colors.amberAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: isCompactHeight ? 12 : 18),
                  SizedBox(
                    height: isCompactHeight ? 44 : 50,
                    child: ElevatedButton(
                      onPressed: _confirmLandscapeStart,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.yellow,
                        foregroundColor: const Color(0xFF07101F),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 8,
                        shadowColor: Colors.orangeAccent,
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded, size: 24),
                            SizedBox(width: 6),
                            Text(
                              'Empezar',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => _returnToMenu(saveProgress: false),
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      size: 16,
                      color: highContrast ? Colors.white : Colors.white60,
                    ),
                    label: Text(
                      'Volver al menú',
                      style: TextStyle(
                        color: highContrast ? Colors.white : Colors.white60,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _compactHudIcon({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Color color = Colors.yellow,
  }) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 36,
        height: 34,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: color,
            side: BorderSide(color: Colors.blue.shade300),
            backgroundColor: const Color(0xFF101B35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Icon(icon, size: 18),
        ),
      ),
    );
  }

  Widget _buildBoardWidget({required bool horizontalMargin}) {
    final themeBorder = PacmanCustomization.selectedTheme.wallBorderColor;
    return AspectRatio(
      aspectRatio: kMapWidth / kMapHeight,
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: horizontalMargin ? 10 : 6,
          vertical: horizontalMargin ? 0 : 2,
        ),
        decoration: BoxDecoration(
          border: Border.all(
            color: AppSettings.highContrast ? Colors.cyanAccent : themeBorder,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(9),
          boxShadow: [
            BoxShadow(
              color: themeBorder.withAlpha(65),
              blurRadius: 16,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: ValueListenableBuilder<int>(
                  valueListenable: _frameNotifier,
                  builder: (context, _, child) {
                    if (_shakeMsRemaining <= 0) return child!;
                    final phase = _shakeMsRemaining / 18.0;
                    final amp =
                        _shakeIntensity * (_shakeMsRemaining / 220.0).clamp(0.0, 1.0);
                    return Transform.translate(
                      offset: Offset(sin(phase * 3.1) * amp, cos(phase * 2.7) * amp),
                      child: child,
                    );
                  },
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _painter,
                    isComplex: true,
                    willChange: true,
                  ),
                ),
              ),
              ValueListenableBuilder<int>(
                valueListenable: _frameNotifier,
                builder: (context, _, _) {
                  if (_swipeFeedbackMs > 0 &&
                      _swipeFeedbackDir != null &&
                      AppSettings.controlMode == ControlMode.swipe &&
                      !userPaused &&
                      gameRunning) {
                    final opacity = (_swipeFeedbackMs / 340.0).clamp(0.0, 1.0);
                    final (align, icon) = switch (_swipeFeedbackDir) {
                      'up' => (Alignment.topCenter, Icons.keyboard_arrow_up_rounded),
                      'down' => (
                        Alignment.bottomCenter,
                        Icons.keyboard_arrow_down_rounded,
                      ),
                      'left' => (
                        Alignment.centerLeft,
                        Icons.keyboard_arrow_left_rounded,
                      ),
                      _ => (
                        Alignment.centerRight,
                        Icons.keyboard_arrow_right_rounded,
                      ),
                    };
                    return IgnorePointer(
                      child: Align(
                        alignment: align,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Opacity(
                            opacity: opacity * 0.85,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black.withAlpha(140),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.cyanAccent,
                                  width: 1.6,
                                ),
                              ),
                              child: Icon(
                                icon,
                                color: Colors.yellow,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              ValueListenableBuilder<int>(
                valueListenable: _frameNotifier,
                builder: (context, _, _) {
                  if (countdownMsRemaining > 0 &&
                      !userPaused &&
                      !questionActive &&
                      gameRunning) {
                    return IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(185),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.yellow, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.yellow.withAlpha(70),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'NIVEL $level',
                                style: const TextStyle(
                                  color: Colors.cyanAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2,
                                ),
                              ),
                              Text(
                                '${((countdownMsRemaining - 1) ~/ 550) + 1}',
                                style: const TextStyle(
                                  color: Colors.yellow,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  height: 1.05,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  if (!userPaused &&
                      !questionActive &&
                      gameRunning &&
                      (frightenedMsRemaining > 0 ||
                          freezeGhostsMsRemaining > 0 ||
                          hasChristmasShield)) {
                    return Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                        child: IgnorePointer(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (frightenedMsRemaining > 0) _buildPowerBar(),
                              if (freezeGhostsMsRemaining > 0 ||
                                  hasChristmasShield) ...[
                                if (frightenedMsRemaining > 0)
                                  const SizedBox(height: 4),
                                _buildGiftStatusBadges(),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              if (userPaused)
                Container(
                  color: Colors.black.withAlpha(AppSettings.highContrast ? 230 : 195),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.pause_circle_filled,
                                color: Colors.yellow,
                                size: 22,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'PAUSA',
                                style: TextStyle(
                                  color: Colors.yellow,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 3.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: togglePause,
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 16,
                                ),
                                label: const Text('Continuar'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.yellow,
                                  foregroundColor: const Color(0xFF07101F),
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _openCustomizeInGame,
                                icon: const Icon(
                                  Icons.palette_rounded,
                                  size: 15,
                                  color: Colors.amberAccent,
                                ),
                                label: Text(
                                  PacmanCustomization.hasUnseenReward
                                      ? 'Personalizar 🎁'
                                      : 'Personalizar',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.amberAccent,
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  side: BorderSide(
                                    color: Colors.amberAccent.withAlpha(
                                      PacmanCustomization.hasUnseenReward ||
                                              AppSettings.highContrast
                                          ? 255
                                          : 170,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _openMissionsPanel,
                                icon: const Icon(
                                  Icons.track_changes_rounded,
                                  size: 15,
                                  color: Colors.greenAccent,
                                ),
                                label: const Text('Misiones'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.greenAccent,
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  side: BorderSide(
                                    color: Colors.greenAccent.withAlpha(
                                      AppSettings.highContrast ? 255 : 170,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _openInGameSettings,
                                icon: const Icon(
                                  Icons.tune_rounded,
                                  size: 15,
                                  color: Colors.cyanAccent,
                                ),
                                label: const Text('Ajustes'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.cyanAccent,
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  side: BorderSide(
                                    color: Colors.cyanAccent.withAlpha(
                                      AppSettings.highContrast ? 255 : 170,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _returnToMenu,
                                icon: Icon(
                                  _isTurnMode
                                      ? Icons.flag_rounded
                                      : Icons.home_rounded,
                                  size: 15,
                                ),
                                label: Text(_isTurnMode ? 'Terminar turno' : 'Menú'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  side: BorderSide(
                                    color: AppSettings.highContrast
                                        ? Colors.white
                                        : Colors.white54,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ],
                          ),
                          if (AppSettings.musicEnabled) ...[
                            const SizedBox(height: 7),
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _nextChristmasSong,
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF101B35),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.greenAccent.withAlpha(165),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.music_note_rounded,
                                        color: Colors.greenAccent,
                                        size: 13.5,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          SoundManager
                                              .instance
                                              .currentTrackTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'Siguiente ⏭️',
                                        style: TextStyle(
                                          color: Colors.greenAccent,
                                          fontSize: 10.5,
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
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSwipeMode = AppSettings.controlMode == ControlMode.swipe;

    return PopScope(
      // Evita que un gesto "Atrás" accidental en Android cierre la partida;
      // en su lugar pausa de forma segura para que el usuario decida.
      canPop: !gameRunning || _awaitingLandscapeStart,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (gameRunning &&
            !_awaitingLandscapeStart &&
            !userPaused &&
            !questionActive) {
          setState(() {
            userPaused = true;
            _lastTickElapsed = null;
          });
        }
      },
      child: KeyboardListener(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: (KeyEvent event) {
          if (event is! KeyDownEvent) return;
          final key = event.logicalKey;

          if (_awaitingLandscapeStart) {
            if (key == LogicalKeyboardKey.enter ||
                key == LogicalKeyboardKey.space) {
              _confirmLandscapeStart();
            }
            return;
          }

          if (key == LogicalKeyboardKey.space ||
              key == LogicalKeyboardKey.keyP ||
              key == LogicalKeyboardKey.escape) {
            togglePause();
            return;
          }

          if (!gameRunning || userPaused || questionActive) return;

          if (key == LogicalKeyboardKey.keyE && _canActivateSuperPower) {
            _activateSuperPower();
            return;
          }

          if (key == LogicalKeyboardKey.arrowRight) {
            changeDirection('right');
          } else if (key == LogicalKeyboardKey.arrowLeft) {
            changeDirection('left');
          } else if (key == LogicalKeyboardKey.arrowUp) {
            changeDirection('up');
          } else if (key == LogicalKeyboardKey.arrowDown) {
            changeDirection('down');
          }
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (isSwipeMode && _awaitingLandscapeStart) {
                  return _buildLandscapeStartPrompt(constraints);
                }

                if (isSwipeMode) {
                // Modo horizontal (deslizar en cualquier zona de la pantalla).
                return Column(
                  children: [
                    _buildLandscapeHud(),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: _onSwipeStart,
                        onPanUpdate: _onSwipeUpdate,
                        onPanEnd: _onSwipeEnd,
                        child: Center(
                          child: _buildBoardWidget(horizontalMargin: false),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 3),
                      child: Text(
                        'Desliza en cualquier parte para girar • $_levelHint',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 10.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                );
              }

              // Modo vertical clásico con Joystick / Pad táctil deslizable.
              return Column(
                children: [
                  ScoreDisplay(
                    level: level,
                    score: score,
                    lives: lives,
                    isPaused: userPaused,
                    isMuted: SoundManager.instance.muted,
                    isMusicEnabled: AppSettings.musicEnabled,
                    turnPlayerName: widget.turnPlayerName,
                    onReset: _isTurnMode ? null : resetGame,
                    onTogglePause: togglePause,
                    onToggleMute: toggleMute,
                    onToggleMusic: toggleMusic,
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: _onSwipeStart,
                      onPanUpdate: _onSwipeUpdate,
                      onPanEnd: _onSwipeEnd,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 500,
                            maxHeight: 420,
                          ),
                          child: _buildBoardWidget(horizontalMargin: true),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _buildGhostProgressChip(),
                              _buildActiveMissionChip(),
                              if (quizStreak >= 1) _buildComboOrSuperPower(),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 2,
                          ),
                          child: Text(
                            _levelHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        _touchControls(constraints.maxHeight),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Text(
                            'Usa el joystick o desliza • P para pausar',
                            style: TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
      ),
    );
  }
}
