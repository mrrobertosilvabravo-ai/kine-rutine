import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/repositorio.dart';
import '../../formato.dart';
import '../../tema.dart';
import '../../widgets/aviso_instalar.dart';
import '../../widgets/comunes.dart';
import '../kine/historial.dart';
import 'dia.dart';
import 'mis_datos.dart';

/// Pantalla principal del paciente: su rutina y sus datos.
class PacienteInicio extends StatefulWidget {
  const PacienteInicio({super.key, required this.perfil});

  final Perfil perfil;

  @override
  State<PacienteInicio> createState() => _PacienteInicioState();
}

class _PacienteInicioState extends State<PacienteInicio> {
  Paciente? _paciente;
  Rutina? _rutina;
  Evaluacion? _evaluacion;
  String? _kinesiologa;
  Map<String, DateTime> _ultimaVez = {};
  Object? _error;
  bool _cargando = true;
  int _pestana = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final paciente = await Repo.miPaciente();
      if (paciente == null) {
        throw 'No encontramos tu ficha. Pide ayuda a tu kinesióloga.';
      }
      final resultados = await Future.wait<Object?>([
        Repo.rutinaActiva(paciente.id),
        Repo.ultimaEvaluacion(paciente.id),
        Repo.sesiones(paciente.id, limite: 30),
        Repo.perfil(paciente.kinesiologaId),
      ]);
      final sesiones = resultados[2] as List<Sesion>;
      final ultimaVez = <String, DateTime>{};
      for (final s in sesiones) {
        final dia = s.diaId;
        if (dia != null) ultimaVez.putIfAbsent(dia, () => s.fecha);
      }
      if (!mounted) return;
      setState(() {
        _paciente = paciente;
        _rutina = resultados[0] as Rutina?;
        _evaluacion = resultados[1] as Evaluacion?;
        _kinesiologa = (resultados[3] as Perfil?)?.nombre;
        _ultimaVez = ultimaVez;
        _error = null;
        _cargando = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _cargando = false;
        });
      }
    }
  }

  /// Días con al menos una sesión registrada hoy.
  Set<String> get _hechosHoy => {
        for (final e in _ultimaVez.entries)
          if (_esHoy(e.value)) e.key,
      };

  /// Siguiente día de la rotación: el primero que no se ha hecho nunca o,
  /// si ya se hicieron todos, el que se hizo hace más tiempo.
  String? get _diaSugerido {
    final dias = _rutina?.dias ?? const <DiaRutina>[];
    if (dias.isEmpty) return null;
    for (final d in dias) {
      if (!_ultimaVez.containsKey(d.id)) return d.id;
    }
    final ordenados = [...dias]
      ..sort((a, b) => _ultimaVez[a.id]!.compareTo(_ultimaVez[b.id]!));
    return ordenados.first.id;
  }

  Future<void> _abrirDia(DiaRutina dia) async {
    final paciente = _paciente;
    if (paciente == null) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DiaDetalle(
          paciente: paciente,
          dia: dia,
          cuidados: _evaluacion?.contraindicaciones,
        ),
      ),
    );
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(const ['Mi rutina', 'Mi historial', 'Mis datos'][_pestana]),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: Repo.cerrarSesion,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _pestana,
        onDestinationSelected: (i) => setState(() => _pestana = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fitness_center),
            label: 'Mi rutina',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart),
            label: 'Historial',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Mis datos',
          ),
        ],
      ),
      body: _contenido(),
    );
  }

  Widget _contenido() {
    if (_cargando) return const Cargando();
    final paciente = _paciente;
    if (_error != null || paciente == null) {
      return ErrorConReintento(
        error: _error ?? 'No encontramos tu ficha.',
        alReintentar: () {
          setState(() => _cargando = true);
          _cargar();
        },
      );
    }
    if (_pestana == 1) {
      return HistorialCompleto(paciente: paciente, delPaciente: true);
    }
    if (_pestana == 2) {
      return MisDatos(
        paciente: paciente,
        evaluacion: _evaluacion,
        alGuardar: _cargar,
      );
    }
    return Ancho(
      child: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text(
              'Hola, ${paciente.primerNombre}',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            if (_kinesiologa != null) ...[
              const SizedBox(height: 4),
              Text(
                'Tu kinesióloga: $_kinesiologa',
                style: const TextStyle(fontSize: 15, color: Colores.gris),
              ),
            ],
            const SizedBox(height: 18),
            const AvisoInstalar(),
            ..._rutinaYDias(),
          ],
        ),
      ),
    );
  }

  List<Widget> _rutinaYDias() {
    final rutina = _rutina;
    if (rutina == null) {
      return const [
        MensajeVacio(
          icono: Icons.event_note,
          texto: 'Tu kinesióloga aún no te asigna una rutina.',
        ),
      ];
    }
    final sugerido = _diaSugerido;
    final hechosHoy = _hechosHoy;
    return [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colores.tinta,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tu rutina',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB9C7C0),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              rutina.nombre,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${rutina.dias.length} días · desde el ${fechaCorta(rutina.fechaInicio)}',
              style: const TextStyle(fontSize: 15, color: Color(0xFFD6E0DB)),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      const Text(
        'Elige el día',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 12),
      for (final d in rutina.dias)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _TarjetaDia(
            dia: d,
            sugerido: d.id == sugerido,
            hechoHoy: hechosHoy.contains(d.id),
            entrenoHoy: hechosHoy.isNotEmpty,
            ultimaVez: _ultimaVez[d.id],
            alTocar: () => _abrirDia(d),
          ),
        ),
    ];
  }
}

class _TarjetaDia extends StatelessWidget {
  const _TarjetaDia({
    required this.dia,
    required this.sugerido,
    required this.hechoHoy,
    required this.entrenoHoy,
    required this.ultimaVez,
    required this.alTocar,
  });

  final DiaRutina dia;
  final bool sugerido;
  final bool hechoHoy;
  final bool entrenoHoy;
  final DateTime? ultimaVez;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final nombres = dia.ejercicios.map((e) => e.ejercicio.nombre).join(', ');
    // Si ya entrenó hoy, el día sugerido es para la próxima vez.
    final destacado = sugerido && !hechoHoy;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: destacado ? Colores.verde : Colores.borde,
          width: destacado ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      dia.nombre,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (hechoHoy)
                    const Etiqueta('Hecho hoy')
                  else if (destacado && entrenoHoy)
                    const Etiqueta('Próxima vez')
                  else if (destacado)
                    const Etiqueta(
                      'Te toca hoy',
                      fondo: Colores.verde,
                      color: Colors.white,
                    ),
                ],
              ),
              if (nombres.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  nombres,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, color: Colores.gris, height: 1.4),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${dia.ejercicios.length} ejercicios · '
                      '${ultimaVez == null ? 'aún no lo haces' : 'última vez: ${fechaConDia(ultimaVez!).toLowerCase()}'}',
                      style: const TextStyle(fontSize: 14, color: Colores.gris),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: destacado ? Colores.verde : Colores.gris,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool _esHoy(DateTime fecha) {
  final f = fecha.toLocal();
  final hoy = DateTime.now();
  return f.year == hoy.year && f.month == hoy.month && f.day == hoy.day;
}
