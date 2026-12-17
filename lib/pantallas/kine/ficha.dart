import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/repositorio.dart';
import '../../formato.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';
import '../consentimiento.dart';
import 'editor_rutina.dart';
import 'form_evaluacion.dart';
import 'form_paciente.dart';
import 'historial.dart';

/// Ficha del paciente: datos, evaluación, rutina y últimas sesiones.
class FichaPaciente extends StatefulWidget {
  const FichaPaciente({super.key, required this.pacienteId});

  final String pacienteId;

  @override
  State<FichaPaciente> createState() => _FichaPacienteState();
}

class _FichaPacienteState extends State<FichaPaciente> {
  Paciente? _paciente;
  Evaluacion? _evaluacion;
  Rutina? _rutina;
  List<Sesion> _sesiones = const [];
  Consentimiento? _consentimiento;
  bool _consentimientoLeido = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final id = widget.pacienteId;
      final resultados = await Future.wait<Object?>([
        Repo.paciente(id),
        Repo.ultimaEvaluacion(id),
        Repo.rutinaActiva(id),
        Repo.sesiones(id, limite: 3),
      ]);
      final paciente = resultados[0] as Paciente;
      Consentimiento? consentimiento;
      var leido = false;
      if (paciente.usuarioId != null) {
        try {
          consentimiento = await Repo.ultimoConsentimiento(paciente.usuarioId!);
          leido = true;
        } catch (_) {
          // Si falla, la ficha se muestra igual, sin este dato.
        }
      }
      if (!mounted) return;
      setState(() {
        _paciente = paciente;
        _consentimiento = consentimiento;
        _consentimientoLeido = leido;
        _evaluacion = resultados[1] as Evaluacion?;
        _rutina = resultados[2] as Rutina?;
        _sesiones = resultados[3] as List<Sesion>;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Widget _estadoConsentimiento() {
    final c = _consentimiento;
    if (c == null) {
      return const Etiqueta(
        'Aún no acepta participar en la prueba',
        fondo: Colores.ambarFondo,
        color: Colores.ambarTexto,
      );
    }
    if (c.version != versionConsentimiento) {
      return Etiqueta(
        'Aceptó un texto anterior (${fechaCorta(c.aceptadoEn)}); '
        'se le pedirá de nuevo',
        fondo: Colores.ambarFondo,
        color: Colores.ambarTexto,
      );
    }
    return Etiqueta('Aceptó participar el ${fechaCorta(c.aceptadoEn)}');
  }

  Future<void> _abrir(Widget pantalla) async {
    await Navigator.of(context).push<Object?>(
      MaterialPageRoute(builder: (_) => pantalla),
    );
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final p = _paciente;
    return Scaffold(
      appBar: AppBar(title: Text(p?.nombre ?? 'Paciente')),
      body: _error != null
          ? ErrorConReintento(error: _error!, alReintentar: _cargar)
          : p == null
              ? const Cargando()
              : Ancho(
                  child: RefreshIndicator(
                    onRefresh: _cargar,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                p.correo,
                                style: const TextStyle(color: Colores.gris),
                              ),
                            ),
                            const SizedBox(width: 8),
                            p.tieneCuenta
                                ? const Etiqueta('Cuenta activa')
                                : const Etiqueta(
                                    'Aún no crea su cuenta',
                                    fondo: Colores.ambarFondo,
                                    color: Colores.ambarTexto,
                                  ),
                          ],
                        ),
                        if (p.tieneCuenta && _consentimientoLeido) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _estadoConsentimiento(),
                          ),
                        ],
                        const SizedBox(height: 16),
                        _datos(p),
                        const SizedBox(height: 16),
                        _seccionEvaluacion(p),
                        const SizedBox(height: 16),
                        _seccionRutina(p),
                        const SizedBox(height: 16),
                        _seccionSesiones(p),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _datos(Paciente p) {
    final edad = edadDesde(p.fechaNacimiento);
    return Seccion(
      titulo: 'Datos personales',
      accion: TextButton(
        onPressed: () => _abrir(FormPaciente(paciente: p)),
        child: const Text('Editar'),
      ),
      child: Wrap(
        spacing: 24,
        runSpacing: 14,
        children: [
          Dato('Edad', edad == null ? '—' : '$edad años'),
          Dato('Sexo', textoSexo[p.sexo] ?? '—'),
          Dato(
            'Estatura',
            p.estaturaCm == null ? '—' : '${numeroCorto(p.estaturaCm!)} cm',
          ),
          Dato('Peso', formatoKg(p.pesoKg)),
          if (p.telefono != null) Dato('Teléfono', p.telefono!),
        ],
      ),
    );
  }

