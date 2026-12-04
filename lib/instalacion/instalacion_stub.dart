/// Versión para apps nativas y pruebas: no hay nada que instalar.
class Instalacion {
  static bool get instalable => false;

  static Future<bool> instalar() async => false;

  /// Fuera de la web la app siempre está instalada.
  static bool get enModoApp => true;

  /// 'ios', 'android' u 'otro'.
  static String get sistema => 'otro';

  static String? leer(String clave) => null;

  static void guardar(String clave, String valor) {}

  static void escuchar(void Function() oyente) {}

  static void dejarDeEscuchar(void Function() oyente) {}
}
