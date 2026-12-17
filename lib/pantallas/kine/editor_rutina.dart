import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/repositorio.dart';
import '../../formato.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';
import 'catalogo.dart';

class _EjercicioEnEdicion {
  _EjercicioEnEdicion({
    this.id,
    required this.ejercicio,
    required this.series,
    required String repes,
    double? kilos,
    int? descansoSegundos,
    String? nota,
  })  : repeticiones = TextEditingController(text: repes),
        peso = TextEditingController(text: kilos == null ? '' : numeroCorto(kilos)),
        descanso = TextEditingController(
          text: descansoSegundos == null ? '' : numeroCorto(descansoSegundos / 60),
        ),
        indicaciones = TextEditingController(text: nota ?? '');

  final String? id;
  final Ejercicio ejercicio;
  int series;
  final TextEditingController repeticiones;
  final TextEditingController peso;
  final TextEditingController descanso;
  final TextEditingController indicaciones;

  String get resumen {
    final partes = <String>['$series × ${repeticiones.text.trim()}'];
    final kg = leerNumero(peso.text);
    if (kg != null) partes.add(formatoKg(kg));
    final seg = segundosDesdeMinutos(descanso.text);
    if (seg != null && seg >= 0) partes.add('${formatoDescanso(seg)} descanso');
    return partes.join(' · ');
  }

  void liberar() {
    repeticiones.dispose();
    peso.dispose();
    descanso.dispose();
    indicaciones.dispose();
  }
}

class _DiaEnEdicion {
  _DiaEnEdicion({this.id, required this.nombre, List<_EjercicioEnEdicion>? lista})
      : ejercicios = lista ?? [];

  final String? id;
  String nombre;
  final List<_EjercicioEnEdicion> ejercicios;
}

/// Editor de rutina: días y, en cada día, ejercicios con series,
/// repeticiones, peso, descanso e indicaciones.
class EditorRutina extends StatefulWidget {
  const EditorRutina({
    super.key,
    required this.paciente,
    this.rutina,
    this.evaluacionId,
  });

  final Paciente paciente;
  final Rutina? rutina;
  final String? evaluacionId;

  @override
  State<EditorRutina> createState() => _EditorRutinaState();
}

