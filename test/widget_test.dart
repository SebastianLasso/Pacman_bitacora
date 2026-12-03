import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:Pacman/achievement_toast.dart';
import 'package:Pacman/app_settings.dart';
import 'package:Pacman/game_screen.dart';
import 'package:Pacman/life_skill_dialog.dart';
import 'package:Pacman/life_skills_bank.dart';
import 'package:Pacman/main.dart';
import 'package:Pacman/skills_progress_storage.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppSettings.resetForTest();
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

  testWidgets('la pausa muestra botón para volver al menú sin desbordes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(const PacmanApp());

    await tester.tap(find.text('JUGAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('Pausar'));
    await tester.pump();

    expect(find.text('PAUSA'), findsOneWidget);
    expect(find.text('Menú'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Menú'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('JUGAR'), findsOneWidget);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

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

    // Abrir guía interactiva (StartScreen tiene animación infinita, usamos pump)
    await tester.tap(find.byTooltip('Cómo jugar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('1. Elige tu estilo de control'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('2. Frutas = Retos de Vida'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('¡Entendido!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Abrir ajustes y guardar nombre + modo deslizar + ritmo relajado
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Ajustes y Accesibilidad'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Sebastián');
    await tester.tap(find.text('Deslizar'));
    await tester.pump();
    await tester.tap(find.text('Relajado'));
    await tester.pump();
    await tester.tap(find.text('Guardar ajustes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('¡Hola, Sebastián!'), findsOneWidget);
    expect(AppSettings.controlMode, ControlMode.swipe);
    expect(tester.takeException(), isNull);

    AppSettings.resetForTest();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('el modo Deslizar se adapta a pantalla horizontal sin pad ni desbordes', (
    tester,
  ) async {
    AppSettings.resetForTest();
    await AppSettings.save(newControlMode: ControlMode.swipe);
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pump();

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
}
