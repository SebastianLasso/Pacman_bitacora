# PAC-VIDA

Juego de laberintos desarrollado con Flutter y Dart. Combina recolección de puntos, fantasmas y retos breves sobre habilidades para la vida. Al recoger una fruta, el juego presenta una actividad y registra el progreso.

[Abre el juego en el navegador](https://sebastianlasso.github.io/Pacman_bitacora/)

![Pantalla de inicio de PAC-VIDA](docs/pac-vida-inicio.png)

## Cómo se juega

- Usa las flechas del teclado para moverte. En una pantalla táctil, elige controles direccionales o deslizamientos en la configuración.
- Recorre el laberinto, recoge puntos y evita los fantasmas.
- Recoge frutas para desbloquear retos de habilidades para la vida.
- En teclado, pulsa **Espacio**, **P** o **Esc** para pausar y **E** para activar el superpoder cuando esté disponible.

## Ejecutar desde el código

Con Flutter instalado y Chrome disponible:

```bash
git clone https://github.com/SebastianLasso/Pacman_bitacora.git
cd Pacman_bitacora
flutter pub get
flutter run -d chrome
```

La versión web usa el [flujo de GitHub Actions](.github/workflows/deploy.yml). El juego incluye configuración de controles, niveles, puntuaciones y seguimiento de habilidades.
