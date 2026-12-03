import 'package:flutter/material.dart';

const int kMapWidth = 15;
const int kMapHeight = 9;

const Color kWallColor = Color(0xFF1565C0);
const Color kWallBorderColor = Color(0xFF42A5F5);
const Color kDotColor = Colors.yellow;
const Color kPowerDotColor = Colors.orange;
const Color kPacmanColor = Colors.yellow;
const Color kEyeColor = Colors.black;
const Color kFrightenedGhostColor = Color(0xFF1E88E5);
const Color kFrightenedGhostFlashColor = Colors.white;

const List<Color> kGhostColors = [
  Colors.red,
  Color(0xFFFF69B4),
  Color(0xFF00E5FF),
  Colors.lightGreenAccent,
  Color(0xFFAB47BC),
];

// Colores de las frutas (power-ups), uno distinto por nivel (rota).
const List<Color> kFruitColors = [
  Colors.red,
  Colors.orange,
  Colors.purpleAccent,
  Colors.pinkAccent,
  Colors.lightGreenAccent,
];

// Velocidades base (celdas por segundo) — ritmo ágil y fluido para móvil.
// Las velocidades de los fantasmas y proyectiles se calculan de forma
// estrictamente proporcional a la velocidad actual de Pac-Man (ver levels.dart).
const double kPacmanSpeed = 3.1;
const double kGhostSpeed = 2.23;
const double kFrightenedGhostSpeed = 1.49;

const int kFrightenedDurationMs = 6000;
const int kFrightenedFlashStartMs = 1500;

const int kNormalDotPoints = 10;
const int kPowerDotPoints = 50;
const int kGhostEatenPoints = 200;
const int kBonusQuizPoints = 150;
const int kSuperPowerComboTarget = 10; // combo sin errores para desbloquear Super Poder x2

// Sistema de frutas dinámicas: aparecen una a la vez, en una celda al azar,
// y desaparecen si no se comen a tiempo.
const int kFruitFirstDelayMs = 3000; // primera fruta del nivel
const int kFruitSpawnIntervalMs =
    8000; // tiempo entre que desaparece una y sale otra
const int kFruitLifetimeMs = 7000; // cuánto dura visible antes de desaparecer
const int kFruitFlashStartMs = 2000; // empieza a parpadear cuando le queda esto

const int kStartingLives = 3;
const int kReadyPauseMs = 900;
const int kDeathAnimMs = 1100; // duración de la animación al perder una vida
const int kPostQuestionShieldMs =
    1200; // inmunidad breve al volver de una pregunta fallida

// Trampas de mapa: paredes intermitentes (aparecen/desaparecen).
const int kTrapOpenMs = 3000; // cuánto tiempo quedan abiertas (pasables)
const int kTrapWarnMs = 1000; // destello de aviso antes de cerrarse
const int kTrapClosedMs = 3500; // cuánto tiempo quedan cerradas (pared)

const int kGhostWeaponDurationMs = 9000;
const int kGhostShotCooldownMs = 2800;
const double kGhostProjectileSpeed = 2.4;
