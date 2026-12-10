{{flutter_js}}
{{flutter_build_config}}

// Desregistra cualquier Service Worker antiguo de Flutter para que al abrir
// el enlace de GitHub Pages siempre se cargue la última versión publicada.
if ('serviceWorker' in navigator) {
  navigator.serviceWorker.getRegistrations().then(function (registrations) {
    for (var i = 0; i < registrations.length; i++) {
      registrations[i].unregister();
    }
  });
}

_flutter.loader.load();
