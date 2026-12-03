import 'dart:math';

import 'package:flutter/material.dart';

/// Las 10 Habilidades para la Vida definidas por la OMS.
enum LifeSkill {
  autoconocimiento(
    'Autoconocimiento',
    'Reconocer tus emociones, fortalezas, valores y áreas para mejorar.',
    Icons.self_improvement_rounded,
    Color(0xFF4DD0E1),
  ),
  empatia(
    'Empatía',
    'Comprender y valorar lo que sienten otros poniéndote en su lugar.',
    Icons.favorite_rounded,
    Color(0xFFFF80AB),
  ),
  comunicacionAsertiva(
    'Comunicación asertiva',
    'Expresar tus ideas y límites con claridad, respeto y sin agresión.',
    Icons.forum_rounded,
    Color(0xFF69F0AE),
  ),
  relacionesInterpersonales(
    'Relaciones interpersonales',
    'Construir vínculos sanos basados en respeto, confianza y honestidad.',
    Icons.groups_rounded,
    Color(0xFF82B1FF),
  ),
  tomaDeDecisiones(
    'Toma de decisiones',
    'Evaluar opciones y consecuencias para elegir de forma responsable.',
    Icons.alt_route_rounded,
    Color(0xFFFFD54F),
  ),
  solucionDeProblemas(
    'Solución de problemas',
    'Analizar obstáculos con calma y buscar salidas constructivas.',
    Icons.extension_rounded,
    Color(0xFFFFAB40),
  ),
  pensamientoCreativo(
    'Pensamiento creativo',
    'Imaginar alternativas originales y flexibles ante nuevos retos.',
    Icons.lightbulb_rounded,
    Color(0xFFEA80FC),
  ),
  pensamientoCritico(
    'Pensamiento crítico',
    'Analizar información y fuentes con criterio propio antes de juzgar.',
    Icons.psychology_rounded,
    Color(0xFF40C4FF),
  ),
  manejoDeEmociones(
    'Manejo de emociones',
    'Reconocer y regular lo que sientes para actuar de forma saludable.',
    Icons.mood_rounded,
    Color(0xFFFF8A65),
  ),
  manejoDelEstres(
    'Manejo del estrés',
    'Identificar tensiones y usar pausas o hábitos sanos para la calma.',
    Icons.spa_rounded,
    Color(0xFFA5D6A7),
  );

  final String label;
  final String meaning;
  final IconData icon;
  final Color color;

  const LifeSkill(this.label, this.meaning, this.icon, this.color);
}

class LifeSkillQuestion {
  final LifeSkill skill;
  final String situation;
  final List<String> options;
  final int correctIndex;
  final String feedback;

  const LifeSkillQuestion({
    required this.skill,
    required this.situation,
    required this.options,
    required this.correctIndex,
    required this.feedback,
  }) : assert(correctIndex >= 0 && correctIndex < 3);

  /// Devuelve una copia con las opciones A, B y C mezcladas al azar,
  /// manteniendo actualizado el índice correcto.
  LifeSkillQuestion shuffledOptions(Random random) {
    final indices = [0, 1, 2]..shuffle(random);
    final newOptions = [for (final i in indices) options[i]];
    final newCorrect = indices.indexOf(correctIndex);
    return LifeSkillQuestion(
      skill: skill,
      situation: situation,
      options: newOptions,
      correctIndex: newCorrect,
      feedback: feedback,
    );
  }
}

/// Banco de casos cotidianos sobre las 10 Habilidades para la Vida.
/// Rota sin repetir hasta recorrer todos los casos disponibles.
class LifeSkillsBank {
  LifeSkillsBank._();

  static final Random _rand = Random();
  static final List<int> _deck = [];

