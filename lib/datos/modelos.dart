// Clases que representan las tablas de Supabase.

import '../formato.dart';

DateTime? _fecha(dynamic valor) =>
    valor == null ? null : DateTime.parse(valor as String);

double? _decimal(dynamic valor) =>
    valor == null ? null : (valor as num).toDouble();

List<Map<String, dynamic>> _lista(dynamic valor) =>
    valor == null ? const [] : (valor as List).cast<Map<String, dynamic>>();

const textoSexo = {
  'femenino': 'Femenino',
  'masculino': 'Masculino',
  'otro': 'Otro',
};

const textoEstado = {
  'activa': 'Activa',
  'en_recuperacion': 'En recuperación',
  'resuelta': 'Resuelta',
};

/// Capacidades que se miden con las pruebas específicas.
const textoCapacidad = {
  'equilibrio': 'Equilibrio',
  'estabilidad': 'Estabilidad',
  'velocidad': 'Velocidad',
  'fuerza': 'Fuerza',
  'movilidad': 'Movilidad',
  'resistencia': 'Resistencia',
  'coordinacion': 'Coordinación',
  'otra': 'Otra',
};

const gruposMusculares = [
  'Piernas',
  'Glúteos',
  'Pecho',
  'Espalda',
  'Hombros',
  'Brazos',
  'Core',
  'Equilibrio',
];

class Perfil {
  Perfil({
    required this.id,
    required this.correo,
    required this.rol,
    this.nombre,
  });

  final String id;
  final String correo;
  final String rol;
  final String? nombre;

  bool get esKinesiologa => rol == 'kinesiologa';

  factory Perfil.desdeMapa(Map<String, dynamic> m) => Perfil(
        id: m['id'] as String,
        correo: m['correo'] as String,
        rol: m['rol'] as String,
        nombre: m['nombre'] as String?,
      );
}

class Paciente {
  Paciente({
    required this.id,
    required this.kinesiologaId,
    required this.correo,
    required this.nombre,
    this.usuarioId,
    this.fechaNacimiento,
    this.sexo,
    this.estaturaCm,
    this.pesoKg,
    this.telefono,
    this.rutinaActiva,
  });

  final String id;
  final String kinesiologaId;
  final String correo;
  final String nombre;
  final String? usuarioId;
  final DateTime? fechaNacimiento;
  final String? sexo;
  final double? estaturaCm;
  final double? pesoKg;
  final String? telefono;

  /// Nombre de la rutina activa (solo viene en la lista de pacientes).
  final String? rutinaActiva;

  bool get tieneCuenta => usuarioId != null;

  String get primerNombre => nombre.trim().split(RegExp(r'\s+')).first;

  String get iniciales {
    final partes =
        nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    final primera = partes.first[0];
    final segunda = partes.length > 1 ? partes[1][0] : '';
    return (primera + segunda).toUpperCase();
  }

  factory Paciente.desdeMapa(Map<String, dynamic> m) {
    String? rutina;
    for (final r in _lista(m['rutinas'])) {
      if (r['activa'] == true) rutina = r['nombre'] as String?;
    }
    return Paciente(
      id: m['id'] as String,
      kinesiologaId: m['kinesiologa_id'] as String,
      correo: m['correo'] as String,
      nombre: m['nombre'] as String,
      usuarioId: m['usuario_id'] as String?,
      fechaNacimiento: _fecha(m['fecha_nacimiento']),
      sexo: m['sexo'] as String?,
      estaturaCm: _decimal(m['estatura_cm']),
      pesoKg: _decimal(m['peso_kg']),
      telefono: m['telefono'] as String?,
      rutinaActiva: rutina,
    );
  }
}

class CondicionSalud {
  CondicionSalud({
    this.id,
    required this.tipo,
    required this.descripcion,
    this.zona,
    this.estado,
  });

  final String? id;
  final String tipo; // diagnostico | lesion
  final String descripcion;
  final String? zona;
  final String? estado; // activa | en_recuperacion | resuelta

  bool get esLesion => tipo == 'lesion';

  factory CondicionSalud.desdeMapa(Map<String, dynamic> m) => CondicionSalud(
        id: m['id'] as String?,
        tipo: m['tipo'] as String,
        descripcion: m['descripcion'] as String,
        zona: m['zona'] as String?,
        estado: m['estado'] as String?,
      );
}

/// Prueba específica de una evaluación: capacidad, prueba y resultado.
class PruebaEspecifica {
  PruebaEspecifica({
    this.id,
    required this.capacidad,
    required this.nombre,
    this.resultado,
    this.observaciones,
    this.orden = 0,
  });

  final String? id;
  final String capacidad; // equilibrio | estabilidad | velocidad | …
  final String nombre;
  final String? resultado;
  final String? observaciones;
  final int orden;

  String get capacidadTexto => textoCapacidad[capacidad] ?? capacidad;

