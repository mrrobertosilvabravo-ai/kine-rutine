import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/repositorio.dart';
import '../../tema.dart';
import '../../widgets/aviso_instalar.dart';
import '../../widgets/comunes.dart';
import 'catalogo.dart';
import 'ficha.dart';
import 'form_paciente.dart';

/// Pantalla principal de la kinesióloga: lista de pacientes.
class KinePacientes extends StatefulWidget {
  const KinePacientes({super.key, required this.perfil});

  final Perfil perfil;

  @override
  State<KinePacientes> createState() => _KinePacientesState();
}

class _KinePacientesState extends State<KinePacientes> {
  List<Paciente>? _pacientes;
  Object? _error;
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final lista = await Repo.pacientes();
      if (!mounted) return;
      setState(() {
        _pacientes = lista;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _nuevo() async {
    final creado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const FormPaciente()),
    );
    if (creado == true) _cargar();
  }

  Future<void> _abrir(Paciente paciente) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => FichaPaciente(pacienteId: paciente.id)),
    );
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pacientes'),
        actions: [
          IconButton(
            tooltip: 'Catálogo de ejercicios',
            icon: const Icon(Icons.fitness_center),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const Catalogo()),
            ),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: Repo.cerrarSesion,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevo,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nuevo paciente'),
      ),
      body: _contenido(),
    );
  }

  Widget _contenido() {
    if (_error != null) {
      return ErrorConReintento(error: _error!, alReintentar: _cargar);
    }
    final todos = _pacientes;
    if (todos == null) return const Cargando();

    final filtro = _filtro.trim().toLowerCase();
    final lista =
        todos.where((p) => p.nombre.toLowerCase().contains(filtro)).toList();

    return Ancho(
      child: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            Text(
              'Hola, ${widget.perfil.nombre ?? widget.perfil.correo}',
              style: const TextStyle(fontSize: 15, color: Colores.gris),
            ),
            const SizedBox(height: 12),
            const AvisoInstalar(),
            if (todos.isNotEmpty) ...[
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Buscar por nombre',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (texto) => setState(() => _filtro = texto),
              ),
              const SizedBox(height: 12),
            ],
            if (todos.isEmpty)
              const MensajeVacio(
                icono: Icons.group_add_outlined,
                texto: 'Aún no tienes pacientes. Crea el primero con '
                    '«Nuevo paciente».',
              )
            else if (lista.isEmpty)
              const MensajeVacio(
                icono: Icons.search_off,
                texto: 'No hay pacientes con ese nombre.',
              )
            else
              for (final p in lista)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _TarjetaPaciente(paciente: p, alTocar: () => _abrir(p)),
                ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaPaciente extends StatelessWidget {
  const _TarjetaPaciente({required this.paciente, required this.alTocar});

  final Paciente paciente;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: Colores.verdeClaro,
                foregroundColor: Colores.verdeOscuro,
                child: Text(
                  paciente.iniciales,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      paciente.nombre,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      paciente.rutinaActiva ?? 'Sin rutina todavía',
                      style: const TextStyle(fontSize: 14, color: Colores.gris),
                    ),
                    if (!paciente.tieneCuenta) ...[
                      const SizedBox(height: 6),
                      const Etiqueta(
                        'Aún no crea su cuenta',
                        fondo: Colores.ambarFondo,
                        color: Colores.ambarTexto,
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colores.gris),
            ],
          ),
        ),
      ),
    );
  }
}
