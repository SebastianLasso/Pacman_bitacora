import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';
import 'haptics_stub.dart' if (dart.library.js_interop) 'haptics_web.dart';

/// Centraliza la respuesta háptica/vibración respetando `AppSettings.hapticsEnabled`
/// tanto en dispositivos móviles nativos (Android/iOS) como en web móvil.
class HapticsManager {
  HapticsManager._();

  /// Toque suave al girar, cambiar ajustes o elegir una opción de reto.
  static void selection() {
    if (!AppSettings.hapticsEnabled) return;
    if (kIsWeb) {
      triggerWebVibration(12);
    } else {
      unawaited(HapticFeedback.selectionClick());
    }
  }

  /// Pulso ligero al comer una fruta o cruzar un portal.
  static void light() {
    if (!AppSettings.hapticsEnabled) return;
    if (kIsWeb) {
      triggerWebVibration(20);
    } else {
      unawaited(HapticFeedback.lightImpact());
    }
  }

  /// Pulso medio al atrapar un fantasma, acertar un reto o completar nivel.
  static void medium() {
    if (!AppSettings.hapticsEnabled) return;
    if (kIsWeb) {
      triggerWebVibration(35);
    } else {
      unawaited(HapticFeedback.mediumImpact());
    }
  }

  /// Pulso fuerte al activar Súper Poder x2 o perder una vida.
  static void heavy() {
    if (!AppSettings.hapticsEnabled) return;
    if (kIsWeb) {
      triggerWebVibration(65);
    } else {
      unawaited(HapticFeedback.heavyImpact());
    }
  }
}
