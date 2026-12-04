import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/repositorio.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';

/// Catálogo de ejercicios. Con [seleccionar] devuelve el ejercicio elegido.
class Catalogo extends StatefulWidget {
  const Catalogo({super.key, this.seleccionar = false});

  final bool seleccionar;

  @override
  State<Catalogo> createState() => _CatalogoState();
}

class _CatalogoState extends State<Catalogo> {
  List<Ejercicio>? _todos;
  Object? _error;
  String _filtro = '';
  String? _grupo;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final lista = await Repo.catalogo();
      if (!mounted) return;
      setState(() {
        _todos = lista;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<String> get _grupos {
    final enUso = {for (final e in _todos ?? const <Ejercicio>[]) e.grupoMuscular};
    return [
      ...gruposMusculares.where(enUso.contains),
      ...enUso.where((g) => !gruposMusculares.contains(g)),
    ];
  }

  Future<void> _crear() async {
    final nuevo = await showDialog<Ejercicio>(
      context: context,
      builder: (_) => _DialogoNuevoEjercicio(nombreInicial: _filtro.trim()),
    );
    if (nuevo == null || !mounted) return;
    if (widget.seleccionar) {
      Navigator.of(context).pop(nuevo);
    } else {
      mostrarAviso(context, '«${nuevo.nombre}» quedó en el catálogo.');
      _cargar();
    }
  }

  Future<void> _eliminar(Ejercicio ejercicio) async {
    final ok = await confirmar(
      context,
      titulo: 'Eliminar «${ejercicio.nombre}»',
      texto: 'Se quitará del catálogo. Si ya está en alguna rutina o en el '
          'historial de un paciente, ahí se conserva.',
      accion: 'Eliminar',
    );
    if (!ok || !mounted) return;
    try {
      final archivado = await Repo.eliminarEjercicio(ejercicio.id);
      if (!mounted) return;
      setState(() => _todos?.removeWhere((e) => e.id == ejercicio.id));
      mostrarAviso(
        context,
        archivado
            ? '«${ejercicio.nombre}» se quitó del catálogo. Se conserva en las '
                'rutinas y el historial que ya lo usan.'
            : '«${ejercicio.nombre}» se eliminó del catálogo.',
      );
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.seleccionar ? 'Agregar ejercicio' : 'Catálogo de ejercicios'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _crear,
        icon: const Icon(Icons.add),
        label: const Text('Ejercicio nuevo'),
      ),
      body: _contenido(),
    );
  }

  Widget _contenido() {
    if (_error != null) {
      return ErrorConReintento(error: _error!, alReintentar: _cargar);
    }
    final todos = _todos;
    if (todos == null) return const Cargando();

    final filtro = _filtro.trim().toLowerCase();
    final lista = todos
        .where((e) =>
            (_grupo == null || e.grupoMuscular == _grupo) &&
            e.nombre.toLowerCase().contains(filtro))
        .toList();

    return Ancho(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar ejercicio',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (t) => setState(() => _filtro = t),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Todos'),
                selected: _grupo == null,
                showCheckmark: false,
                onSelected: (_) => setState(() => _grupo = null),
              ),
              for (final g in _grupos)
                ChoiceChip(
                  label: Text(g),
                  selected: _grupo == g,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _grupo = g),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (lista.isEmpty)
            const MensajeVacio(
              icono: Icons.search_off,
              texto: 'No está en el catálogo. Créalo con «Ejercicio nuevo».',
            ),
          for (final e in lista)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  title: Text(
                    e.nombre,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(e.grupoMuscular),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Eliminar del catálogo',
                        icon: const Icon(Icons.delete_outline),
                        color: Colores.gris,
                        onPressed: () => _eliminar(e),
                      ),
                      if (widget.seleccionar)
                        const Icon(Icons.add_circle, color: Colores.verde, size: 30),
                    ],
                  ),
                  onTap: widget.seleccionar
                      ? () => Navigator.of(context).pop(e)
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DialogoNuevoEjercicio extends StatefulWidget {
  const _DialogoNuevoEjercicio({required this.nombreInicial});

  final String nombreInicial;

  @override
  State<_DialogoNuevoEjercicio> createState() => _DialogoNuevoEjercicioState();
}

class _DialogoNuevoEjercicioState extends State<_DialogoNuevoEjercicio> {
  late final TextEditingController _nombre =
      TextEditingController(text: widget.nombreInicial);
  String _grupo = gruposMusculares.first;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) {
      setState(() => _error = 'Escribe el nombre del ejercicio.');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final ejercicio = await Repo.crearEjercicio(nombre, _grupo);
      if (!mounted) return;
      Navigator.of(context).pop(ejercicio);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = traducirError(e);
          _guardando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ejercicio nuevo'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nombre,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            const SizedBox(height: 16),
            const Text('Grupo muscular', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final g in gruposMusculares)
                  ChoiceChip(
                    label: Text(g),
                    selected: _grupo == g,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _grupo = g),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Aviso.error(_error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _guardando ? null : _guardar,
          child: Text(_guardando ? 'Guardando…' : 'Crear'),
        ),
      ],
    );
  }
}
