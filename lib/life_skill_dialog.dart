import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'constants.dart';
import 'haptics_manager.dart';
import 'life_skills_bank.dart';
import 'sound_manager.dart';

enum LifeSkillChallengeKind {
  fruitPower,
  extraLife,
  bonusPoints,
  practice,
}

/// Muestra un reto animado de selección múltiple (A, B, C) sobre
/// Habilidades para la Vida. Devuelve `true` si el jugador respondió bien.
Future<bool> showLifeSkillDialog(
  BuildContext context, {
  required LifeSkillQuestion question,
  required LifeSkillChallengeKind kind,
  int currentStreak = 0,
}) async {
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Reto de Habilidades para la Vida',
    barrierColor: Colors.black.withAlpha(185),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: _LifeSkillDialogCard(
              question: question,
              kind: kind,
              currentStreak: currentStreak,
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.86, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
  return result ?? false;
}

class _LifeSkillDialogCard extends StatefulWidget {
  final LifeSkillQuestion question;
  final LifeSkillChallengeKind kind;
  final int currentStreak;

  const _LifeSkillDialogCard({
    required this.question,
    required this.kind,
    required this.currentStreak,
  });

  @override
  State<_LifeSkillDialogCard> createState() => _LifeSkillDialogCardState();
}

class _LifeSkillDialogCardState extends State<_LifeSkillDialogCard> {
  static const List<String> _letters = ['A', 'B', 'C'];

  int? _selectedIndex;

  bool get _answered => _selectedIndex != null;
  bool get _isCorrect => _selectedIndex == widget.question.correctIndex;

  Color get _themeColor {
    switch (widget.kind) {
      case LifeSkillChallengeKind.fruitPower:
        return Colors.cyanAccent;
      case LifeSkillChallengeKind.extraLife:
        return Colors.pinkAccent;
      case LifeSkillChallengeKind.bonusPoints:
        return Colors.amberAccent;
      case LifeSkillChallengeKind.practice:
        return Colors.greenAccent;
    }
  }

  IconData get _themeIcon {
    switch (widget.kind) {
      case LifeSkillChallengeKind.fruitPower:
        return Icons.bolt_rounded;
      case LifeSkillChallengeKind.extraLife:
        return Icons.favorite_rounded;
      case LifeSkillChallengeKind.bonusPoints:
        return Icons.stars_rounded;
      case LifeSkillChallengeKind.practice:
        return Icons.school_rounded;
    }
  }

  String get _headerLabel {
    switch (widget.kind) {
      case LifeSkillChallengeKind.fruitPower:
        return 'RETO DE FRUTA • PODER';
      case LifeSkillChallengeKind.extraLife:
        return 'SUERTE DE NIVEL • +1 VIDA';
      case LifeSkillChallengeKind.bonusPoints:
        return 'SUERTE DE NIVEL • +$kBonusQuizPoints PTS';
      case LifeSkillChallengeKind.practice:
        return 'MODO PRÁCTICA';
    }
  }

  String get _rewardPrompt {
    switch (widget.kind) {
      case LifeSkillChallengeKind.fruitPower:
        return 'Responde bien para activar el poder y atrapar fantasmas.';
      case LifeSkillChallengeKind.extraLife:
        return '¡Tuviste suerte! Responde bien para ganar una vida extra.';
      case LifeSkillChallengeKind.bonusPoints:
        return '¡Vidas completas! Responde bien para ganar +$kBonusQuizPoints puntos.';
      case LifeSkillChallengeKind.practice:
        return 'Practica este caso cotidiano para fortalecer tu progreso.';
    }
  }

  String get _successSummary {
    final name = AppSettings.playerName;
    final prefix = name.isNotEmpty ? '¡Excelente, $name!' : '¡Correcto!';
    switch (widget.kind) {
      case LifeSkillChallengeKind.fruitPower:
        return '$prefix Poder activado: ¡atrapa a los fantasmas!';
      case LifeSkillChallengeKind.extraLife:
        return '$prefix Ganaste +1 vida extra ❤️';
      case LifeSkillChallengeKind.bonusPoints:
        return '$prefix Ganaste +$kBonusQuizPoints puntos bonus ⭐';
      case LifeSkillChallengeKind.practice:
        return '$prefix Sumaste +1 acierto en esta habilidad.';
    }
  }

  String get _failSummary {
    switch (widget.kind) {
      case LifeSkillChallengeKind.fruitPower:
        return 'Respuesta incorrecta. El poder no se activó esta vez.';
      case LifeSkillChallengeKind.extraLife:
        return 'Respuesta incorrecta. Continúas con tus mismas vidas.';
      case LifeSkillChallengeKind.bonusPoints:
        return 'Respuesta incorrecta. Continúas con tu mismo puntaje.';
      case LifeSkillChallengeKind.practice:
        return '¡Buen intento! Revisa la mejor opción en verde.';
    }
  }

  String get _continueLabel {
    if (_isCorrect) {
      switch (widget.kind) {
        case LifeSkillChallengeKind.fruitPower:
          return '¡Activar poder!';
        case LifeSkillChallengeKind.extraLife:
          return '¡Recibir +1 vida!';
        case LifeSkillChallengeKind.bonusPoints:
          return '¡Reclamar +$kBonusQuizPoints pts!';
        case LifeSkillChallengeKind.practice:
          return '¡Listo!';
      }
    }
    switch (widget.kind) {
      case LifeSkillChallengeKind.fruitPower:
        return 'Seguir jugando';
      case LifeSkillChallengeKind.practice:
        return 'Entendido';
      case LifeSkillChallengeKind.extraLife:
      case LifeSkillChallengeKind.bonusPoints:
        return 'Ir al siguiente nivel';
    }
  }

  void _selectOption(int index) {
    if (_answered) return;
    final correct = index == widget.question.correctIndex;
    if (correct) {
      SoundManager.instance.playCorrectAnswer();
      HapticsManager.medium();
    } else {
      SoundManager.instance.playWrongAnswer();
      HapticsManager.light();
    }
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final skill = widget.question.skill;
    final currentTextScale = MediaQuery.textScalerOf(context).scale(1.0);
    final scale = currentTextScale >= AppSettings.textScale - 0.01
        ? 1.0
        : AppSettings.textScale;
    final highContrast = AppSettings.highContrast;
    final borderColor = _answered
        ? (_isCorrect ? Colors.greenAccent : Colors.orangeAccent)
        : (highContrast ? Colors.yellow : _themeColor);

    final media = MediaQuery.of(context).size;
    final isLandscape = media.width > media.height && media.width >= 560;

    final headerAndSituation = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Encabezado del tipo de reto, habilidad y racha
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: _themeColor.withAlpha(32),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _themeColor.withAlpha(150)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_themeIcon, color: _themeColor, size: 14),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _headerLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _themeColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(skill.icon, color: skill.color, size: 15),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    skill.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: skill.color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (widget.currentStreak >= 2 &&
                widget.kind != LifeSkillChallengeKind.practice)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.deepOrangeAccent.withAlpha(45),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: Colors.orangeAccent.withAlpha(180),
                  ),
                ),
                child: Text(
                  '🔥 Racha x${widget.currentStreak}',
                  style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),

        Text(
          _rewardPrompt,
          style: TextStyle(
            color: highContrast ? Colors.white70 : Colors.white60,
            fontSize: 11 * scale,
          ),
        ),
        const SizedBox(height: 8),

        // Situación / Caso real
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: highContrast
                ? const Color(0xFF101828)
                : const Color(0xFF132245),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: highContrast ? Colors.white54 : Colors.white12,
            ),
          ),
          child: Text(
            widget.question.situation,
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.5 * scale,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ),
      ],
    );

    final feedbackBanner = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: (_isCorrect ? Colors.greenAccent : Colors.orangeAccent)
            .withAlpha(28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (_isCorrect ? Colors.greenAccent : Colors.orangeAccent)
              .withAlpha(170),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isCorrect ? _successSummary : _failSummary,
            style: TextStyle(
              color: _isCorrect ? Colors.greenAccent : Colors.orangeAccent,
              fontWeight: FontWeight.w800,
              fontSize: 12 * scale,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            widget.question.feedback,
            style: TextStyle(
              color: Colors.white,
              fontSize: 11.5 * scale,
              height: 1.25,
            ),
          ),
        ],
      ),
    );

    final continueButton = SizedBox(
      height: 42,
      child: ElevatedButton(
        onPressed: () => Navigator.of(context).pop(_isCorrect),
        style: ElevatedButton.styleFrom(
          backgroundColor: _isCorrect ? Colors.yellow : const Color(0xFF1F386B),
          foregroundColor:
              _isCorrect ? const Color(0xFF07101F) : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isCorrect
                    ? Icons.play_arrow_rounded
                    : Icons.arrow_forward_rounded,
                size: 19,
              ),
              const SizedBox(width: 8),
              Text(
                _continueLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isLandscape ? 660 : 420),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          decoration: BoxDecoration(
            color: highContrast ? Colors.black : const Color(0xFF0C152B),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: borderColor.withAlpha(highContrast ? 255 : 210),
              width: highContrast ? 2.6 : 2,
            ),
            boxShadow: [
              BoxShadow(
                color: borderColor.withAlpha(65),
                blurRadius: 24,
                spreadRadius: 1,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: isLandscape
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 10,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              headerAndSituation,
                              AnimatedSize(
                                duration: const Duration(milliseconds: 220),
                                child: _answered
                                    ? Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: feedbackBanner,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 11,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (
                                int i = 0;
                                i < widget.question.options.length;
                                i++
                              ) ...[
                                _buildOptionTile(i, scale, highContrast),
                                if (i < widget.question.options.length - 1)
                                  const SizedBox(height: 6),
                              ],
                              AnimatedSize(
                                duration: const Duration(milliseconds: 220),
                                child: _answered
                                    ? Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: continueButton,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        headerAndSituation,
                        const SizedBox(height: 9),
                        for (
                          int i = 0;
                          i < widget.question.options.length;
                          i++
                        ) ...[
                          _buildOptionTile(i, scale, highContrast),
                          if (i < widget.question.options.length - 1)
                            const SizedBox(height: 6),
                        ],
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          child: _answered
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 9),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      feedbackBanner,
                                      const SizedBox(height: 9),
                                      continueButton,
                                    ],
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile(int index, double scale, bool highContrast) {
    final isSelected = _selectedIndex == index;
    final isCorrectOption = index == widget.question.correctIndex;

    Color bgColor = highContrast
        ? const Color(0xFF0B1324)
        : const Color(0xFF12203F);
    Color borderColor = highContrast
        ? Colors.lightBlueAccent
        : const Color(0xFF2B467C);
    Color badgeBg = const Color(0xFF1D3566);
    Color badgeFg = Colors.yellow;
    IconData? trailingIcon;
    Color? trailingColor;

    if (_answered) {
      if (isCorrectOption) {
        bgColor = Colors.green.withAlpha(55);
        borderColor = Colors.greenAccent;
        badgeBg = Colors.greenAccent;
        badgeFg = const Color(0xFF07101F);
        trailingIcon = Icons.check_circle_rounded;
        trailingColor = Colors.greenAccent;
      } else if (isSelected) {
        bgColor = Colors.redAccent.withAlpha(55);
        borderColor = Colors.redAccent;
        badgeBg = Colors.redAccent;
        badgeFg = Colors.white;
        trailingIcon = Icons.cancel_rounded;
        trailingColor = Colors.redAccent;
      } else {
        bgColor = const Color(0xFF0E1930);
        borderColor = Colors.white12;
        badgeBg = Colors.white10;
        badgeFg = Colors.white38;
      }
    }

    return Semantics(
      button: true,
      enabled: !_answered,
      label: 'Opción ${_letters[index]}: ${widget.question.options[index]}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _answered ? null : () => _selectOption(index),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: borderColor,
                width: (_answered && (isCorrectOption || isSelected))
                    ? 2.0
                    : (highContrast ? 1.6 : 1.2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _letters[index],
                    style: TextStyle(
                      color: badgeFg,
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    widget.question.options[index],
                    style: TextStyle(
                      color: _answered && !isCorrectOption && !isSelected
                          ? Colors.white54
                          : Colors.white,
                      fontSize: 12.2 * scale,
                      height: 1.25,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 6),
                  Icon(trailingIcon, color: trailingColor, size: 20),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