  Widget _seccionEvaluacion(Paciente p) {
    final ev = _evaluacion;
    if (ev == null) {
      return Seccion(
        titulo: 'Evaluación',
        subtitulo: 'Todavía no hay una evaluación registrada.',
        child: FilledButton(
          onPressed: () => _abrir(FormEvaluacion(paciente: p)),
          child: const Text('Registrar evaluación'),
        ),
      );
    }
    return Seccion(
      titulo: 'Evaluación',
      subtitulo: '${ev.tipoTexto} · ${fechaCorta(ev.fecha)}',
      accion: TextButton(
        onPressed: () => _abrir(FormEvaluacion(paciente: p, evaluacion: ev)),
        child: const Text('Editar'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ev.motivo != null) ...[
            Dato('Motivo de consulta', ev.motivo!),
            const SizedBox(height: 12),
          ],
          if (ev.condiciones.isNotEmpty) ...[
            const Text(
              'Diagnósticos y lesiones',
              style: TextStyle(fontSize: 13, color: Colores.gris),
            ),
            const SizedBox(height: 6),
            for (final c in ev.condiciones)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _TarjetaCondicion(condicion: c),
              ),
            const SizedBox(height: 4),
          ],
          if (ev.pruebas.isNotEmpty) ...[
            const Text(
              'Pruebas específicas',
              style: TextStyle(fontSize: 13, color: Colores.gris),
            ),
            const SizedBox(height: 6),
            for (final pr in ev.pruebas)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TarjetaPrueba(prueba: pr),
              ),
            const SizedBox(height: 4),
          ],
          if (ev.objetivos != null) ...[
            Dato('Objetivos', ev.objetivos!),
            const SizedBox(height: 12),
          ],
          if (ev.contraindicaciones != null) ...[
            Aviso.cuidado('Contraindicaciones: ${ev.contraindicaciones}'),
            const SizedBox(height: 12),
          ],
          OutlinedButton(
            onPressed: () => _abrir(
              FormEvaluacion(paciente: p, tipoInicial: 'reevaluacion'),
            ),
            child: const Text('Nueva reevaluación'),
          ),
        ],
      ),
    );
  }

  Widget _seccionRutina(Paciente p) {
    final r = _rutina;
    if (r == null) {
      return Seccion(
        titulo: 'Rutina',
        subtitulo: 'Aún no tiene una rutina activa.',
        child: FilledButton(
          onPressed: () => _abrir(
            EditorRutina(paciente: p, evaluacionId: _evaluacion?.id),
          ),
          child: const Text('Crear rutina'),
        ),
      );
    }
    return Seccion(
      titulo: r.nombre,
      subtitulo: 'Rutina activa · desde ${fechaCorta(r.fechaInicio)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final d in r.dias)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colores.fondo,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      d.nombre,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${d.ejercicios.length} ejercicios',
                    style: const TextStyle(color: Colores.gris),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: () => _abrir(EditorRutina(paciente: p, rutina: r)),
            child: const Text('Editar rutina'),
          ),
        ],
      ),
    );
  }

  Widget _seccionSesiones(Paciente p) {
    return Seccion(
      titulo: 'Últimas sesiones',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_sesiones.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Todavía no registra sesiones.',
                style: TextStyle(color: Colores.gris),
              ),
            ),
          for (final s in _sesiones)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colores.borde),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${fechaConDia(s.fecha)} · '
                          '${s.diaNombre ?? 'Día eliminado'}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${s.ejerciciosHechos} ejercicios · '
                          '${s.series.length} series',
                          style: const TextStyle(color: Colores.gris),
                        ),
                      ],
                    ),
                  ),
                  if (s.dolorMaximo != null)
                    InsigniaDolor(dolor: s.dolorMaximo!, prefijo: 'Dolor máx. '),
                ],
              ),
            ),
          OutlinedButton(
            onPressed: () => _abrir(Historial(paciente: p)),
            child: const Text('Ver historial completo'),
          ),
        ],
      ),
    );
  }
}

class _TarjetaCondicion extends StatelessWidget {
  const _TarjetaCondicion({required this.condicion});

  final CondicionSalud condicion;

  @override
  Widget build(BuildContext context) {
    final c = condicion;
    final estado = textoEstado[c.estado];
    final colorEstado =
        c.estado == 'resuelta' ? Colores.verdeOscuro : Colores.ambarTexto;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colores.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            c.descripcion,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 13, color: Colores.gris),
              children: [
                TextSpan(text: c.esLesion ? 'Lesión' : 'Diagnóstico'),
                if (c.zona != null) TextSpan(text: ' · ${c.zona}'),
                if (estado != null)
                  TextSpan(
                    text: ' · $estado',
                    style: TextStyle(
                      color: colorEstado,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
