import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/repositorio.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';

class _CondicionEnEdicion {
  _CondicionEnEdicion({
    required this.tipo,
    String descripcion = '',
    String zona = '',
    this.estado = 'activa',
  })  : descripcion = TextEditingController(text: descripcion),
        zona = TextEditingController(text: zona);

  final String tipo;
  final TextEditingController descripcion;
  final TextEditingController zona;
  String estado;

  void liberar() {
    descripcion.dispose();
    zona.dispose();
  }
}

class _PruebaEnEdicion {
  _PruebaEnEdicion({
    this.capacidad = 'equilibrio',
    String nombre = '',
    String resultado = '',
    String observaciones = '',
  })  : nombre = TextEditingController(text: nombre),
        resultado = TextEditingController(text: resultado),
        observaciones = TextEditingController(text: observaciones);

  String capacidad;
  final TextEditingController nombre;
  final TextEditingController resultado;
  final TextEditingController observaciones;

  void liberar() {
    nombre.dispose();
    resultado.dispose();
    observaciones.dispose();
  }
}

/// Evaluación resumida: motivo, diagnósticos, lesiones, objetivos y
/// contraindicaciones, más pruebas específicas (equilibrio, velocidad…).
/// No reemplaza la ficha clínica.
class FormEvaluacion extends StatefulWidget {
  const FormEvaluacion({
    super.key,
    required this.paciente,
    this.evaluacion,
    this.tipoInicial = 'inicial',
  });

  final Paciente paciente;
  final Evaluacion? evaluacion;
  final String tipoInicial;

  @override
  State<FormEvaluacion> createState() => _FormEvaluacionState();
}

