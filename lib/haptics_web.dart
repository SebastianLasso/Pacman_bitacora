import 'dart:js_interop';

@JS('navigator.vibrate')
external JSAny? _jsVibrate(JSAny pattern);

/// Activa la vibración háptica en navegadores móviles compatibles (ej. Chrome
/// en Android en GitHub Pages) cuando el usuario tiene habilitada la opción.
void triggerWebVibration(int durationMs) {
  try {
    _jsVibrate(durationMs.toJS);
  } catch (_) {
    // Algunos navegadores (como Safari iOS o escritorio) no soportan vibrate.
  }
}
