import 'package:app_kine/datos/modelos.dart';
import 'package:app_kine/datos/progreso.dart';
import 'package:app_kine/formato.dart';
import 'package:app_kine/pantallas/consentimiento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los kilos usan coma decimal', () {
    expect(formatoKg(17.5), '17,5 kg');
    expect(formatoKg(20), '20 kg');
    expect(formatoKg(null), '—');
  });

  test('lee números con coma o punto', () {
    expect(leerNumero('61,5'), 61.5);
    expect(leerNumero('61.5'), 61.5);
    expect(leerNumero(''), isNull);
    expect(leerNumero('abc'), isNull);
    expect(leerNumero(' 7,5 kg'), 7.5);
    expect(leerNumero('7.5kg'), 7.5);
    expect(leerNumero('1,5 min'), 1.5);
    expect(leerNumero('7 , 5'), 7.5);
  });

  test('reconoce repeticiones en segundos', () {
    expect(esTiempo('30 s'), isTrue);
    expect(esTiempo('45seg'), isTrue);
    expect(esTiempo('30 segundos'), isTrue);
    expect(esTiempo('12'), isFalse);
    expect(esTiempo('8-10'), isFalse);
  });

  test('toma el primer número de las repeticiones', () {
    expect(primerNumero('8-10'), 8);
    expect(primerNumero('30 s'), 30);
    expect(primerNumero('al fallo'), 10);
  });

  testWidgets('Continuar se activa solo al marcar la casilla', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: PantallaConsentimiento(alAceptar: () {})),
    );
    FilledButton boton() => tester.widget<FilledButton>(find.byType(FilledButton));

    expect(boton().onPressed, isNull);
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(boton().onPressed, isNotNull);
  });

  test('el descanso se muestra en minutos', () {
    expect(formatoDescanso(120), '2 min');
    expect(formatoDescanso(90), '1 min 30 s');
    expect(formatoDescanso(45), '45 s');
    expect(segundosDesdeMinutos('1,5'), 90);
    expect(segundosDesdeMinutos('2'), 120);
    expect(segundosDesdeMinutos(''), isNull);
  });

  test('el historial por ejercicio calcula el cambio de peso', () {
    SerieRealizada serie(String id, int numero, double? kg) => SerieRealizada(
          id: id,
          ejercicioId: 'sentadilla',
          ejercicioNombre: 'Sentadilla',
          numeroSerie: numero,
          creadoEn: DateTime(2026, 12, 1),
          repeticiones: 10,
          pesoKg: kg,
        );
    final sesiones = [
      Sesion(
        id: 's1',
        pacienteId: 'p',
        fecha: DateTime(2026, 12, 1),
        series: [serie('a', 1, 10), serie('b', 2, 10)],
      ),
      Sesion(
        id: 's2',
        pacienteId: 'p',
        fecha: DateTime(2026, 12, 8),
        series: [serie('c', 2, 15), serie('d', 1, 12.5)],
      ),
    ];
    final progreso = progresoPorEjercicio(sesiones).single;
    expect(progreso.registros.first.sesionId, 's2');
    expect(progreso.registros.first.series.first.numeroSerie, 1);
    expect(progreso.pesoInicial, 10);
    expect(progreso.pesoActual, 15);
    expect(progreso.cambio, 5);
    expect(progreso.cambioRespectoAnterior(0), 5);
    expect(progreso.cambioRespectoAnterior(1), isNull);
    expect(textoCambioKg(5), '+5 kg');
    expect(textoCambioKg(-2.5), '−2,5 kg');
    expect(resumenRegistro(progreso.registros.first), '2 series · 15 kg');
  });
}