  factory PruebaEspecifica.desdeMapa(Map<String, dynamic> m) => PruebaEspecifica(
        id: m['id'] as String?,
        capacidad: m['capacidad'] as String,
        nombre: m['nombre'] as String,
        resultado: m['resultado'] as String?,
        observaciones: m['observaciones'] as String?,
        orden: (m['orden'] as int?) ?? 0,
      );
}

class Evaluacion {
  Evaluacion({
    required this.id,
    required this.pacienteId,
    required this.fecha,
    required this.tipo,
    this.motivo,
    this.antecedentes,
    this.objetivos,
    this.contraindicaciones,
    this.condiciones = const [],
    this.pruebas = const [],
  });

  final String id;
  final String pacienteId;
  final DateTime fecha;
  final String tipo; // inicial | reevaluacion
  final String? motivo;
  final String? antecedentes;
  final String? objetivos;
  final String? contraindicaciones;
  final List<CondicionSalud> condiciones;
  final List<PruebaEspecifica> pruebas;

  String get tipoTexto => tipo == 'reevaluacion' ? 'Reevaluación' : 'Inicial';

  factory Evaluacion.desdeMapa(Map<String, dynamic> m) => Evaluacion(
        id: m['id'] as String,
        pacienteId: m['paciente_id'] as String,
        fecha: _fecha(m['fecha'])!,
        tipo: m['tipo'] as String,
        motivo: m['motivo'] as String?,
        antecedentes: m['antecedentes'] as String?,
        objetivos: m['objetivos'] as String?,
        contraindicaciones: m['contraindicaciones'] as String?,
        condiciones: _lista(m['condiciones_salud'])
            .map(CondicionSalud.desdeMapa)
            .toList(),
        pruebas: _lista(m['pruebas_especificas'])
            .map(PruebaEspecifica.desdeMapa)
            .toList()
          ..sort((a, b) => a.orden.compareTo(b.orden)),
      );
}

class Ejercicio {
  Ejercicio({required this.id, required this.nombre, required this.grupoMuscular});

  final String id;
  final String nombre;
  final String grupoMuscular;

  factory Ejercicio.desdeMapa(Map<String, dynamic> m) => Ejercicio(
        id: m['id'] as String,
        nombre: m['nombre'] as String,
        grupoMuscular: m['grupo_muscular'] as String,
      );
}

class EjercicioPlanificado {
  EjercicioPlanificado({
    required this.id,
    required this.diaId,
    required this.ejercicio,
    required this.series,
    required this.repeticiones,
    this.pesoKg,
    this.descansoSeg,
    this.indicaciones,
    required this.orden,
  });

  final String id;
  final String diaId;
  final Ejercicio ejercicio;
  final int series;
  final String repeticiones; // "12", "8-10", "30 s"
  final double? pesoKg;
  final int? descansoSeg;
  final String? indicaciones;
  final int orden;

  String get resumen {
    final partes = <String>['$series × $repeticiones'];
    if (pesoKg != null) partes.add(formatoKg(pesoKg));
    if (descansoSeg != null) partes.add('descanso ${formatoDescanso(descansoSeg!)}');
    return partes.join(' · ');
  }

  factory EjercicioPlanificado.desdeMapa(Map<String, dynamic> m) =>
      EjercicioPlanificado(
        id: m['id'] as String,
        diaId: m['dia_id'] as String,
        ejercicio: Ejercicio.desdeMapa(m['ejercicios'] as Map<String, dynamic>),
        series: m['series'] as int,
        repeticiones: m['repeticiones'] as String,
        pesoKg: _decimal(m['peso_kg']),
        descansoSeg: m['descanso_seg'] as int?,
        indicaciones: m['indicaciones'] as String?,
        orden: m['orden'] as int,
      );
}

class DiaRutina {
  DiaRutina({
    required this.id,
    required this.nombre,
    required this.orden,
    required this.ejercicios,
  });

  final String id;
  final String nombre;
  final int orden;
  final List<EjercicioPlanificado> ejercicios;

  factory DiaRutina.desdeMapa(Map<String, dynamic> m) {
    final ejercicios = _lista(m['ejercicios_planificados'])
        .map(EjercicioPlanificado.desdeMapa)
        .toList()
      ..sort((a, b) => a.orden.compareTo(b.orden));
    return DiaRutina(
      id: m['id'] as String,
      nombre: m['nombre'] as String,
      orden: m['orden'] as int,
      ejercicios: ejercicios,
    );
  }
}

class Rutina {
  Rutina({
    required this.id,
    required this.pacienteId,
    required this.nombre,
    required this.fechaInicio,
    required this.activa,
    required this.dias,
    this.evaluacionId,
  });

  final String id;
  final String pacienteId;
  final String nombre;
  final DateTime fechaInicio;
  final bool activa;
  final List<DiaRutina> dias;
  final String? evaluacionId;

