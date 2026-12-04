// Service worker de Kine Rutine.
//
// Permite que Chrome y Edge ofrezcan instalar la app desde el botón
// «Instalar», y muestra un aviso cuando no hay internet.
// No guarda la app en caché: siempre se carga la última versión publicada.

self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', (evento) => {
  evento.waitUntil(self.clients.claim());
});

const SIN_CONEXION = `<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Kine Rutine</title>
</head>
<body style="margin:0;font-family:system-ui,sans-serif;background:#F4F5F2;color:#15201B">
<div style="max-width:420px;margin:0 auto;padding:48px 24px;text-align:center">
<h1 style="font-size:24px">Sin conexión</h1>
<p style="font-size:17px;line-height:1.5;color:#5B6660">Kine Rutine necesita internet para mostrar tu rutina. Revisa tu conexión y vuelve a intentarlo.</p>
<button onclick="location.reload()" style="margin-top:16px;height:52px;padding:0 24px;border:0;border-radius:14px;background:#0E7C66;color:#fff;font-size:17px;font-weight:700">Reintentar</button>
</div>
</body>
</html>`;

self.addEventListener('fetch', (evento) => {
  // Solo las aperturas de página; el resto (datos, imágenes) pasa directo.
  if (evento.request.mode !== 'navigate') return;
  evento.respondWith(
    fetch(evento.request).catch(
      () => new Response(SIN_CONEXION, {
        headers: { 'Content-Type': 'text/html; charset=utf-8' },
      }),
    ),
  );
});
