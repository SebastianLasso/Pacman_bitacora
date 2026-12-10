import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('document')
external _JsDocument get _document;

extension type _JsDocument(JSObject _) implements JSObject {
  external _JsAnchor createElement(JSString tagName);
  external _JsNode? get body;
}

extension type _JsNode(JSObject _) implements JSObject {
  external void appendChild(JSObject child);
  external void removeChild(JSObject child);
}

extension type _JsAnchor(JSObject _) implements JSObject {
  external set href(JSString value);
  external set download(JSString value);
  external void click();
}

/// Descarga el diploma renderizado como imagen PNG directamente en navegador web.
bool downloadDiplomaPng(Uint8List pngBytes, String filename) {
  try {
    final base64Data = base64Encode(pngBytes);
    final anchor = _document.createElement('a'.toJS);
    anchor.href = 'data:image/png;base64,$base64Data'.toJS;
    anchor.download = filename.toJS;
    final body = _document.body;
    if (body != null) {
      body.appendChild(anchor);
      anchor.click();
      body.removeChild(anchor);
    } else {
      anchor.click();
    }
    return true;
  } catch (_) {
    return false;
  }
}
