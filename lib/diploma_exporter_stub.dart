import 'dart:typed_data';

/// En plataformas no-web devuelve `false` para indicar que se use el resumen
/// copiable al portapapeles.
bool downloadDiplomaPng(Uint8List pngBytes, String filename) => false;
