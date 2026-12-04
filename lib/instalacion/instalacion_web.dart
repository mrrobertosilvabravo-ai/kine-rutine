// Este archivo solo se usa en la web (ver instalacion.dart).
// ignore: avoid_web_libraries_in_flutter
import 'dart:js_interop';

// Funciones definidas en web/index.html.
@JS('kineInstalable')
external JSBoolean _instalable();

@JS('kineInstalar')
external JSPromise<JSString> _instalar();

@JS('kineEnModoApp')
external JSBoolean _enModoApp();

@JS('kineSistema')
external JSString _sistema();

@JS('kineLeer')
external JSString? _leer(JSString clave);

@JS('kineGuardar')
external void _guardar(JSString clave, JSString valor);

@JS('kineAlCambiar')
external set _alCambiar(JSFunction? funcion);

/// Versión web: usa el aviso de instalación de Chrome y Edge.
class Instalacion {
  static final Set<void Function()> _oyentes = {};

  /// Verdadero cuando el navegador permite instalar con un botón
  /// (Chrome o Edge, y la app todavía no está instalada).
  static bool get instalable {
    try {
      return _instalable().toDart;
    } catch (_) {
      return false;
    }
  }

  /// Abre el diálogo de instalación. Devuelve true si la persona aceptó.
  static Future<bool> instalar() async {
    try {
      final resultado = await _instalar().toDart;
      return resultado.toDart == 'accepted';
    } catch (_) {
      return false;
    }
  }

  /// Verdadero si la app se abrió desde su ícono (ya instalada).
  static bool get enModoApp {
    try {
      return _enModoApp().toDart;
    } catch (_) {
      return false;
    }
  }

  /// 'ios', 'android' u 'otro'.
  static String get sistema {
    try {
      return _sistema().toDart;
    } catch (_) {
      return 'otro';
    }
  }

  static String? leer(String clave) {
    try {
      return _leer(clave.toJS)?.toDart;
    } catch (_) {
      return null;
    }
  }

  static void guardar(String clave, String valor) {
    try {
      _guardar(clave.toJS, valor.toJS);
    } catch (_) {}
  }

  /// Avisa cuando cambia si se puede instalar (por ejemplo, cuando Chrome
  /// termina de revisar la página, o cuando la app se instala).
  static void escuchar(void Function() oyente) {
    if (_oyentes.isEmpty) {
      try {
        _alCambiar = _notificar.toJS;
      } catch (_) {}
    }
    _oyentes.add(oyente);
  }

  static void dejarDeEscuchar(void Function() oyente) {
    _oyentes.remove(oyente);
  }

  static void _notificar() {
    for (final oyente in _oyentes.toList()) {
      oyente();
    }
  }
}