  static const List<LifeSkillQuestion> allQuestions = [
    // 1. Autoconocimiento
    LifeSkillQuestion(
      skill: LifeSkill.autoconocimiento,
      situation:
          'Notas que cada vez que te critican te pones muy a la defensiva. ¿Qué demuestra autoconocimiento?',
      options: [
        'Reconocer qué detona esa reacción y reflexionar antes de responder.',
        'Evitar hablar con cualquier persona que pueda darte una opinión.',
        'Decirte que así eres y que nunca podrás cambiar tu carácter.',
      ],
      correctIndex: 0,
      feedback:
          'Conocer tus reacciones te da el poder de elegir cómo responder.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.autoconocimiento,
      situation:
          'Te piden liderar un proyecto, pero sabes que organizarte con el tiempo aún te cuesta. ¿Cuál es la mejor actitud?',
      options: [
        'Aceptar sin planear nada y esperar que todo salga por suerte.',
        'Reconocer esa dificultad, usar un calendario y pedir apoyo puntual.',
        'Pensar que no sirves para liderar y rendirte de inmediato.',
      ],
      correctIndex: 1,
      feedback:
          'Identificar fortalezas y áreas de mejora te ayuda a crecer con realismo.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.autoconocimiento,
      situation:
          'Últimamente te sientes agotado después de ciertas actividades. ¿Qué te ayuda a entenderlo?',
      options: [
        'Ignorar el cansancio hasta que ya no puedas continuar.',
        'Culpar a los demás por todo lo que haces durante el día.',
        'Observar qué hábitos te drenan energía y cuáles te recargan.',
      ],
      correctIndex: 2,
      feedback:
          'Escuchar tus señales físicas y mentales es clave para cuidarte.',
    ),

    // 2. Empatía
    LifeSkillQuestion(
      skill: LifeSkill.empatia,
      situation:
          'Un compañero llega callado y triste porque tuvo un problema en casa. ¿Qué acción refleja empatía?',
      options: [
        'Decirle que exagera y que hay personas con problemas peores.',
        'Acercarte con respeto, escucharlo sin juzgar y ofrecerle tu apoyo.',
        'Contarle a todo el grupo lo que le pasa para que se distraiga.',
      ],
      correctIndex: 1,
      feedback:
          'La empatía es acompañar y validar lo que el otro siente sin juzgar.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.empatia,
      situation:
          'En una discusión, tu amigo defiende una postura distinta a la tuya. ¿Cómo aplicas la empatía?',
      options: [
        'Intentas entender por qué piensa así antes de responder.',
        'Le interrumpes hasta que acepte que tú tienes la razón.',
        'Te burlas de su punto de vista para ganar la conversación.',
      ],
      correctIndex: 0,
      feedback:
          'Ponerse en el lugar del otro abre el diálogo aunque piensen distinto.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.empatia,
      situation:
          'Alguien nuevo entra al equipo y se equivoca en su primera tarea. ¿Cómo reaccionas?',
      options: [
        'Te molestas y le dices que retrasa el trabajo de todos.',
        'No le dices nada y prefieres excluirlo de las siguientes tareas.',
        'Recuerdas cómo fue empezar y le explicas con paciencia cómo mejorar.',
      ],
      correctIndex: 2,
      feedback:
          'Recordar tus propios inicios fomenta la paciencia y el respeto.',
    ),

    // 3. Comunicación asertiva
    LifeSkillQuestion(
      skill: LifeSkill.comunicacionAsertiva,
      situation:
          'Un amigo toma tus cosas sin pedir permiso y eso te incomoda. ¿Cuál es una respuesta asertiva?',
      options: [
        'Gritarle delante de todos para que aprenda a respetarte.',
        'Quedarte callado siempre, aunque por dentro sientas mucha rabia.',
        'Decirle con calma: "Prefiero que me preguntes antes de usar mis cosas".',
      ],
      correctIndex: 2,
      feedback:
          'Ser asertivo es expresar tus límites con claridad y respeto.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.comunicacionAsertiva,
      situation:
          'Te piden hacer un favor justo cuando estás saturado de tareas urgentes. ¿Qué haces?',
      options: [
        'Explicas amablemente que hoy no puedes y propones ayudar otro día.',
        'Dices que sí por compromiso y luego incumples sin avisar.',
        'Respondes de mala gana que siempre te buscan solo por interés.',
      ],
      correctIndex: 0,
      feedback:
          'Saber decir "no" con respeto protege tu bienestar y tu palabra.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.comunicacionAsertiva,
      situation:
          'No entendiste una instrucción importante en clase o en el trabajo. ¿Qué es lo más asertivo?',
      options: [
        'Quedarte con la duda por miedo a parecer poco inteligente.',
        'Levantar la mano o preguntar con respeto para aclarar el punto.',
        'Quejarte en voz baja con quien está al lado sin preguntar.',
      ],
      correctIndex: 1,
      feedback:
          'Preguntar a tiempo evita errores y demuestra responsabilidad.',
    ),

    // 4. Relaciones interpersonales
    LifeSkillQuestion(
      skill: LifeSkill.relacionesInterpersonales,
      situation:
          'Notas que un malentendido distanció a dos personas cercanas a ti. ¿Qué ayuda a mantener relaciones sanas?',
      options: [
        'Esparcir rumores para ver quién tiene más apoyo.',
        'Promover el respeto y animar a que conversen con sinceridad.',
        'Tomar partido sin escuchar las dos versiones.',
      ],
      correctIndex: 1,
      feedback:
          'Las relaciones sanas se construyen con honestidad, respeto y confianza.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.relacionesInterpersonales,
      situation:
          'Un grupo de conocidos te presiona para burlarte de alguien en redes sociales. ¿Qué eliges?',
      options: [
        'Pones un límite claro y decides no participar en la burla.',
        'Participas un poco para encajar y no quedarte por fuera.',
        'Te ríes y compartes la publicación en privado.',
      ],
      correctIndex: 0,
      feedback:
          'Las verdaderas amistades no te exigen dañar a otros para pertenecer.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.relacionesInterpersonales,
      situation:
          'Cometiste un error que afectó a un compañero de equipo. ¿Cómo fortaleces la relación?',
      options: [
        'Buscas una excusa para culpar a alguien más.',
        'Finges que no pasó nada esperando que lo olvide.',
        'Asumes tu responsabilidad, pides disculpas y buscas reparar el daño.',
      ],
      correctIndex: 2,
      feedback:
          'Reconocer un error con sinceridad construye confianza duradera.',
    ),

    // 5. Toma de decisiones
    LifeSkillQuestion(
      skill: LifeSkill.tomaDeDecisiones,
      situation:
          'Tienes un examen importante mañana y te invitan a trasnochar hoy. ¿Cómo decides de forma responsable?',
      options: [
        'Vas sin pensar en las consecuencias porque luego ves cómo resuelves.',
        'Evalúas tus prioridades y decides estudiar y descansar primero.',
        'Dejas que los demás decidan por ti para no sentir presión.',
      ],
      correctIndex: 1,
      feedback:
          'Decidir bien implica valorar consecuencias a corto y largo plazo.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.tomaDeDecisiones,
      situation:
          'Debes elegir entre dos opciones importantes y sientes miedo a equivocarte. ¿Qué paso te ayuda?',
      options: [
        'Listar ventajas, riesgos y cómo cada opción se alinea con tus metas.',
        'Elegir lo primero que te digan sin analizar nada.',
        'Posponer la decisión indefinidamente hasta perder ambas opciones.',
      ],
      correctIndex: 0,
      feedback:
          'Analizar opciones con calma convierte la duda en una decisión informada.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.tomaDeDecisiones,
      situation:
          'Ahorraste dinero para algo necesario, pero ves una oferta impulsiva de algo que no necesitas. ¿Qué haces?',
      options: [
        'Lo compras de inmediato sin revisar tu presupuesto.',
        'Te endeudas para comprar ambas cosas ese mismo día.',
        'Haces una pausa, recuerdas tu meta y eliges según tu prioridad.',
      ],
      correctIndex: 2,
      feedback:
          'Hacer una pausa antes de actuar evita decisiones impulsivas.',
    ),

    // 6. Solución de problemas y conflictos
    LifeSkillQuestion(
      skill: LifeSkill.solucionDeProblemas,
      situation:
          'En un trabajo en equipo, dos integrantes no se ponen de acuerdo sobre cómo presentarlo. ¿Cómo lo resuelves?',
      options: [
        'Escuchan ambas ideas y combinan lo mejor de cada propuesta.',
        'Hacen el trabajo por separado sin avisarse nada.',
        'Se quedan discutiendo quién manda hasta que se acaba el tiempo.',
      ],
      correctIndex: 0,
      feedback:
          'Buscar acuerdos ganar-ganar transforma los conflictos en colaboración.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.solucionDeProblemas,
      situation:
          'El archivo principal de tu proyecto se borró por accidente a pocas horas de entregarlo. ¿Qué haces primero?',
      options: [
        'Te bloqueas y decides no entregar nada.',
        'Revisas copias de respaldo, divides lo pendiente y actúas paso a paso.',
        'Te pones a buscar culpables durante toda la tarde.',
      ],
      correctIndex: 1,
      feedback:
          'Enfocarse en soluciones concretas te saca del bloqueo mucho más rápido.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.solucionDeProblemas,
      situation:
          'Siempre discutes con alguien en casa por el orden de los espacios comunes. ¿Qué solución funciona mejor?',
      options: [
        'Dejar notas sarcásticas cada vez que algo está desordenado.',
        'Evitar hablar del tema hasta explotar un día.',
        'Acordar reglas claras y turnos justos que ambos se comprometan a cumplir.',
      ],
      correctIndex: 2,
      feedback:
          'Los acuerdos claros previenen conflictos repetitivos.',
    ),

    // 7. Pensamiento creativo
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCreativo,
      situation:
          'Necesitas explicar un tema difícil y el método tradicional aburre a todos. ¿Cómo aplicas pensamiento creativo?',
      options: [
        'Repites exactamente las mismas diapositivas leyendo más rápido.',
        'Buscas ejemplos cotidianos, juegos o historias visuales para explicarlo.',
        'Te rindes pensando que el tema nunca podrá ser interesante.',
      ],
      correctIndex: 1,
      feedback:
          'La creatividad conecta ideas nuevas para hacer soluciones más efectivas.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCreativo,
      situation:
          'El plan original para una actividad al aire libre falla porque empieza a llover. ¿Qué haces?',
      options: [
        'Adaptas la actividad a un espacio techado con dinámicas nuevas.',
        'Cancelas todo molesto porque no salió exactamente como planeabas.',
        'Te quedas esperando sin buscar alternativas.',
      ],
      correctIndex: 0,
      feedback:
          'Ser flexible y proponer alternativas convierte imprevistos en oportunidades.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCreativo,
      situation:
          'Te enfrentas a un problema que ya intentaste resolver de la misma forma tres veces sin éxito. ¿Qué conviene?',
      options: [
        'Seguir repitiendo el mismo intento esperando otro resultado.',
        'Abandonar el reto definitivamente.',
        'Cambiar el enfoque, hacer lluvia de ideas y probar un camino distinto.',
      ],
      correctIndex: 2,
      feedback:
          'Pensar fuera de la rutina abre caminos que antes no veías.',
    ),

