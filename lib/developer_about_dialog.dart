import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';
import 'external_link_stub.dart'
    if (dart.library.js_interop) 'external_link_web.dart';
import 'haptics_manager.dart';

const String kDeveloperPhotoAsset = 'lib/assets/developer_sebastian.jpg';
const String kDeveloperName = 'Sebastián Lasso';
const String kDeveloperEmail = 'sebastianlassosevilla19@gmail.com';
const String kDeveloperGithubDisplay = 'github.com/SebastianLasso';
const String kDeveloperGithubUrl = 'https://github.com/SebastianLasso';

/// Muestra la tarjeta profesional "Acerca del Desarrollador" con foto,
/// formación, áreas clave, contacto y acceso directo al portafolio de GitHub.
Future<void> showDeveloperAboutDialog(BuildContext context) async {
  HapticsManager.selection();
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Acerca del desarrollador',
    barrierColor: Colors.black.withAlpha(200),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (context, animation, secondaryAnimation) {
      return const SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: _DeveloperAboutCard(),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _DeveloperAboutCard extends StatelessWidget {
  const _DeveloperAboutCard();

  Future<void> _copyText(
    BuildContext context,
    String text,
    String confirmation,
  ) async {
    HapticsManager.selection();
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF132245),
          content: Text(
            confirmation,
            style: const TextStyle(color: Colors.white),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _openOrCopyLink(
    BuildContext context, {
    required String url,
    required String fallbackCopy,
    required String confirmation,
  }) async {
    HapticsManager.selection();
    final opened = openExternalUrl(url);
    if (!opened) {
      await _copyText(context, fallbackCopy, confirmation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final highContrast = AppSettings.highContrast;

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          decoration: BoxDecoration(
            color: highContrast ? Colors.black : const Color(0xFF0A1429),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.amberAccent.withAlpha(highContrast ? 255 : 210),
              width: highContrast ? 2.6 : 1.9,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.amberAccent.withAlpha(48),
                blurRadius: 24,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cabecera fija
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amberAccent.withAlpha(32),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.amberAccent.withAlpha(180),
                            ),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'AUTOR Y DESARROLLADOR',
                              maxLines: 1,
                              style: TextStyle(
                                color: Colors.amberAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Cerrar',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),

              // Contenido desplazable
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Foto y nombre del autor
                      Row(
                        children: [
                          Container(
                            width: 78,
                            height: 78,
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [
                                  Colors.amberAccent,
                                  Colors.cyanAccent,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.cyanAccent.withAlpha(70),
                                  blurRadius: 14,
                                ),
                              ],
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
                                    size: 38,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  kDeveloperName,
                                  style: TextStyle(
                                    color: Colors.yellow,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Desarrollador de Software en formación • Universidad del Valle',
                                  style: TextStyle(
                                    color: highContrast
                                        ? Colors.white
                                        : Colors.cyanAccent,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Creador de PAC-VIDA',
                                  style: TextStyle(
                                    color: highContrast
                                        ? Colors.amberAccent
                                        : Colors.white60,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Acerca de mí
                      _sectionBox(
                        highContrast: highContrast,
                        borderColor: Colors.cyanAccent,
                        title: 'Acerca de mí',
                        icon: Icons.person_outline_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Desarrollador de Software en formación en la Universidad del Valle, enfocado en crear soluciones digitales funcionales, aplicaciones móviles y automatización de procesos mediante Inteligencia Artificial.',
                              style: TextStyle(
                                color: highContrast
                                    ? Colors.white
                                    : Colors.white.withAlpha(225),
                                fontSize: 12.2,
                                height: 1.38,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Mi formación en Tecnología en Desarrollo de Software (Universidad del Valle), sumada a mis bases técnicas en Asistencia Administrativa (SENA), me da una ventaja práctica: entiendo tanto la arquitectura técnica como la operación diaria de una empresa. Esto me permite detectar tareas repetitivas, optimizar flujos de trabajo y convertir ideas en herramientas útiles y bien documentadas.',
                              style: TextStyle(
                                color: highContrast
                                    ? Colors.white
                                    : Colors.white70,
                                fontSize: 12,
                                height: 1.38,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Áreas y herramientas clave
                      _sectionBox(
                        highContrast: highContrast,
                        borderColor: Colors.amberAccent,
                        title: 'Áreas y herramientas clave',
                        icon: Icons.auto_awesome_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _skillBullet(
                              icon: Icons.smart_toy_rounded,
                              color: Colors.cyanAccent,
                              heading: 'Automatización e IA',
                              body:
                                  'Diseño de flujos de trabajo potenciados con IA, automatización de tareas, ingeniería de prompts y desarrollo ágil asistido por inteligencia artificial (Cursor, GitHub Copilot).',
                              highContrast: highContrast,
                            ),
                            const SizedBox(height: 7),
                            _skillBullet(
                              icon: Icons.code_rounded,
                              color: Colors.greenAccent,
                              heading: 'Desarrollo y Datos',
                              body:
                                  'Python, desarrollo de aplicaciones móviles, consumo y pruebas de APIs (Postman), y control de versiones en Git/GitHub.',
                              highContrast: highContrast,
                            ),
                            const SizedBox(height: 7),
                            _skillBullet(
                              icon: Icons.verified_user_rounded,
                              color: Colors.amberAccent,
                              heading: 'Producto, Calidad y Seguridad',
                              body:
                                  'Prototipado en Figma, metodologías ágiles, ciclo de vida del software y buenas prácticas de ciberseguridad.',
                              highContrast: highContrast,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Disponibilidad
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: Colors.greenAccent.withAlpha(
                            highContrast ? 32 : 20,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.greenAccent.withAlpha(
                              highContrast ? 255 : 150,
                            ),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.work_outline_rounded,
                              color: Colors.greenAccent,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Busco oportunidades remotas o híbridas donde pueda aportar una buena automatización inteligente y capacidad de aprendizaje rápido en equipos de tecnología.',
                                style: TextStyle(
                                  color: highContrast
                                      ? Colors.white
                                      : Colors.white.withAlpha(235),
                                  fontSize: 11.8,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Contacto y Portafolio interactivos
                      _contactTile(
                        context: context,
                        icon: Icons.email_rounded,
                        color: Colors.amberAccent,
                        label: 'Contacto',
                        value: kDeveloperEmail,
                        highContrast: highContrast,
                        onTap: () => _copyText(
                          context,
                          kDeveloperEmail,
                          'Correo copiado: $kDeveloperEmail',
                        ),
                        trailingIcon: Icons.copy_rounded,
                        trailingTooltip: 'Copiar correo',
                      ),
                      const SizedBox(height: 7),
                      _contactTile(
                        context: context,
                        icon: Icons.hub_rounded,
                        color: Colors.cyanAccent,
                        label: 'Portafolio / GitHub',
                        value: kDeveloperGithubDisplay,
                        highContrast: highContrast,
                        onTap: () => _openOrCopyLink(
                          context,
                          url: kDeveloperGithubUrl,
                          fallbackCopy: kDeveloperGithubUrl,
                          confirmation: 'Enlace copiado: $kDeveloperGithubUrl',
                        ),
                        trailingIcon: Icons.open_in_new_rounded,
                        trailingTooltip: 'Abrir GitHub',
                      ),
                    ],
                  ),
                ),
              ),

              // Pie fijo
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: SizedBox(
                  height: 42,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      foregroundColor: const Color(0xFF07101F),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'Cerrar',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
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

  Widget _sectionBox({
    required bool highContrast,
    required Color borderColor,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: highContrast ? const Color(0xFF0A1020) : const Color(0xFF101B35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor.withAlpha(highContrast ? 240 : 105),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: borderColor, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: borderColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }

  Widget _skillBullet({
    required IconData icon,
    required Color color,
    required String heading,
    required String body,
    required bool highContrast,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, color: color, size: 15),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                color: highContrast ? Colors.white : Colors.white70,
                fontSize: 11.8,
                height: 1.34,
              ),
              children: [
                TextSpan(
                  text: '$heading: ',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextSpan(text: body),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _contactTile({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required bool highContrast,
    required VoidCallback onTap,
    required IconData trailingIcon,
    required String trailingTooltip,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: highContrast
                ? const Color(0xFF0A1020)
                : const Color(0xFF132245),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: color.withAlpha(highContrast ? 255 : 140),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 19),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: highContrast ? Colors.white70 : Colors.white60,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: color,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: trailingTooltip,
                child: Icon(trailingIcon, color: color, size: 17),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
