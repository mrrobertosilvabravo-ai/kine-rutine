import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/progreso.dart';
import '../../datos/repositorio.dart';
import '../../formato.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';

class _SerieEnCurso {
  _SerieEnCurso({required this.repeticiones, this.pesoKg});

  int repeticiones;
  double? pesoKg;
  int? dolor;
  String? id; // id en Supabase, cuando ya se guardó
  bool guardando = false;
  final TextEditingController nota = TextEditingController();

  bool get hecha => id != null;
}

class _EjercicioEnCurso {
  _EjercicioEnCurso(this.plan)
      : enSegundos = esTiempo(plan.repeticiones),
        series = List.generate(
          plan.series,
          (_) => _SerieEnCurso(
            repeticiones: primerNumero(plan.repeticiones),
            pesoKg: plan.pesoKg,
          ),
        );

  final EjercicioPlanificado plan;
  final bool enSegundos;
  final List<_SerieEnCurso> series;

  int get paso => enSegundos ? 5 : 1;

  int? get siguientePendiente {
    final i = series.indexWhere((s) => !s.hecha);
    return i == -1 ? null : i;
  }
}

/// Registro de la sesión: cada serie se guarda apenas se termina, para no
/// perder nada si se cierra la app a mitad del entrenamiento.
class RegistrarSesion extends StatefulWidget {
  const RegistrarSesion({super.key, required this.paciente, required this.dia});

  final Paciente paciente;
  final DiaRutina dia;

  @override
  State<RegistrarSesion> createState() => _RegistrarSesionState();
}

class _RegistrarSesionState extends State<RegistrarSesion> {
  late final List<_EjercicioEnCurso> _ejercicios =
      widget.dia.ejercicios.map(_EjercicioEnCurso.new).toList();
  final _comentario = TextEditingController();
  int _indice = 0;
  int? _abierta = 0;
  String? _sesionId;
  bool _terminando = false;

  /// Lo que hizo la última vez en cada ejercicio (por id de ejercicio).
  Map<String, RegistroEjercicio> _ultimaVez = const {};

  @override
  void initState() {
    super.initState();
    _cargarUltimaVez();
  }

  Future<void> _cargarUltimaVez() async {
    try {
      final sesiones = await Repo.sesiones(widget.paciente.id, limite: 30);
      if (!mounted) return;
      setState(() {
        _ultimaVez = {
          for (final p in progresoPorEjercicio(sesiones))
            p.ejercicioId: p.registros.first,
        };
      });
    } catch (_) {
      // Es solo una ayuda: si falla, la sesión se registra igual.
    }
  }

  /// Cambia el peso de la serie [i] y de las siguientes que aún no se
  /// guardan, para no tener que ajustarlo en cada una.
  void _cambiarPeso(_EjercicioEnCurso ej, int i, double? kg) {
    setState(() {
      for (var j = i; j < ej.series.length; j++) {
        if (j == i || !ej.series[j].hecha) ej.series[j].pesoKg = kg;
      }
    });
  }

  // De 1 en 1 kg. Para otro valor (por ejemplo 7,5), se toca el número.
  double _sumarPeso(double? kg) => (kg ?? 0) + 1;

  double? _restarPeso(double kg) {
    final nuevo = kg - 1;
    return nuevo <= 0 ? null : nuevo;
  }

