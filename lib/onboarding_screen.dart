import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'haptics_manager.dart';
import 'pacman_avatar_painter.dart';
import 'pacman_customization.dart';
import 'saved_game_storage.dart';
import 'start_screen.dart';

/// Tutorial animado interactivo que recibe al usuario antes del menú principal.
/// Permite omitir al instante para ir al menú, o avanzar paso a paso con
/// animaciones de juego, botones, Súper Poder x2, logros y personalización.
class OnboardingScreen extends StatefulWidget {
  /// Si es `true`, se abrió desde el botón "¿Cómo jugar?" del menú principal
  /// y al finalizar o omitir simplemente regresa al menú (`Navigator.pop`).
  final bool isReplay;

  const OnboardingScreen({super.key, this.isReplay = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const int _totalSteps = 8;

  late final PageController _pageController;
  late final AnimationController _animController;
  late final TextEditingController _nameController;

  int _currentPage = 0;
  late bool _showingWelcome;
  late GameDifficulty _difficulty;
  late ControlMode _controlMode;
  late bool _largeText;
  late bool _highContrast;
  late bool _haptics;
  late bool _musicEnabled;

  @override
  void initState() {
    super.initState();
    _showingWelcome = !widget.isReplay;
    _pageController = PageController();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4800),
    )..repeat();
    _nameController = TextEditingController(text: AppSettings.playerName);
    _difficulty = AppSettings.difficulty;
    _controlMode = AppSettings.controlMode;
    _largeText = AppSettings.largeText;
    _highContrast = AppSettings.highContrast;
    _haptics = AppSettings.hapticsEnabled;
    _musicEnabled = AppSettings.musicEnabled;
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _skipToMenu() {
    HapticsManager.selection();
    _exitToMenu();
  }

  void _finishTutorial() {
    HapticsManager.medium();
    final lockDifficulty = SavedGameStorage.hasSavedGame;
    unawaited(
      AppSettings.save(
        newDifficulty: lockDifficulty ? null : _difficulty,
        newControlMode: _controlMode,
        newLargeText: _largeText,
        newHighContrast: _highContrast,
        newHapticsEnabled: _haptics,
        newMusicEnabled: _musicEnabled,
        newPlayerName: _nameController.text,
      ),
    );
    _exitToMenu();
  }

  void _exitToMenu() {
    if (widget.isReplay && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const StartScreen()),
    );
  }

  void _nextPage() {
    HapticsManager.selection();
    if (_currentPage < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishTutorial();
    }
  }

