import 'package:flutter/material.dart';

import '../../datos/modelos.dart';
import '../../datos/repositorio.dart';
import '../../formato.dart';
import '../../tema.dart';
import '../../widgets/comunes.dart';

/// Datos personales del paciente y resumen de su evaluación (solo lectura).
class MisDatos extends StatefulWidget {
  const MisDatos({
    super.key,
    required this.paciente,
    required this.evaluacion,
    required this.alGuardar,
  });

  final Paciente paciente;
  final Evaluacion? evaluacion;
  final Future<void> Function() alGuardar;

  @override
  State<MisDatos> createState() => _MisDatosState();
}

class _MisDatosState extends State<MisDatos> {
  late final TextEditingController _estatura;
  late final TextEditingController _peso;
  late final TextEditingController _telefono;
  DateTime? _nacimiento;
  String? _sexo;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final p = widget.paciente;
    _estatura = TextEditingController(
      text: p.estaturaCm == null ? '' : numeroCorto(p.estaturaCm!),
    );
    _peso = TextEditingController(
      text: p.pesoKg == null ? '' : numeroCorto(p.pesoKg!),
    );
    _telefono = TextEditingController(text: p.telefono ?? '');
    _nacimiento = p.fechaNacimiento;
    _sexo = p.sexo;
  }

  @override
  void dispose() {
    _estatura.dispose();
    _peso.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final estatura = leerNumero(_estatura.text);
    final peso = leerNumero(_peso.text);
    if (_estatura.text.trim().isNotEmpty &&
        (estatura == null || estatura < 50 || estatura > 250)) {
      mostrarAviso(context, 'La estatura debe estar entre 50 y 250 cm.');
      return;
    }
    if (_peso.text.trim().isNotEmpty && (peso == null || peso < 20 || peso > 400)) {
      mostrarAviso(context, 'El peso debe estar entre 20 y 400 kg.');
      return;
    }
    final telefono = _telefono.text.trim();
    setState(() => _guardando = true);
    try {
      await Repo.actualizarPaciente(widget.paciente.id, {
        'fecha_nacimiento': _nacimiento == null ? null : fechaIso(_nacimiento!),
        'sexo': _sexo,
        'estatura_cm': estatura,
        'peso_kg': peso,
        'telefono': telefono.isEmpty ? null : telefono,
      });
      if (!mounted) return;
      mostrarAviso(context, 'Datos guardados.');
      await widget.alGuardar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ev = widget.evaluacion;
    return Ancho(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(
            widget.paciente.correo,
            style: const TextStyle(fontSize: 15, color: Colores.gris),
          ),
          const SizedBox(height: 16),
          Seccion(
            titulo: 'Datos personales',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CampoFecha(
                  etiqueta: 'Fecha de nacimiento',
                  valor: _nacimiento,
                  alCambiar: (f) => setState(() => _nacimiento = f),
                  primera: DateTime(1920),
                  ultima: DateTime.now(),
                  inicial: DateTime(1990),
                ),
                const SizedBox(height: 16),
                const Text('Sexo', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SelectorSexo(
                  valor: _sexo,
                  alCambiar: (v) => setState(() => _sexo = v),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _estatura,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Estatura (cm)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _peso,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Peso (kg)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _telefono,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Teléfono'),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _guardando ? null : _guardar,
                  child: Text(_guardando ? 'Guardando…' : 'Guardar cambios'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (ev != null) _resumenEvaluacion(ev),
        ],
      ),
    );
  }

  Widget _resumenEvaluacion(Evaluacion ev) {
    final activas = ev.condiciones.where((c) => c.estado != 'resuelta').toList();
    return Seccion(
      titulo: 'Lo que registró tu kinesióloga',
      subtitulo: 'Evaluación ${ev.tipoTexto.toLowerCase()} · ${fechaCorta(ev.fecha)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ev.objetivos != null) ...[
            Dato('Tu objetivo', ev.objetivos!),
            const SizedBox(height: 12),
          ],
          for (final c in activas) ...[
            Dato(
              c.esLesion ? 'Lesión' : 'Diagnóstico',
              c.zona == null ? c.descripcion : '${c.descripcion} · ${c.zona}',
            ),
            const SizedBox(height: 12),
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
          if (ev.contraindicaciones != null) ...[
            Aviso.cuidado('Cuidados: ${ev.contraindicaciones}'),
            const SizedBox(height: 12),
          ],
          const Text(
            'Solo tu kinesióloga puede cambiar esta información. Si algo no te '
            'queda claro, pregúntale en tu próxima sesión.',
            style: TextStyle(fontSize: 14, color: Colores.gris, height: 1.4),
          ),
        ],
      ),
    );
  }
}