  Future<void> _escribirPeso(_EjercicioEnCurso ej, int i) async {
    final texto = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoPeso(actual: ej.series[i].pesoKg),
    );
    if (texto == null || !mounted) return;
    if (texto.trim().isEmpty) {
      _cambiarPeso(ej, i, null);
      return;
    }
    final kg = leerNumero(texto);
    if (kg == null || kg < 0 || kg > 500) {
      mostrarAviso(context, 'Escribe el peso en kilos, por ejemplo 7,5.');
      return;
    }
    _cambiarPeso(ej, i, kg == 0 ? null : kg);
  }

  @override
  void dispose() {
    _comentario.dispose();
    for (final e in _ejercicios) {
      for (final s in e.series) {
        s.nota.dispose();
      }
    }
    super.dispose();
  }

  bool get _esUltimo => _indice == _ejercicios.length - 1;

  void _ir(int indice) {
    setState(() {
      _indice = indice;
      _abierta = _ejercicios[indice].siguientePendiente;
    });
  }

  Future<void> _guardarSerie(_EjercicioEnCurso ejercicio, int i) async {
    final serie = ejercicio.series[i];
    final dolor = serie.dolor;
    if (dolor == null) return;
    setState(() => serie.guardando = true);
    try {
      _sesionId ??= await Repo.crearSesion(
        pacienteId: widget.paciente.id,
        diaId: widget.dia.id,
      );
      final nota = serie.nota.text.trim();
      serie.id = await Repo.guardarSerie(
        id: serie.id,
        sesionId: _sesionId!,
        planificadoId: ejercicio.plan.id,
        numero: i + 1,
        repeticiones: serie.repeticiones,
        pesoKg: serie.pesoKg,
        dolor: dolor,
        comentario: nota.isEmpty ? null : nota,
      );
      if (!mounted) return;
      setState(() => _abierta = ejercicio.siguientePendiente);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => serie.guardando = false);
    }
  }

  Future<void> _terminar() async {
    final sesionId = _sesionId;
    if (sesionId == null) {
      final salir = await confirmar(
        context,
        titulo: 'No hay series guardadas',
        texto: 'Todavía no guardas ninguna serie. ¿Quieres salir sin '
            'registrar la sesión?',
        accion: 'Salir',
      );
      if (salir && mounted) Navigator.of(context).pop(false);
      return;
    }
    setState(() => _terminando = true);
    try {
      final comentario = _comentario.text.trim();
      await Repo.comentarSesion(sesionId, comentario.isEmpty ? null : comentario);
      if (!mounted) return;
      mostrarAviso(context, '¡Sesión guardada! Tu kinesióloga ya puede verla.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _terminando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ejercicios.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.dia.nombre)),
        body: const MensajeVacio(
          icono: Icons.hourglass_empty,
          texto: 'Este día no tiene ejercicios.',
        ),
      );
    }
    final ej = _ejercicios[_indice];
    final indicaciones = ej.plan.indicaciones?.trim() ?? '';
    final ultima = _ultimaVez[ej.plan.ejercicio.id];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Sesión · ${widget.dia.nombre}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colores.gris,
              ),
            ),
            Text(
              'Ejercicio ${_indice + 1} de ${_ejercicios.length}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(
            value: (_indice + 1) / _ejercicios.length,
            minHeight: 6,
            backgroundColor: const Color(0xFFDDE2DC),
          ),
        ),
      ),
      body: Ancho(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ej.plan.ejercicio.nombre,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ej.plan.resumen,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colores.verdeOscuro,
                      ),
                    ),
                    if (indicaciones.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        indicaciones,
                        style: const TextStyle(fontSize: 15, color: Colores.gris),
                      ),
                    ],
                    if (ultima != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.history, size: 18, color: Colores.gris),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'La última vez (${fechaConDia(ultima.fecha).toLowerCase()}): '
                              '${resumenRegistro(ultima)}',
                              style: const TextStyle(fontSize: 14, color: Colores.gris),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < ej.series.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _abierta == i ? _serieAbierta(ej, i) : _serieCerrada(ej, i),
              ),
            if (_esUltimo) ...[
              const SizedBox(height: 6),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '¿Cómo te sentiste en la sesión?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _comentario,
                        minLines: 2,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(hintText: 'Opcional'),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _terminando ? null : _terminar,
                        child: Text(_terminando ? 'Guardando…' : 'Guardar sesión'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (_indice > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _ir(_indice - 1),
                      child: const Text('Anterior'),
                    ),
                  ),
                if (_indice > 0 && !_esUltimo) const SizedBox(width: 10),
                if (!_esUltimo)
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () => _ir(_indice + 1),
                      style: FilledButton.styleFrom(backgroundColor: Colores.tinta),
                      child: const Text('Siguiente ejercicio'),
                    ),
                  ),
              ],
            ),
            if (!_esUltimo) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _terminando ? null : _terminar,
                child: const Text('Terminar la sesión ahora'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _serieCerrada(_EjercicioEnCurso ej, int i) {
    final s = ej.series[i];
    final unidad = ej.enSegundos ? 's' : 'reps';
    final detalle = s.pesoKg == null
        ? '${s.repeticiones} $unidad'
        : '${s.repeticiones} $unidad · ${formatoKg(s.pesoKg)}';
    return Material(
      color: s.hecha ? Colores.verdeSuave : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: s.hecha ? const Color(0xFFBFE0D6) : Colores.bordeCampo,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _abierta = i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            children: [
              Icon(
                s.hecha ? Icons.check_circle : Icons.radio_button_unchecked,
                color: s.hecha ? Colores.verde : Colores.gris,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.hecha ? 'Serie ${i + 1} · $detalle' : 'Serie ${i + 1}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              if (s.hecha && s.dolor != null)
                InsigniaDolor(dolor: s.dolor!)
              else if (!s.hecha)
                const Text('Pendiente', style: TextStyle(color: Colores.gris)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _serieAbierta(_EjercicioEnCurso ej, int i) {
    final s = ej.series[i];
    final String textoBoton;
    if (s.guardando) {
      textoBoton = 'Guardando…';
    } else if (s.dolor == null) {
      textoBoton = 'Elige el dolor para guardar';
    } else if (s.hecha) {
      textoBoton = 'Actualizar serie ${i + 1}';
    } else {
      textoBoton = 'Guardar serie ${i + 1}';
    }

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Colores.verde, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Serie ${i + 1}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Paso(
                    etiqueta: ej.enSegundos ? 'Segundos' : 'Repeticiones',
                    valor: '${s.repeticiones}',
                    grande: true,
                    alMenos: s.repeticiones > 0
                        ? () => setState(() {
                              s.repeticiones = math.max(0, s.repeticiones - ej.paso);
                            })
                        : null,
                    alMas: () => setState(() => s.repeticiones += ej.paso),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Paso(
                    etiqueta: 'Peso (kg)',
                    valor: s.pesoKg == null ? 'Sin peso' : numeroCorto(s.pesoKg!),
                    grande: true,
                    alMenos: s.pesoKg == null
                        ? null
                        : () => _cambiarPeso(ej, i, _restarPeso(s.pesoKg!)),
                    alMas: () => _cambiarPeso(ej, i, _sumarPeso(s.pesoKg)),
                    alTocarValor: () => _escribirPeso(ej, i),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              ej.plan.pesoKg != null && s.pesoKg != ej.plan.pesoKg
                  ? 'Indicado: ${formatoKg(ej.plan.pesoKg)}. '
                      'Toca el peso para escribirlo exacto.'
                  : 'Toca el peso para escribirlo exacto.',
              style: const TextStyle(fontSize: 13, color: Colores.gris),
            ),
            const SizedBox(height: 16),
            const Text(
              '¿Cuánto dolor sentiste?',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SelectorDolor(
              valor: s.dolor,
              alCambiar: (d) => setState(() => s.dolor = d),
            ),
            const SizedBox(height: 6),
            const Text(
              '0 = nada de dolor · 10 = el peor dolor',
              style: TextStyle(fontSize: 13, color: Colores.gris),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: s.nota,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Comentario (opcional)',
                hintText: 'Ej.: molestia al bajar',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: s.dolor == null || s.guardando
                  ? null
                  : () => _guardarSerie(ej, i),
              child: Text(textoBoton),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ventana para escribir el peso exacto. Vacío = sin peso.
class _DialogoPeso extends StatefulWidget {
  const _DialogoPeso({required this.actual});

  final double? actual;

  @override
  State<_DialogoPeso> createState() => _DialogoPesoState();
}

class _DialogoPesoState extends State<_DialogoPeso> {
  late final TextEditingController _control = TextEditingController(
    text: widget.actual == null ? '' : numeroCorto(widget.actual!),
  );

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Peso (kg)'),
      content: TextField(
        controller: _control,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          hintText: 'Ej.: 7,5',
          helperText: 'Déjalo vacío si no usas peso.',
        ),
        onSubmitted: (t) => Navigator.of(context).pop(t),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_control.text),
          child: const Text('Listo'),
        ),
      ],
    );
  }
}
