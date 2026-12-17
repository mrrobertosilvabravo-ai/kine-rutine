// Historial por ejercicio: agrupa las series de todas las sesiones y
// calcula cómo cambió el peso.

import '../formato.dart';
import 'modelos.dart';

/// Lo que se hizo de un ejercicio en una sesión.
class RegistroEjercicio {
  RegistroEjercicio({
    required this.sesionId,
    required this.fecha,
    required this.series,
  });

  final String sesionId;
  final DateTime fecha;
  final List<SerieRealizada> series; // ordenadas por número de serie

  /// El peso más alto usado en la sesión (null si no se usó peso).
  double? get pesoMaximo {
    double? maximo;
    for (final s in series) {
      final kg = s.pesoKg;
      if (kg != null && (maximo == null || kg > maximo)) maximo = kg;
    }
    return maximo;
  }

  bool get enSegundos => series.any((s) => s.enSegundos);
}

/// Todas las veces que se hizo un ejercicio, de la más reciente a la más
/// antigua.
class ProgresoEjercicio {
  ProgresoEjercicio({
    required this.ejercicioId,
    required this.nombre,
    required this.registros,
  });

  final String ejercicioId;
  final String nombre;
  final List<RegistroEjercicio> registros;

  DateTime get ultimaVez => registros.first.fecha;

  /// Peso de la sesión más reciente que tuvo peso.
  double? get pesoActual {
    for (final r in registros) {
      final kg = r.pesoMaximo;
      if (kg != null) return kg;
    }
    return null;
  }

  /// Peso de la primera sesión que tuvo peso.
  double? get pesoInicial {
    for (final r in registros.reversed) {
      final kg = r.pesoMaximo;
      if (kg != null) return kg;
    }
    return null;
  }

  /// Cuánto cambió el peso desde la primera vez (null si no hay peso).
  double? get cambio {
    final actual = pesoActual;
    final inicial = pesoInicial;
    if (actual == null || inicial == null) return null;
    return actual - inicial;
  }

  /// Cambio de peso del registro [i] respecto de la vez anterior con peso.
  double? cambioRespectoAnterior(int i) {
    final kg = registros[i].pesoMaximo;
    if (kg == null) return null;
    for (var j = i + 1; j < registros.length; j++) {
      final anterior = registros[j].pesoMaximo;
      if (anterior != null) return kg - anterior;
    }
    return null;
  }
}

/// Agrupa las series de las sesiones por ejercicio. El ejercicio hecho más
/// recientemente queda primero.
List<ProgresoEjercicio> progresoPorEjercicio(List<Sesion> sesiones) {
  final ordenadas = [...sesiones]..sort((a, b) => b.fecha.compareTo(a.fecha));
  final registros = <String, List<RegistroEjercicio>>{};
  final nombres = <String, String>{};
  for (final sesion in ordenadas) {
    final porEjercicio = <String, List<SerieRealizada>>{};
    for (final serie in sesion.series) {
      porEjercicio.putIfAbsent(serie.ejercicioId, () => []).add(serie);
    }
    porEjercicio.forEach((ejercicioId, series) {
      series.sort((a, b) => a.numeroSerie.compareTo(b.numeroSerie));
      nombres.putIfAbsent(ejercicioId, () => series.first.ejercicioNombre);
      registros.putIfAbsent(ejercicioId, () => []).add(RegistroEjercicio(
            sesionId: sesion.id,
            fecha: sesion.fecha,
            series: series,
          ));
    });
  }
  final lista = [
    for (final e in registros.entries)
      ProgresoEjercicio(
        ejercicioId: e.key,
        nombre: nombres[e.key]!,
        registros: e.value,
      ),
  ]..sort((a, b) => b.ultimaVez.compareTo(a.ultimaVez));
  return lista;
}

/// «3 series · 12,5 kg» o, sin peso, «3 series · 10 reps».
String resumenRegistro(RegistroEjercicio r) {
  final n = r.series.length;
  final partes = <String>['$n ${n == 1 ? 'serie' : 'series'}'];
  final kg = r.pesoMaximo;
  if (kg != null) {
    partes.add(formatoKg(kg));
  } else {
    final reps = r.series.map((s) => s.repeticiones).whereType<int>().toList();
    if (reps.isNotEmpty) {
      final maximo = reps.reduce((a, b) => a > b ? a : b);
      partes.add('$maximo ${r.enSegundos ? 's' : 'reps'}');
    }
  }
  return partes.join(' · ');
}

/// «+2,5 kg», «−1 kg» o «igual».
String textoCambioKg(double cambio) {
  if (cambio.abs() < 0.001) return 'igual';
  final signo = cambio > 0 ? '+' : '−';
  return '$signo${formatoKg(cambio.abs())}';
}
