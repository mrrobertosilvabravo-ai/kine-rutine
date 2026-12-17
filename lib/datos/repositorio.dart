// Todas las consultas a Supabase. Las reglas de acceso (RLS) viven en la
// base de datos: aquí no hace falta filtrar por kinesióloga o paciente.

import 'package:supabase_flutter/supabase_flutter.dart';

import '../formato.dart';
import 'modelos.dart';

/// Datos de un día de la rutina listos para guardar.
class DiaParaGuardar {
  DiaParaGuardar({this.id, required this.nombre, required this.ejercicios});

  final String? id;
  final String nombre;
  final List<PlanParaGuardar> ejercicios;
}

/// Datos de un ejercicio de la rutina listos para guardar.
class PlanParaGuardar {
  PlanParaGuardar({
    this.id,
    required this.ejercicioId,
    required this.series,
    required this.repeticiones,
    this.pesoKg,
    this.descansoSeg,
    this.indicaciones,
  });

  final String? id;
  final String ejercicioId;
  final int series;
  final String repeticiones;
  final double? pesoKg;
  final int? descansoSeg;
  final String? indicaciones;
}

class Repo {
  static SupabaseClient get _db => Supabase.instance.client;

  static const _rutinaCompleta =
      '*, dias_rutina(*, ejercicios_planificados(*, ejercicios(*)))';
  static const _sesionCompleta = '*, dias_rutina(nombre), '
      'series_realizadas(*, ejercicios(nombre), '
      'ejercicios_planificados(series, repeticiones, peso_kg))';

  // ---------------------------------------------------------------- Acceso

  static Future<void> iniciarSesion(String correo, String clave) async {
    await _db.auth.signInWithPassword(
      email: correo.trim().toLowerCase(),
      password: clave,
    );
  }

  static Future<void> crearCuenta(String correo, String clave) async {
    final email = correo.trim().toLowerCase();
    final respuesta = await _db.auth.signUp(email: email, password: clave);
    if (respuesta.session != null) return;
    // Sin sesión: Supabase quiere que se confirme el correo. Si el proyecto
    // permite entrar sin confirmarlo, se inicia sesión directamente.
    try {
      await _db.auth.signInWithPassword(email: email, password: clave);
    } on AuthException {
      throw AuthException('email not confirmed');
    }
  }

  static Future<void> cerrarSesion() async {
    await _db.auth.signOut();
  }

