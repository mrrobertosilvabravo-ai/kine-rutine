import 'package:app_kine/datos/modelos.dart';
import 'package:app_kine/formato.dart';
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
}
