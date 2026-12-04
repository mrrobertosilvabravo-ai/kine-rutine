# Kine Rutine (prototipo)

Prototipo de la app de entrenamiento kinésico. Flutter + Supabase. **Solo datos ficticios.**

## Probar en el computador

En la terminal de VS Code, dentro de `C:\dev\app-kine`:

```
flutter analyze > analisis.txt
flutter test
flutter run -d edge
```

- `flutter analyze` revisa el código y guarda el resultado en `analisis.txt`.
- `flutter run -d edge` abre la app en Edge. Con la app abierta, presiona `R` en la terminal para recargar los cambios, o `q` para cerrarla.

## Versión web publicada

El código está en GitHub. Cada vez que se suben cambios, GitHub revisa el código, corre las pruebas, compila la versión web y la publica en GitHub Pages (`.github/workflows/publicar-web.yml`). Tarda unos 5 minutos.

Para subir cambios desde VS Code: panel **Source Control** (Ctrl+Shift+G) → escribe qué cambió → **Commit** → **Sync Changes**.

El avance de cada publicación se ve en la pestaña **Actions** del repositorio en GitHub.

## Supabase

- `lib/config.dart` tiene la Project URL y la Publishable key. Son públicas por diseño. Nunca pongas aquí la secret key.
- `supabase/` tiene los scripts de la base de datos. Las reglas de acceso (quién ve qué) están en la base de datos, no en la app.
  - `01_esquema_y_reglas.sql`: tablas y reglas de acceso.
  - `02_catalogo_ejercicios.sql`: catálogo inicial de ejercicios.
  - `03_eliminar_ejercicios.sql`: solo para proyectos creados con la primera versión del script 1.

## Estructura

```
lib/
  main.dart              inicio de la app
  config.dart            datos de Supabase
  tema.dart              colores y estilos
  formato.dart           fechas y números en español
  datos/
    modelos.dart         clases de cada tabla
    repositorio.dart     consultas a Supabase
  widgets/comunes.dart   piezas que se repiten
  pantallas/
    acceso.dart          inicio de sesión y creación de contraseña
    kine/                pantallas de la kinesióloga
    paciente/            pantallas del paciente
web/                     página, ícono y manifiesto de la versión web
supabase/                scripts de la base de datos
```