class _EditorRutinaState extends State<EditorRutina> {
  late final TextEditingController _nombre;
  final List<_DiaEnEdicion> _dias = [];
  final List<_EjercicioEnEdicion> _descartados = [];
  int _diaActual = 0;
  _EjercicioEnEdicion? _abierto;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final r = widget.rutina;
    _nombre = TextEditingController(text: r?.nombre ?? 'Rutina');
    for (final d in r?.dias ?? const <DiaRutina>[]) {
      _dias.add(_DiaEnEdicion(
        id: d.id,
        nombre: d.nombre,
        lista: [
          for (final e in d.ejercicios)
            _EjercicioEnEdicion(
              id: e.id,
              ejercicio: e.ejercicio,
              series: e.series,
              repes: e.repeticiones,
              kilos: e.pesoKg,
              descansoSegundos: e.descansoSeg,
              nota: e.indicaciones,
            ),
        ],
      ));
    }
    if (_dias.isEmpty) _dias.add(_DiaEnEdicion(nombre: 'Día A'));
  }

  @override
  void dispose() {
    _nombre.dispose();
    for (final d in _dias) {
      for (final e in d.ejercicios) {
        e.liberar();
      }
    }
    for (final e in _descartados) {
      e.liberar();
    }
    super.dispose();
  }

  _DiaEnEdicion get _dia => _dias[_diaActual];

  // ------------------------------------------------------------------ Días

  void _agregarDia() {
    setState(() {
      _dias.add(_DiaEnEdicion(nombre: 'Día ${String.fromCharCode(65 + _dias.length)}'));
      _diaActual = _dias.length - 1;
      _abierto = null;
    });
  }

  Future<void> _renombrarDia() async {
    final control = TextEditingController(text: _dia.nombre);
    final nuevo = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nombre del día'),
        content: TextField(
          controller: control,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Ej.: Día A o Lunes'),
          onSubmitted: (t) => Navigator.of(context).pop(t),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(control.text),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (nuevo != null && nuevo.trim().isNotEmpty) {
      setState(() => _dia.nombre = nuevo.trim());
    }
  }

  Future<void> _quitarDia() async {
    final dia = _dia;
    if (dia.ejercicios.isNotEmpty) {
      final ok = await confirmar(
        context,
        titulo: 'Quitar ${dia.nombre}',
        texto: 'Se quitarán sus ${dia.ejercicios.length} ejercicios. '
            'El historial de sesiones del paciente se conserva.',
        accion: 'Quitar',
      );
      if (!ok) return;
    }
    setState(() {
      _dias.remove(dia);
      _descartados.addAll(dia.ejercicios);
      if (_diaActual >= _dias.length) _diaActual = _dias.length - 1;
      _abierto = null;
    });
  }

  // ------------------------------------------------------------ Ejercicios

  Future<void> _agregarEjercicio() async {
    final elegido = await Navigator.of(context).push<Ejercicio>(
      MaterialPageRoute(builder: (_) => const Catalogo(seleccionar: true)),
    );
    if (elegido == null) return;
    final nuevo = _EjercicioEnEdicion(ejercicio: elegido, series: 3, repes: '10');
    setState(() {
      _dia.ejercicios.add(nuevo);
      _abierto = nuevo;
    });
  }

  void _mover(int desde, int hacia) {
    setState(() {
      final e = _dia.ejercicios.removeAt(desde);
      _dia.ejercicios.insert(hacia, e);
    });
  }

  void _quitarEjercicio(_EjercicioEnEdicion e) {
    setState(() {
      _dia.ejercicios.remove(e);
      _descartados.add(e);
      if (identical(_abierto, e)) _abierto = null;
    });
  }

  // ---------------------------------------------------------------- Guardar

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) {
      mostrarAviso(context, 'Escribe el nombre de la rutina.');
      return;
    }
    final dias = <DiaParaGuardar>[];
    for (var i = 0; i < _dias.length; i++) {
      final d = _dias[i];
      final planes = <PlanParaGuardar>[];
      for (final e in d.ejercicios) {
        final reps = e.repeticiones.text.trim();
        final textoPeso = e.peso.text.trim();
        final textoDescanso = e.descanso.text.trim();
        final peso = leerNumero(textoPeso);
        final descanso = segundosDesdeMinutos(textoDescanso);
        String? problema;
        if (reps.isEmpty) {
          problema = 'Faltan las repeticiones';
        } else if (textoPeso.isNotEmpty && (peso == null || peso < 0)) {
          problema = 'El peso no es un número válido';
        } else if (textoDescanso.isNotEmpty &&
            (descanso == null || descanso < 0 || descanso > 900)) {
          problema = 'El descanso debe estar entre 0 y 15 minutos';
        }
        if (problema != null) {
          setState(() {
            _diaActual = i;
            _abierto = e;
          });
          mostrarAviso(context, '$problema en ${e.ejercicio.nombre} (${d.nombre}).');
          return;
        }
        final nota = e.indicaciones.text.trim();
        planes.add(PlanParaGuardar(
          id: e.id,
          ejercicioId: e.ejercicio.id,
          series: e.series,
          repeticiones: reps,
          pesoKg: peso,
          descansoSeg: descanso,
          indicaciones: nota.isEmpty ? null : nota,
        ));
      }
      dias.add(DiaParaGuardar(id: d.id, nombre: d.nombre, ejercicios: planes));
    }

    setState(() => _guardando = true);
    try {
      await Repo.guardarRutina(
        pacienteId: widget.paciente.id,
        original: widget.rutina,
        evaluacionId: widget.evaluacionId,
        nombre: nombre,
        dias: dias,
      );
      if (!mounted) return;
      mostrarAviso(context, 'Rutina guardada.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  // ---------------------------------------------------------------- Vista

  @override
  Widget build(BuildContext context) {
    final dia = _dia;
    return Scaffold(
      appBar: AppBar(title: const Text('Editor de rutina')),
      body: Ancho(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Text(widget.paciente.nombre, style: const TextStyle(color: Colores.gris)),
            const SizedBox(height: 12),
            TextField(
              controller: _nombre,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre de la rutina'),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < _dias.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_dias[i].nombre),
                        selected: i == _diaActual,
                        showCheckmark: false,
                        onSelected: (_) => setState(() {
                          _diaActual = i;
                          _abierto = null;
                        }),
                      ),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: const Text('Día'),
                    onPressed: _agregarDia,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${dia.ejercicios.length} ejercicios',
                    style: const TextStyle(color: Colores.gris),
                  ),
                ),
                TextButton.icon(
                  onPressed: _renombrarDia,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Renombrar'),
                ),
                if (_dias.length > 1)
                  TextButton.icon(
                    onPressed: _quitarDia,
                    style: TextButton.styleFrom(foregroundColor: Colores.rojoTexto),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Quitar día'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (dia.ejercicios.isEmpty)
              const MensajeVacio(
                icono: Icons.playlist_add,
                texto: 'Este día no tiene ejercicios todavía.',
              ),
            for (var j = 0; j < dia.ejercicios.length; j++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _tarjetaEjercicio(j),
              ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: _agregarEjercicio,
              icon: const Icon(Icons.add),
              label: const Text('Agregar ejercicio'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: Text(_guardando ? 'Guardando…' : 'Guardar rutina'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaEjercicio(int j) {
    final lista = _dia.ejercicios;
    final e = lista[j];
    final abierto = identical(_abierto, e);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _abierto = abierto ? null : e),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: Colores.verdeClaro,
                    foregroundColor: Colores.verdeOscuro,
                    child: Text(
                      '${j + 1}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.ejercicio.nombre,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(e.resumen, style: const TextStyle(color: Colores.gris)),
                      ],
                    ),
                  ),
                  Icon(
                    abierto ? Icons.expand_less : Icons.expand_more,
                    color: Colores.gris,
                  ),
                ],
              ),
            ),
          ),
          if (abierto)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Paso(
                          etiqueta: 'Series',
                          valor: '${e.series}',
                          alMenos: e.series > 1
                              ? () => setState(() => e.series--)
                              : null,
                          alMas: e.series < 20
                              ? () => setState(() => e.series++)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: e.repeticiones,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Repeticiones',
                            hintText: '12, 8-10 o 30 s',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: e.peso,
                          onChanged: (_) => setState(() {}),
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Peso (kg)',
                            hintText: 'Sin peso',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: e.descanso,
                          onChanged: (_) => setState(() {}),
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Descanso (min)',
                            hintText: 'Ej.: 1,5',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: e.indicaciones,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Indicaciones',
                      hintText: 'Ej.: bajar lento',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Subir',
                        onPressed: j > 0 ? () => _mover(j, j - 1) : null,
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      IconButton(
                        tooltip: 'Bajar',
                        onPressed: j < lista.length - 1 ? () => _mover(j, j + 1) : null,
                        icon: const Icon(Icons.arrow_downward),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => _quitarEjercicio(e),
                        style: TextButton.styleFrom(foregroundColor: Colores.rojoTexto),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Quitar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
