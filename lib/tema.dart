import 'package:flutter/material.dart';

/// Colores de los bocetos.
class Colores {
  static const verde = Color(0xFF0E7C66);
  static const verdeOscuro = Color(0xFF0A5C4C);
  static const verdeClaro = Color(0xFFE1F2EC);
  static const verdeSuave = Color(0xFFE6F3EF);
  static const tinta = Color(0xFF15201B);
  static const gris = Color(0xFF5B6660);
  static const borde = Color(0xFFE3E6E1);
  static const bordeCampo = Color(0xFFCBD2CC);
  static const fondo = Color(0xFFF4F5F2);
  static const ambarFondo = Color(0xFFFDF0DC);
  static const ambarTexto = Color(0xFF8A4B00);
  static const ambarFuerte = Color(0xFFB45309);
  static const rojoFondo = Color(0xFFFBE3DA);
  static const rojoTexto = Color(0xFF8F2A0A);
  static const rojoFuerte = Color(0xFFC2410C);
  static const cuidadoFondo = Color(0xFFFBE9E2);
  static const cuidadoTexto = Color(0xFF4A1606);
}

ThemeData construirTema() {
  final esquema = ColorScheme.fromSeed(
    seedColor: Colores.verde,
    primary: Colores.verde,
    surface: Colors.white,
  );
  final bordeCampo = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: Colores.bordeCampo, width: 1.5),
  );
  final formaBoton = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  const textoBoton = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Colores.fondo,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colores.fondo,
      foregroundColor: Colores.tinta,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: Colores.tinta,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: bordeCampo,
      enabledBorder: bordeCampo,
      focusedBorder: bordeCampo.copyWith(
        borderSide: const BorderSide(color: Colores.verde, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        shape: formaBoton,
        textStyle: textoBoton,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: Colores.verde,
        side: const BorderSide(color: Colores.verde, width: 1.5),
        shape: formaBoton,
        textStyle: textoBoton.copyWith(fontSize: 16),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colores.borde),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