  void _prevPage() {
    if (_currentPage <= 0) return;
    HapticsManager.selection();
    _pageController.previousPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _applyQuickSetting({
    GameDifficulty? difficulty,
    ControlMode? controlMode,
    bool? largeText,
    bool? highContrast,
    bool? haptics,
    bool? musicEnabled,
  }) {
    final lockDifficulty = SavedGameStorage.hasSavedGame;
    setState(() {
      if (difficulty != null && !lockDifficulty) _difficulty = difficulty;
      if (controlMode != null) _controlMode = controlMode;
      if (largeText != null) _largeText = largeText;
      if (highContrast != null) _highContrast = highContrast;
      if (haptics != null) _haptics = haptics;
      if (musicEnabled != null) _musicEnabled = musicEnabled;
    });
    unawaited(
      AppSettings.save(
        newDifficulty: lockDifficulty ? null : _difficulty,
        newControlMode: _controlMode,
        newLargeText: _largeText,
        newHighContrast: _highContrast,
        newHapticsEnabled: _haptics,
        newMusicEnabled: _musicEnabled,
        newPlayerName: _nameController.text,
      ),
    );
    if (_haptics) {
      HapticsManager.selection();
    }
  }

  void _startTutorialFromWelcome() {
    HapticsManager.selection();
    setState(() {
      _showingWelcome = false;
      _currentPage = 0;
    });
  }

  Widget _buildWelcomeScreen(bool highContrast) {
    final savedName = AppSettings.playerName;
    final welcomeTitle = savedName.isNotEmpty
        ? '¡Bienvenido de nuevo, $savedName!'
        : '¡Bienvenido a PAC-VIDA!';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: BoxDecoration(
              color: highContrast ? Colors.black : const Color(0xFF0C152B),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.yellow.withAlpha(highContrast ? 255 : 195),
                width: highContrast ? 2.6 : 2.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.yellow.withAlpha(50),
                  blurRadius: 26,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Escena de bienvenida animada con Pac-Man saludando y fantasmitas
                SizedBox(
                  height: 88,
                  child: AnimatedBuilder(
                    animation: _animController,
                    builder: (context, _) {
                      return CustomPaint(
                        size: Size.infinite,
                        painter: _WelcomePacmanPainter(
                          progress: _animController.value,
                          highContrast: highContrast,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'PAC-VIDA',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.yellow,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 5,
                    shadows: [
                      Shadow(color: Colors.orange, blurRadius: 18),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  welcomeTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Recorre 5 laberintos navideños con regalos sorpresa, cumple misiones para personalizar a Pac-Man y prueba Reto por Turnos o Reto Relámpago ⚡.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: highContrast ? Colors.white : Colors.white70,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _startTutorialFromWelcome,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      foregroundColor: const Color(0xFF07101F),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      elevation: 10,
                      shadowColor: Colors.orangeAccent,
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_stories_rounded, size: 22),
                          SizedBox(width: 8),
                          Text(
                            'Ver tutorial animado',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: _skipToMenu,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      side: BorderSide(
                        color: highContrast
                            ? Colors.cyanAccent
                            : Colors.white38,
                        width: highContrast ? 1.8 : 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.skip_next_rounded, size: 20),
                          SizedBox(width: 6),
                          Text(
                            'Omitir e ir al menú',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final highContrast = _highContrast;
    final bgColor = highContrast ? Colors.black : const Color(0xFF050812);
    final isLast = _currentPage == _totalSteps - 1;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: _showingWelcome
            ? _buildWelcomeScreen(highContrast)
            : Column(
          children: [
            // Barra superior: progreso + botón Omitir siempre visible
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: highContrast
                          ? const Color(0xFF101828)
                          : const Color(0xFF101B35),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.cyanAccent.withAlpha(
                          highContrast ? 255 : 150,
                        ),
                        width: highContrast ? 1.6 : 1.1,
                      ),
                    ),
                    child: Text(
                      'Paso ${_currentPage + 1} de $_totalSteps',
                      style: const TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _skipToMenu,
                    icon: const Icon(Icons.skip_next_rounded, size: 18),
                    label: const Text(
                      'Omitir',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: highContrast
                          ? Colors.yellow
                          : Colors.white70,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Páginas animadas del tutorial
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                children: [
                  _buildSlide1Gameplay(highContrast),
                  _buildSlide2ControlsAndButtons(highContrast),
                  _buildSlide3FruitChallenges(highContrast),
                  _buildSlide4SuperPower(highContrast),
                  _buildSlide5Achievements(highContrast),
                  _buildSlide6MissionsAndCustomize(highContrast),
                  _buildSlide7SpecialModes(highContrast),
                  _buildSlide8ProfileSettings(highContrast),
                ],
              ),
            ),

            // Indicadores + botones Anterior / Siguiente
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (int i = 0; i < _totalSteps; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: i == _currentPage ? 24 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _currentPage
                                  ? Colors.yellow
                                  : (highContrast
                                        ? Colors.white54
                                        : Colors.white24),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (_currentPage > 0) ...[
                          Expanded(
                            child: SizedBox(
                              height: 46,
                              child: OutlinedButton.icon(
                                onPressed: _prevPage,
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 18,
                                ),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Anterior',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: highContrast
                                        ? Colors.cyanAccent
                                        : Colors.white38,
                                    width: highContrast ? 1.8 : 1.2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: _nextPage,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.yellow,
                                foregroundColor: const Color(0xFF07101F),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 8,
                                shadowColor: Colors.orangeAccent,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      isLast
                                          ? (widget.isReplay
                                                ? 'Guardar y volver'
                                                : '¡Listo, ir al menú!')
                                          : 'Siguiente',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      isLast
                                          ? Icons.play_arrow_rounded
                                          : Icons.arrow_forward_rounded,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slideContainer({
    required bool highContrast,
    required Color accent,
    required String title,
    required String subtitle,
    required Widget visual,
    required List<Widget> details,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: highContrast ? Colors.black : const Color(0xFF0B1429),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: accent.withAlpha(highContrast ? 255 : 170),
                    width: highContrast ? 2.4 : 1.7,
                  ),
                  boxShadow: [
                    BoxShadow(color: accent.withAlpha(45), blurRadius: 20),
                  ],
                ),
                child: visual,
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: highContrast ? Colors.yellow : accent,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: highContrast ? Colors.white : Colors.white70,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              ...details,
            ],
          ),
        ),
      ),
    );
  }

  Widget _tipRow({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
    required bool highContrast,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: highContrast ? const Color(0xFF0E1626) : const Color(0xFF101B35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withAlpha(highContrast ? 230 : 95),
          width: highContrast ? 1.6 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    color: highContrast ? Colors.white : Colors.white70,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------
  // Paso 1: Cómo se juega (Animación de laberinto con Pac-Man)
  // -------------------------------------------------------------------
  Widget _buildSlide1Gameplay(bool highContrast) {
    return _slideContainer(
      highContrast: highContrast,
      accent: Colors.yellow,
      title: '¡Bienvenido a Pac-Vida!',
      subtitle:
          'Recorre el laberinto, come puntos amarillos y derrota a todos los fantasmas para pasar de nivel.',
      visual: SizedBox(
        height: 135,
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            return CustomPaint(
              size: Size.infinite,
              painter: _GameplayDemoPainter(
                progress: _animController.value,
                highContrast: highContrast,
              ),
            );
          },
        ),
      ),
      details: [
        _tipRow(
          icon: Icons.circle,
          color: Colors.yellow,
          title: '5 mapas, frutas y Regalo Navideño 🎁',
          body:
              'Hay 5 laberintos (los mapas 4 y 5 tienen portales dobles) y el Regalo 🎁 congela fantasmas ❄️ o da Escudo 🛡️.',
          highContrast: highContrast,
        ),
        _tipRow(
          icon: Icons.flag_rounded,
          color: Colors.cyanAccent,
          title: 'Fantasmas con IA propia y Modo Infinito',
          body:
              'Cada fantasma tiene su estrategia y al atraparlos sus ojos vuelven a base. ¡Domina los 5 mapas para entrar al Modo Infinito!',
          highContrast: highContrast,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------
  // Paso 2: Controles y qué hace cada botón
  // -------------------------------------------------------------------
  Widget _buildSlide2ControlsAndButtons(bool highContrast) {
    return _slideContainer(
      highContrast: highContrast,
      accent: Colors.cyanAccent,
      title: 'Controles y botones del juego',
      subtitle:
          'Mueve a Pac-Man con el Joystick o deslizando el dedo, y usa los botones del tablero cuando los necesites.',
      visual: SizedBox(
        height: 126,
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            return _ControlsDemoVisual(
              progress: _animController.value,
              highContrast: highContrast,
            );
          },
        ),
      ),
      details: [
        _tipRow(
          icon: Icons.pause_rounded,
          color: Colors.yellow,
          title: 'Pausar y Menú (con Continuar)',
          body:
              'Desde PAUSA puedes cambiar de villancico ⏭️, ver Misiones, estrenar premios en Personalizar o volver al Menú con CONTINUAR.',
          highContrast: highContrast,
        ),
        _tipRow(
          icon: Icons.refresh_rounded,
          color: Colors.cyanAccent,
          title: 'Música, Top 5, Ajustes y Autor',
          body:
              '🎵 elige entre 3 villancicos con cascabeles, 📊 revisa el Top 5 en el menú, ⚙️ ajusta controles/accesibilidad y toca la foto de la esquina para conocer al autor.',
          highContrast: highContrast,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------
  // Paso 3: Frutas y retos de Habilidades para la Vida
  // -------------------------------------------------------------------
  Widget _buildSlide3FruitChallenges(bool highContrast) {
    return _slideContainer(
      highContrast: highContrast,
      accent: Colors.greenAccent,
      title: 'Frutas = Retos de Vida',
      subtitle:
          'Al comer una fruta el juego se pausa seguro y te presenta un caso real para elegir A, B o C.',
      visual: SizedBox(
        height: 136,
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            return _FruitQuizDemoVisual(
              progress: _animController.value,
              highContrast: highContrast,
            );
          },
        ),
      ),
      details: [
        _tipRow(
          icon: Icons.bolt_rounded,
          color: Colors.greenAccent,
          title: 'Si aciertas: ¡Activas el poder!',
          body:
              'Los fantasmas se vuelven azules y puedes comerlos en combo (+200, +400, +800) sumando racha.',
          highContrast: highContrast,
        ),
        _tipRow(
          icon: Icons.shield_rounded,
          color: Colors.orangeAccent,
          title: 'Si fallas: escudo protector',
          body:
              'Recibes un consejo útil y una breve inmunidad al volver al tablero para que nunca pierdas injustamente.',
          highContrast: highContrast,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------
  // Paso 4: Botón especial de rachas — SÚPER PODER x2
  // -------------------------------------------------------------------
  Widget _buildSlide4SuperPower(bool highContrast) {
    return _slideContainer(
      highContrast: highContrast,
      accent: Colors.amberAccent,
      title: 'Botón especial: SÚPER PODER x2',
      subtitle:
          'Cada acierto seguido suma a tu racha 🔥. Al llegar a 10 aciertos sin error se desbloquea tu poder especial.',
      visual: SizedBox(
        height: 138,
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            return _SuperPowerDemoVisual(
              progress: _animController.value,
              highContrast: highContrast,
            );
          },
        ),
      ),
      details: [
        _tipRow(
          icon: Icons.local_fire_department_rounded,
          color: Colors.orangeAccent,
          title: 'Acumula 10 aciertos seguidos',
          body:
              'Verás el contador 🔥 subir en pantalla. Además, cada acierto seguido desde el segundo te da puntos bonus.',
          highContrast: highContrast,
        ),
        _tipRow(
          icon: Icons.auto_awesome_rounded,
          color: Colors.amberAccent,
          title: 'Actívalo cuando quieras',
          body:
              'Toca el botón SÚPER PODER x2 (o tecla E): Pac-Man deja una estela arcoíris y el poder dura el doble.',
          highContrast: highContrast,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------
  // Paso 5: Logros, medallas y Mis Habilidades
  // -------------------------------------------------------------------
  Widget _buildSlide5Achievements(bool highContrast) {
    return _slideContainer(
      highContrast: highContrast,
      accent: Colors.purpleAccent,
      title: 'Logros y Mis Habilidades',
      subtitle:
          'Domina las 10 Habilidades para la Vida (OMS), desbloquea medallas con su significado y gana vidas extra.',
      visual: SizedBox(
        height: 138,
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            return _AchievementsDemoVisual(
              progress: _animController.value,
              highContrast: highContrast,
            );
          },
        ),
      ),
      details: [
        _tipRow(
          icon: Icons.workspace_premium_rounded,
          color: Colors.amberAccent,
          title: 'Medallas, Diploma PNG y Tu fortaleza hoy',
          body:
              'Bronce 🥉, Plata 🥈 y Oro 🥇 por habilidad. Descarga tu Diploma Pac-Vida y mira cuál fue tu fortaleza al terminar.',
          highContrast: highContrast,
        ),
        _tipRow(
          icon: Icons.leaderboard_rounded,
          color: Colors.pinkAccent,
          title: 'Top 5 de la sesión y retos bonus',
          body:
              'Gana +1 vida ❤️ o +150 pts en retos bonus y clasifica en el Top 5 desde cualquier modo de juego.',
          highContrast: highContrast,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------
  // Paso 6: Retos, misiones y taller Personalizar Pac-Man
  // -------------------------------------------------------------------
  Widget _buildSlide6MissionsAndCustomize(bool highContrast) {
    return _slideContainer(
      highContrast: highContrast,
      accent: Colors.amberAccent,
      title: 'Retos, Misiones y Personalizar',
      subtitle:
          'Acierta retos de frutas y cumple misiones en partida para ganar sombreros, máscaras, colores y temas para Pac-Man.',
      visual: SizedBox(
        height: 146,
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            return _MissionsAndCustomizeDemoVisual(
              progress: _animController.value,
              highContrast: highContrast,
            );
          },
        ),
      ),
      details: [
        _tipRow(
          icon: Icons.track_changes_rounded,
          color: Colors.cyanAccent,
          title: 'Misiones rápidas en cada partida',
          body:
              'Toca el chip de misión en pantalla para ver las 6 misiones, sus puntos bonus y los premios que desbloquean.',
          highContrast: highContrast,
        ),
        _tipRow(
          icon: Icons.palette_rounded,
          color: Colors.amberAccent,
          title: 'Personaliza a Pac-Man por mérito',
          body:
              'Desbloquea colores, sombreros, máscaras y temas jugando bien; incluso puedes estrenarlos desde PAUSA o al subir de nivel.',
          highContrast: highContrast,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------
  // Paso 7: Modos especiales — Reto por Turnos y Reto Relámpago ⚡
  // -------------------------------------------------------------------
  Widget _buildSlide7SpecialModes(bool highContrast) {
    return _slideContainer(
      highContrast: highContrast,
      accent: Colors.orangeAccent,
      title: 'Modos: Turnos y Relámpago ⚡',
      subtitle:
          'Además del modo Arcade clásico, el menú trae dos modos especiales para competir con amigos o entrenar contra reloj.',
      visual: SizedBox(
        height: 146,
        child: AnimatedBuilder(
          animation: _animController,
          builder: (context, _) {
            return _SpecialModesDemoVisual(
              progress: _animController.value,
              highContrast: highContrast,
            );
          },
        ),
      ),
      details: [
        _tipRow(
          icon: Icons.groups_rounded,
          color: Colors.cyanAccent,
          title: 'Reto por Turnos (2 a 4 jugadores)',
          body:
              'Jueguen por turnos en el mismo dispositivo con la misma dificultad (1 o 3 vidas), relevo por jugador y Podio Final 🥇🥈🥉.',
          highContrast: highContrast,
        ),
        _tipRow(
          icon: Icons.bolt_rounded,
          color: Colors.orangeAccent,
          title: 'Reto Relámpago ⚡ (5 casos contra reloj)',
          body:
              'Responde 5 retos en 15 s cada uno para ganar bonus por velocidad, medallas, premios para Pac-Man y subir al Top 5.',
          highContrast: highContrast,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------
  // Paso 8: Personaliza tu nombre, controles y accesibilidad
  // -------------------------------------------------------------------
  Widget _buildSlide8ProfileSettings(bool highContrast) {
    final trimmedName = _nameController.text.trim();
    final previewGreeting = trimmedName.isNotEmpty
        ? '¡Hola, $trimmedName! Todo listo para jugar'
        : 'Personaliza tu perfil (también puedes cambiarlo en Ajustes)';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: highContrast ? Colors.black : const Color(0xFF0C152B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.cyanAccent.withAlpha(highContrast ? 255 : 185),
                width: highContrast ? 2.4 : 1.7,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.cyanAccent.withAlpha(40),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Personaliza tu experiencia',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.yellow,
                    fontSize: 18.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  previewGreeting,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: trimmedName.isNotEmpty
                        ? Colors.greenAccent
                        : (highContrast ? Colors.white : Colors.white70),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),

                // Nombre
                TextField(
                  controller: _nameController,
                  maxLength: 18,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  decoration: InputDecoration(
                    labelText: 'Tu nombre (opcional)',
                    labelStyle: TextStyle(
                      color: highContrast ? Colors.yellow : Colors.white70,
                      fontSize: 12.5,
                    ),
                    hintText: 'Ej. "Alex"',
                    hintStyle: const TextStyle(color: Colors.white38),
                    counterText: '',
                    isDense: true,
                    prefixIcon: const Icon(
                      Icons.person_rounded,
                      color: Colors.cyanAccent,
                      size: 19,
                    ),
                    filled: true,
                    fillColor: highContrast
                        ? const Color(0xFF101828)
                        : const Color(0xFF132245),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: highContrast ? Colors.white : Colors.white24,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: highContrast ? Colors.white70 : Colors.white24,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Colors.cyanAccent,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Modo de control
                Text(
                  'Modo de control',
                  style: TextStyle(
                    color: highContrast ? Colors.white : Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    for (final mode in ControlMode.values) ...[
                      Expanded(
                        child: _QuickSelectCard(
                          icon: mode == ControlMode.swipe
                              ? Icons.screen_rotation_rounded
                              : Icons.gamepad_rounded,
                          title: mode.label,
                          subtitle: mode.orientationLabel,
                          accent: mode == ControlMode.swipe
                              ? Colors.cyanAccent
                              : Colors.yellow,
                          selected: _controlMode == mode,
                          highContrast: highContrast,
                          onTap: () => _applyQuickSetting(controlMode: mode),
                        ),
                      ),
                      if (mode != ControlMode.values.last)
                        const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 9),

                // Ritmo del juego
                Builder(
                  builder: (context) {
                    final lockDifficulty = SavedGameStorage.hasSavedGame;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Ritmo del juego',
                              style: TextStyle(
                                color: highContrast
                                    ? Colors.white
                                    : Colors.white70,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (lockDifficulty) ...[
                              const SizedBox(width: 6),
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
                                child: Opacity(
                                  opacity: lockDifficulty && _difficulty != diff
                                      ? 0.42
                                      : 1.0,
                                  child: InkWell(
                                    onTap: lockDifficulty
                                        ? null
                                        : () => _applyQuickSetting(
                                            difficulty: diff,
                                          ),
                                    borderRadius: BorderRadius.circular(11),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 7,
                                        horizontal: 4,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: _difficulty == diff
                                            ? Colors.yellow.withAlpha(42)
                                            : (highContrast
                                                  ? const Color(0xFF101828)
                                                  : const Color(0xFF132245)),
                                        borderRadius: BorderRadius.circular(11),
                                        border: Border.all(
                                          color: _difficulty == diff
                                              ? Colors.yellow
                                              : (highContrast
                                                    ? Colors.white54
                                                    : Colors.white24),
                                          width: _difficulty == diff ? 1.8 : 1,
                                        ),
                                      ),
                                      child: Text(
                                        diff.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: _difficulty == diff
                                              ? Colors.yellow
                                              : (highContrast
                                                    ? Colors.white
                                                    : Colors.white70),
                                          fontSize: 12,
                                          fontWeight: _difficulty == diff
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (diff != GameDifficulty.values.last)
                                const SizedBox(width: 6),
                            ],
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),

                // Accesibilidad y vibración
                _QuickToggle(
                  icon: Icons.text_fields_rounded,
                  title: 'Texto grande',
                  value: _largeText,
                  highContrast: highContrast,
                  onChanged: (v) => _applyQuickSetting(largeText: v),
                ),
                _QuickToggle(
                  icon: Icons.contrast_rounded,
                  title: 'Alto contraste',
                  value: _highContrast,
                  highContrast: highContrast,
                  onChanged: (v) => _applyQuickSetting(highContrast: v),
                ),
                _QuickToggle(
                  icon: Icons.vibration_rounded,
                  title: 'Vibración táctil',
                  value: _haptics,
                  highContrast: highContrast,
                  onChanged: (v) => _applyQuickSetting(haptics: v),
                ),
                _QuickToggle(
                  icon: Icons.music_note_rounded,
                  title: 'Música navideña',
                  value: _musicEnabled,
                  highContrast: highContrast,
                  onChanged: (v) => _applyQuickSetting(musicEnabled: v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickSelectCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final bool selected;
  final bool highContrast;
  final VoidCallback onTap;

  const _QuickSelectCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.selected,
    required this.highContrast,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? accent.withAlpha(38)
              : (highContrast
                    ? const Color(0xFF101828)
                    : const Color(0xFF132245)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? accent
                : (highContrast ? Colors.white54 : Colors.white24),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? accent : Colors.white70, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? accent : Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? accent.withAlpha(225)
                          : (highContrast ? Colors.white70 : Colors.white54),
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

class _QuickToggle extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool value;
  final bool highContrast;
  final ValueChanged<bool> onChanged;

  const _QuickToggle({
    required this.icon,
    required this.title,
    required this.value,
    required this.highContrast,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.cyanAccent, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: highContrast ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          activeThumbColor: Colors.yellow,
          activeTrackColor: Colors.yellow.withAlpha(95),
        ),
      ],
    );
  }
}

// =========================================================================
// Animaciones personalizadas de cada paso del tutorial
// =========================================================================

/// Escena de bienvenida con un Pac-Man alegre comiendo destellos acompañado
/// por los fantasmas de colores antes de entrar al tutorial.
class _WelcomePacmanPainter extends CustomPainter {
  final double progress;
  final bool highContrast;

  _WelcomePacmanPainter({required this.progress, required this.highContrast});

  @override
  void paint(Canvas canvas, Size size) {
    if (!highContrast) {
      drawFestiveSnow(
        canvas,
        size,
        (progress * 4800).round(),
        count: 14,
        opacityScale: 0.7,
      );
    }
    final centerY = size.height * 0.56;
    final pacCenter = Offset(size.width * 0.34, centerY);
    final pacRadius = min(size.height * 0.36, 36.0);
    final bounce = sin(progress * 2 * pi * 2) * 3.5;

    // Resplandor detrás de Pac-Man
    canvas.drawCircle(
      Offset(pacCenter.dx, pacCenter.dy + bounce),
      pacRadius * 1.28,
      Paint()
        ..color = Colors.yellow.withAlpha(65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Pac-Man animado
    final mouth = 0.08 + 0.42 * ((sin(progress * 2 * pi * 6) + 1) / 2);
    final pacRect = Rect.fromCircle(
      center: Offset(pacCenter.dx, pacCenter.dy + bounce),
      radius: pacRadius,
    );
    canvas.drawArc(
      pacRect,
      mouth,
      2 * pi - mouth * 2,
      true,
      Paint()..color = Colors.yellow,
    );
    if (highContrast) {
      canvas.drawArc(
        pacRect,
        mouth,
        2 * pi - mouth * 2,
        true,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
    // Ojo alegre con brillo
    final eyeCenter = Offset(
      pacCenter.dx + pacRadius * 0.16,
      pacCenter.dy + bounce - pacRadius * 0.44,
    );
    canvas.drawCircle(eyeCenter, pacRadius * 0.15, Paint()..color = Colors.black);
    canvas.drawCircle(
      eyeCenter + Offset(-pacRadius * 0.04, -pacRadius * 0.04),
      pacRadius * 0.05,
      Paint()..color = Colors.white,
    );

    // Puntitos dorados y 3 fantasmitas amistosos flotando a la derecha
    final dotX = pacCenter.dx + pacRadius + 16;
    canvas.drawCircle(
      Offset(dotX, centerY),
      4.5,
      Paint()..color = highContrast ? const Color(0xFFFFFF8D) : Colors.yellow,
    );
    canvas.drawCircle(
      Offset(dotX + 16, centerY),
      4.5,
      Paint()..color = highContrast ? const Color(0xFFFFFF8D) : Colors.yellow,
    );

    const ghostColors = [
      Colors.redAccent,
      Color(0xFFFF69B4),
      Color(0xFF00E5FF),
    ];
    for (int i = 0; i < ghostColors.length; i++) {
      final gx = dotX + 42 + i * 32.0;
      if (gx > size.width - 18) break;
      final gy = centerY + sin(progress * 2 * pi * 2 + i * 1.1) * 5.0;
      const r = 13.0;
      final path = Path()
        ..moveTo(gx - r, gy + r)
        ..lineTo(gx - r, gy)
        ..arcTo(Rect.fromCircle(center: Offset(gx, gy), radius: r), pi, pi, false)
        ..lineTo(gx + r, gy + r)
        ..lineTo(gx + r * 0.45, gy + r * 0.68)
        ..lineTo(gx, gy + r)
        ..lineTo(gx - r * 0.45, gy + r * 0.68)
        ..close();
      canvas.drawPath(path, Paint()..color = ghostColors[i]);
      if (highContrast) {
        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
      canvas.drawCircle(
        Offset(gx - 4.2, gy - 2),
        2.8,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(gx + 4.2, gy - 2),
        2.8,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(gx - 5.0, gy - 2),
        1.4,
        Paint()..color = Colors.black,
      );
      canvas.drawCircle(
        Offset(gx + 3.4, gy - 2),
        1.4,
        Paint()..color = Colors.black,
      );
      drawSantaHatOnGhost(canvas, Offset(gx, gy - r), r * 0.9);
    }
  }

  @override
  bool shouldRepaint(covariant _WelcomePacmanPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.highContrast != highContrast;
}

/// Paso 1: Mini-pasillo animado donde Pac-Man come puntos, toma una fruta,
/// asusta a los fantasmas y atrapa uno sumando +200.
class _GameplayDemoPainter extends CustomPainter {
  final double progress;
  final bool highContrast;

  _GameplayDemoPainter({required this.progress, required this.highContrast});

  @override
  void paint(Canvas canvas, Size size) {
    final topWall = Rect.fromLTWH(8, 12, size.width - 16, 12);
    final bottomWall = Rect.fromLTWH(8, size.height - 24, size.width - 16, 12);
    final wallPaint = Paint()
      ..color = highContrast
          ? const Color(0xFF0D47A1)
          : const Color(0xFF1565C0);
    final borderPaint = Paint()
      ..color = highContrast
          ? const Color(0xFF80D8FF)
          : const Color(0xFF42A5F5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = highContrast ? 2.4 : 1.6;

    for (final w in [topWall, bottomWall]) {
      final rr = RRect.fromRectAndRadius(w, const Radius.circular(5));
      canvas.drawRRect(rr, wallPaint);
      canvas.drawRRect(rr, borderPaint);
    }

    final laneY = size.height / 2;
    final leftX = 28.0;
    final rightX = size.width - 28.0;
    final fruitX = leftX + (rightX - leftX) * 0.62;

    // Fase 0.0..0.52: Pac-Man avanza a la derecha comiendo puntos hacia la fruta.
    // Fase 0.52..0.92: Con poder activo, gira y persigue/atrapa al fantasma azul.
    // Fase 0.92..1.0: Pausa breve de celebración (+200!).
    final powered = progress >= 0.52;
    final ghostCaught = progress >= 0.80;

    final double pacX;
    final bool facingRight;
    if (!powered) {
      final t = (progress / 0.52).clamp(0.0, 1.0);
      pacX = leftX + (fruitX - leftX) * t;
      facingRight = true;
    } else {
      final t = ((progress - 0.52) / 0.36).clamp(0.0, 1.0);
      pacX = fruitX - (fruitX - (leftX + 26)) * t;
      facingRight = false;
    }

    // Puntos amarillos en el pasillo
    const dotCount = 5;
    for (int i = 0; i < dotCount; i++) {
      final dx = leftX + (fruitX - leftX) * ((i + 0.5) / (dotCount + 0.4));
      final eaten = powered || pacX >= dx;
      if (!eaten) {
        canvas.drawCircle(
          Offset(dx, laneY),
          highContrast ? 4.8 : 4.0,
          Paint()
            ..color = highContrast ? const Color(0xFFFFFF8D) : Colors.yellow,
        );
      }
    }

    // Fruta pulsante antes de comerla
    if (!powered) {
      final pulse = 1.0 + 0.14 * sin(progress * 20);
      final r = 9.0 * pulse;
      canvas.drawCircle(
        Offset(fruitX, laneY),
        r * 1.45,
        Paint()
          ..color = Colors.redAccent.withAlpha(65)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(Offset(fruitX, laneY), r, Paint()..color = Colors.red);
      canvas.drawLine(
        Offset(fruitX, laneY - r),
        Offset(fruitX + 3, laneY - r - 6),
        Paint()
          ..color = const Color(0xFF8D6E63)
          ..strokeWidth = 2,
      );
      canvas.drawCircle(
        Offset(fruitX + 6, laneY - r - 5),
        3.2,
        Paint()..color = Colors.greenAccent,
      );
    }

    // Fantasmas (uno que Pac-Man atrapa y otro que huye)
    final double ghost1X = !powered
        ? rightX - 10 - (rightX - fruitX - 30) * (progress / 0.52)
        : (leftX + 28) + (1.0 - ((progress - 0.52) / 0.28).clamp(0.0, 1.0)) * 45;
    if (!ghostCaught) {
      _drawMiniGhost(
        canvas,
        Offset(ghost1X, laneY),
        14,
        powered ? const Color(0xFF1E88E5) : Colors.redAccent,
        frightened: powered,
      );
    }
    _drawMiniGhost(
      canvas,
      Offset(rightX - 14, laneY),
      13,
      powered ? const Color(0xFF1E88E5) : const Color(0xFF00E5FF),
      frightened: powered,
    );

    // Pac-Man animado
    final mouth = 0.08 + 0.55 * ((sin(progress * 38) + 1) / 2);
    final pacRect = Rect.fromCircle(center: Offset(pacX, laneY), radius: 15);
    canvas.save();
    canvas.translate(pacX, laneY);
    if (!facingRight) canvas.rotate(pi);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: 15),
      mouth,
      2 * pi - mouth * 2,
      true,
      Paint()..color = Colors.yellow,
    );
    if (highContrast) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 15),
        mouth,
        2 * pi - mouth * 2,
        true,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
    canvas.restore();
    // Ojo
    canvas.drawCircle(
      Offset(pacRect.center.dx + (facingRight ? 3 : -3), pacRect.center.dy - 6),
      2.3,
      Paint()..color = Colors.black,
    );

    // Textos flotantes (+PODER y +200!)
    if (powered && progress < 0.72) {
      _drawBadgeText(
        canvas,
        Offset(fruitX, laneY - 26),
        '¡PODER!',
        Colors.cyanAccent,
      );
    }
    if (ghostCaught) {
      _drawBadgeText(
        canvas,
        Offset(pacX, laneY - 26),
        '+200!',
        Colors.amberAccent,
      );
    }
  }

  void _drawMiniGhost(
    Canvas canvas,
    Offset center,
    double r,
    Color color, {
    required bool frightened,
  }) {
    final path = Path()
      ..moveTo(center.dx - r, center.dy + r)
      ..lineTo(center.dx - r, center.dy)
      ..arcTo(
        Rect.fromCircle(center: center, radius: r),
        pi,
        pi,
        false,
      )
      ..lineTo(center.dx + r, center.dy + r)
      ..lineTo(center.dx + r * 0.45, center.dy + r * 0.68)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r * 0.45, center.dy + r * 0.68)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    if (highContrast) {
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    }
    final eyeColor = frightened ? Colors.white : Colors.white;
    canvas.drawCircle(
      Offset(center.dx - r * 0.34, center.dy - r * 0.15),
      frightened ? 2.2 : 3.0,
      Paint()..color = eyeColor,
    );
    canvas.drawCircle(
      Offset(center.dx + r * 0.34, center.dy - r * 0.15),
      frightened ? 2.2 : 3.0,
      Paint()..color = eyeColor,
    );
    if (!frightened) {
      canvas.drawCircle(
        Offset(center.dx - r * 0.38, center.dy - r * 0.15),
        1.4,
        Paint()..color = Colors.black,
      );
      canvas.drawCircle(
        Offset(center.dx + r * 0.30, center.dy - r * 0.15),
        1.4,
        Paint()..color = Colors.black,
      );
    }
    drawSantaHatOnGhost(canvas, Offset(center.dx, center.dy - r), r * 0.88);
  }

  void _drawBadgeText(Canvas canvas, Offset center, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _GameplayDemoPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.highContrast != highContrast;
}

/// Paso 2: Demostración animada del Joystick vertical y Deslizar horizontal.
class _ControlsDemoVisual extends StatelessWidget {
  final double progress;
  final bool highContrast;

  const _ControlsDemoVisual({
    required this.progress,
    required this.highContrast,
  });

  @override
  Widget build(BuildContext context) {
    final activeDir = ((progress * 4).floor()) % 4; // 0: up, 1: right, 2: down, 3: left
    final swipeT = (progress * 2) % 1.0;

    return Row(
      children: [
        // Joystick vertical animado
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _padArrow(Icons.keyboard_arrow_up, activeDir == 0),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _padArrow(Icons.keyboard_arrow_left, activeDir == 3),
                  const SizedBox(width: 24),
                  _padArrow(Icons.keyboard_arrow_right, activeDir == 1),
                ],
              ),
              const SizedBox(height: 3),
              _padArrow(Icons.keyboard_arrow_down, activeDir == 2),
              const SizedBox(height: 5),
              const Text(
                'Joystick (Vertical)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.yellow,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 1,
          height: 92,
          color: highContrast ? Colors.white54 : Colors.white12,
        ),
        // Deslizar horizontal animado
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 96,
                height: 62,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 92,
                      height: 54,
                      decoration: BoxDecoration(
                        color: const Color(0xFF132245),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.cyanAccent,
                          width: 1.6,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16 + swipeT * 46,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withAlpha(55),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.cyanAccent),
                        ),
                        child: const Icon(
                          Icons.touch_app_rounded,
                          color: Colors.cyanAccent,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Deslizar (Horizontal)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.cyanAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _padArrow(IconData icon, bool active) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? Colors.yellow : const Color(0xFF162B56),
        border: Border.all(
          color: active ? Colors.white : const Color(0xFF42A5F5),
          width: active ? 2 : 1.3,
        ),
      ),
      child: Icon(
        icon,
        size: 18,
        color: active ? const Color(0xFF07101F) : Colors.yellow,
      ),
    );
  }
}

/// Paso 3: Animación de fruta -> pregunta A/B/C -> acierto -> poder activado.
class _FruitQuizDemoVisual extends StatelessWidget {
  final double progress;
  final bool highContrast;

  const _FruitQuizDemoVisual({
    required this.progress,
    required this.highContrast,
  });

  @override
  Widget build(BuildContext context) {
    final answered = progress >= 0.52;
    final pulse = 1.0 + 0.1 * sin(progress * 18);

    return Row(
      children: [
        // Fruta brillante a la izquierda
        SizedBox(
          width: 78,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.scale(
                scale: pulse,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.redAccent.withAlpha(45),
                    border: Border.all(color: Colors.redAccent, width: 1.8),
                  ),
                  child: const Icon(
                    Icons.psychology_rounded,
                    color: Colors.greenAccent,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                answered ? '¡PODER!' : 'Fruta',
                style: TextStyle(
                  color: answered ? Colors.cyanAccent : Colors.redAccent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Tarjeta mini de reto A/B/C
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Caso real: ¿Cómo respondes?',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.yellow,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              _optionPill('A', 'Ignorar el problema', false, highContrast),
              const SizedBox(height: 4),
              _optionPill(
                'B',
                'Escuchar con empatía',
                answered,
                highContrast,
              ),
              const SizedBox(height: 4),
              _optionPill('C', 'Responder con enojo', false, highContrast),
            ],
          ),
        ),
      ],
    );
  }

  Widget _optionPill(
    String letter,
    String text,
    bool selectedCorrect,
    bool highContrast,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: selectedCorrect
            ? Colors.greenAccent.withAlpha(45)
            : (highContrast
                  ? const Color(0xFF101828)
                  : const Color(0xFF132245)),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selectedCorrect
              ? Colors.greenAccent
              : (highContrast ? Colors.white54 : Colors.white24),
          width: selectedCorrect ? 1.8 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selectedCorrect ? Colors.greenAccent : Colors.white12,
            ),
            child: Text(
              letter,
              style: TextStyle(
                color: selectedCorrect ? const Color(0xFF07101F) : Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selectedCorrect ? Colors.greenAccent : Colors.white,
                fontSize: 11,
                fontWeight: selectedCorrect ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
          if (selectedCorrect)
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.greenAccent,
              size: 15,
            ),
        ],
      ),
    );
  }
}

/// Paso 4: Animación de racha 8/10 -> 10/10 -> SÚPER PODER x2 -> Pac-Man arcoíris.
class _SuperPowerDemoVisual extends StatelessWidget {
  final double progress;
  final bool highContrast;

  const _SuperPowerDemoVisual({
    required this.progress,
    required this.highContrast,
  });

  @override
  Widget build(BuildContext context) {
    final unlocked = progress >= 0.36;
    final activated = progress >= 0.62;
    final streakCount = progress < 0.18
        ? 8
        : (progress < 0.36 ? 9 : 10);
    final hue = (progress * 720.0) % 360.0;
    final rainbowColor = HSVColor.fromAHSV(1.0, hue, 0.9, 1.0).toColor();
    final barProgress = activated
        ? (1.0 - ((progress - 0.62) / 0.38)).clamp(0.0, 1.0)
        : 1.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Pac-Man normal o arcoíris
            CustomPaint(
              size: const Size(48, 48),
              painter: _RainbowPacmanDemoPainter(
                rainbow: activated,
                hue: hue,
                mouthOpen: (sin(progress * 32) + 1) / 2,
              ),
            ),
            const SizedBox(width: 14),
            // Indicador de racha -> botón SÚPER PODER x2
            if (!unlocked)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.deepOrangeAccent.withAlpha(45),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.orangeAccent, width: 1.6),
                ),
                child: Text(
                  '🔥 $streakCount/10',
                  style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              )
            else
              Transform.scale(
                scale: activated ? 0.96 : 1.0 + 0.06 * sin(progress * 26),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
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
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFF07101F),
                        size: 16,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'SÚPER PODER x2',
                        style: TextStyle(
                          color: Color(0xFF07101F),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        // Barra de doble duración
        AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: activated ? 1.0 : 0.45,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: activated
                    ? rainbowColor
                    : (highContrast ? Colors.white54 : Colors.white24),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: activated ? rainbowColor : Colors.white54,
                  size: 15,
                ),
                const SizedBox(width: 5),
                Text(
                  'SÚPER x2',
                  style: TextStyle(
                    color: activated ? rainbowColor : Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: barProgress,
                      minHeight: 7,
                      backgroundColor: Colors.white24,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        activated ? rainbowColor : Colors.amberAccent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  activated
                      ? '${(barProgress * 12).toStringAsFixed(1)}s'
                      : '12.0s',
                  style: TextStyle(
                    color: activated ? rainbowColor : Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RainbowPacmanDemoPainter extends CustomPainter {
  final bool rainbow;
  final double hue;
  final double mouthOpen;

  _RainbowPacmanDemoPainter({
    required this.rainbow,
    required this.hue,
    required this.mouthOpen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;
    final mainColor = rainbow
        ? HSVColor.fromAHSV(1.0, hue, 0.92, 1.0).toColor()
        : Colors.yellow;
    if (rainbow) {
      canvas.drawCircle(
        center,
        r * 1.28,
        Paint()
          ..color = mainColor.withAlpha(110)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }
    final mouth = 0.08 + mouthOpen * 0.5;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      mouth,
      2 * pi - mouth * 2,
      true,
      Paint()..color = mainColor,
    );
    canvas.drawCircle(
      Offset(center.dx + r * 0.16, center.dy - r * 0.42),
      r * 0.14,
      Paint()..color = Colors.black,
    );
  }

  @override
  bool shouldRepaint(covariant _RainbowPacmanDemoPainter oldDelegate) =>
      oldDelegate.rainbow != rainbow ||
      oldDelegate.hue != hue ||
      oldDelegate.mouthOpen != mouthOpen;
}

/// Paso 5: Animación de medallas Bronce -> Plata -> Oro y notificación de logro.
class _AchievementsDemoVisual extends StatelessWidget {
  final double progress;
  final bool highContrast;

  const _AchievementsDemoVisual({
    required this.progress,
    required this.highContrast,
  });

  @override
  Widget build(BuildContext context) {
    final activeTier = (progress * 3).floor().clamp(0, 2);
    const tiers = [
      (
        emoji: '🥉',
        label: 'Bronce',
        sub: '1 acierto',
        color: Color(0xFFFFB74D),
        toast: 'LOGRO BRONCE 🥉 • Aprendiz: Empatía',
      ),
      (
        emoji: '🥈',
        label: 'Plata',
        sub: '2 aciertos',
        color: Colors.cyanAccent,
        toast: 'LOGRO PLATA 🥈 • En práctica: Empatía',
      ),
      (
        emoji: '🥇',
        label: 'Oro',
        sub: '3 aciertos',
        color: Colors.amberAccent,
        toast: 'LOGRO ORO 🏆 • Dominada: Empatía',
      ),
    ];
    final current = tiers[activeTier];

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            for (int i = 0; i < tiers.length; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  padding: const EdgeInsets.symmetric(
                    vertical: 7,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    color: i == activeTier
                        ? tiers[i].color.withAlpha(42)
                        : (highContrast
                              ? const Color(0xFF101828)
                              : const Color(0xFF132245)),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: i == activeTier
                          ? tiers[i].color
                          : (highContrast ? Colors.white54 : Colors.white24),
                      width: i == activeTier ? 2.0 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tiers[i].emoji,
                        style: TextStyle(fontSize: i == activeTier ? 22 : 18),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tiers[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: i == activeTier
                              ? tiers[i].color
                              : Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        tiers[i].sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: highContrast ? Colors.white70 : Colors.white54,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (i < tiers.length - 1) const SizedBox(width: 7),
            ],
          ],
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: current.color, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(Icons.emoji_events_rounded, color: current.color, size: 17),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  current.toast,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: current.color,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Demostración animada del Paso 6: misiones rápidas + Pac-Man probándose
/// sombreros, máscaras y colores desbloqueables como premio por responder bien.
class _MissionsAndCustomizeDemoVisual extends StatelessWidget {
  final double progress;
  final bool highContrast;

  const _MissionsAndCustomizeDemoVisual({
    required this.progress,
    required this.highContrast,
  });

  @override
  Widget build(BuildContext context) {
    const looks = [
      (
        label: 'Gorro Navidad',
        color: PacmanColorSkin.christmasRed,
        hat: PacmanHat.santaHat,
        mask: PacmanMask.santaBeard,
        mission: 'Acierta 1 reto',
        accent: Colors.redAccent,
      ),
      (
        label: 'Antifaz + Duende',
        color: PacmanColorSkin.frostCyan,
        hat: PacmanHat.elfHat,
        mask: PacmanMask.heroMask,
        mission: 'Acierta 2 retos',
        accent: Colors.cyanAccent,
      ),
      (
        label: 'Corona Real',
        color: PacmanColorSkin.royalGold,
        hat: PacmanHat.royalCrown,
        mask: PacmanMask.starShades,
        mission: 'Misión cumplida',
        accent: Colors.amberAccent,
      ),
      (
        label: 'Visor Ciber',
        color: PacmanColorSkin.galaxyPurple,
        hat: PacmanHat.topHat,
        mask: PacmanMask.cyberVisor,
        mission: 'Cazador Doble',
        accent: Colors.pinkAccent,
      ),
    ];

    final idx = (progress * looks.length).floor() % looks.length;
    final localPhase = (progress * looks.length) - (progress * looks.length).floor();
    final look = looks[idx];
    final missionDone = localPhase >= 0.45;
    final barValue = (localPhase / 0.45).clamp(0.0, 1.0);
    final mouthOpen = 0.25 + 0.55 * (0.5 + 0.5 * sin(progress * 2 * pi * 6));

    return Row(
      children: [
        // Vista previa de Pac-Man cambiando de estilo ganado por premios
        Container(
          width: 112,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: highContrast ? Colors.black : const Color(0xFF061024),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: look.accent.withAlpha(highContrast ? 255 : 195),
              width: 1.6,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PacmanAvatarPreview(
                size: 76,
                mouthOpen: mouthOpen,
                colorSkin: look.color,
                hat: look.hat,
                mask: look.mask,
                highContrast: highContrast,
                showSnowBackdrop: !highContrast,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  look.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: look.accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        // Mini panel de reto/misión que desbloquea el premio en vivo
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: highContrast
                      ? const Color(0xFF101828)
                      : const Color(0xFF132245),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (missionDone ? Colors.greenAccent : Colors.cyanAccent)
                        .withAlpha(190),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          missionDone
                              ? Icons.check_circle_rounded
                              : Icons.track_changes_rounded,
                          color: missionDone
                              ? Colors.greenAccent
                              : Colors.cyanAccent,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            look.mission,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: missionDone
                                  ? Colors.greenAccent
                                  : Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: barValue,
                        minHeight: 5,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          missionDone ? Colors.greenAccent : Colors.cyanAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: missionDone
                      ? look.accent.withAlpha(36)
                      : Colors.black.withAlpha(140),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: missionDone ? look.accent : Colors.white24,
                    width: missionDone ? 1.6 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      missionDone
                          ? Icons.card_giftcard_rounded
                          : Icons.lock_rounded,
                      color: missionDone ? look.accent : Colors.white54,
                      size: 15,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        missionDone
                            ? '¡Premio desbloqueado!'
                            : 'Cumple el reto...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: missionDone ? look.accent : Colors.white70,
                          fontSize: 10.8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Demostración animada del Paso 7: Reto por Turnos (relevo + podio) y
/// Reto Relámpago ⚡ (cronómetro de 15 s + racha + medalla).
class _SpecialModesDemoVisual extends StatelessWidget {
  final double progress;
  final bool highContrast;

  const _SpecialModesDemoVisual({
    required this.progress,
    required this.highContrast,
  });

  @override
  Widget build(BuildContext context) {
    final turnPhase = (progress * 3).floor() % 3; // 0: J1, 1: J2, 2: Podio
    final timerRemaining = (1.0 - ((progress * 2) % 1.0)).clamp(0.08, 1.0);
    final timerSecs = (timerRemaining * 15).ceil();
    final timerColor = timerRemaining > 0.45
        ? Colors.greenAccent
        : (timerRemaining > 0.2 ? Colors.amberAccent : Colors.redAccent);
    final qStep = ((progress * 5).floor() % 5) + 1;

    return Row(
      children: [
        // Tarjeta izquierda: Reto por Turnos
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: highContrast ? Colors.black : const Color(0xFF0A1429),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.cyanAccent.withAlpha(highContrast ? 255 : 185),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.groups_rounded,
                        color: Colors.cyanAccent,
                        size: 16,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Por Turnos',
                        style: TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (turnPhase < 2) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.yellow.withAlpha(32),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.yellow),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Turno: Jugador ${turnPhase + 1}',
                        style: const TextStyle(
                          color: Colors.yellow,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    turnPhase == 0 ? '420 pts • 1 vida' : '680 pts • 1 vida',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ] else ...[
                  const Text('🥇 🥈 🥉', style: TextStyle(fontSize: 18)),
                  const SizedBox(height: 3),
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '¡PODIO FINAL!',
                      style: TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                const Text(
                  '2 a 4 jugadores',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Tarjeta derecha: Reto Relámpago ⚡
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: highContrast ? Colors.black : const Color(0xFF0A1429),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.orangeAccent.withAlpha(highContrast ? 255 : 185),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        color: Colors.orangeAccent,
                        size: 16,
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Relámpago ⚡',
                        style: TextStyle(
                          color: Colors.orangeAccent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: timerRemaining,
                          minHeight: 6,
                          backgroundColor: Colors.white12,
                          valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${timerSecs}s',
                      style: TextStyle(
                        color: timerColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Reto $qStep/5 • 🔥 +165 pts',
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Medallas + Top 5',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