  static Future<Perfil?> miPerfil() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    return perfil(uid);
  }

  static Future<Perfil?> perfil(String id) async {
    final fila = await _db.from('perfiles').select().eq('id', id).maybeSingle();
    return fila == null ? null : Perfil.desdeMapa(fila);
  }

  // -------------------------------------------------------- Consentimiento

  /// Verdadero si la persona conectada ya aceptó esa versión del texto.
  static Future<bool> aceptoConsentimiento(String tipo, String version) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return false;
    final fila = await _db
        .from('consentimientos')
        .select('id')
        .eq('usuario_id', uid)
        .eq('tipo', tipo)
        .eq('version', version)
        .maybeSingle();
    return fila != null;
  }

  static Future<void> aceptarConsentimiento(String tipo, String version) async {
    try {
      await _db
          .from('consentimientos')
          .insert({'tipo': tipo, 'version': version});
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow; // ya estaba aceptada
    }
  }

  /// Última aceptación de un paciente (para la ficha de la kinesióloga).
  static Future<Consentimiento?> ultimoConsentimiento(String usuarioId) async {
    final fila = await _db
        .from('consentimientos')
        .select()
        .eq('usuario_id', usuarioId)
        .order('aceptado_en', ascending: false)
        .limit(1)
        .maybeSingle();
    return fila == null ? null : Consentimiento.desdeMapa(fila);
  }

  // ------------------------------------------------------------- Pacientes

  static Future<List<Paciente>> pacientes() async {
    final filas = await _db
        .from('pacientes')
        .select('*, rutinas(nombre, activa)')
        .order('nombre');
    return filas.map(Paciente.desdeMapa).toList();
  }

  static Future<Paciente> paciente(String id) async {
    final fila = await _db.from('pacientes').select().eq('id', id).single();
    return Paciente.desdeMapa(fila);
  }

  /// Ficha del paciente que inició sesión.
  static Future<Paciente?> miPaciente() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final fila = await _db
        .from('pacientes')
        .select()
        .eq('usuario_id', uid)
        .maybeSingle();
    return fila == null ? null : Paciente.desdeMapa(fila);
  }

  static Future<Paciente> crearPaciente(Map<String, dynamic> datos) async {
    final fila = await _db.from('pacientes').insert(datos).select().single();
    return Paciente.desdeMapa(fila);
  }

  static Future<void> actualizarPaciente(
    String id,
    Map<String, dynamic> datos,
  ) async {
    await _db.from('pacientes').update(datos).eq('id', id);
  }

  // ----------------------------------------------------------- Evaluaciones

  static Future<Evaluacion?> ultimaEvaluacion(String pacienteId) async {
    final fila = await _db
        .from('evaluaciones')
        .select('*, condiciones_salud(*), pruebas_especificas(*)')
        .eq('paciente_id', pacienteId)
        .order('fecha', ascending: false)
        .order('creado_en', ascending: false)
        .limit(1)
        .maybeSingle();
    return fila == null ? null : Evaluacion.desdeMapa(fila);
  }

  static Future<void> guardarEvaluacion({
    String? id,
    required String pacienteId,
    required DateTime fecha,
    required String tipo,
    String? motivo,
    String? antecedentes,
    String? objetivos,
    String? contraindicaciones,
    required List<CondicionSalud> condiciones,
    required List<PruebaEspecifica> pruebas,
  }) async {
    final datos = <String, dynamic>{
      'paciente_id': pacienteId,
      'fecha': fechaIso(fecha),
      'tipo': tipo,
      'motivo': motivo,
      'antecedentes': antecedentes,
      'objetivos': objetivos,
      'contraindicaciones': contraindicaciones,
    };
    String evaluacionId;
    if (id == null) {
      final fila =
          await _db.from('evaluaciones').insert(datos).select('id').single();
      evaluacionId = fila['id'] as String;
    } else {
      await _db.from('evaluaciones').update(datos).eq('id', id);
      evaluacionId = id;
      await _db.from('condiciones_salud').delete().eq('evaluacion_id', id);
      await _db.from('pruebas_especificas').delete().eq('evaluacion_id', id);
    }
    if (condiciones.isNotEmpty) {
      await _db.from('condiciones_salud').insert([
        for (final c in condiciones)
          {
            'evaluacion_id': evaluacionId,
            'tipo': c.tipo,
            'descripcion': c.descripcion,
            'zona': c.zona,
            'estado': c.estado,
          },
      ]);
    }
    if (pruebas.isNotEmpty) {
      await _db.from('pruebas_especificas').insert([
        for (var i = 0; i < pruebas.length; i++)
          {
            'evaluacion_id': evaluacionId,
            'capacidad': pruebas[i].capacidad,
            'nombre': pruebas[i].nombre,
            'resultado': pruebas[i].resultado,
            'observaciones': pruebas[i].observaciones,
            'orden': i,
          },
      ]);
    }
  }

  // -------------------------------------------------------------- Catálogo

  static Future<List<Ejercicio>> catalogo() async {
    final filas = await _db
        .from('ejercicios')
        .select()
        .eq('archivado', false)
        .order('nombre');
    return filas.map(Ejercicio.desdeMapa).toList();
  }

  /// Quita un ejercicio del catálogo. Si ya se usa en una rutina o en el
  /// historial, la base de datos no deja borrarlo y entonces se archiva:
  /// desaparece del catálogo pero se conserva donde ya se usa.
  /// Devuelve true si quedó archivado en vez de borrado.
  static Future<bool> eliminarEjercicio(String id) async {
    try {
      await _db.from('ejercicios').delete().eq('id', id);
      return false;
    } on PostgrestException catch (e) {
      if (e.code != '23503') rethrow;
      await _db.from('ejercicios').update({'archivado': true}).eq('id', id);
      return true;
    }
  }

  static Future<Ejercicio> crearEjercicio(String nombre, String grupo) async {
    final fila = await _db
        .from('ejercicios')
        .insert({'nombre': nombre.trim(), 'grupo_muscular': grupo})
        .select()
        .single();
    return Ejercicio.desdeMapa(fila);
  }

  // --------------------------------------------------------------- Rutinas

  static Future<Rutina?> rutinaActiva(String pacienteId) async {
    final fila = await _db
        .from('rutinas')
        .select(_rutinaCompleta)
        .eq('paciente_id', pacienteId)
        .eq('activa', true)
        .maybeSingle();
    return fila == null ? null : Rutina.desdeMapa(fila);
  }

  /// Crea o actualiza la rutina conservando los ids de días y ejercicios
  /// que siguen existiendo, para que el historial no pierda la referencia.
  static Future<void> guardarRutina({
    required String pacienteId,
    Rutina? original,
    String? evaluacionId,
    required String nombre,
    required List<DiaParaGuardar> dias,
  }) async {
    String rutinaId;
    if (original == null) {
      final fila = await _db
          .from('rutinas')
          .insert({
            'paciente_id': pacienteId,
            'evaluacion_id': evaluacionId,
            'nombre': nombre,
            'activa': true,
          })
          .select('id')
          .single();
      rutinaId = fila['id'] as String;
    } else {
      await _db.from('rutinas').update({'nombre': nombre}).eq('id', original.id);
      rutinaId = original.id;
    }

    final diasQueSiguen = {
      for (final d in dias)
        if (d.id != null) d.id!,
    };
    final diasOriginales = original?.dias ?? <DiaRutina>[];

    // Días quitados (sus ejercicios se borran en cascada).
    for (final d in diasOriginales) {
      if (!diasQueSiguen.contains(d.id)) {
        await _db.from('dias_rutina').delete().eq('id', d.id);
      }
    }

    // Ejercicios quitados de los días que siguen.
    final planesQueSiguen = {
      for (final d in dias)
        for (final e in d.ejercicios)
          if (e.id != null) e.id!,
    };
    final planesQuitados = [
      for (final d in diasOriginales)
        if (diasQueSiguen.contains(d.id))
          for (final e in d.ejercicios)
            if (!planesQueSiguen.contains(e.id)) e.id,
    ];
    if (planesQuitados.isNotEmpty) {
      await _db
          .from('ejercicios_planificados')
          .delete()
          .inFilter('id', planesQuitados);
    }

    for (var i = 0; i < dias.length; i++) {
      final dia = dias[i];
      String diaId;
      if (dia.id == null) {
        final fila = await _db
            .from('dias_rutina')
            .insert({'rutina_id': rutinaId, 'nombre': dia.nombre, 'orden': i})
            .select('id')
            .single();
        diaId = fila['id'] as String;
      } else {
        diaId = dia.id!;
        await _db
            .from('dias_rutina')
            .update({'nombre': dia.nombre, 'orden': i})
            .eq('id', diaId);
      }
      for (var j = 0; j < dia.ejercicios.length; j++) {
        final e = dia.ejercicios[j];
        final datos = <String, dynamic>{
          'dia_id': diaId,
          'ejercicio_id': e.ejercicioId,
          'series': e.series,
          'repeticiones': e.repeticiones,
          'peso_kg': e.pesoKg,
          'descanso_seg': e.descansoSeg,
          'indicaciones': e.indicaciones,
          'orden': j,
        };
        if (e.id == null) {
          await _db.from('ejercicios_planificados').insert(datos);
        } else {
          await _db.from('ejercicios_planificados').update(datos).eq('id', e.id!);
        }
      }
    }
  }

  // -------------------------------------------------------------- Sesiones

  static Future<List<Sesion>> sesiones(String pacienteId, {int? limite}) async {
    var consulta = _db
        .from('sesiones')
        .select(_sesionCompleta)
        .eq('paciente_id', pacienteId)
        .order('fecha', ascending: false);
    final filas = limite == null ? await consulta : await consulta.limit(limite);
    return filas.map(Sesion.desdeMapa).toList();
  }

  static Future<String> crearSesion({
    required String pacienteId,
    String? diaId,
  }) async {
    final fila = await _db
        .from('sesiones')
        .insert({'paciente_id': pacienteId, 'dia_id': diaId})
        .select('id')
        .single();
    return fila['id'] as String;
  }

  /// Guarda una serie apenas el paciente la termina. Devuelve su id.
  static Future<String> guardarSerie({
    String? id,
    required String sesionId,
    required String planificadoId,
    required int numero,
    required int repeticiones,
    double? pesoKg,
    required int dolor,
    String? comentario,
  }) async {
    final datos = <String, dynamic>{
      'sesion_id': sesionId,
      'ejercicio_planificado_id': planificadoId,
      'numero_serie': numero,
      'repeticiones': repeticiones,
      'peso_kg': pesoKg,
      'dolor': dolor,
      'comentario': comentario,
    };
    if (id == null) {
      final fila = await _db
          .from('series_realizadas')
          .insert(datos)
          .select('id')
          .single();
      return fila['id'] as String;
    }
    await _db.from('series_realizadas').update(datos).eq('id', id);
    return id;
  }

  static Future<void> comentarSesion(String sesionId, String? comentario) async {
    await _db
        .from('sesiones')
        .update({'comentario': comentario})
        .eq('id', sesionId);
  }
}
