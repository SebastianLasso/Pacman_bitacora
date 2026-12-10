import 'package:shared_preferences/shared_preferences.dart';

/// Guarda y consulta el mejor puntaje (High Score) en el dispositivo.
class HighScoreStorage {
  HighScoreStorage._();

  static const String _key = 'pacman_high_score';
  static int _cached = 0;

  static int get cachedHighScore => _cached;

  static Future<int> loadHighScore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _cached = prefs.getInt(_key) ?? _cached;
    } catch (_) {
      // En tests o plataformas sin canal disponible usamos el valor en memoria.
    }
    return _cached;
  }

  /// Guarda [score] si supera el récord actual. Devuelve `true` si hubo nuevo récord.
  static Future<bool> saveIfHigher(int score) async {
    if (score <= _cached) return false;
    _cached = score;
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getInt(_key) ?? 0;
      if (score > stored) {
        await prefs.setInt(_key, score);
      } else {
        _cached = stored;
        return false;
      }
    } catch (_) {
      // Conservamos el récord en memoria si falla el almacenamiento local.
    }
    return true;
  }

  /// Restablece el récord a cero en memoria y almacenamiento local.
  static Future<void> resetAll() async {
    _cached = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {
      // En tests o entornos sin canal nativo basta limpiar memoria.
    }
  }

  /// Solo para pruebas unitarias.
  static void resetCacheForTest() {
    _cached = 0;
  }
}
