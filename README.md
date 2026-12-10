# 🎄 PAC-VIDA — Edición Navidad

Juego educativo arcade desarrollado con **Flutter y Dart** que combina la jugabilidad clásica de laberintos con las **10 Habilidades para la Vida de la OMS**, misiones rápidas, personalización desbloqueable por mérito, música navideña 8-bit y modo multijugador local.

👉 **[Jugar PAC-VIDA ahora en el navegador](https://sebastianlasso.github.io/Pacman_bitacora/)**

![Pantalla de inicio de PAC-VIDA](docs/pac-vida-inicio.png)

## ✨ Características principales

- **🎄 Edición Navidad:** Laberintos festivos con lucecitas, nieve animada, **fantasmas con gorro navideño**, confeti de celebración y un **Regalo Navideño sorpresa (`🎁`)** que congela fantasmas (`❄️`) o activa un Escudo Navideño (`🛡️`).
- **🧠 10 Habilidades para la Vida (OMS):** 50 casos reales (5 por habilidad) con opciones A/B/C al comer frutas, medallas **Bronce 🥉 / Plata 🥈 / Oro 🥇**, **Súper Poder x2** al lograr 10 aciertos seguidos y **Diploma descargable en PNG**.
- **🎨 Taller Personalizar Pac-Man (por mérito):** Colores, sombreros (*Gorro Navidad, Duende, Cuernos Reno, Sombrero Copa, Corona Real*), máscaras (*Antifaz Héroe, Gafas Estrella, Barba Santa, Visor Ciber, Cinta Ninja*) y temas de laberinto que **solo se desbloquean respondiendo bien los retos o cumpliendo misiones**. Se pueden estrenar incluso desde **Pausa** o al completar un nivel.
- **🎯 6 Misiones Rápidas interactivas:** Panel tocable desde el tablero o desde Pausa con barras de progreso, puntos bonus y guía de recompensas.
- **🗺️ 5 Mapas con Portales Dobles e IA clásica:** 4 personalidades distintas en los fantasmas (*Perseguidor, Emboscador, Flanqueador y Travieso*), paredes intermitentes, portales dobles en niveles 4 y 5, ojos regresando a base al ser atrapados y celebración especial al dominar los 5 mapas.
- **🎵 Repertorio navideño 8-bit con cascabeles:** 3 villancicos largos sintetizados en memoria (*Cascabeles*, *¡Feliz Navidad!* y *Deck the Halls + ¡Al Mundo Paz!*) en **Mix automático**, con vista previa en Ajustes y cambio rápido `Siguiente ⏭️` en Pausa.
- **👥 Modo Reto por Turnos (2 a 4 jugadores) + Reto Relámpago ⚡ + Top 5:** Partida local con podio final, trivia rápida de 5 casos contra reloj para entrenar y desbloquear premios, tabla **Top 5 de la sesión** y resumen de **Tu fortaleza hoy** al terminar.
- **♿ Accesibilidad y Tutorial animado de 8 pasos:** Bienvenida de Pac-Man, guía interactiva omitible (que explica todos los modos, misiones, regalos y personalización), **Texto grande**, **Alto contraste**, **Vibración táctil**, controles **Joystick vertical** o **Deslizar horizontal**, pausa con **CONTINUAR** y bloqueo anti-trampa de dificultad durante la partida.

## 🎮 Controles

- **Celular / Tablet:** elige entre **Joystick vertical** o **Deslizar horizontal** (con pantalla de espera para girar el teléfono y confirmación visual de giro).
- **Teclado (Web / PC):** flechas direccionales para moverse, **Espacio / P / Esc** para pausar y **E** para activar el **Súper Poder x2**.

## 🛠️ Ejecutar y probar localmente

Con Flutter instalado:

```bash
git clone https://github.com/SebastianLasso/Pacman_bitacora.git
cd Pacman_bitacora
flutter pub get
flutter analyze lib test
flutter test
flutter run -d chrome
```

El despliegue automático a GitHub Pages se ejecuta en cada `push` a `main` mediante [.github/workflows/deploy.yml](.github/workflows/deploy.yml).

## 👨‍💻 Autor y Desarrollador

**Sebastián Lasso** — Desarrollador de Software en formación (Universidad del Valle) con formación técnica en Asistencia Administrativa (SENA), enfocado en aplicaciones móviles, soluciones digitales y automatización de procesos con Inteligencia Artificial.

- **Contacto:** sebastianlassosevilla19@gmail.com
- **Portafolio / GitHub:** https://github.com/SebastianLasso

