{{flutter_js}}
{{flutter_build_config}}

// Limpia cualquier Service Worker y Cache Storage antiguo antes de arrancar
// Flutter para evitar que el navegador muestre versiones viejas en GitHub Pages.
(async function () {
  try {
    if ('serviceWorker' in navigator) {
      const regs = await navigator.serviceWorker.getRegistrations();
      await Promise.all(regs.map(function (r) { return r.unregister(); }));
    }
    if ('caches' in window) {
      const keys = await caches.keys();
      await Promise.all(keys.map(function (k) { return caches.delete(k); }));
    }
  } catch (_) {}
  _flutter.loader.load();
})();
