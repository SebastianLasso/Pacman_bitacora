import 'dart:js_interop';

@JS('window.open')
external JSObject? _windowOpen(JSString url, JSString target, JSString features);

/// Abre un enlace externo en una pestaña nueva en navegador web.
bool openExternalUrl(String url) {
  try {
    _windowOpen(url.toJS, '_blank'.toJS, 'noopener,noreferrer'.toJS);
    return true;
  } catch (_) {
    return false;
  }
}