  factory Rutina.desdeMapa(Map<String, dynamic> m) {
    final dias = _lista(m['dias_rutina']).map(DiaRutina.desdeMapa).toList()
      ..sort((a, b) => a.orden.compareTo(b.orden));
    return Rutina(
      id: m['id'] as String,
      pacienteId: m['paciente_id'] as String,
      nombre: m['nombre'] as String,
      fechaInicio: _fecha(m['fecha_inicio'])!,
      activa: m['activa'] as bool,
      dias: dias,
      evaluacionId: m['evaluacion_id'] as String?,
    );
  }
}

class SerieRealizada {
  SerieRealizada({
    required this.id,
    required this.ejercicioId,
    required this.ejercicioNombre,
    required this.numeroSerie,
    required this.creadoEn,
    this.ejercicioPlanificadoId,
    this.repeticiones,
    this.pesoKg,
    this.dolor,
    this.comentario,
    this.plan,
    this.enSegundos = false,
  });

  final String id;
  final String ejercicioId;
  final String ejercicioNombre;
  final int numeroSerie;
  final DateTime creadoEn;
  final String? ejercicioPlanificadoId;
  final int? repeticiones;
  final double? pesoKg;
  final int? dolor;
  final String? comentario;

  /// Lo planificado, por ejemplo «3 × 12 · 20 kg». Null si ya no existe.
  final String? plan;
  final bool enSegundos;

  factory SerieRealizada.desdeMapa(Map<String, dynamic> m) {
    final ejercicio = m['ejercicios'] as Map<String, dynamic>?;
    final planificado = m['ejercicios_planificados'] as Map<String, dynamic>?;
    String? plan;
    var enSegundos = false;
    if (planificado != null) {
      final reps = planificado['repeticiones'] as String;
      final peso = _decimal(planificado['peso_kg']);
      plan = '${planificado['series']} × $reps'
          '${peso == null ? '' : ' · ${formatoKg(peso)}'}';
      enSegundos = esTiempo(reps);
    }
    return SerieRealizada(
      id: m['id'] as String,
      ejercicioId: m['ejercicio_id'] as String,
      ejercicioNombre: (ejercicio?['nombre'] as String?) ?? 'Ejercicio',
      numeroSerie: m['numero_serie'] as int,
      creadoEn: _fecha(m['creado_en'])!,
      ejercicioPlanificadoId: m['ejercicio_planificado_id'] as String?,
      repeticiones: m['repeticiones'] as int?,
      pesoKg: _decimal(m['peso_kg']),
      dolor: m['dolor'] as int?,
      comentario: m['comentario'] as String?,
      plan: plan,
      enSegundos: enSegundos,
    );
  }
}

class Sesion {
  Sesion({
    required this.id,
    required this.pacienteId,
    required this.fecha,
    required this.series,
    this.diaId,
    this.diaNombre,
    this.comentario,
  });

  final String id;
  final String pacienteId;
  final DateTime fecha;
  final List<SerieRealizada> series;
  final String? diaId;
  final String? diaNombre;
  final String? comentario;

  int? get dolorMaximo {
    int? maximo;
    for (final s in series) {
      final d = s.dolor;
      if (d != null && (maximo == null || d > maximo)) maximo = d;
    }
    return maximo;
  }

  int get ejerciciosHechos => series.map((s) => s.ejercicioId).toSet().length;

  factory Sesion.desdeMapa(Map<String, dynamic> m) {
    final dia = m['dias_rutina'] as Map<String, dynamic>?;
    final series = _lista(m['series_realizadas'])
        .map(SerieRealizada.desdeMapa)
        .toList()
      ..sort((a, b) => a.creadoEn.compareTo(b.creadoEn));
    return Sesion(
      id: m['id'] as String,
      pacienteId: m['paciente_id'] as String,
      fecha: _fecha(m['fecha'])!,
      series: series,
      diaId: m['dia_id'] as String?,
      diaNombre: dia?['nombre'] as String?,
      comentario: m['comentario'] as String?,
    );
  }
}

/// Aceptación del texto de participación en la prueba.
class Consentimiento {
  Consentimiento({required this.version, required this.aceptadoEn});

  final String version;
  final DateTime aceptadoEn;

  factory Consentimiento.desdeMapa(Map<String, dynamic> m) => Consentimiento(
        version: m['version'] as String,
        aceptadoEn: _fecha(m['aceptado_en'])!.toLocal(),
      );
}

/// «30 s», «45 seg» o «30 segundos» se registran en segundos.
bool esTiempo(String repeticiones) => RegExp(
      r'\d+\s*s(eg(undos)?)?\b',
      caseSensitive: false,
    ).hasMatch(repeticiones);

/// Primer número de «8-10» (8) o «30 s» (30). Si no hay, 10.
int primerNumero(String texto) =>
    int.tryParse(RegExp(r'\d+').firstMatch(texto)?.group(0) ?? '') ?? 10;
