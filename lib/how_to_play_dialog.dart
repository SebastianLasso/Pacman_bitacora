import 'package:flutter/material.dart';

/// Guía interactiva de 3 pasos sobre cómo jugar y aprovechar los retos.
Future<void> showHowToPlayDialog(BuildContext context) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cómo jugar',
    barrierColor: Colors.black.withAlpha(185),
    transitionDuration: const Duration(milliseconds: 230),
    pageBuilder: (context, animation, secondaryAnimation) {
      return const SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: _HowToPlayCard(),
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

class _HowToPlayCard extends StatefulWidget {
  const _HowToPlayCard();

  @override
  State<_HowToPlayCard> createState() => _HowToPlayCardState();
}

class _HowToPlayCardState extends State<_HowToPlayCard> {
  int _step = 0;

  static const _steps = [
    (
      icon: Icons.swipe_rounded,
      color: Colors.cyanAccent,
      title: '1. Elige tu estilo de control',
      body:
          'En Ajustes elige Joystick (pantalla vertical con pad táctil) o Deslizar (pantalla horizontal completa girando en cualquier zona). ¡En el nivel 3 usa los portales laterales!',
    ),
    (
      icon: Icons.psychology_rounded,
      color: Colors.greenAccent,
      title: '2. Frutas = Retos de Vida',
      body:
          'Al comer una fruta el juego se pausa seguro y sale un caso real de Habilidades para la Vida (A, B o C). Si aciertas, activas el poder para atrapar fantasmas con combos (+200, +400, +800).',
    ),
    (
      icon: Icons.workspace_premium_rounded,
      color: Colors.amberAccent,
      title: '3. Súper Poder x2, Suerte y Logros',
      body:
          'Al lograr 10 aciertos seguidos sin equivocarte se desbloquea el botón SÚPER PODER (Pac-Man cambia de colores y dura el doble). Al pasar de nivel la suerte puede darte +1 vida o +150 pts.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final current = _steps[_step];
    final isLast = _step == _steps.length - 1;

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0C152B),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: current.color.withAlpha(190),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: current.color.withAlpha(55),
                blurRadius: 22,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Text(
                    '¿Cómo jugar?',
                    style: TextStyle(
                      color: Colors.yellow,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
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
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Column(
                  key: ValueKey(_step),
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: current.color.withAlpha(32),
                        shape: BoxShape.circle,
                        border: Border.all(color: current.color, width: 1.8),
                      ),
                      child: Icon(current.icon, color: current.color, size: 32),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      current.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: current.color,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      current.body,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Indicadores de paso
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i = 0; i < _steps.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _step ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _step ? current.color : Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step -= 1),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text('Anterior'),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        if (isLast) {
                          Navigator.of(context).pop();
                        } else {
                          setState(() => _step += 1);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.yellow,
                        foregroundColor: const Color(0xFF07101F),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: Text(
                        isLast ? '¡Entendido!' : 'Siguiente',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