class _FormEvaluacionState extends State<FormEvaluacion> {
  late DateTime _fecha;
  late String _tipo;
  late final TextEditingController _motivo;
  late final TextEditingController _antecedentes;
  late final TextEditingController _objetivos;
  late final TextEditingController _contraindicaciones;
  final List<_CondicionEnEdicion> _condiciones = [];
  final List<_CondicionEnEdicion> _descartadas = [];
  final List<_PruebaEnEdicion> _pruebas = [];
  final List<_PruebaEnEdicion> _pruebasDescartadas = [];
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final ev = widget.evaluacion;
    _fecha = ev?.fecha ?? DateTime.now();
    _tipo = ev?.tipo ?? widget.tipoInicial;
    _motivo = TextEditingController(text: ev?.motivo ?? '');
    _antecedentes = TextEditingController(text: ev?.antecedentes ?? '');
    _objetivos = TextEditingController(text: ev?.objetivos ?? '');
    _contraindicaciones =
        TextEditingController(text: ev?.contraindicaciones ?? '');
    for (final c in ev?.condiciones ?? const <CondicionSalud>[]) {
      _condiciones.add(_CondicionEnEdicion(
        tipo: c.tipo,
        descripcion: c.descripcion,
        zona: c.zona ?? '',
        estado: c.estado ?? 'activa',
      ));
    }
    for (final pr in ev?.pruebas ?? const <PruebaEspecifica>[]) {
      _pruebas.add(_PruebaEnEdicion(
        capacidad: pr.capacidad,
        nombre: pr.nombre,
        resultado: pr.resultado ?? '',
        observaciones: pr.observaciones ?? '',
      ));
    }
  }

  @override
  void dispose() {
    _motivo.dispose();
    _antecedentes.dispose();
    _objetivos.dispose();
    _contraindicaciones.dispose();
    for (final c in [..._condiciones, ..._descartadas]) {
      c.liberar();
    }
    for (final pr in [..._pruebas, ..._pruebasDescartadas]) {
      pr.liberar();
    }
    super.dispose();
  }

  String? _texto(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _guardar() async {
    final condiciones = <CondicionSalud>[];
    for (final c in _condiciones) {
      final descripcion = c.descripcion.text.trim();
      if (descripcion.isEmpty) {
        mostrarAviso(
          context,
          'Escribe la descripción de cada diagnóstico o lesión, o quítalo.',
        );
        return;
      }
      condiciones.add(CondicionSalud(
        tipo: c.tipo,
        descripcion: descripcion,
        zona: _texto(c.zona),
        estado: c.estado,
      ));
    }

    final pruebas = <PruebaEspecifica>[];
    for (final pr in _pruebas) {
      final nombre = pr.nombre.text.trim();
      if (nombre.isEmpty) {
        mostrarAviso(
          context,
          'Escribe el nombre de cada prueba específica, o quítala.',
        );
        return;
      }
      pruebas.add(PruebaEspecifica(
        capacidad: pr.capacidad,
        nombre: nombre,
        resultado: _texto(pr.resultado),
        observaciones: _texto(pr.observaciones),
      ));
    }

    setState(() => _guardando = true);
    try {
      await Repo.guardarEvaluacion(
        id: widget.evaluacion?.id,
        pacienteId: widget.paciente.id,
        fecha: _fecha,
        tipo: _tipo,
        motivo: _texto(_motivo),
        antecedentes: _texto(_antecedentes),
        objetivos: _texto(_objetivos),
        contraindicaciones: _texto(_contraindicaciones),
        condiciones: condiciones,
        pruebas: pruebas,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _agregar(String tipo) {
    setState(() => _condiciones.add(_CondicionEnEdicion(tipo: tipo)));
  }

  void _agregarPrueba() {
    setState(() => _pruebas.add(_PruebaEnEdicion()));
  }

  void _quitarPrueba(_PruebaEnEdicion pr) {
    setState(() {
      _pruebas.remove(pr);
      _pruebasDescartadas.add(pr);
    });
  }

  void _quitar(_CondicionEnEdicion c) {
    setState(() {
      _condiciones.remove(c);
      _descartadas.add(c);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.evaluacion == null ? 'Nueva evaluación' : 'Evaluación'),
      ),
      body: Ancho(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            Text(
              '${widget.paciente.nombre} · resumen, no reemplaza la ficha clínica',
              style: const TextStyle(color: Colores.gris),
            ),
            const SizedBox(height: 16),
            CampoFecha(
              etiqueta: 'Fecha',
              valor: _fecha,
              alCambiar: (f) => setState(() => _fecha = f),
              primera: DateTime(2020),
              ultima: DateTime.now(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'inicial', label: Text('Inicial')),
                  ButtonSegment(value: 'reevaluacion', label: Text('Reevaluación')),
                ],
                selected: {_tipo},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _tipo = s.first),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _motivo,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Motivo de consulta'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _antecedentes,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Antecedentes'),
            ),
            const SizedBox(height: 24),
            const Text(
              'Diagnósticos y lesiones',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            for (final c in _condiciones)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _tarjetaCondicion(c),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _agregar('diagnostico'),
                    icon: const Icon(Icons.add),
                    label: const Text('Diagnóstico'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _agregar('lesion'),
                    icon: const Icon(Icons.add),
                    label: const Text('Lesión'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Pruebas específicas',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            const Text(
              'Capacidades del paciente: equilibrio, velocidad, estabilidad…',
              style: TextStyle(fontSize: 13, color: Colores.gris),
            ),
            const SizedBox(height: 10),
            for (final pr in _pruebas)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _tarjetaPrueba(pr),
              ),
            OutlinedButton.icon(
              onPressed: _agregarPrueba,
              icon: const Icon(Icons.add),
              label: const Text('Prueba específica'),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _objetivos,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Objetivos'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _contraindicaciones,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Contraindicaciones',
                helperText: 'El paciente las ve como «cuidados» en su rutina.',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: Text(_guardando ? 'Guardando…' : 'Guardar evaluación'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaCondicion(_CondicionEnEdicion c) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Etiqueta(c.tipo == 'lesion' ? 'Lesión' : 'Diagnóstico'),
                const Spacer(),
                IconButton(
                  tooltip: 'Quitar',
                  onPressed: () => _quitar(c),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: c.descripcion,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: c.zona,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Zona',
                      hintText: 'Ej.: rodilla derecha',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: [
                      for (final e in textoEstado.entries)
                        ButtonSegment(
                          value: e.key,
                          label: Text(
                            e.key == 'en_recuperacion' ? 'Recuperando' : e.value,
                          ),
                        ),
                    ],
                    selected: {c.estado},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => setState(() => c.estado = s.first),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaPrueba(_PruebaEnEdicion pr) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Etiqueta('Prueba específica'),
                const Spacer(),
                IconButton(
                  tooltip: 'Quitar',
                  onPressed: () => _quitarPrueba(pr),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Capacidad',
                    style: TextStyle(fontSize: 13, color: Colores.gris),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final e in textoCapacidad.entries)
                        ChoiceChip(
                          label: Text(e.value),
                          selected: pr.capacidad == e.key,
                          onSelected: (_) => setState(() => pr.capacidad = e.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pr.nombre,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Prueba',
                      hintText: 'Ej.: apoyo en un pie, ojos cerrados',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pr.resultado,
                    decoration: const InputDecoration(
                      labelText: 'Resultado',
                      hintText: 'Ej.: 12 s, 45 cm, 4 de 5',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pr.observaciones,
                    minLines: 1,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Observaciones (opcional)',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
