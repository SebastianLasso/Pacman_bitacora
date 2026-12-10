import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'customize_pacman_screen.dart';
import 'developer_about_dialog.dart';
import 'game_screen.dart';
import 'high_score_storage.dart';
import 'lightning_challenge_screen.dart';
import 'multiplayer_screen.dart';
import 'onboarding_screen.dart';
import 'pacman_avatar_painter.dart';
import 'pacman_customization.dart';
import 'saved_game_storage.dart';
import 'session_leaderboard.dart';
import 'settings_dialog.dart';
import 'skills_progress_screen.dart';
import 'skills_progress_storage.dart';

class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _highScore = HighScoreStorage.cachedHighScore;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _loadHighScore();
  }

  Future<void> _loadHighScore() async {
    final loaded = await HighScoreStorage.loadHighScore();
    await SkillsProgressStorage.load();
    await AppSettings.load();
    if (mounted) {
      setState(() => _highScore = loaded);
    }
  }

  Future<void> _openSettings() async {
    await showSettingsDialog(
      context,
      lockDifficulty: SavedGameStorage.hasSavedGame,
    );
    if (mounted) setState(() {});
  }

  Future<void> _openHowToPlay() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const OnboardingScreen(isReplay: true),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _startGame() async {
    final saved = SavedGameStorage.cached;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GameScreen(savedState: saved),
      ),
    );
    if (mounted) {
      setState(() {});
    }
    await _loadHighScore();
  }

  Future<void> _openSkillsProgress() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const SkillsProgressScreen()),
    );
    await _loadHighScore();
  }

  Future<void> _openCustomizePacman() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const CustomizePacmanScreen()),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openMultiplayer() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const MultiplayerScreen()),
    );
    await _loadHighScore();
  }

  Future<void> _openLightningChallenge() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const LightningChallengeScreen(),
      ),
    );
    await _loadHighScore();
  }

  @override
  Widget build(BuildContext context) {
    final playerName = AppSettings.playerName;
    final greeting = playerName.isNotEmpty
        ? '¡Hola, $playerName!'
        : '¡El laberinto te espera!';
    final savedGame = SavedGameStorage.cached;
    final hasSavedGame = savedGame != null;
    final highContrast = AppSettings.highContrast;

    return Scaffold(
      backgroundColor: highContrast ? Colors.black : const Color(0xFF050812),
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _AnimatedPacman(
                        controller: _controller,
                        highContrast: highContrast,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'PAC-VIDA',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.yellow,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 6,
                          shadows: [
                            Shadow(color: Colors.orange, blurRadius: 20),
                          ],
                        ),
                      ),
                      if (PacmanCustomization.selectedTheme ==
                          MazeTheme.christmas) ...[
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF14532D).withAlpha(180),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFEF5350),
                            ),
                          ),
                          child: const Text(
                            '🎄 Edición Navidad',
                            style: TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        greeting,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                  Text(
                    'Come los puntos, consigue frutas y escapa de los fantasmas.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: highContrast ? Colors.white : Colors.white70,
                      height: 1.4,
                    ),
                  ),
                  if (_highScore > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF132245),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.amberAccent.withAlpha(160),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.emoji_events_rounded,
                            color: Colors.amberAccent,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Récord: $_highScore',
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  _FeatureCard(
                    icon: Icons.psychology_rounded,
                    color: Colors.greenAccent,
                    title: 'Habilidades para la Vida',
                    description:
                        'Responde casos reales en frutas para activar el poder y ganar vidas.',
                    highContrast: highContrast,
                  ),
                  const SizedBox(height: 7),
                  _FeatureCard(
                    icon: Icons.touch_app_rounded,
                    color: Colors.cyanAccent,
                    title: 'Controles táctiles y retos',
                    description:
                        'Desliza o usa el pad en laberintos con puertas móviles.',
                    highContrast: highContrast,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _startGame,
                      icon: const Icon(
                        Icons.play_arrow_rounded,
                        color: Color(0xFF07101F),
                        size: 28,
                      ),
                      label: Text(
                        hasSavedGame ? 'CONTINUAR' : 'JUGAR',
                        style: const TextStyle(
                          color: Color(0xFF07101F),
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.yellow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 10,
                        shadowColor: Colors.orangeAccent,
                      ),
                    ),
                  ),
                  if (hasSavedGame) ...[
                    const SizedBox(height: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.bookmark_rounded,
                          color: Colors.amberAccent,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Partida en pausa • Nivel ${savedGame.level} • Score: ${savedGame.score}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: OutlinedButton(
                            onPressed: _openSkillsProgress,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              side: BorderSide(
                                color: Colors.greenAccent.withAlpha(
                                  highContrast ? 255 : 150,
                                ),
                              ),
                              backgroundColor: highContrast
                                  ? Colors.black
                                  : const Color(0xFF0F1B35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.workspace_premium_rounded,
                                    color: Colors.greenAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    SkillsProgressStorage.practicedSkillsCount >
                                            0
                                        ? 'Mis Habilidades (${SkillsProgressStorage.masteredSkillsCount}/10)'
                                        : 'Mis Habilidades',
                                    style: const TextStyle(
                                      color: Colors.greenAccent,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: OutlinedButton(
                            onPressed: _openCustomizePacman,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              side: BorderSide(
                                color: Colors.amberAccent.withAlpha(
                                  PacmanCustomization.hasUnseenReward ||
                                          highContrast
                                      ? 255
                                      : 170,
                                ),
                                width: PacmanCustomization.hasUnseenReward
                                    ? 1.8
                                    : 1.0,
                              ),
                              backgroundColor: PacmanCustomization.hasUnseenReward
                                  ? Colors.amberAccent.withAlpha(28)
                                  : (highContrast
                                        ? Colors.black
                                        : const Color(0xFF0F1B35)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.palette_rounded,
                                    color: Colors.amberAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${PacmanCustomization.hasUnseenReward ? 'Personalizar 🎁' : 'Personalizar'} (${PacmanCustomization.unlockedItemsCount}/${PacmanCustomization.totalUnlockableItems})',
                                    style: const TextStyle(
                                      color: Colors.amberAccent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: OutlinedButton(
                            onPressed: _openMultiplayer,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              side: BorderSide(
                                color: Colors.cyanAccent.withAlpha(
                                  highContrast ? 255 : 140,
                                ),
                              ),
                              backgroundColor: highContrast
                                  ? Colors.black
                                  : const Color(0xFF0F1B35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.groups_rounded,
                                    color: Colors.cyanAccent,
                                    size: 18,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Reto por Turnos',
                                    style: TextStyle(
                                      color: Colors.cyanAccent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 40,
                          child: OutlinedButton(
                            onPressed: _openLightningChallenge,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              side: BorderSide(
                                color: Colors.orangeAccent.withAlpha(
                                  highContrast ? 255 : 165,
                                ),
                              ),
                              backgroundColor: highContrast
                                  ? Colors.black
                                  : const Color(0xFF0F1B35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.bolt_rounded,
                                    color: Colors.orangeAccent,
                                    size: 18,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Reto Relámpago ⚡',
                                    style: TextStyle(
                                      color: Colors.orangeAccent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${AppSettings.controlMode.label} (${AppSettings.controlMode.orientationLabel}) • Ritmo: ${AppSettings.difficulty.label}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: highContrast ? Colors.white70 : Colors.white38,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
            Positioned(
              top: 8,
              left: 10,
              child: Builder(
                builder: (context) {
                  final wide = MediaQuery.sizeOf(context).width >= 430;
                  return Semantics(
                    button: true,
                    label: 'Acerca del desarrollador $kDeveloperName',
                    child: Tooltip(
                      message: 'Acerca del desarrollador',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => showDeveloperAboutDialog(context),
                          borderRadius: BorderRadius.circular(24),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: wide ? 176 : 124,
                            ),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(4, 4, 9, 4),
                              decoration: BoxDecoration(
                                color: highContrast
                                    ? Colors.black
                                    : const Color(0xFF101B35).withAlpha(235),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.amberAccent.withAlpha(
                                    highContrast ? 255 : 175,
                                  ),
                                  width: highContrast ? 1.8 : 1.3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amberAccent.withAlpha(38),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    padding: const EdgeInsets.all(1.5),
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.amberAccent,
                                          Colors.cyanAccent,
                                        ],
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: Image.asset(
                                        kDeveloperPhotoAsset,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          color: const Color(0xFF132245),
                                          alignment: Alignment.center,
                                          child: const Icon(
                                            Icons.person_rounded,
                                            color: Colors.yellow,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          wide ? 'Desarrollado por' : 'Autor',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: highContrast
                                                ? Colors.cyanAccent
                                                : Colors.white70,
                                            fontSize: 8.8,
                                            fontWeight: FontWeight.w700,
                                            height: 1.05,
                                          ),
                                        ),
                                        Text(
                                          wide ? kDeveloperName : 'Sebastián',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.yellow,
                                            fontSize: 10.8,
                                            fontWeight: FontWeight.w900,
                                            height: 1.15,
                                          ),
                                        ),
                                      ],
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
            Positioned(
              top: 8,
              right: 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => showLeaderboardDialog(context),
                    tooltip: 'Top 5 puntajes',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 36,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF101B35),
                      side: BorderSide(
                        color: Colors.amberAccent.withAlpha(125),
                      ),
                    ),
                    icon: const Icon(
                      Icons.leaderboard_rounded,
                      color: Colors.amberAccent,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: _openHowToPlay,
                    tooltip: 'Cómo jugar',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 36,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF101B35),
                      side: BorderSide(color: Colors.cyanAccent.withAlpha(110)),
                    ),
                    icon: const Icon(
                      Icons.help_outline_rounded,
                      color: Colors.cyanAccent,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: _openSettings,
                    tooltip: 'Ajustes',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 36,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF101B35),
                      side: BorderSide(color: Colors.yellow.withAlpha(110)),
                    ),
                    icon: const Icon(
                      Icons.tune_rounded,
                      color: Colors.yellow,
                      size: 18,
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

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final bool highContrast;

  const _FeatureCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    this.highContrast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: highContrast ? const Color(0xFF0A1020) : const Color(0xFF111A30),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withAlpha(highContrast ? 235 : 85),
          width: highContrast ? 1.8 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    color: highContrast ? Colors.white : Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedPacman extends StatelessWidget {
  final AnimationController controller;
  final bool highContrast;

  const _AnimatedPacman({
    required this.controller,
    this.highContrast = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return PacmanAvatarPreview(
          size: 72,
          mouthOpen: controller.value,
          colorSkin: PacmanCustomization.selectedColor,
          hat: PacmanCustomization.selectedHat,
          mask: PacmanCustomization.selectedMask,
          highContrast: highContrast,
          showSnowBackdrop:
              PacmanCustomization.selectedTheme.festiveSnow && !highContrast,
        );
      },
    );
  }
}