    // 8. Pensamiento crítico
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCritico,
      situation:
          'Ves una noticia impactante en redes sociales sin fuente clara que pide compartirla urgente. ¿Qué haces?',
      options: [
        'La reenvías de inmediato para avisar a tus contactos.',
        'Verificas la fuente y contrastas la información en medios confiables.',
        'La crees solo porque tiene muchos "me gusta".',
      ],
      correctIndex: 1,
      feedback:
          'Verificar fuentes antes de compartir frena la desinformación.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCritico,
      situation:
          'Un anuncio promete resultados "mágicos" y sin esfuerzo en 24 horas. ¿Cómo actúa el pensamiento crítico?',
      options: [
        'Cuestionas la promesa, revisas evidencias y sospechas de un engaño.',
        'Pagas enseguida para no perder la promoción.',
        'Se lo recomiendas a tus amigos antes de comprobar si funciona.',
      ],
      correctIndex: 0,
      feedback:
          'Hacer preguntas clave te protege de engaños y decisiones apresuradas.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCritico,
      situation:
          'Alguien te cuenta un chisme sobre un compañero y todos lo dan por cierto. ¿Cuál es la postura crítica?',
      options: [
        'Lo repites agregando tu propia suposición.',
        'Cambias tu trato hacia esa persona sin saber si es verdad.',
        'Distingues hechos de rumores y evitas juzgar sin información real.',
      ],
      correctIndex: 2,
      feedback:
          'Separar hechos de suposiciones te hace más justo y objetivo.',
    ),

    // 9. Manejo de emociones y sentimientos
    LifeSkillQuestion(
      skill: LifeSkill.manejoDeEmociones,
      situation:
          'Sientes mucha rabia tras recibir un mensaje injusto y quieres responder con insultos. ¿Qué es más saludable?',
      options: [
        'Responder al instante para desahogarte sin filtro.',
        'Respirar profundo, esperar unos minutos y responder cuando baje la rabia.',
        'Bloquear a todos y guardar rencor por semanas.',
      ],
      correctIndex: 1,
      feedback:
          'Pausar cuando una emoción es intensa evita acciones de las que luego te arrepientas.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.manejoDeEmociones,
      situation:
          'Perdiste una competencia para la que practicaste mucho y sientes frustración. ¿Qué te ayuda a manejarlo?',
      options: [
        'Reconocer la tristeza, valorar tu esfuerzo y ver qué aprendiste.',
        'Fingir que no te importa nada y dejar de intentarlo en el futuro.',
        'Echarte toda la culpa diciéndote que nunca logras nada.',
      ],
      correctIndex: 0,
      feedback:
          'Aceptar la frustración sin castigarte te fortalece emocionalmente.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.manejoDeEmociones,
      situation:
          'Sientes envidia porque a un amigo le fue muy bien en algo que tú querías. ¿Cómo gestionas esa emoción?',
      options: [
        'Minimizas su logro para sentirte mejor.',
        'Te alejas sin explicación porque no soportas verlo feliz.',
        'Admites lo que sientes, celebras su éxito y lo usas como inspiración.',
      ],
      correctIndex: 2,
      feedback:
          'Reconocer emociones incómodas permite transformarlas en motivación.',
    ),

    // 10. Manejo de tensiones y estrés
    LifeSkillQuestion(
      skill: LifeSkill.manejoDelEstres,
      situation:
          'Tienes varias entregas acumuladas esta semana y sientes que la presión te abruma. ¿Qué estrategia reduce el estrés?',
      options: [
        'Hacer una lista por prioridad, dividir en pasos pequeños y tomar pausas breves.',
        'Intentar hacer todo a la vez sin dormir ni descansar.',
        'Distraerte con el celular todo el día para olvidar los pendientes.',
      ],
      correctIndex: 0,
      feedback:
          'Organizar por prioridades y hacer pausas devuelve el control y la calma.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.manejoDelEstres,
      situation:
          'Antes de hablar en público te sudan las manos y el corazón se acelera. ¿Qué te ayuda en ese momento?',
      options: [
        'Pensar todo el tiempo que seguro te vas a equivocar.',
        'Inhalar lento, exhalar despacio y enfocarte en el mensaje que preparaste.',
        'Salir corriendo para evitar sentir nervios.',
      ],
      correctIndex: 1,
      feedback:
          'La respiración consciente calma el cuerpo y aclara la mente.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.manejoDelEstres,
      situation:
          'Llevas días tenso y notas dolor de cabeza e irritabilidad constante. ¿Qué hábito saludable conviene aplicar?',
      options: [
        'Aumentar el consumo de cafeína y dormir menos horas.',
        'Aislarte completamente sin contarle a nadie cómo te sientes.',
        'Dormir bien, mover el cuerpo y conversar con alguien de confianza.',
      ],
      correctIndex: 2,
      feedback:
          'Cuidar el descanso, el movimiento y el apoyo social amortigua el estrés.',
    ),

    // --- Casos adicionales (completando 5 por cada una de las 10 habilidades) ---

    // 1. Autoconocimiento (+2)
    LifeSkillQuestion(
      skill: LifeSkill.autoconocimiento,
      situation:
          'Al compararte con perfiles perfectos en redes sociales empiezas a dudar de ti. ¿Qué refleja autoconocimiento?',
      options: [
        'Recordar que las redes muestran solo fragmentos y valorar tu propio proceso.',
        'Cambiar tu personalidad para imitar a personas famosas.',
        'Dejar de intentar metas porque otros parecen avanzar más rápido.',
      ],
      correctIndex: 0,
      feedback:
          'Conocer tu valor propio evita que las comparaciones definan tu autoestima.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.autoconocimiento,
      situation:
          'Te felicitan por un logro importante, pero sientes que solo fue suerte. ¿Qué es más sano pensar?',
      options: [
        'Ignorar el cumplido y decir que cualquiera lo haría mejor.',
        'Reconocer el esfuerzo y las capacidades que te ayudaron a lograrlo.',
        'Presumir que ya no necesitas seguir aprendiendo nada.',
      ],
      correctIndex: 1,
      feedback:
          'Reconocer tus fortalezas con humildad fortalece tu confianza real.',
    ),

    // 2. Empatía (+2)
    LifeSkillQuestion(
      skill: LifeSkill.empatia,
      situation:
          'Una persona mayor se demora buscando monedas en la fila y otros se impacientan. ¿Qué actitud demuestra empatía?',
      options: [
        'Resoplar fuerte para que se apure.',
        'Mantener la calma y ofrecer ayuda con amabilidad si la necesita.',
        'Grabar la escena para comentarla luego con amigos.',
      ],
      correctIndex: 1,
      feedback:
          'La empatía cotidiana se nota en la paciencia y el trato digno hacia todos.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.empatia,
      situation:
          'Un amigo cancela una salida a última hora porque está abrumado por sus estudios. ¿Cómo respondes con empatía?',
      options: [
        'Le dejas de hablar varios días para que note tu molestia.',
        'Le exiges que cumpla aunque se sienta mal.',
        'Le dices que entiendes su carga y acuerdan verse cuando esté más tranquilo.',
      ],
      correctIndex: 2,
      feedback:
          'Comprender el momento del otro cuida la amistad mucho más que el reproche.',
    ),

    // 3. Comunicación asertiva (+2)
    LifeSkillQuestion(
      skill: LifeSkill.comunicacionAsertiva,
      situation:
          'Durante una reunión alguien interrumpe tu idea antes de que termines. ¿Cuál es la respuesta más asertiva?',
      options: [
        'Decir con firmeza y calma: "Permíteme terminar mi punto y luego te escucho".',
        'Callarte y no volver a opinar el resto del día.',
        'Alzar la voz de forma agresiva para imponerte.',
      ],
      correctIndex: 0,
      feedback:
          'Defender tu espacio con tono sereno proyecta respeto hacia ti y los demás.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.comunicacionAsertiva,
      situation:
          'Necesitas dar una crítica constructiva a un compañero sobre su parte del proyecto. ¿Cómo lo comunicas mejor?',
      options: [
        'Le dices frente a todos que su trabajo quedó mal hecho.',
        'Señalas primero lo positivo y propones mejoras concretas con respeto.',
        'Rehaces su parte en secreto sin comentarle nada.',
      ],
      correctIndex: 1,
      feedback:
          'La retroalimentación clara y respetuosa ayuda al otro a crecer sin herirlo.',
    ),

    // 4. Relaciones interpersonales (+2)
    LifeSkillQuestion(
      skill: LifeSkill.relacionesInterpersonales,
      situation:
          'Sientes que una amistad solo te busca cuando necesita favores y nunca te escucha. ¿Qué es más saludable?',
      options: [
        'Conversar honestamente sobre cómo te sientes y evaluar límites sanos.',
        'Seguir aceptando todo aunque te genere resentimiento.',
        'Vengarte fallándole cuando más te necesite.',
      ],
      correctIndex: 0,
      feedback:
          'Las relaciones sanas requieren reciprocidad y límites claros.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.relacionesInterpersonales,
      situation:
          'Conoces a alguien con gustos o costumbres distintas a las tuyas en tu grupo. ¿Cómo construyes buena convivencia?',
      options: [
        'Evitas incluirlo porque no piensan igual.',
        'Intentas convencerlo de que cambie sus costumbres.',
        'Muestras curiosidad respetuosa y valoras lo que aporta su diversidad.',
      ],
      correctIndex: 2,
      feedback:
          'El respeto a la diferencia enriquece cualquier equipo o comunidad.',
    ),

    // 5. Toma de decisiones (+2)
    LifeSkillQuestion(
      skill: LifeSkill.tomaDeDecisiones,
      situation:
          'Te ofrecen unirte a un proyecto atractivo, pero sabes que descuidarías tus materias o responsabilidades. ¿Qué haces?',
      options: [
        'Aceptas todo por impulso y luego ves qué abandonas.',
        'Analizas tu tiempo real y eliges lo que puedes cumplir con calidad.',
        'Lanzas una moneda al aire para decidir.',
      ],
      correctIndex: 1,
      feedback:
          'Conocer tus límites de tiempo evita sobrecargas y compromisos incumplidos.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.tomaDeDecisiones,
      situation:
          'Tus amigos te proponen saltarte una clase o compromiso importante para ir a jugar. ¿Cómo decides con criterio?',
      options: [
        'Valoras las consecuencias para tu futuro y decides con autonomía.',
        'Vas con ellos solo para que no te llamen aburrido.',
        'Te vas sin avisar y luego inventas una excusa.',
      ],
      correctIndex: 0,
      feedback:
          'Decidir con autonomía significa priorizar tu bienestar frente a la presión social.',
    ),

    // 6. Solución de problemas (+2)
    LifeSkillQuestion(
      skill: LifeSkill.solucionDeProblemas,
      situation:
          'Dos amigos te cuentan versiones opuestas de una pelea y te piden elegir un bando. ¿Cómo ayudas a resolverlo?',
      options: [
        'Tomas el lado del que habló primero.',
        'Mantienes neutralidad y propones que dialoguen en calma para aclararlo.',
        'Les dices a ambos que tienen la razón por separado.',
      ],
      correctIndex: 1,
      feedback:
          'Mediar sin tomar partido apresurado favorece soluciones justas.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.solucionDeProblemas,
      situation:
          'Se presenta un problema técnico justo antes de tu exposición y no carga la presentación. ¿Qué haces?',
      options: [
        'Te paralizas y cancelas tu participación.',
        'Te enfadas con el encargado del equipo durante toda la sesión.',
        'Mantienes la calma, usas tus apuntes o un respaldo y explicas el tema con seguridad.',
      ],
      correctIndex: 2,
      feedback:
          'Tener un plan B y conservar la serenidad resuelve imprevistos con eficacia.',
    ),

    // 7. Pensamiento creativo (+2)
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCreativo,
      situation:
          'Tienes poco presupuesto para organizar una actividad comunitaria o escolar. ¿Cómo usas el pensamiento creativo?',
      options: [
        'Aprovechas recursos reciclados, talentos del grupo y dinámicas participativas.',
        'Desistes inmediatamente porque sin mucho dinero no se puede hacer nada.',
        'Copias un evento costoso sin adaptarlo a tu realidad.',
      ],
      correctIndex: 0,
      feedback:
          'Las limitaciones suelen ser el mejor impulso para ideas ingeniosas.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCreativo,
      situation:
          'Quieres mejorar un hábito diario que te cuesta mantener, como estudiar o leer. ¿Qué enfoque creativo ayuda?',
      options: [
        'Forzarte horas seguidas sin descanso hasta agotarte.',
        'Convertirlo en retos cortos, combinarlo con recompensas sanas o hacerlo en grupo.',
        'Esperar a que algún día llegue la inspiración sola.',
      ],
      correctIndex: 1,
      feedback:
          'Rediseñar la forma en que abordas un reto hace más fácil sostener el hábito.',
    ),

    // 8. Pensamiento crítico (+2)
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCritico,
      situation:
          'Un influencer recomienda un producto "milagroso" para bajar de peso o rendir mejor. ¿Qué hace el pensamiento crítico?',
      options: [
        'Lo compras de inmediato porque confías en su popularidad.',
        'Identificas que puede ser publicidad pagada y consultas fuentes médicas confiables.',
        'Lo recomiendas en un chat familiar sin investigar sus riesgos.',
      ],
      correctIndex: 1,
      feedback:
          'Reconocer intereses comerciales protege tu salud y tu bolsillo.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.pensamientoCritico,
      situation:
          'Escuchas una frase que generaliza de forma negativa sobre todo un grupo de personas. ¿Cuál es la postura crítica?',
      options: [
        'La repites porque suena convincente.',
        'La aceptas sin cuestionar porque mucha gente la dice.',
        'Cuestionas el estereotipo y evalúas a cada persona por sus propios actos.',
      ],
      correctIndex: 2,
      feedback:
          'Cuestionar estereotipos construye un criterio propio más justo.',
    ),

    // 9. Manejo de emociones (+2)
    LifeSkillQuestion(
      skill: LifeSkill.manejoDeEmociones,
      situation:
          'Tuviste un mal día y al llegar a casa te dan ganas de responder mal a tu familia. ¿Qué te ayuda a regularte?',
      options: [
        'Avisar con respeto que necesitas unos minutos para calmarte antes de conversar.',
        'Desquitarte con quien primero te hable para soltar la tensión.',
        'Encerrarte molesto sin explicar nada durante días.',
      ],
      correctIndex: 0,
      feedback:
          'Comunicar que necesitas un respiro evita trasladar tu malestar a quienes quieres.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.manejoDeEmociones,
      situation:
          'Sientes miedo antes de asumir un reto nuevo que realmente deseas intentar. ¿Cómo gestionas esa emoción?',
      options: [
        'Dejas que el miedo te convenza de no intentarlo nunca.',
        'Aceptas que el miedo es normal al crecer, te preparas bien y das el primer paso.',
        'Niegas sentir miedo y actúas sin ninguna preparación.',
      ],
      correctIndex: 1,
      feedback:
          'La valentía no es ausencia de miedo, sino avanzar con preparación a pesar de él.',
    ),

    // 10. Manejo de tensiones y estrés (+2)
    LifeSkillQuestion(
      skill: LifeSkill.manejoDelEstres,
      situation:
          'Pasas muchas horas frente a pantallas resolviendo pendientes y sientes la mente nublada. ¿Qué conviene hacer?',
      options: [
        'Tomar una pausa activa de 5 minutos, estirarte, hidratarte y descansar la vista.',
        'Seguir sin parar varias horas más aunque ya no te concentres.',
        'Revisar redes sociales mientras intentas trabajar al mismo tiempo.',
      ],
      correctIndex: 0,
      feedback:
          'Las pausas breves recuperan la atención y disminuyen la fatiga mental.',
    ),
    LifeSkillQuestion(
      skill: LifeSkill.manejoDelEstres,
      situation:
          'Te preocupa demasiado algo que aún no ocurre y no puedes controlar hoy. ¿Qué estrategia reduce esa tensión?',
      options: [
        'Imaginar todos los escenarios catastróficos posibles.',
        'Enfocarte en lo que sí está en tus manos hoy y soltar lo que no depende de ti.',
        'Quedarte despierto toda la noche dándole vueltas al tema.',
      ],
      correctIndex: 1,
      feedback:
          'Distinguir lo que puedes controlar libera energía y reduce la ansiedad.',
    ),
  ];

  /// Obtiene el siguiente caso sin repetir hasta agotar el mazo, con opciones
  /// A, B y C mezcladas al azar.
  static LifeSkillQuestion nextQuestion([Random? random]) {
    final rng = random ?? _rand;
    if (_deck.isEmpty) {
      _deck.addAll(List.generate(allQuestions.length, (i) => i));
      _deck.shuffle(rng);
    }
    final index = _deck.removeLast();
    return allQuestions[index].shuffledOptions(rng);
  }

  /// Devuelve un caso al azar específico de [skill] (para el modo práctica).
  static LifeSkillQuestion nextQuestionForSkill(
    LifeSkill skill, [
    Random? random,
  ]) {
    final rng = random ?? _rand;
    final matching = allQuestions.where((q) => q.skill == skill).toList();
    final chosen = matching[rng.nextInt(matching.length)];
    return chosen.shuffledOptions(rng);
  }
}
