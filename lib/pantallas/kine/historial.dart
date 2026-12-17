import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/progreso.dart';
import '../../datos/repositorio.dart';
import '../../formato.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';
import '../progreso.dart';

/// Historial de sesiones de un paciente, con cada serie registrada.
class Historial extends StatelessWidget {
  const Historial({super.key, required this.paciente});

  final Paciente paciente;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: HistorialCompleto(paciente: paciente),
    );
  }
}

/// Historial por sesión o por ejercicio. Lo usan la kinesióloga (desde la
/// ficha) y el paciente (pestaña «Historial»).
class HistorialCompleto extends StatefulWidget {
  const HistorialCompleto({
    super.key,
    required this.paciente,
    this.delPaciente = false,
  });

  final Paciente paciente;

  /// Verdadero cuando lo ve el propio paciente.
  final bool delPaciente;

  @override
  State<HistorialCompleto> createState() => _HistorialCompletoState();
}

class _HistorialCompletoState extends State<HistorialCompleto> {
  List<Sesion>? _sesiones;
  Object? _error;
  late bool _porEjercicio = widget.delPaciente;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final lista = await Repo.sesiones(widget.paciente.id);
      if (!mounted) return;
      setState(() {
        _sesiones = lista;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesiones = _sesiones;
    if (_error != null) {
      return ErrorConReintento(error: _error!, alReintentar: _cargar);
    }
    if (sesiones == null) return const Cargando();
    return Ancho(
      child: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            if (!widget.delPaciente) ...[
              Text(
                widget.paciente.nombre,
                style: const TextStyle(color: Colores.gris),
              ),
              const SizedBox(height: 12),
            ] else
              const SizedBox(height: 8),
            if (sesiones.isEmpty)
              MensajeVacio(
                icono: Icons.event_busy,
                texto: widget.delPaciente
                    ? 'Aún no registras sesiones. Cuando guardes tu primera '
                        'serie, aparecerá aquí.'
                    : 'Todavía no registra sesiones.',
              )
            else ...[
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Por ejercicio')),
                    ButtonSegment(value: false, label: Text('Por sesión')),
                  ],
                  selected: {_porEjercicio},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _porEjercicio = s.first),
                ),
              ),
              const SizedBox(height: 14),
              if (_porEjercicio)
                ListaProgreso(progresos: progresoPorEjercicio(sesiones))
              else
                for (var i = 0; i < sesiones.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TarjetaSesion(
                      sesion: sesiones[i],
                      abierta: i == 0,
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Una sesión con sus ejercicios y series.
class TarjetaSesion extends StatelessWidget {
  const TarjetaSesion({super.key, required this.sesion, this.abierta = false});

  final Sesion sesion;
  final bool abierta;

  @override
  Widget build(BuildContext context) {
    final s = sesion;
    final grupos = <String, List<SerieRealizada>>{};
    for (final serie in s.series) {
      grupos.putIfAbsent(serie.ejercicioId, () => []).add(serie);
    }
    for (final lista in grupos.values) {
      lista.sort((a, b) => a.numeroSerie.compareTo(b.numeroSerie));
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: abierta,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        title: Text(
          '${fechaConDia(s.fecha)} · ${s.diaNombre ?? 'Día eliminado'}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${s.ejerciciosHechos} ejercicios · ${s.series.length} series',
                style: const TextStyle(color: Colores.gris),
              ),
              if (s.dolorMaximo != null)
                InsigniaDolor(dolor: s.dolorMaximo!, prefijo: 'Dolor máx. '),
            ],
          ),
        ),
        children: [
          if (s.comentario != null && s.comentario!.trim().isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colores.fondo,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Comentario: ',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextSpan(text: s.comentario),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (s.series.isEmpty)
            const Text(
              'Sesión sin series registradas.',
              style: TextStyle(color: Colores.gris),
            ),
          for (final lista in grupos.values) ...[
            _EjercicioRealizado(series: lista),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _EjercicioRealizado extends StatelessWidget {
  const _EjercicioRealizado({required this.series});

  final List<SerieRealizada> series;

  @override
  Widget build(BuildContext context) {
    final primera = series.first;
    const estiloEncabezado = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Colores.gris,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                primera.ejercicioNombre,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            if (primera.plan != null)
              Text('Plan ${primera.plan}', style: const TextStyle(fontSize: 13, color: Colores.gris)),
          ],
        ),
        const SizedBox(height: 6),
        const Row(
          children: [
            SizedBox(width: 56, child: Text('Serie', style: estiloEncabezado)),
            Expanded(child: Text('Reps', style: estiloEncabezado)),
            Expanded(child: Text('Peso', style: estiloEncabezado)),
            SizedBox(width: 72, child: Text('Dolor', style: estiloEncabezado)),
          ],
        ),
        for (final r in series)
          Container(
            padding: const EdgeInsets.only(top: 6, bottom: 2),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFEEF0EC))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 56,
                      child: Text(
                        '${r.numeroSerie}',
                        style: const TextStyle(color: Colores.gris),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        r.repeticiones == null
                            ? '—'
                            : '${r.repeticiones}${r.enSegundos ? ' s' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        formatoKg(r.pesoKg),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: r.dolor == null
                            ? const Text('—')
                            : InsigniaDolor(dolor: r.dolor!, prefijo: ''),
                      ),
                    ),
                  ],
                ),
                if (r.comentario != null && r.comentario!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 56, top: 2),
                    child: Text(
                      '«${r.comentario}»',
                      style: const TextStyle(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        color: Colores.gris,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
